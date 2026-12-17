-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 46: THE RELIC STONE'S PURIFICATION SCENE (user bug: only the lines showed).
--
-- FROM CODE (start.dol, USA addresses; Round46Import reads the data):
--   * native 194 state 4 (0x8025EF58), after the party pick: the scene block (0x804782BC)
--     gets 1, the species and the slot; 0x8025DD14 hides Wes and Rui; fade OUT 0.5
--     (0x801C41C8 (3, 0.5) + 0x801C40F0 (1): wait for it); 0x800FF730 (0x385) pushes the
--     relic FLOOR (`<room>_rl`) - its scene DAT is the stage (model sets + one camera:
--     scene_data +0x04, a still eye / interest / fov), no script; fade IN 1.0.
--   * the floor's native Main (0x8025ED4C): with block word 1 the member's heart counter is
--     set to 0 (field 0xC5); its POKeMON model is made (0x8025E0B0 -> 0x801DE190: species,
--     personality, Shadow) at the origin; the sequence list (4 rows on the USA disc: the
--     table read by `lis ; addi r5 ; li r6, 4`) is loaded onto it (0x801DDD28) and played
--     one after another (0x8025DE54: fade in 0.5 first (r7 = 1); each: start 0x801DA9E8,
--     step 0x801DB088 + a frame while 0x801DA94C, remove 0x801DA8C4); a sequence's start
--     plays the head's motion on the POKeMON (0x801DBCCC -> 0x801DD100);
--   * then the purification (0x8025E9BC: field/Relic29's lines, over the scene);
--   * fade OUT 0.5, 0x801DAC90 (the models released), the floor popped (0x800FF660), the
--     field fades IN (0x8025F154: 1.0) and Wes / Rui come back (0x8025DCBC).
-- The sequences play through battle/fx/SeqPlayer1 (particles, scene models, colours,
-- sounds) on a small stand-in for the battle app (its clock, view and projection).
-- The view: the floor's still camera until the first sequence; then each sequence's own camera
-- animation (the battle camera's sequence branch, battle/BattleCam36.shot: placed at the POKeMON,
-- scaled by its size class, the box-centre offset for flag 0x4000), held after it ends.
-- RECONSTRUCTED: the fade times are taken as seconds; the stage is the room's cached model
-- (its own material animations and lights as the field draws rooms); no song request was
-- found in the relic code (the field's music keeps playing).
local MM = require("src.colosseum.render.ModelMesh")
local EC = require("src.colosseum.EventCamera")

local M = { ENABLED = true }
M.FADE_OUT, M.FADE_IN_FLOOR, M.FADE_IN_SEQ, M.FADE_BACK = 0.5, 1.0, 0.5, 1.0
M.SEQ_CAP = 12 -- seconds a sequence may last before the scene gives up on it (logged)
M.MODE = 1     -- native 194 sets the block's first word to 1 (the four-sequence list)
M.stats = { scenes = 0, seqs = 0, seqMissing = 0, gaveUp = 0, frames = 0, motions = 0, lastErr = nil }

local function log(f, s)
  if f and f.host and f.host.log then pcall(f.host.log, f.host, "[relic46] " .. s) end
  M.stats.log = s
end

function M.data(f)
  if f._r46 == nil then
    local d = require("src.colosseum.Round46Import").load(f.cache)
    f._r46 = d and d.relic or false
  end
  return f._r46 or nil
end

-- a stand-in for the battle app (what SeqPlayer1 reads: f, t, vp, project)
local App = {}
App.__index = App
function App:project(ui, L, x, y, z)
  return require("src.colosseum.battle.BattleApp").project(self, ui, L, x, y, z)
end

-- ---- the scene ---------------------------------------------------------------------------
function M.start(f, member)
  local R = M.data(f)
  if not (R and R.cam) then return nil, "no relic data (cache older than 55)" end
  local BA = require("src.colosseum.battle.BattleApp")
  local FA = require("src.colosseum.field.FieldActor")
  local S17 = require("src.colosseum.field.FieldSummary17")
  local s = setmetatable({ f = f, t = 0, vp = nil, actors = {}, fx1seqs = {}, R = R, phase = "out", ft = 0, fade = 0,
    queue = {}, done = false }, App)
  -- the stage: the floor's archive as a cached room model
  local rec = BA.findRec(f, R.archive)
  if rec then
    local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").load, f.cache, rec.file, f.texCache)
    if ok and mesh then s.stage, s.stageRec = mesh, rec end
  end
  -- the POKeMON at the origin, facing +z (0x801DE190's defaults)
  local d = BA.data(f)
  local archive = S17.archiveFor(d and d.pkx, member.species, member.pid or 0)
  local prec = archive and BA.findRec(f, archive)
  if prec then
    local ok, m = pcall(FA.model, f, prec)
    if ok and m and m.mesh then
      local a = FA.new(m, nil, 0, 0, 0, 0)
      a.archive = archive
      a.info = d and d.pkx and d.pkx.models and d.pkx.models[archive]
      a.mon = member -- a POKeMON handler for the sequences' camera (Cam36Battle.handler)
      s.mon = a
      M.motion(s, 0, true)
    end
  end
  -- the list (mode 1): archive ids in order
  for _, id in ipairs(R.lists and R.lists[M.MODE] or {}) do s.queue[#s.queue + 1] = id end
  M.stats.scenes = M.stats.scenes + 1
  log(f, ("scene %s, %d sequences, stage %s, POKeMON %s"):format(tostring(R.archive), #s.queue, tostring(s.stage ~= nil), tostring(archive)))
  return s
end

-- play motion n of the .pkx's motion rows on the POKeMON (idle loops)
function M.motion(s, n, loop)
  local a = s.mon
  if not a then return end
  local BA = require("src.colosseum.battle.BattleApp")
  local FA = require("src.colosseum.field.FieldActor")
  local idx = BA.motionClip(a.info, n or 0)
  local clip = idx and FA.clip(a.m, idx)
  if not clip then idx = FA.roleClip(a.m, nil, "idle"); clip = idx and FA.clip(a.m, idx) end
  a.clip, a.clipIx, a.frame, a.once = clip or false, idx, 0, not loop
  M.stats.motions = M.stats.motions + 1
end

-- start the next sequence; false when none is left
function M.nextSeq(s)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  while #s.queue > 0 do
    local id = table.remove(s.queue, 1)
    local seq = id and s.mon and SP.new(s, id, s.mon)
    if seq then
      seq.started0 = s.t
      s.cur = seq
      M.stats.seqs = M.stats.seqs + 1
      -- the head's motion (0x801DD100)
      if seq.def and seq.def.kind then M.motion(s, seq.def.kind, false) end
      -- the sequence's camera shot (the battle camera's sequence branch: its camera animation
      -- placed at the POKeMON, 0x801D30BC -> BattleCam36.shot)
      local okC, C = pcall(require, "src.colosseum.battle.BattleCam36")
      local D = okC and C.data(s.f)
      local cseq = D and D.seqs and D.seqs[id]
      if cseq then
        local ok, err = pcall(require("src.colosseum.battle.Cam36Battle").start, s, s.mon, 1, cseq, "idle")
        if ok then M.stats.shots = (M.stats.shots or 0) + 1 else M.stats.lastErr = tostring(err) end
      end
      log(s.f, ("sequence %s (%s) started, %d records, length %d ticks"):format(tostring(id), tostring(seq.def and seq.def.name), #(seq.def and seq.def.recs or {}), seq.len or 0))
      return true
    end
    M.stats.seqMissing = M.stats.seqMissing + 1
    log(s.f, "sequence " .. tostring(id) .. " missing")
  end
  s.cur = nil
  return false
end

-- one frame; the phases: out (field fades) -> floor (fade in) -> seqs -> lines -> back
function M.update(s, dt)
  s.t = s.t + dt
  M.stats.frames = M.stats.frames + 1
  local a = s.mon
  if a and a.clip then
    local len = math.max(1, a.clip.frames)
    a.frame = a.frame + dt * 60 * 0.5
    if a.frame >= len - 1 then
      if a.once then a.frame = len - 1 else a.frame = a.frame % len end
    end
  end
  -- the sequence's camera
  if s.cam36 then
    local C = require("src.colosseum.battle.BattleCam36")
    local D = C.data(s.f)
    local act = s.cam36active
    if act and D then pcall(C.frame, D, s.cam36, act, dt) end
    pcall(s.cam36.update, s.cam36, dt, act and act.h and act.h.posNow)
  end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  if s.cur then
    local ok, alive = pcall(SP.update, s, s.cur)
    if not ok then M.stats.lastErr = tostring(alive); alive = false end
    if alive and (s.t - (s.cur.started0 or s.t)) > M.SEQ_CAP then
      M.stats.gaveUp = M.stats.gaveUp + 1
      log(s.f, "a sequence ran past " .. M.SEQ_CAP .. " s: given up")
      alive = false
    end
    s.fx1seqs = { s.cur }
    if not alive then
      s.fx1seqs = {}
      if not M.nextSeq(s) then s.seqsDone = true end
    end
  end
  -- the fade
  s.ft = s.ft + dt
  if s.phase == "out" then
    s.fade = math.min(1, s.ft / M.FADE_OUT)
    if s.ft >= M.FADE_OUT then s.phase, s.ft, s.shown = "in", 0, true end
  elseif s.phase == "in" then
    s.fade = 1 - math.min(1, s.ft / M.FADE_IN_FLOOR)
    if s.ft >= M.FADE_IN_FLOOR then
      s.phase, s.ft, s.fade = "seqs", 0, 0
      if not M.nextSeq(s) then s.seqsDone = true end
    end
  elseif s.phase == "seqs" then
    if s.seqsDone then s.phase, s.ft = "lines", 0; if s.onSeqs then local cb = s.onSeqs; s.onSeqs = nil; cb() end end
  elseif s.phase == "leave" then
    s.fade = math.min(1, s.ft / M.FADE_OUT)
    if s.ft >= M.FADE_OUT then s.phase, s.ft, s.shown = "back", 0, false; M.motion(s, 0, true) end
  elseif s.phase == "back" then
    s.fade = 1 - math.min(1, s.ft / M.FADE_BACK)
    if s.ft >= M.FADE_BACK then s.phase, s.fade = "over", 0; if s.onOver then local cb = s.onOver; s.onOver = nil; cb() end end
  end
end

function M.camera(s, vw, vh)
  if s.cam36live then
    local ok, vp, view = pcall(require("src.colosseum.battle.Cam36Battle").view, s, vw, vh)
    if ok and vp then return vp, view end
  end
  local cam = s.R.cam
  local ex, ey, ez, ax, ay, az, fov = EC.at(cam, 0)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local near = (cam.near and cam.near > 0) and cam.near or 2
  local far = math.max(4000, cam.far or 0)
  return MM.mul4(MM.perspective(math.rad(fov), vw / vh, near, far), view), view
end

-- the 3D view of the scene (instead of the field's while shown)
function M.draw3d(s, f, L)
  local g = love.graphics
  local scale = (f.SCALES or {})[f.scaleIx] or 1
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not f.canvas or f.canvas:getWidth() ~= vw or f.canvas:getHeight() ~= vh then
    f.canvas = g.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local list = s.fx1seqs or {}
  local screen, tints, stage = nil, nil, nil
  if #list > 0 then screen, tints, stage = SP.colours(list) end
  g.push("all")
  g.setCanvas({ f.canvas, depth = true })
  pcall(function() require("src.colosseum.render.gfx.Gfx").bind(f, "event") end)
  g.clear(0, 0, 0, 1, true, 1)
  local vp, view = M.camera(s, vw, vh)
  s.vp = vp
  local opts = { flipY = -1, texMatrix = true }
  if s.stage then
    if stage then g.setColor(stage[1] / 128, stage[2] / 128, stage[3] / 128, 1) end
    s.stage:draw(vp, { flipY = -1, texMatrix = true, view = view })
    g.setColor(1, 1, 1, 1)
  end
  if s.mon then
    local t = tints and tints[s.mon]
    if t then g.setColor(t[1] / 128, t[2] / 128, t[3] / 128, 1) end
    s.mon:draw(vp, view, opts)
    g.setColor(1, 1, 1, 1)
  end
  for _, ma in ipairs(SP.liveModels(list)) do ma:draw(vp, view, opts) end
  pcall(function() require("src.colosseum.render.gfx.Gfx").finish(f, vp, view) end)
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1)
  f.canvas:setFilter("linear", "linear")
  g.draw(f.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
  -- the particles over the view (as the battle draws them)
  local ui = require("src.colosseum.field.GameUi").get(f)
  if ui and #list > 0 then
    g.push("all")
    for _, q in ipairs(list) do
      local ok, err = pcall(SP.draw, s, q, L, ui)
      if not ok then M.stats.lastErr = tostring(err) end
    end
    g.pop()
  end
  if screen and (screen[4] or 0) > 0 then
    g.setColor(screen[1] / 255, screen[2] / 255, screen[3] / 255, (screen[4] or 0) / 255)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    g.setColor(1, 1, 1, 1)
  end
end

local function fadeRect(L, a)
  if a and a > 0 then
    local g = love.graphics
    g.setColor(0, 0, 0, math.min(1, a))
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    g.setColor(1, 1, 1, 1)
  end
end

-- ---- the field's hooks ---------------------------------------------------------------------
function M.wrapField(f)
  if f._relic46wrapped then return end
  f._relic46wrapped = true
  local oUpdate, oDraw3d = f.update, f.draw3d
  f.update = function(self, dt, ...)
    local s = self._relic46
    if s then pcall(M.update, s, math.min(dt, 1 / 20)) end
    return oUpdate(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    local s = self._relic46
    if not s then return oDraw3d(self, L, ...) end
    if s.shown then
      local ok, err = pcall(M.draw3d, s, self, L)
      if not ok then M.stats.lastErr = tostring(err); oDraw3d(self, L, ...) end
    else
      oDraw3d(self, L, ...)
    end
    fadeRect(L, s.fade)
  end
end

-- Relic29.run with the scene around it
function M.install()
  if M.installed or not M.ENABLED then return end
  M.installed = true
  local R29 = require("src.colosseum.field.Relic29")
  local oRun = R29.run
  R29.run = function(scripts, vm, th, slot)
    local f = scripts.f
    local party = scripts.shop and scripts.shop.st and scripts.shop.st.party or {}
    local m = party[slot]
    if not (f and m and R29.ready(m) and M.data(f)) then return oRun(scripts, vm, th, slot) end
    M.wrapField(f)
    local okS, s = pcall(M.start, f, m)
    if not (okS and s) then log(f, "no scene: " .. tostring(s)); return oRun(scripts, vm, th, slot) end
    f._relic46 = s
    -- the lines run once the sequences are over; the script resumes after the way back
    local proxy = setmetatable({ resume = function(_, th2, v)
      s.phase, s.ft = "leave", 0
      s.onOver = function()
        f._relic46 = nil
        log(f, "scene over")
        vm:resume(th2, v)
      end
    end }, { __index = vm })
    s.onSeqs = function() oRun(scripts, proxy, th, slot) end
  end
end

function M.hudLine(f)
  local s = f and f._relic46
  if not s then return nil end
  return ("RELIC %s phase %s seq %s left %d"):format(tostring(s.R.archive), s.phase, tostring(s.cur and s.cur.def and s.cur.def.name), #s.queue)
end

return M
