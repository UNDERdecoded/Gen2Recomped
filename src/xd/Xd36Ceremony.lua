-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 36 (XD-CHAMBER, -- xd36c): THE PURIFICATION CEREMONY in the PURIFY CHAMBER's hologram (replaces
-- round 27's Xd27Ceremony draft, which played wzx_relive_main over a black screen). No game data here.
--
-- From the disc (the cache), in the order the real game shows them (Dolphin, kit scratch_claude/xd/chamber1, frames/c3:
-- A on a SET whose Shadow POKeMON's heart is open, 60 frames a second; frame numbers below are after the A):
--   0 .. 26     the hologram overview (r_hole_rl through cam_r_hole_rl_loop), the song stm_bgm_relive_ceremony starts
--   26 .. 246   THE WAY IN: cam_r_hole_rl_rl_start (240 frames, one a frame: up the hologram wall and into the tunnel) with
--               the stage's 249-frame clip 4 (the tunnel's streaks, the blue ring and the flash)
--   246 .. 376  THE CLOSE LOOK: cam_r_hole_rl_rl_loop (fov 25) on the middle pad, the stage's 119-frame clip 5 (the swirl
--               behind the Shadow POKeMON)
--   376 ..      the overview again (the SET strip fades out), then battle sequence wzx_relive_main (event 0x4D; the
--               model sphere, the particles of bank x119, sound 944, the colour commands: the aura breaks, the colour
--               comes back) on the Shadow POKeMON at the middle pad, with its own camera (120 frames, 0.5 a tick, the
--               POKeMON's box centre and size class as Xd30Evo's)
--   + 665       line 50503 "<name> opened the door to its heart!" (hologram_menu's table) with the fanfare
--               stm_me_me_relive; A closes it, the purification runs (Xd20Chamber.purify: Xd8Field.purify -> the EXP
--               release, the moves; Xd25Evo.queuePurified hands the evolution to the field)
-- RECONSTRUCTED: the frame counts above are measured (not read from the module's code); the fanfare at the line.

local M = { ON = true }
M.SEQ = "wzx_relive_main"
M.SONG, M.FANFARE = "stm_bgm_relive_ceremony", "stm_me_me_relive"
M.LINE = 50503
M.LINE_TEXT = { "data/generated/xd_text/hologram_menu.M3_shrine_1F_rl.lua", "data/generated/xd_text/M3_shrine_1F_rl.lua" }
M.T = { song = 10, dive = 36, seqClose = 446, tunnel = 60, close = 246, seq = 376, after = 660, fanfare = 780, line = 1050, stripOut = 20 } -- frames after the A (Dolphin)
M.TUNNEL_RATE = 0.25 -- RECONSTRUCTED: in the tunnel the camera creeps (Dolphin: 160 frames between the tunnel and the cut; cam frames 60 .. 100)
M.DIVE_CLIP, M.CLOSE_CLIP = 4, 5
-- xd36c2: the close look and the purified view framed on the middle column as Dolphin shows them (the Shadow POKeMON about a third
-- of the height, slightly above the centre; the purified view a little lower and closer) - RECONSTRUCTED (fitted by eye)
M.CLOSE_AT = { 0, 16.7 + 20, 118, 0, 16.7 + 8, 0, 25 }
M.AFTER_AT = { 0, 16.7 + 14, 104, 0, 16.7 + 7, 0, 25 }
M.MAX_SEQ = 30
M.SEQ_YAW = 0
M.SEQ_CAM = false -- Dolphin: the sequence plays in the overview's framing (its own 120-frame camera is not followed)
M.stats = { started = 0, ended = 0, noSeq = 0, purified = 0 }

local function X() return require("src.xd.Xd36Chamber") end
local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

-- (pure) the phase at a frame after the A
function M.phaseAt(fr)
  if fr < M.T.dive then return "wait" end
  if fr < M.T.close then return "dive" end
  if fr < M.T.seq then return "close" end
  if fr < M.T.after then return "seq" end
  if fr < M.T.line then return "after" end
  return "line"
end

function M.new(scr, set)
  local c = setmetatable({ scr = scr, f = scr.f, set = set, m = set.shadow, fr = 0, acc = 0 }, { __index = M })
  M.stats.started = M.stats.started + 1
  local f = c.f
  local okT
  for _, p in ipairs(M.LINE_TEXT) do
    local ok, t = pcall(f.cache.loadLua, f.cache, p)
    if ok and type(t) == "table" and t[M.LINE] then c.lineRaw = t[M.LINE]; okT = true; break end
  end
  if not okT then c.lineRaw = "\0012 opened the door to its heart!" end
  return c
end

function M:song(name) pcall(function()
  local d = require("src.xd.Xd5Import").load(self.f.cache)
  local id = require("src.xd.Xd27Ceremony").soundByName(d, name)
  if id then require("src.xd.XdMusic").play(self.f.cache, id) end
end) end

function M:startSeq()
  local f = self.f
  local okD, D = pcall(SP().data, f)
  local id = okD and D and D.names and D.names[M.SEQ]
  if not id then M.stats.noSeq = M.stats.noSeq + 1; return end
  pcall(function() require("src.xd.Xd17Battle").install() end) -- XD's particle banks (as Xd30Evo)
  local mon = X().mon(f, self.m.species)
  local a = { x = 0, y = X().MID_Y, z = 0, facing = 0 } -- the middle column's top, where the Shadow POKeMON stands
  if mon then a.archive, a.m, a.clip, a.frame = mon.archive, mon.m, mon.clip, mon.frame end
  local app = { f = f, t = 0 }
  local s = SP().new(app, id, a)
  if s then self.e = { id = id, app = app, a = a, s = s, t = 0, alive = true } end
end

function M:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.acc = self.acc + dt * 60
  while self.acc >= 1 do
    self.acc = self.acc - 1
    self.fr = self.fr + 1
    local ph = M.phaseAt(self.fr)
    if self.fr == M.T.song then self:song(M.SONG) end
    if self.fr == M.T.fanfare then self:song(M.FANFARE) end
    if ph == "seq" and not self.e and not self.seqTried then self.seqTried = true; self:startSeq() end
    if ph == "line" and not self.lineOn then self.lineOn = true end
  end
  local e = self.e
  if e and e.alive then
    e.t = e.t + dt
    e.app.t = e.t
    local P = SP()
    local cap = P.MAX_TIME
    P.MAX_TIME = M.MAX_SEQ
    local ok, al = pcall(P.update, e.app, e.s)
    P.MAX_TIME = cap
    e.alive = ok and al or false
  end
end

function M:press(key)
  if not self.lineOn then return true end
  if key == "return" or key == "space" or key == "z" or key == "kpenter" or key == "escape" or key == "x" or key == "backspace" then
    if self.done then return true end
    self.done = true
    M.stats.ended = M.stats.ended + 1
    M.stats.purified = M.stats.purified + 1
    self.scr:ceremonyDone()
  end
  return true
end

function M:line()
  local name = self.m and self.m.name or ""
  return (self.lineRaw:gsub("\0012", name):gsub("\1\3", ""):gsub("\1%z", " "):gsub("\1.", ""))
end

function M:draw(L, ox, oy, s)
  local g = love.graphics
  local scr = self.scr
  local f = self.f
  local Xm = X()
  local w, h = math.max(32, math.floor(640 * s)), math.max(32, math.floor(480 * s))
  local ph = M.phaseAt(self.fr)
  local opts = { set = self.set, time = self.fr / 60, frame = self.fr * 0.5, solid = ph ~= "wait" }
  if ph ~= "wait" and ph ~= "dive" then opts.faceYaw = function(it) if it.shadow then return M.SEQ_YAW end end end -- xd36c2: from the close look on, the Shadow POKeMON is the sequence's battler: the sequence's own orientation (yaw 0, towards its camera)
  if ph == "dive" then
    local k = self.fr - M.T.dive
    local cf = k <= M.T.tunnel and k or M.T.tunnel + (k - M.T.tunnel) * M.TUNNEL_RATE
    opts.cam, opts.camFrame, opts.clip, opts.frame = Xm.CAM.dive, cf, M.DIVE_CLIP, k
  elseif ph == "close" then opts.cam, opts.camFrame, opts.clip, opts.frame, opts.camAt = Xm.CAM.close, 0, M.CLOSE_CLIP, self.fr - M.T.close, M.CLOSE_AT
  elseif ph == "seq" or ph == "after" or ph == "line" then
    opts.solid = true
    local e = self.e
    if ph ~= "seq" or self.fr >= M.T.seqClose then opts.cam, opts.camFrame, opts.clip, opts.frame, opts.camAt = Xm.CAM.close, 0, M.CLOSE_CLIP, self.fr, M.AFTER_AT end -- Dolphin: after the sequence the close camera holds on the purified POKeMON
    local cam = M.SEQ_CAM and e and require("src.xd.Xd30Evo").camOf(f, e.id)
    if e then local screen, tints, stageTint = SP().colours({ e.s }); opts.tint, opts.stageTint, opts.screen = tints and tints[e.a], stageTint, screen end
    if cam then
      local E = require("src.colosseum.EventCamera")
      local X30 = require("src.xd.Xd30Evo")
      local fr = math.min(cam.frames, (e.s.clock or 0) * 0.5)
      local ex, ey, ez, ax, ay, az, fov = E.at(cam, fr)
      local ev = X30.evoK(f)
      local mon = Xm.mon(f, self.m.species)
      local off = X30.boxOffset(e.s.def, mon and mon.m.rec, ev and ev.box)
      local sc = X30.sizeScale(ev, X30.sizeClass(f, mon and mon.archive), e.s.def and e.s.def.flags)
      local px, py, pz = 0, Xm.MID_Y, 0
      opts.camAt = { px + off[1] + ex * sc, py + off[2] + ey * sc, pz + off[3] + ez * sc, px + off[1] + ax * sc, py + off[2] + ay * sc, pz + off[3] + az * sc, fov }
      local screen, tints, stageTint = SP().colours({ e.s })
      opts.tint, opts.stageTint, opts.screen = tints and tints[e.a], stageTint, screen
    end
    opts.extra = function(vp, view)
      if not e then return end
      local MM = require("src.colosseum.render.ModelMesh")
      local mon = Xm.mon(f, self.m.species)
      local k = mon and mon.scale36 or 1 -- the sequence's models at the hologram POKeMON's scale, about its feet
      local y0 = Xm.MID_Y
      local S4 = { k, 0, 0, 0, 0, k, 0, y0 - k * y0, 0, 0, k, 0, 0, 0, 0, 1 }
      local vp2, view2 = MM.mul4(vp, S4), MM.mul4(view, S4)
      for _, ma in ipairs(SP().liveModels({ e.s })) do pcall(ma.draw, ma, vp2, view2, { flipY = -1, texMatrix = true }) end
    end
  end
  local cv, vp = Xm.renderHolo(f, w, h, opts)
  g.setColor(1, 1, 1, 1)
  g.draw(cv, ox, oy)
  local e = self.e
  if e and vp and ph == "seq" then
    e.app.project = function(_, _, _, px, py, pz)
      local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
      local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
      local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
      if cw <= 0.001 then return nil end
      return ox + (cx / cw * 0.5 + 0.5) * w, oy + (0.5 - cy / cw * 0.5) * h
    end
    g.push("all")
    pcall(SP().draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
    g.pop()
  end
  -- the SET strip until the overview comes back, then it fades out (Dolphin: gone 20 frames later)
  local sa = 1
  if self.fr >= M.T.seq then sa = math.max(0, 1 - (self.fr - M.T.seq) / M.T.stripOut) end
  if sa > 0 then pcall(scr.drawStrip, scr, ox, oy, s, sa) end
  if self.lineOn then pcall(scr.talkBox, scr, self:line(), ox, oy, s) end
  g.setColor(1, 1, 1, 1)
end

return M
