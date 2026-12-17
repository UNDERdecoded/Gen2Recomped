-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A .WZX PLAYER (round 32): the move-animation sequences' scene models.
--
-- The importer (Wzx32Import) turned each type-2 record of a sequence into a
-- cached skinned model with its clips, and kept the record's key times
-- (WzxFormat). A Player runs one sequence on the game's 60 frames a second:
-- a record's model shows from its first key time to its last (or to the end
-- of its clip when that is longer) and plays its first clip from its start.
-- From code: the sequence table (id -> archive), the record header, the key
-- times, the type-2 body. RECONSTRUCTED: "shown from the first key to the
-- last" (the code's per-key phases are not read), the clip choice (clip 1),
-- the attach point (the scene's origin = the POKeMON's; body +0x00 is not
-- read), no particles (type 3), no effect commands (type 4), no material
-- animation (the cache keeps joint clips only).
--
-- Evolution (field/Evo30's scene, one line there): wzx_evolution_start (id
-- 0x4A) runs with the scene's run phase on the old POKeMON, wzx_evolution_end
-- (0x5E) after it evolved, wzx_evolution_cancel_a (0x5B) when B stops it.

local M = {}
M.PATH = "data/generated/colosseum_wzx32.lua"
M.HZ = 60
M.EVO = { run = "wzx_evolution_start", done = "wzx_evolution_end", cancel = "wzx_evolution_cancel_a" }
M.stats = { players = 0, draws = 0, models = 0, lastMs = 0, err = nil }
M.DISABLE = false
M.SPREAD = 2

function M.doc(f)
  if f._wzx32 ~= nil then return f._wzx32 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, M.PATH)
  f._wzx32 = (ok and type(d) == "table" and d.seqs) and d or false
  return f._wzx32 or nil
end

local Player = {}
Player.__index = Player

-- a player for the sequence of archive `name` (nil when the cache has none)
function M.new(f, name)
  local d = M.doc(f)
  local seq = d and d.seqs[name]
  if not seq then return nil end
  M.stats.players = M.stats.players + 1
  return setmetatable({ f = f, seq = seq, name = name, frame = 0, loaded = {} }, Player)
end

function Player:update(dt) self.frame = self.frame + (dt or 0) * M.HZ end

-- the sequence's length in frames (the last key / clip end of its records)
function Player:length()
  local n = 0
  for _, r in ipairs(self.seq.records) do
    local e = r.t1 or 0
    local c = r.model and r.model.clips and r.model.clips[1]
    if c then e = math.max(e, (r.t0 or 0) + c) end
    n = math.max(n, e)
  end
  return n
end

function Player:model(r)
  local m = self.loaded[r]
  if m == nil then
    local A = require("src.colosseum.field.FieldActor")
    local ok, mm = pcall(A.model, self.f, r.model)
    m = (ok and mm and mm.mesh) and mm or false
    if m then
      m.clip1 = A.clip(m, 1)
      M.stats.models = M.stats.models + 1
    else M.stats.err = ok and (mm and mm.err) or tostring(mm) end
    self.loaded[r] = m
  end
  return m or nil
end

-- the records showing at the current frame: { record, model, local frame }
function Player:active()
  local out = {}
  for _, r in ipairs(self.seq.records) do
    if r.model then
      local t0 = r.t0 or 0
      local m = self:model(r)
      local cf = m and m.clip1 and m.clip1.frames or 0
      local t1 = math.max(r.t1 or t0, t0 + cf)
      if m and self.frame >= t0 and self.frame <= math.max(t1, t0 + 1) then out[#out + 1] = { r = r, m = m, t = self.frame - t0 } end
    end
  end
  return out
end

-- draw with a view-projection matrix (ModelMesh conventions, as FieldSummary17)
function Player:draw(mvp, view, lights)
  for _, a in ipairs(self:active()) do
    local mesh = a.m.mesh
    if mesh.skin then mesh:setPose(a.m.clip1, a.m.clip1 and math.min(a.t, math.max(0, a.m.clip1.frames - 0.001)) or 0) end
    mesh:draw(mvp, { flipY = -1, texMatrix = true, view = view, lights = lights })
    M.stats.draws = M.stats.draws + 1
  end
end

-- ---- the evolution scene (called at the end of Evo30's Scene:draw3d) --------------------
local function phaseName(sc)
  if sc.phase == "run" then return "run" end
  if sc.phase == "end" or sc.phase == "done" then return sc.evolved and "done" or (sc.stopped32 and "cancel" or "done") end
  return nil
end

function M.evoDraw(sc, L, st, x, y, w, h)
  if M.DISABLE or not (sc and st and st.cam) then return end
  local f = sc.f
  local ph = phaseName(sc)
  if not ph then return end
  if sc.phase ~= "run" and not sc.evolved then ph = "cancel" end
  sc.wzx32 = sc.wzx32 or {}
  local p = sc.wzx32[ph]
  if p == nil then p = M.new(f, M.EVO[ph]) or false; sc.wzx32[ph] = p end
  if not p then return end
  -- frames: the run phase follows the scene's own counter; the others their own clock
  local now = love.timer.getTime()
  if ph == "run" then p.frame = sc.frame or 0
  else p.frame = p.frame + math.min(0.1, now - (p.t or now)) * M.HZ end
  p.t = now
  local t0 = love.timer.getTime()
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local S17 = require("src.colosseum.field.FieldSummary17")
  -- a canvas M.SPREAD times the picture box, same centre (effects reach past the POKeMON's box)
  local k = M.SPREAD
  x, y, w, h = x - (k - 1) * w / 2, y - (k - 1) * h / 2, math.floor(w * k), math.floor(h * k)
  if not p.canvas or p.canvas:getWidth() ~= w or p.canvas:getHeight() ~= h then
    if p.canvas then p.canvas:release() end
    p.canvas = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 })
  end
  local c = st.cam
  local view = MM.lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
  local fovy = 2 * math.atan(k * math.tan(c.fovy / 2))
  local proj = MM.perspective(fovy, c.aspect, math.max(0.05, c.dist * 0.02), c.dist * 20 + 100)
  local lights = { amb = { 1, 1, 1 }, inf = {} }
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ p.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  local ok, err = pcall(p.draw, p, MM.mul4(proj, view), view, lights)
  g.setCanvas()
  g.pop()
  if not ok then M.stats.err = tostring(err); return end
  g.setColor(1, 1, 1, 1)
  g.draw(p.canvas, x, y)
  M.stats.lastMs = (love.timer.getTime() - t0) * 1000
  M.stats.phase, M.stats.frame, M.stats.active = ph, p.frame, #p:active()
end

function M.hudLine()
  local s = M.stats
  return ("wzx32: players %d models %d draws %d %s f %.0f active %s %.2f ms%s"):format(s.players, s.models, s.draws,
    tostring(s.phase or "-"), s.frame or 0, tostring(s.active or "-"), s.lastMs, s.err and ("  err " .. s.err) or "")
end

return M
