-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A NEW PERSON ROW'S MODEL, LOADED IN THE DRESSING QUEUE (online round 9).
--
-- Round 8 measured 2 - 14 ms in one frame when a player appeared wearing a
-- person row nobody in the room used yet: FieldActor.model (CmdlMesh.load,
-- the .canm inflate + parse) and the first clip decodes, all inside
-- ColoPresence.makeGhost. Here that load becomes a job in ColoDress8's queue
-- (the same <= 6 ms a frame budget), in steps that each end the frame's
-- slice when the budget is spent:
--
--   1. CmdlMesh.load (the mesh + textures)       2. the .canm inflate
--   3. Canm.parse                                4. the idle / walk / run clips
--
-- The result is stored exactly where FieldActor.model keeps it
-- (field.models[rec.file] = { rec, mesh, err, clips, speeds, anims, animErr }),
-- so the next makeGhost call finds it and builds the ghost at once. Until
-- then the ghost is simply not there yet (a frame or a few). A record shape
-- this file does not know (no rec.file) goes the old way.

local Q = {}

Q.ENABLED = true
Q.stats = { queued = 0, loaded = 0, steps = 0, direct = 0, maxStepMs = 0 }
Q.failed = {} -- rec.file -> why (that model goes the old way)

local function now() return love.timer.getTime() end
local function D() return require("src.colosseum.online.ColoDress8") end
local function FA() return require("src.colosseum.field.FieldActor") end

-- the model record a member's ghost will need (nil: unknown: the old way)
function Q.recFor(f, member)
  local V = require("src.colosseum.online.ColoVisitor9")
  if V.ENABLED and type(member) == "table" and member.visitor then
    local gender = type(member.origLook) == "table" and member.origLook.gender or nil
    local rec = V.rec(f, gender)
    return rec, nil
  end
  local Look = require("src.colosseum.online.ColoLook")
  local rowId = Look.resolve(member and member.look)
  local row = f.character and f:character(rowId)
  if not (row and row.name) then row = f.character and f:character(Look.PLAYER_ROW) end
  local rec = row and row.name and f.modelRec and f:modelRec(row.name, "field_common") or nil
  return rec, row
end

function Q.loaded(f, rec) return f.models ~= nil and f.models[rec.file] ~= nil end

local function step()
  Q.stats.steps = Q.stats.steps + 1
  coroutine.yield()
end

-- the job body: FieldActor.model in steps, then the role clips
function Q.load(f, rec, row)
  local t = now()
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local Canm = require("src.colosseum.CanmFormat")
  local mesh, err = CmdlMesh.load(f.cache, rec.file, f.texCache)
  Q.stats.maxStepMs = math.max(Q.stats.maxStepMs, (now() - t) * 1000)
  step()
  local m = { rec = rec, mesh = mesh, err = err, clips = {}, speeds = {} }
  if mesh and rec.anim and mesh.skin then
    t = now()
    local bytes, aerr = Canm.decompress(f.cache:read(rec.anim))
    Q.stats.maxStepMs = math.max(Q.stats.maxStepMs, (now() - t) * 1000)
    step()
    local parsed
    t = now()
    if bytes then parsed, aerr = Canm.parse(bytes) end
    Q.stats.maxStepMs = math.max(Q.stats.maxStepMs, (now() - t) * 1000)
    m.anims, m.animErr = parsed, aerr
    step()
  end
  f.models = f.models or {}
  if f.models[rec.file] then return end -- loaded the old way meanwhile
  if m.anims then
    for _, role in ipairs({ "idle", "walk", "run" }) do
      local ci = FA().roleClip(m, row, role)
      if ci and m.clips[ci] == nil then
        t = now()
        pcall(FA().clip, m, ci)
        Q.stats.maxStepMs = math.max(Q.stats.maxStepMs, (now() - t) * 1000)
        step()
      end
    end
  end
  if not f.models[rec.file] then f.models[rec.file] = m end
  Q.stats.loaded = Q.stats.loaded + 1
end

function Q.enqueue(f, rec, row)
  local Dm = D()
  local key = "load9:" .. tostring(rec.file)
  if Dm.find(key) then return end
  local job = { key = key, f = f, models = f.models, t0 = now() }
  job.co = coroutine.create(function()
    local ok, err = pcall(Q.load, f, rec, row)
    if not ok then Q.failed[rec.file] = tostring(err) end
  end)
  Dm.jobs[#Dm.jobs + 1] = job
  Q.stats.queued = Q.stats.queued + 1
end

function Q.install()
  local okP, Pr = pcall(require, "src.colosseum.online.ColoPresence")
  if not okP or type(Pr) ~= "table" or Pr._dressQ9 then return end
  local okD, Dm = pcall(D)
  if not okD or type(Dm) ~= "table" or type(Dm.jobs) ~= "table" or type(Dm.find) ~= "function" then return end
  local orig = Pr.makeGhost
  Pr._dressQ9 = orig
  Pr.makeGhost = function(f, pid, member, ...)
    if Q.ENABLED and f and f.models ~= nil and f.cache then
      local ok, rec, row = pcall(Q.recFor, f, member)
      if ok and type(rec) == "table" and type(rec.file) == "string" and not Q.failed[rec.file] and not Q.loaded(f, rec) then
        Q.enqueue(f, rec, row)
        return nil -- next frames: the ghost appears once its model is in
      end
      if not ok or type(rec) ~= "table" then Q.stats.direct = Q.stats.direct + 1 end
    end
    return orig(f, pid, member, ...)
  end
end

return Q
