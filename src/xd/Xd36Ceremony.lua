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
-- xd36c13: the stage's clip 4 plays at 0.5 frames a tick (the natives' rate) from +40 - its KONST pulses (parts 4 / 11
-- / 12, peak at clip frame ~100) then fall on +226: the blue ring / flash (r2..r12 ran the clip at 1.0: peak at +136,
-- unseen in the tunnel). The camera keeps r2's 1.0-then-0.25 shape but from +44 (r2: +36 ran ~8 frames ahead of
-- Dolphin c3 up the wall). A/B sheets kit chamber1 out/c13a_dive.png, c13c_strip.png, c13d_strip.png. RECONSTRUCTED (measured)
M.DIVE_RATE, M.DIVE_START, M.DIVE_CAM_START = 0.55, 40, 44 -- (c13e at 0.5: the blue ~15 frames late)
M.CLOSE_RATE = tonumber(os.getenv and os.getenv("XD36CLOSERATE") or "") or 1 -- xd36c13: the close look's stage clip 5 rate (kit A/B)
M.TUNNEL_RATE = 0.3 -- xd36c13 (was 0.25: c13e's ring smaller / farther than Dolphin's at +216..+236)
M.DIVE_CAM_RATE = tonumber(os.getenv and os.getenv("XD36DIVECAM") or "") -- kit A/B only (c13c: 0.5 lags ~20 frames; c13d: 1.0 throughout matches to +86 then runs out before the cut)
-- xd36c2: the close look and the purified view framed on the middle column as Dolphin shows them (the Shadow POKeMON about a third
-- of the height, slightly above the centre; the purified view a little lower and closer) - RECONSTRUCTED (fitted by eye)
M.CLOSE_AT = { 0, 16.7 + 8 + 19.2, 188.8, 0, 16.7 + 8, 0, 25 } -- xd36c10: 1.6 x farther (fitted when the members were 1.8 x; since r7 they are at the code's size, ~2.8 for TEDDIURSA, and filled the shot: Dolphin c3 +296 shows about a quarter of the height)
M.AFTER_AT = { 0, 16.7 + 7 + 11.2, 166.4, 0, 16.7 + 7, 0, 25 } -- xd36c10: the same 1.6
-- xd36c22: THE SPHERE = the x119 generator's particles (descriptor 16: size 7 -> 13 -> 24 over 95 frames, alpha 255; 14 its
-- faint halo, alpha 50), NOT the rec-1 model (that is the crossing orbit arcs). Kit A/B (XD36HIDE22 model / ptcl / d14 / d16;
-- kit chamber1 out/c22a_sbs_ab.jpg, out/c22b_d14d16.jpg). The particle draw multiplies a billboard's size by the generator's
-- scale = CLS[size class] (0x801D42C4 -> 0x8016BB68; Xd37Fx.scaleFor): TEDDIURSA's class scale is 0.75, which the
-- ceremony left out (sizes at the member's 2.77 only) - the sphere / streams were 1 / 0.75 = 1.33 x Dolphin's (c21: 1.07 ..
-- 1.38 by eye). Sizes now x member scale x CLS; the places keep the member scale (the aura, Xd36Chamber.AURA_GENCLS, chose
-- the other split by eye: places at CLS, sizes at the member's). FROM CODE: 0x801D42C4 = CLS (c12) and the draw's size x
-- the generator scale (SeqPlayer1 fx r4); RECONSTRUCTED: the member scale on both (seen, c22d). XD36SEQCLS=0 = before.
M.SEQ_CLS22 = not (os.getenv and os.getenv("XD36SEQCLS") == "0")
function M.sizeScale22(k, cls) return (k or 1) * ((M.SEQ_CLS22 and tonumber(cls)) or 1) end -- (pure) xd36c22: the sequence particles' draw-size factor
-- xd36c22: the sequence's type-4 colour record (target 1, 40,40,40 = 0.31) darkened the WHOLE hologram stage from +416 on,
-- so its floor arcs (the white ring) and the ramp streak (white, C8F0FF slots) went grey. Dolphin c3 +416 .. +1000 keeps the
-- ring and streak bright and the floor unchanged (out/c22_dring.jpg): the battle stage's colour (0x801D87B0: the room's
-- model sets) is not the chamber's hologram. RECONSTRUCTED (seen). XD36STAGETINT=1 = before.
M.STAGE_TINT22 = os.getenv and os.getenv("XD36STAGETINT") == "1" or false
M.HIDE22 = os.getenv and os.getenv("XD36HIDE22") or nil -- xd36c22: kit A/B only - "model" hides the sequence's rec-1 model (opts.extra), "ptcl" its generators (drawSeq); nil = both drawn
M.SEQ_LAYER2 = true -- xd36c11: the sequence's particles drawn into the members' layer (see M:draw)
M.BOX_CENTRE = true -- xd36c11: the sequence's generators at the box centre (head flag 0x4000)
M.SEQ_SCALE = true -- xd36c10: the sequence's generators at the member's scale (see M:draw)
M.HOLO_PHASES = true -- xd36c10: the close look / purified view / line keep the hologram's layer (Dolphin c3: the POKeMON stays pale and see-through through the sequence too)
M.MAX_SEQ = 30
M.SEQ_DELAY = tonumber(os.getenv and os.getenv("XD36SEQDELAY") or "") or 32 -- xdch23: 40 -> 32. Dolphin c3 dump frames one by one (kit xd/ch23 out/h3_dol_birth.jpg): the bubble fades in at +409 (none at +408); the port, filmed with one tick per drawn frame (FIXDT), started at +416 - the 40 was fitted on shots that landed 3-10 ticks late (c22d's "+416" was fr 426). XD36SEQDELAY=40 = before. -- xd36c12: wzx_relive_main starts ~40 frames after the overview returns (Dolphin c3: the sphere first shows at +416, the frame-170 streams are out at +601; r11 started it at +376 and ran ~40-45 frames early). RECONSTRUCTED (measured)
-- xd36c3: READ (start.dol 0x80087EEC, the ceremony): sound 0x5A3; wait for the stage's second copy; song row 0x5A8 + SE 0x5A7;
-- camera cam_r_hole_rl_rl_start from frame 0, not looped (0x801971C8); the stage's clip 3 (the port's clip 4: the port
-- counts the game's clips from 1) once; 0x8001FE18 waits 0.3 s -> Michael hidden (0x800F7CBC(rinto, 0)); waits 6.0 s ->
-- the purification sequence (0x80233898; wzx_relive_main) and its end. 0.3 + 6.0 s = 378 frames from the way in's camera
-- to the sequence: Dolphin's measured +376 (M.T.seq) agrees within 2 frames.
M.MICHAEL_OFF, M.CAM_TO_SEQ = 18, 378
M.SEQ_YAW = 0
M.SEQ_CAM = os.getenv and os.getenv("XD36SEQCAM") == "1" -- xd36c13: kit A/B only - the sequence's own 120-frame camera (c13k28 / c13k5: too low and moving; Dolphin's view is fixed)
-- xd36c13: from the sequence's start (~+416) to the end Dolphin c3 holds ONE view, closer than the overview on the
-- overview's own direction (the ring's arcs in the bottom corners, EEVEE's pad at the bottom, the POKeMON at ~40% height):
-- the overview's eye-minus-interest (0, 52.2, 141.8) x k about the middle pad's top + dy. Replaces r3..r12's close-up
-- (AFTER_AT from +446). RECONSTRUCTED (fitted by eye; the module's camera for this phase is not read)
local svk = tonumber(os.getenv and os.getenv("XD36SEQVIEWK") or "")
M.SEQ_VIEW = { k = svk or 0.7, ey = tonumber(os.getenv and os.getenv("XD36SEQVIEWEY") or "") or 85, ez = 141.8, dy = tonumber(os.getenv and os.getenv("XD36SEQVIEWDY") or "") or 4, fov = 45 } -- (c13c: k 0.7, ey 85 - steeper than the overview, as Dolphin +416; Dolphin then creeps closer by +721: not ported)
M.SEQ_CAM_K = tonumber(os.getenv and os.getenv("XD36SEQCAMK") or "") -- xd36c13: kit A/B only (nil = the size class's scale, as the game's 0x801D42C4)
-- xd36c14: ONE CAMERA, ONE STAGE CLIP for the whole ceremony. cam_r_hole_rl_rl_start's 240 keys hold every view Dolphin c3
-- shows: 0 .. 120 up the wall / into the tunnel / down to the member, 120 .. 180 the horizontal close look (fov 46 -> 30),
-- a CUT at 180 -> 181 (eye (0, 33, 141) -> (-92, 125, 139): Dolphin's overview at +372), 181 .. 240 the creep lower and
-- closer to (61.3, 49.8, 148.2) fov 25 (Dolphin +476 .. +660, then held). At 0.55 a tick from +44 the cut falls on
-- +371.3 (Dolphin: between +370 and +374). The code (0x80087EEC, NOTES r3) plays this camera not looped and the stage's
-- clip 3 (port 4) ONCE - so the close look's green shell (+250 .. +360) is clip 4 at its frames ~115 .. 176, not clip 5
-- (r2 .. r13's close-look clip 5 + CLOSE_AT drew a vertical light column instead). Both clamp at their last frame.
-- RECONSTRUCTED: the 0.55 rate (measured on the cut; the module's camera speed is not read). XD36ONECAM=0 = r13's phases.
M.ONE_CAM = not (os.getenv and os.getenv("XD36ONECAM") == "0")
M.AMB_IN_CER = not (os.getenv and os.getenv("XD36AMBCER") == "0") -- xd36c14: the chamber's ambient event (notes / stars) keeps playing in the ceremony
M.CAM_RATE = tonumber(os.getenv and os.getenv("XD36CAMRATE") or "") or 0.55
-- xd36c15: the ring STOPS turning at the A: Dolphin c3 +660 .. +1050 (one fixed camera, 6.5 s) shows the ring members on
-- the same spots (the screen's turn, -12.9 deg/s, would move them ~84 deg); the port restarted the turn at 0 from the A and
-- kept it going (r14: the end view's ring 140 deg off). The middle POKeMON's own yaw still turns. RECONSTRUCTED (seen;
-- the module's spin update is the screen's, not run by the ceremony). XD36SPINRUN=1 = r14 (turning from 0).
M.SPIN_FROZEN = not (os.getenv and os.getenv("XD36SPINRUN") == "1")
-- xd36c15: THE WHITE STREAK above the member in the close look (+250 .. +360) and the white blob over it in the end view
-- (c15a, once the ring stopped turning) = r_hole_rl's one untextured, additive, vertex-coloured part (part 9: a flat
-- white-centre star disc, 150 triangles; kit chamber1 out/log_c15t.txt, c15s_parts.png). It is the JOBJ_INSTANCE copy
-- drawn at joint 37 (flags 0x30001000) under joint 36, which clip 4 lifts from the floor (y 0, scale 1) to y 40 / scale 4
-- from its frame ~121. The copied child is a BILLBOARD glow (joint 26, kind 1, under 25 whose scale clip 4 animates);
-- models/Instance12 re-binds a skinned copy to the instance joint ALONE, so the copy keeps neither the billboard nor the
-- child's own animation: a flat disc turning with the stage, seen edge-on as a vertical streak. Dolphin c3 shows no light
-- above the member there (the glow sits at the pad) and none in the end view. Until Instance12 carries billboard /
-- animated children, the ceremony drops that part once clip 4 has lifted it. RECONSTRUCTED (seen; the instance's child
-- not read from RAM). XD36LIFTGLOW=1 = r14 (drawn).
-- xd31c (cache 31): Instance12 now gives the copy its own joints (billboard kept): with XD36LIFTGLOW=1 the lifted copy
-- draws as a big round white glow above the member's head (+286 .. +1050; kit xd/cache31 out/x31_glow_sheet.png) where
-- Dolphin shows a small glow at the pad and nothing above - so the drop STAYS ON (the copy's lift / size vs Dolphin open).
M.LIFT_GLOW_AT = 120 -- clip-4 frame from which the lifted copy is dropped
M.LIFT_GLOW_DROP = not (os.getenv and os.getenv("XD36LIFTGLOW") == "1")
function M.isLiftGlow(p) -- (pure) the part's signature: no texture, additive, colour from the vertices (GX code 5)
  return type(p) == "table" and p.image == nil and p.blend == "add" and p.gxCode == 5
end
-- xd36c14: the clip time is not one rate: Dolphin c3 runs ~1.0 a tick up the wall, ~0.5 in the tunnel, ~0.25 after the
-- cut (the game's frame rate drops under the particles: the module's camera / stage advance per GAME frame). Knots (frame
-- after the A -> camera / clip-4 frame) measured on c3: tilt starts +44, the member leaves the bottom ~+72, straight up the
-- tunnel ~+182, the white ring at +236, the cut (180) at +372, the end view settled ~+620. RECONSTRUCTED (measured)
M.TIME_MAP = { { 40, 0 }, { 72, 28 }, { 182, 80 }, { 236, 112 }, { 250, 121 }, { 372, 180.5 }, { 416, 205 }, { 486, 240 } } -- xd36c18: Dolphin RAM eyes (kit chamber1 states c446 / c476 / c506 / c540 / c660, tools/views.py) = this camera's frames 220 / 235 / 240 / 240 / 240: 0.5 a tick from +416, held at 240 (= the end view: eye (61.3, 49.8, 148.2), fov 25) from +486 (r17: 476 -> 232, 540 -> 239, 600 -> 240) -- (c14b / c14c: +236..+250 and the creep after the cut were late) -- xd36c15: +416 filmed at 218 / 210 / 205 (kit chamber1 scratchpad k416): 205's high left eye reads closest to Dolphin's tilted ring; Dolphin's middle POKeMON sits LEFT of centre there (x ~0.37) though the keys aim at (0, 21, 0) - the path between keys 180 .. 240 is not just the timing (open)
function M.mapTime(fr)
  local K = M.TIME_MAP
  if fr <= K[1][1] then return K[1][2] end
  for i = 2, #K do
    local a, b = K[i - 1], K[i]
    if fr <= b[1] then return a[2] + (b[2] - a[2]) * (fr - a[1]) / (b[1] - a[1]) end
  end
  return K[#K][2]
end
function M.oneCamAt(fr) -- (pure) the camera frame and the stage clip-4 frame at a frame after the A -- xd36c14
  if os.getenv and os.getenv("XD36CAMRATE") then
    local cf = math.max(0, math.min(240, ((fr or 0) - M.DIVE_CAM_START) * M.CAM_RATE))
    return cf, math.max(0, math.min(248, ((fr or 0) - M.DIVE_START) * M.DIVE_RATE))
  end
  local t = M.mapTime(fr or 0)
  return math.min(240, t), math.min(248, t)
end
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
  c.spin0 = X().spinFor(3, scr.t or 0) -- xd36c18 (spinFor: the ready stage stays at 0) xd36c15: the stage's turn at the A (see M.SPIN_FROZEN)
  if M.SPIN_FROZEN then scr._x36face = c.spin0 end -- xd36c16: the ambient event's turn (Xd36Chamber.AMB_TURN) freezes with the stage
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
    if ph == "seq" and self.fr >= M.T.seq + (M.SEQ_DELAY or 0) and not self.e and not self.seqTried then self.seqTried = true; self:startSeq() end
    if ph == "line" and not self.lineOn then self.lineOn = true end
  end
  if M.AMB_IN_CER and X().AMB_ON ~= false then pcall(self.scr.ambient, self.scr, dt) end -- xd36c14: the hologram's notes / stars run on through the ceremony (Dolphin c3: at the sides +250 .. +360, at the front +660 ..)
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
  local opts = { set = self.set, time = self.fr / 60, frame = self.fr * 0.5, solid = ph ~= "wait" and not M.HOLO_PHASES, variant = 3 } -- xd36c10: the hologram's layer kept
  if M.SPIN_FROZEN then opts.spin = self.spin0 or 0 end -- xd36c15
  opts.noMichael = self.fr >= M.T.seq - M.CAM_TO_SEQ + M.MICHAEL_OFF -- xd36c3: Michael hidden 0.3 s after the way in's camera starts (0x80087EEC)
  if ph ~= "wait" and ph ~= "dive" then opts.faceYaw = function(it) if it.shadow then return M.SEQ_YAW end end end -- xd36c2: from the close look on, the Shadow POKeMON is the sequence's battler: the sequence's own orientation (yaw 0, towards its camera)
  if ph == "dive" then
    local k = self.fr - M.T.dive
    local cf = k <= M.T.tunnel and k or M.T.tunnel + (k - M.T.tunnel) * M.TUNNEL_RATE
    local sf = k
    if M.DIVE_RATE then -- xd36c13: the stage's clip at 0.5 a tick from +40; the camera as r2's (1.0, then the creep) from +44
      sf = math.max(0, self.fr - M.DIVE_START) * M.DIVE_RATE
      local kc = math.max(0, self.fr - M.DIVE_CAM_START)
      cf = M.DIVE_CAM_RATE and kc * M.DIVE_CAM_RATE or (kc <= M.T.tunnel and kc or M.T.tunnel + (kc - M.T.tunnel) * M.TUNNEL_RATE)
    end
    opts.cam, opts.camFrame, opts.clip, opts.frame = Xm.CAM.dive, cf, M.DIVE_CLIP, sf
  elseif ph == "close" then opts.cam, opts.camFrame, opts.clip, opts.frame, opts.camAt = Xm.CAM.close, 0, M.CLOSE_CLIP, (self.fr - M.T.close) * (M.CLOSE_RATE or 1), M.CLOSE_AT
  elseif ph == "seq" or ph == "after" or ph == "line" then
    opts.solid = not M.HOLO_PHASES -- xd36c10 (was: true)
    local e = self.e
    if M.SEQ_VIEW and (e or ph ~= "seq") then -- xd36c13: Dolphin's fixed view from the sequence to the end (see M.SEQ_VIEW)
      local V, Y = M.SEQ_VIEW, Xm.MID_Y
      opts.camAt = { 0, Y + V.dy + V.ey * V.k, V.ez * V.k, 0, Y + V.dy, 0, V.fov }
    elseif not (M.SEQ_CAM and e) and (ph ~= "seq" or self.fr >= M.T.seqClose) then opts.cam, opts.camFrame, opts.clip, opts.frame, opts.camAt = Xm.CAM.close, 0, M.CLOSE_CLIP, self.fr, M.AFTER_AT end -- Dolphin: after the sequence the close camera holds on the purified POKeMON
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
      local sc = M.SEQ_CAM_K or X30.sizeScale(ev, X30.sizeClass(f, mon and mon.archive), e.s.def and e.s.def.flags)
      local px, py, pz = 0, Xm.MID_Y, 0
      opts.camAt = { px + off[1] + ex * sc, py + off[2] + ey * sc, pz + off[3] + ez * sc, px + off[1] + ax * sc, py + off[2] + ay * sc, pz + off[3] + az * sc, fov }
      local screen, tints, stageTint = SP().colours({ e.s })
      opts.tint, opts.stageTint, opts.screen = tints and tints[e.a], stageTint, screen
    end
    if M.STAGE_TINT22 == false then opts.stageTint = nil end -- xd36c22: the hologram stage keeps its light through the sequence (see M.STAGE_TINT22)
    opts.extra = function(vp, view)
      if not e then return end
      if M.HIDE22 == "model" then return end -- xd36c22 (kit A/B)
      local MM = require("src.colosseum.render.ModelMesh")
      local mon = Xm.mon(f, self.m.species)
      local k = mon and mon.scale36 or 1 -- the sequence's models at the hologram POKeMON's scale, about its feet
      local y0 = Xm.MID_Y
      local S4 = { k, 0, 0, 0, 0, k, 0, y0 - k * y0, 0, 0, k, 0, 0, 0, 0, 1 }
      local vp2, view2 = MM.mul4(vp, S4), MM.mul4(view, S4)
      for _, ma in ipairs(SP().liveModels({ e.s })) do pcall(ma.draw, ma, vp2, view2, { flipY = -1, texMatrix = true }) end
    end
  end
  if M.ONE_CAM and ph ~= "wait" then -- xd36c14: the way-in camera and clip 4 run on through every phase (see M.ONE_CAM)
    local cf, sf = M.oneCamAt(self.fr)
    opts.cam, opts.camFrame, opts.clip, opts.frame, opts.camAt = Xm.CAM.dive, cf, M.DIVE_CLIP, sf, nil
    if M.LIFT_GLOW_DROP and sf >= M.LIFT_GLOW_AT then opts.dropPart = M.isLiftGlow end -- xd36c15
  end
  local e = self.e
  local drawSeq
  drawSeq = function(vp, ox, oy)
    if M.HIDE22 == "ptcl" then return end -- xd36c22 (kit A/B)
    local hid22 -- xd36c22 (kit A/B): HIDE22 "d<n>" draws the generator without descriptor n's particles
    if type(M.HIDE22) == "string" and M.HIDE22:match("^d%d+$") then
      local want = tonumber(M.HIDE22:sub(2)); hid22 = {}
      for _, sy in ipairs(e.s.systems or {}) do for _, p in ipairs(sy.sys.particles or {}) do if p.d and p.d.idx == want then hid22[#hid22 + 1] = { p, p.size }; p.size = 0 end end end
    end
    if hid22 then local h = M.HIDE22; M.HIDE22 = nil; pcall(drawSeq, vp, ox, oy); M.HIDE22 = h; for _, t in ipairs(hid22) do t[1].size = t[2] end; return end
    e.app.vp = vp -- xd36c6: SeqPlayer1.P.draw reads the depth from app.vp (XD-BFX)
    e.app.project = function(_, _, _, px, py, pz)
      local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
      local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
      local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
      if cw <= 0.001 then return nil end
      return ox + (cx / cw * 0.5 + 0.5) * w, oy + (0.5 - cy / cw * 0.5) * h, cw -- xd36c6: the depth (SeqPlayer1's sort)
    end
    if M.SEQ_SCALE then -- xd36c10: the sequence rides the hologram POKeMON at its member size (0x80089918's scale): its generators' places and sizes too (Dolphin c3 +476: the sphere about 2.5 x the port's)
      local mon = Xm.mon(f, self.m.species)
      local k = mon and mon.scale36 or 1
      e.app.fx1seqs = e.app.fx1seqs or {}; e.s.genScale = k
      if M.SEQ_CLS22 and mon then -- xd36c22: the draw size x CLS[size class] (see M.SEQ_CLS22)
        if e.s._cls22 == nil then local okS, ks = pcall(function() return require("src.xd.Xd37Fx").scaleFor({ f = f }, { a = mon }) end); e.s._cls22 = okS and tonumber(ks) or 1 end
        e.s.genSizeScale = M.sizeScale22(k, e.s._cls22)
      end
      local CB = require("src.colosseum.battle.Cam36Battle")
      local jw = CB.jointWorld
      -- xd36c11: a sequence with head flag 0x4000 (wzx_relive_main) is placed at the battler's BOX CENTRE (as its camera,
      -- Xd30Evo.boxOffset; r10 drew the sphere at the feet: its generator is role 1, motion row joint 0 = the root)
      local X30 = require("src.xd.Xd30Evo")
      local ev = X30.evoK(f)
      local bo = M.BOX_CENTRE and X30.boxOffset(e.s.def, mon and mon.m.rec, ev and ev.box) or { 0, 0, 0 }
      CB.jointWorld = function(a, j) -- the joints' places about the battler at the same scale (this draw only)
        local p = jw(a, j)
        if p and a == e.s.a then local ax, ay, az = a.x or 0, a.y or 0, a.z or 0; p = { ax + (p[1] - ax + bo[1]) * k, ay + (p[2] - ay + bo[2]) * k, az + (p[3] - az + bo[3]) * k } end
        return p
      end
      g.push("all")
      pcall(SP().draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
      g.pop()
      CB.jointWorld = jw
    else
      g.push("all")
      pcall(SP().draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
      g.pop()
    end
  end
  -- xd36c11: the sequence's particles on the members' layer 2 (as the chamber's: the real layer holds the particles) - its
  -- alpha-blended dark billboards then add nothing (r10: a black dot in the sphere)
  local seqOn = ph == "seq" or (M.SEQ_DELAY and ph == "after" and e and e.alive) -- xd36c12: the delayed sequence's tail runs into the purified view (Dolphin +661: the streams still out)
  if e and seqOn and M.SEQ_LAYER2 then opts.layer2Extra = function(vp2) drawSeq(vp2, 0, 0) end end
  if M.AMB_IN_CER and X().AMB_ON ~= false and scr.drawAmbient then -- xd36c14: the variant's ambient event into layer 2 too (as S:drawHolo)
    local seqX = opts.layer2Extra
    opts.layer2Extra = function(vp2, view2) pcall(scr.drawAmbient, scr, vp2, 0, 0, w, h, L); if seqX then seqX(vp2, view2) end end
  end
  local cv, vp = Xm.renderHolo(f, w, h, opts)
  g.setColor(1, 1, 1, 1)
  g.draw(cv, ox, oy)
  if e and vp and seqOn and not opts._layer2Extra then drawSeq(vp, ox, oy) end
  -- the SET strip until the overview comes back, then it fades out (Dolphin: gone 20 frames later)
  local sa = 1
  if self.fr >= M.T.seq then sa = math.max(0, 1 - (self.fr - M.T.seq) / M.T.stripOut) end
  if sa > 0 then pcall(scr.drawStrip, scr, ox, oy, s, sa) end
  if self.lineOn then pcall(scr.talkBox, scr, self:line(), ox, oy, s) end
  g.setColor(1, 1, 1, 1)
end

return M
