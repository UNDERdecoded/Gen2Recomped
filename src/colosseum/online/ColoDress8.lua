-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DRESSING IN SLICES (online round 8): no hitch when a player appears or a
-- look changes.
--
-- Measured (online8 p8 kit, this machine): dressing one model in a look
-- (ColoLookParts: the model's part map - decompress, rest pose, rasterise
-- every triangle into UV space, read the textures back - then the painted
-- images) cost 16 - 82 ms in one frame; the 0.8 - 3.6 s freezes after MY
-- LOOK's SAVE were the options file's synced write (ColoOptions.save, fixed
-- there). This module takes the dressing off the frame:
--
--   * ColoPresence.dressed (ghosts) and ColoSelfLook.actorFor (Wes wearing
--     MY LOOK) are wrapped: a look whose part map and painted images are
--     cached dresses at once, as before; any other is QUEUED, and the model
--     shows meanwhile in the look's whole-model tint (round 1's fallback)
--   * each frame (ColoOnline's post-update) the queue runs for at most
--     BUDGET seconds in a coroutine: ColoLookParts calls LP.slice between
--     triangles batches, read-backs and painted row stripes, which yields
--     once the frame's budget is spent
--   * a finished job dresses its waiting ghosts / Wes in place (the actor's
--     model swapped for the dressed proxy: same clips, same frame)
-- No game data in this file.

local D = {}

D.BUDGET = 0.006        -- seconds of dressing per frame
D.PENDING = "dressing"  -- the "why undressed" of a model waiting for its job
D.enabled = true
D.jobs = {}
D.stats = { queued = 0, done = 0, immediate = 0, slices = 0, maxRunMs = 0, swapped = 0, dropped = 0 }

local function now() return love.timer.getTime() end
local function LP() return require("src.colosseum.online.ColoLookParts") end
local function Look() return require("src.colosseum.online.ColoLook") end
local function Pr() return require("src.colosseum.online.ColoPresence") end

function D.key(m, parts)
  return tostring(m.rec.file) .. "|" .. LP().signature(parts)
end

-- would LP.dress answer at once (the part map known, the look painted - or the map failed)?
function D.ready(f, m, parts)
  local st = LP().state(f)
  local plan = st.plans[m.rec.file]
  if not (plan and plan.done) then return false end
  if not plan.ok then return true end
  return st.looks[D.key(m, parts)] ~= nil
end

function D.find(key)
  for _, j in ipairs(D.jobs) do if j.key == key then return j end end
  return nil
end

function D.enqueue(f, m, parts)
  local key = D.key(m, parts)
  if D.find(key) then return end
  local job = { key = key, f = f, models = f.models, m = m, parts = parts, t0 = now() }
  job.co = coroutine.create(function() LP().dress(f, m, parts) end)
  D.jobs[#D.jobs + 1] = job
  D.stats.queued = D.stats.queued + 1
end

-- ---- the frame's slice ------------------------------------------------------------------------

local running, sliceEnd
local function slice()
  if running and coroutine.running() == running and now() >= sliceEnd then
    D.stats.slices = D.stats.slices + 1
    coroutine.yield()
  end
end

-- ghosts / Wes waiting on a finished look: dressed in place
function D.swap(f)
  local LPm = LP()
  for _, g in pairs(Pr().ghosts(f)) do
    local w = g._d8
    if w and g.undressed == D.PENDING and D.ready(f, w.m0, w.parts) then
      local okD, proxy, why = pcall(LPm.dress, f, w.m0, w.parts)
      if okD and proxy then
        g.actor.m = LPm.wear(w.m0, proxy)
        g.dressed, g.undressed, g.tint = true, nil, Look().colour(w.tint)
      else
        g.undressed = "dress failed: " .. tostring(okD and why or proxy)
      end
      g._d8 = nil
      D.stats.swapped = D.stats.swapped + 1
    end
  end
  local st = f._selfLook7
  local w = st and st._d8
  if w and st.actor and D.ready(f, w.m0, w.parts) then
    local okD, proxy, why = pcall(LPm.dress, f, w.m0, w.parts)
    if okD and proxy then
      st.actor.m = LPm.wear(w.m0, proxy)
      st.tint = Look().colour(w.tint)
    else
      st.undressed = "dress failed: " .. tostring(okD and why or proxy)
    end
    st._d8 = nil
    D.stats.swapped = D.stats.swapped + 1
  end
end

-- per frame: run the queue for at most BUDGET, then dress who waited
function D.step(f)
  if not f then return end
  local t0 = now()
  sliceEnd = t0 + D.BUDGET
  local LPm = LP()
  while D.jobs[1] and now() < sliceEnd do
    local job = D.jobs[1]
    if job.f ~= f or job.models ~= f.models then
      table.remove(D.jobs, 1)
      D.stats.dropped = D.stats.dropped + 1
    else
      running = job.co
      LPm.slice = slice
      local ok, err = coroutine.resume(job.co)
      LPm.slice = nil
      running = nil
      if not ok then job.err = tostring(err) end
      if coroutine.status(job.co) == "dead" then
        table.remove(D.jobs, 1)
        D.stats.done = D.stats.done + 1
        job.ms = (now() - job.t0) * 1000
        D.last = job
      end
    end
  end
  D.stats.maxRunMs = math.max(D.stats.maxRunMs, (now() - t0) * 1000)
  D.swap(f)
end

function D.pending() return #D.jobs end

-- ---- install -----------------------------------------------------------------------------------

function D.install(co)
  local P = Pr()
  if not P._dress8 then
    local orig = P.dressed
    P._dress8 = orig
    P.dressed = function(f, m, parts, tint, ...)
      if not D.enabled or not parts or not (f and m and m.rec and m.mesh) then return orig(f, m, parts, tint, ...) end
      local clean = LP().clean(parts)
      if not clean then return orig(f, m, parts, tint, ...) end
      if D.ready(f, m, clean) then
        D.stats.immediate = D.stats.immediate + 1
        return orig(f, m, parts, tint, ...)
      end
      D.enqueue(f, m, clean)
      return m, Look().colour(tint) or LP().fallbackTint(clean), D.PENDING
    end
    local origMake = P.makeGhost
    P._dress8Make = origMake
    P.makeGhost = function(f, pid, member, ...)
      local g = origMake(f, pid, member, ...)
      if g and g.undressed == D.PENDING then
        local _, tint, parts = Look().resolve(member and member.look)
        g._d8 = { m0 = g.actor.m, parts = LP().clean(parts), tint = tint }
      end
      return g
    end
  end
  local okS, SL = pcall(require, "src.colosseum.online.ColoSelfLook")
  if okS and not SL._dress8 then
    local orig = SL.actorFor
    SL._dress8 = orig
    SL.actorFor = function(f, look, rowId, tint, parts, ...)
      local had = f and f._selfLook7
      local st = orig(f, look, rowId, tint, parts, ...)
      if st and st ~= had and st.actor and parts then
        local clean = LP().clean(parts)
        local m = st.actor.m
        if clean and m and not (m.mesh and m.mesh.dressed) and m.rec and not D.ready(f, m, clean) then
          st._d8 = { m0 = m, parts = clean, tint = tint }
        end
      end
      return st
    end
  end
  if co and not co._dress8 then
    co._dress8 = true
    local o = co.postUpdate
    co.postUpdate = function(self, dt, ...)
      local r = o(self, dt, ...)
      local okF, f = pcall(self.field, self)
      if okF and f then pcall(D.step, f) end
      return r
    end
  end
end

return D
