-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 30 (XD-MENUS, for XD-STORY's Xd25Evo): THE EVOLUTION SCENE'S OWN STAGE. -- xd20 (r30 menus)
--
-- Read (start.dol USA, kit xd24m; docs/xd/FORMATS.md "Round 30 (XD-MENUS)"):
--   * 0x80149CF0 -> 0x802360B8 enters the MENU FLOOR 0x386 (0x80125BC4 (0x386)): its floor row (common_rel's floor
--     table row 131, +0x2C = 0x624) loads evolution.fsys, whose only file is the scene DAT "evolution" (file 4019, type
--     0x02) - XD's own evolution room (the cache keeps it as the room model `evolution`: 440 x 194 x 440, 4 joints,
--     3 materials, 2 textures). Colosseum's scene (field/Evo30: a plain dark backdrop) is not XD's.
--   * 0x80235EA0 / 0x80235B4C: the two POKeMON are CHARACTERS of that floor (scene +0x00 the old, +0x04 the new;
--     0x80235538 shows / hides one, 0x801D2888); their sequences (0x80235AD8 / 0x802358A0 through the table
--     0x802F9298: { u16 id, u32 which }: 0 = 0x4A on the old, 1 = 0x5E on the new, 2 / 3 / 4 = 0x5B / 0x5C / 0x5D on the
--     old) are the character's entries of type 4 (0x801D2358 -> 0x801D9E5C walks the character's +0x30 list by id /
--     type) - started 0x801D06E8, running 0x801D0230, stopped 0x801D04BC. The run: sequence 0 for 570 frames
--     (B from frame 120 once 0x3D1 plays: 0x80235A50 / the pad's B 0x200), then fade 5 (0.5 s) and 1 s; stopped: the
--     cancel sequence 2 / 3 / 4 by the frame reached (the table 0x802F92C0); evolved: the old hidden, the new shown,
--     sequence 1 (fade flags 8), then the line. The screen fades 0x801A7854 (flags, 0.5): 2 when the run starts, 5 at
--     its end, 3 when the scene closes.
--   * The lines (50201 / 50202 / 50203) go through 0x80117310 = system style 3 = window 0x52 (the talk box, Xd24Msg).
-- RECONSTRUCTED: the camera (the member's own summary framing, Xd11Summary / FieldSummary17, inside the room: the scene
-- DAT's cameras are not read), the sequences' look (type-4 entries not decoded: the white pulses of round 25 stay over
-- the model), the fades' colours (not read: not drawn).
-- (Rounds 31-33 below replaced most of that; ROUND 34 (-- xd34) checked the scene against the real game in Dolphin (kit
-- scratch_claude/xd/evodol1: a TEDDIURSA at Lv 29 + a RARE CANDY poked into an xd11 savestate, frame dumps of the
-- evolution and of a B-cancel, out/sbs_*.png) and fixed: the fades' colours (black in / white at the swap / black at the
-- close: xd32 had them swapped), line 50201 held up through the run with no A, the box hidden at the sequence's end (and
-- in the white when stopped), the 126-frame wait before 50202 / 50203, the end sequence's length (its camera's),
-- 50202's fanfare codes printing "......", the size-class camera scale and K read from start.dol (Xd34EvoCam), the
-- battler = the POKeMON (joint anchors), XD's particle banks hooked without a battle, the ended sequence's colours
-- released (the room comes back), the fade over the box.)

local M = { ON = true, stats = { renders = 0, stage = 0 } }
M.FLOOR, M.ARCHIVE = 0x386, "evolution"
M.SEQ = { [0] = { id = 0x4A, new = false }, { id = 0x5E, new = true }, { id = 0x5B, new = false }, { id = 0x5C, new = false }, { id = 0x5D, new = false } }
M.FADE = { start = 2, finish = 5, close = 3, seconds = 0.5, hold = 1.0 }

local MM = require("src.colosseum.render.ModelMesh")

-- the stage record (the cache's room index row of evolution.fsys's scene DAT)
function M.stageRec(f)
  local idx = f and f.index
  for _, r in ipairs(idx and idx.rooms or {}) do if r.archive == M.ARCHIVE and r.name == M.ARCHIVE then return r end end
  return nil
end
function M.stage(f)
  if f._evo30stage ~= nil then return f._evo30stage or nil end
  local rec = M.stageRec(f)
  local m
  if rec then local ok, v = pcall(require("src.colosseum.field.FieldActor").model, f, rec); m = ok and v and v.mesh and v or nil end
  f._evo30stage = m or false
  return m
end

-- xd31: THE SEQUENCES. 0x4A / 0x5E / 0x5B .. 0x5D are BATTLE-SEQUENCE event ids (kind 4 of the lookup 0x801D29A8:
-- u16 0x8040DDC0 [event] -> the 8-byte row 0x804100F0 { wzx archive id, file }): 0x4A -> 0x5B1 wzx_evolution_start,
-- 0x5E -> 0x600 wzx_evolution_end, 0x5B / 0x5C / 0x5D -> 0x5FD .. 0x5FF wzx_evolution_cancel_a / _b / _c. The cache
-- already holds them (Xd17Import -> colosseum_fx1.lua, round 17): the start = a 28-joint model with a 300-frame clip
-- (#1, keys 0 / 240 / 400 / 600), the colour command on the POKeMON itself (#2, target 2, from 120 ticks: 128 grey ->
-- black over 120 frames, then held black = the silhouette), sounds 924 / 942 / 448, particles of bank x194 (#4, #8),
-- a ground disc (#6) and a scale path (#10). They play through the port's battle sequence player (battle/fx/
-- SeqPlayer1) on a stand-in battler at the stage's centre. The stop variant by the frame reached (0x802F92C0:
-- <= 480 -> _a, <= 540 -> _b, else _c).
M.NAMES = { run = "wzx_evolution_start", done = "wzx_evolution_end", cancel = { "wzx_evolution_cancel_a", "wzx_evolution_cancel_b", "wzx_evolution_cancel_c" } }
M.CANCEL_AT = { 480, 540 }
M.MAX_TIME = 30 -- seconds (SeqPlayer1's battle cap is 8; the start sequence runs 600 ticks)
function M.cancelName(frame)
  if frame <= M.CANCEL_AT[1] then return M.NAMES.cancel[1] end
  if frame <= M.CANCEL_AT[2] then return M.NAMES.cancel[2] end
  return M.NAMES.cancel[3]
end
-- (pure) which sequence the scene shows: the run's, the end's (evolved) or a stop variant
function M.seqName(scene)
  if scene.phase == "run" then return M.NAMES.run end
  if scene.phase == "end" or scene.phase == "done" then
    if scene.evolved then return M.NAMES.done end
    return M.cancelName(scene.stopFrame or scene.frame or 0)
  end
  return nil
end

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

-- -- xd32: THE TIMELINE AROUND THE RUN (0x80235B4C, 0x802358A0) and THE FADES (0x801A7854 (flags, seconds) -> the
-- screen fade drawn by 0x801A7AA4: flags bit 0 = fade TO the colour (alpha 255 t), clear = FROM it (255 - 255 t);
-- bit 1 = white (r2 - 0x59A8 = 0xFFFFFFFF), clear = black (r2 - 0x59A4 = 0x000000FF); t = time / seconds):
--   the run's first frame: flags 2 = from WHITE, 0.5 s;
--   the run's end (570 frames or B): flags 5 = to BLACK, 0.5 s, waited; then 1 s (0x802352A8 (1.0)); then the swap
--   (0x80235538: the old hidden, the new shown) and the end / stop sequence with flags 8 (0x802358A0: (8 & 0xA) -> fade 4
--   = from BLACK, 0.5 s) PLAYED TO ITS END (0x801D0230) before the line (50202 / 50203);
--   the scene's close: flags 3 = to WHITE, 0.5 s (0x80235EA0 - not drawn: the port's scene is gone by then).
M.FADE_FRAMES, M.HOLD_FRAMES = 30, 60
M.WHITE, M.BLACK = { 1, 1, 1 }, { 0, 0, 0 }
-- xd34: THE COLOURS THE OTHER WAY ROUND. 0x801A7AA4 (0x801A7D94): flags bit 1 SET takes the colour at r1 + 0x10 = r2 - 0x59A4
-- = 0x000000FF (BLACK), clear the one at r1 + 0x14 = r2 - 0x59A8 = 0xFFFFFFFF (WHITE) - xd32 had them swapped. So 2 = from
-- BLACK (the run's start), 5 = to WHITE (the run's end; the swap happens in the white), 4 = from WHITE (the reveal), 3 = to
-- BLACK (the close). Dolphin (kit xd/evodol1, frames/evo_full2): from black f188-218, to white f758-788, white held 60
-- frames, from white f848-878; B-cancel the same in white; the close to black 30 frames.
M.RUN_COLOUR, M.POST_COLOUR, M.CLOSE_COLOUR = M.BLACK, M.WHITE, M.BLACK
-- (pure) the fade (colour, alpha 0..1) at the run's frame / the post-run frame
function M.runFade(frame)
  if frame < M.FADE_FRAMES then return M.RUN_COLOUR, 1 - frame / M.FADE_FRAMES end
  return nil, 0
end
-- xd35: a STOPPED run holds the white 70 frames (MEASURED, Dolphin frames/evo_cancel f522-591; evolved f788-847 = 60);
-- the extra 10 frames' cause is not read
M.HOLD_STOP = 70
function M.holdOf(stopped) return stopped and M.HOLD_STOP or M.HOLD_FRAMES end
function M.postFade(t, stopped)
  local F, H, C = M.FADE_FRAMES, M.holdOf(stopped), M.POST_COLOUR
  if t < F then return C, t / F end
  if t < F + H then return C, 1 end
  if t < F + H + F then return C, 1 - (t - F - H) / F end
  return nil, 0
end
M.SWAP_AT = M.FADE_FRAMES                     -- the new model replaces the old in the black
M.REVEAL_AT = M.FADE_FRAMES + M.HOLD_FRAMES   -- the end / stop sequence starts with the fade from black
function M.revealAt(p) return M.FADE_FRAMES + M.holdOf(p and p.stopped) end -- xd35

-- (pure) which sequence the scene shows
function M.seqName(scene)
  local p = scene._post32
  if scene.phase == "run" then return M.NAMES.run end
  if p and p.t < M.revealAt(p) then return M.NAMES.run end -- xd35: revealAt
  if p or scene.phase == "end" or scene.phase == "done" then
    local stopped = (p and p.stopped) or (not p and not scene.evolved)
    if not stopped then return M.NAMES.done end
    return M.cancelName(scene.stopFrame or (p and p.frame) or scene.frame or 0)
  end
  return nil
end

-- the scene's player state (the stand-in battler, the app shim's clock)
local function player(scene, name)
  local f = scene.f
  local D = SP().data(f)
  local id = D and D.names and D.names[name]
  if not id then return nil end
  local e = scene._seq31
  if e and e.name == name then return e end
  -- xd34: XD's particle banks (GSparticle 3.2: Xd17Battle's SeqPlayer1.xdBank -> Xd18Battle) are hooked in by the first XD
  -- battle; an evolution with no battle before it this session (a purification, the harness) had none - hooked here too
  if not M._xd17 then M._xd17 = true; pcall(function() require("src.xd.Xd17Battle").install() end) end
  local app = { f = f, t = 0 }
  local a = { x = 0, y = 0, z = 0, facing = 0 }
  -- xd34: the battler IS the POKeMON (its .pkx archive, model, clip): the records of role 1 sit at its motion row's joint
  -- (SeqPlayer1.anchorOf -> Cam36Battle.jointWorld; the rays / particles of the start sequence at row 0's joint 0, Dolphin:
  -- the rays' centre on TEDDIURSA's body) and the records start on its motion's timing words; was a bare point (12 up)
  if M.BATTLER ~= false then
    local newOne = name == M.NAMES.done
    local m = newOne and { species = scene.target, pid = scene.m and scene.m.pid } or scene.m
    local hold = newOne and scene.holdNew or scene.holdOld
    local okV, st = pcall(require("src.xd.Xd11Summary").modelView, hold, m)
    if okV and st and st.model then a.archive, a.m, a.clip, a.frame, a.st34 = st.archive, st.model, st.clip, st.frame, st end
  end
  local s = SP().new(app, id, a)
  M.stats.battler, M.stats.row = a.archive, s and s.row and true or false
  if not s then return nil end
  if M.GENCLS40 ~= false and a.archive then local okK, k = pcall(function() return require("src.xd.Xd37Fx").scaleFor({ f = f }, { a = a }) end); if okK and k then app.fx1seqs = app.fx1seqs or {}; s.genScale = k; M.stats.genScale40 = k end end -- xd40b8: the generators scaled by the POKeMON's size class (0x801D42C4, as Xd37Fx in battle; the battle-only genScale left 1 here): the frame-120 glint sat ~1.6x too far out (XD-MENUS relay)
  e = { name = name, id = id, app = app, a = a, s = s, t = 0, last = love.timer.getTime() }
  scene._seq31 = e
  M.stats.seqs = (M.stats.seqs or 0) + 1
  M.stats.lastSeq = name
  return e
end
function M.step(scene)
  local name = M.seqName(scene)
  if not name then return nil end
  local e = player(scene, name)
  if not e then return nil end
  local now = love.timer.getTime()
  e.t = e.t + math.min(0.1, now - e.last)
  e.last = now
  e.app.t = e.t
  local P = SP()
  local cap = P.MAX_TIME
  P.MAX_TIME = M.MAX_TIME
  local ok, alive = pcall(P.update, e.app, e.s)
  P.MAX_TIME = cap
  if not ok then M.err = alive end
  e.alive = ok and alive
  pcall(M.placeScenes, e) -- xd35
  return e
end

-- xd35: A SCENE CONSTRAINED TO A JOINT (record role 1..7, flags bit 2 clear: 0x801D91EC -> 0x800E4AC0, battle/fx/Place2's
-- rule): the scene's ROOT joint is replaced by the placement (role 1: the battler joint's position, the battler's turn) -
-- SeqPlayer1 alone added the anchor to the model's own root transform, so wzx_evolution_start's rays (#1, 28 joints,
-- whose root sits off its fan) converged beside the POKeMON (Dolphin: right behind its body). The XD cache has no Fx2
-- placement rows, so the root is read from the drawn model's skeleton at its frame.
local function inv34(m)
  local a, b, c, d, e, f, g, h, i = m[1], m[2], m[3], m[5], m[6], m[7], m[9], m[10], m[11]
  local det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
  if math.abs(det) < 1e-12 then return nil end
  local k = 1 / det
  local r = { (e * i - f * h) * k, (c * h - b * i) * k, (b * f - c * e) * k, 0,
              (f * g - d * i) * k, (a * i - c * g) * k, (c * d - a * f) * k, 0,
              (d * h - e * g) * k, (b * g - a * h) * k, (a * e - b * d) * k, 0 }
  local tx, ty, tz = m[4], m[8], m[12]
  r[4] = -(r[1] * tx + r[2] * ty + r[3] * tz)
  r[8] = -(r[5] * tx + r[6] * ty + r[7] * tz)
  r[12] = -(r[9] * tx + r[10] * ty + r[11] * tz)
  return r
end
M.inv34 = inv34
-- (pure) the drawn model's world: the placement P (3 x 4) over the inverse of the model's own root R0
function M.rootReplace(P, R0)
  local iv = R0 and inv34(R0)
  if not iv then return P end
  local o = {}
  require("src.colosseum.Skeleton").mul34(o, P, iv)
  return o
end
function M.placeScenes(e)
  if M.PLACE_ROOT == false or not (e and e.s) then return end
  for _, me in ipairs(e.s.models or {}) do
    local r, a = me.r, me.a
    if me.live and a and r and r.type == 2 and (r.role or 0) ~= 0 and math.floor((r.flags or 0) / 4) % 2 == 0 and not e.s.fx2ext then
      local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
      if sk and sk.world then
        pcall(sk.pose, sk, type(a.clip) == "table" and a.clip or nil, a.frame or 0)
        local yaw = math.rad(e.a and e.a.facing or 0)
        local c, s = math.cos(yaw), math.sin(yaw)
        -- xd42m: the placement's POSITION is the record's anchor (role 1 = the battler row's joint, SeqPlayer1.anchorOf), not
        -- the battler's feet - the rays met on the ground beside TEDDIURSA (r41_evo_sbs run450 / 560; Dolphin: on its body)
        local px, py, pz = a.x or 0, a.y or 0, a.z or 0
        if M.ROOT_AT_JOINT ~= false then
          local okA, ax, ay, az = pcall(SP().anchorOf, e.app, e.s, r)
          if okA and ax then px, py, pz = ax, ay, az; M.stats.rootJoint = (M.stats.rootJoint or 0) + 1 end
        end
        local P = { c, 0, s, px, 0, 1, 0, py, -s, 0, c, pz }
        local W = M.rootReplace(P, sk.world[1])
        local W16 = { W[1], W[2], W[3], W[4], W[5], W[6], W[7], W[8], W[9], W[10], W[11], W[12], 0, 0, 0, 1 }
        a.world = function() return W16 end
        M.stats.placed = (M.stats.placed or 0) + 1
      end
    end
  end
end

-- xd32: the run's end goes through the post-run timeline before XD-STORY's finish (the line): the scene's finish is
-- wrapped once (a callback field Xd25Evo.newScene sets; their logic runs unchanged, later)
function M.wrap(scene)
  if scene._wrap32 or type(scene.finish) ~= "function" or M.POST == false then return end
  scene._wrap32 = true
  local orig = scene.finish
  scene.finish = function(self, stopped)
    if self._post32 then return end
    self._post32 = { stopped = stopped and true or false, t = 0, frame = self.frame or 0, last = love.timer.getTime() }
    self.stopFrame = self.frame
    self.phase = "post32" -- Scene:update / cancelable act only in "run"
    self._finish32 = orig
    M.stats.posts = (M.stats.posts or 0) + 1
  end
  -- xd35: the run's second sound (0x3D1, the loop B can stop) starts 30 frames after the first (0x3D0) ENDS - Evo30
  -- took 0x3D0 as ~1 s (B at run frame 91); Dolphin's audio dump (kit evodol1 audio/evo_dsp.wav): 0x3D0 frames 0-200,
  -- the loop from ~232 (so B stops the run from there). Held back while 0x3D0 still plays (only once it was heard playing)
  local oup = scene.update
  if type(oup) == "function" then
    scene.update = function(self, dt, ...)
      if M.SND_WAIT ~= false and self.phase == "run" and self.aAt and not self.bAt then
        local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
        local playing = okA and A.isPlaying and A.isPlaying(require("src.xd.Xd25Evo").SND.A)
        if playing then self._aSeen35 = true; self._aEnd35 = nil; self.aAt = self.frame - 60 + 1
        elseif self._aSeen35 then self._aEnd35 = self._aEnd35 or self.frame; self.aAt = self._aEnd35 - 60 end
      end
      local r = oup(self, dt, ...)
      -- xd35 (XD-STORY hang fix): the scene's own timeline (pre fade, sequences, post-run, line, close) moves HERE, every
      -- update - it used to move only while the scene was DRAWN, so a frame that did not draw (a minimized window, a
      -- failed render) froze the close and the battle's end never reached the script
      local okV, errV = pcall(M.advance, self)
      if not okV then M.err = errV end
      pcall(M.watchdog, self)
      return r
    end
  end
  -- xd34: 50202's fanfare codes (0x5D / 0x5E) print nothing (the port showed "......")
  local osay = scene.say
  if type(osay) == "function" then scene.say = function(self, id, codes, cb) return osay(self, id, M.sayCodes(codes), cb) end end
  -- xd33: the close fade (flags 3 = to WHITE, 0.5 s, 0x80235EA0) before XD-STORY's close (the scene's onDone)
  if type(scene.close) == "function" and M.CLOSE_FADE ~= false then
    local oc = scene.close
    scene.close = function(self2) if self2._close32 then return end; self2._close32 = { t = 0, last = love.timer.getTime(), orig = oc } end
  end
end
-- xd34: THE LINE 50201 STAYS UP. Dolphin: "What? / TEDDIURSA is evolving!" is on screen, whole, from the run's first frame
-- (fading in with the scene) through the run, the white and the end / stop sequence, with no A; the box goes when the
-- sequence ends. The port's line (Evo30's start: the run after A) is kept open here (no A, B still reaches the scene:
-- Evo30.hookField's -- xd34 line) and dropped when the sequence ends.
M.HOLD_LINE = true
function M.holdLine(scene)
  local ev = scene.f and scene.f.events
  if M.HOLD_LINE == false or not ev then return end
  local b = ev.box
  if scene.phase == "intro" and b and not scene._line34 and b.id == require("src.xd.Xd25Evo").MSG.EVOLVING then
    b.shown, b.hold34, b.onClose = 1e9, true, nil -- the whole line at once; its own close (the run's start) is done here
    scene._line34 = b
    if M.PRE_FADE ~= false and scene.f._evo30d3 then -- xd35: first the field to black, then the black (M.pre)
      scene._pre35 = { t = 0, last = love.timer.getTime() }
      ev.box = nil
    else
      scene.phase, scene.frame = "run", 0
    end
    M.stats.held = (M.stats.held or 0) + 1
  end
  local h = scene._line34
  if h and not scene._line34off and not scene._pre35 and ev.box == nil and not ev.choiceBox then ev.box = h end
end
-- xd35: BEFORE THE SCENE (Dolphin frames/evo_full2 f34-188): the field fades to black in 30 frames (0.5 s), then 124 frames
-- of black (MEASURED: the scene's floor loading in the game - not a coded wait that was read), then the run from black
M.PRE_FADE_FRAMES, M.PRE_BLACK = 30, 124
-- (update) the pre timer; ends in the run
function M.preTick(scene)
  local p = scene._pre35
  if not p then return end
  local now = love.timer.getTime()
  p.t = p.t + math.min(6, (now - p.last) * 60)
  p.last = now
  if p.t >= M.PRE_FADE_FRAMES + M.PRE_BLACK then
    scene._pre35 = nil
    scene.phase, scene.frame = "run", 0
  end
end
-- (update) xd35: everything that moves the scene on, once an update (draw only renders this state)
function M.advance(scene)
  if not (scene and scene.f) or scene.phase == "done" then return end
  M.holdLine(scene)
  M.preTick(scene)
  if scene._pre35 then return end
  local e = M.SEQ_ON ~= false and M.step(scene) or nil
  scene._e35 = e
  M.post(scene, e)
  M.closeTick(scene)
end
-- (update) the close fade's timer, then XD-STORY's close
function M.closeTick(scene)
  local cz = scene._close32
  if not cz or cz.done then return end
  local now = love.timer.getTime()
  cz.t = cz.t + math.min(6, (now - cz.last) * 60)
  cz.last = now
  if cz.t >= M.FADE_FRAMES then
    cz.done = true
    M.stats.closes = (M.stats.closes or 0) + 1
    pcall(cz.orig, scene)
  end
end
-- xd35: WATCHDOG (XD-STORY's hang): whatever stalls (a sequence that never ends, a timer that never moves), the scene
-- still reaches XD-STORY's finish and close: post-run > 45 s -> the line; close fade > 3 s -> the close; pre > 10 s -> the run
M.WATCHDOG = { pre = 10, post = 45, close = 3 }
function M.watchdog(scene)
  if M.WATCHDOG == false or not scene then return end
  local now = love.timer.getTime()
  local W = M.WATCHDOG
  local pr = scene._pre35
  if pr then pr.born = pr.born or now; if now - pr.born > W.pre then scene._pre35 = nil; scene.phase, scene.frame = "run", 0; M.stats.dogs = (M.stats.dogs or 0) + 1 end end
  local p = scene._post32
  if p and not p.done then
    p.born = p.born or now
    if now - p.born > W.post then
      p.done = true
      M.dropLine(scene)
      M.stats.dogs = (M.stats.dogs or 0) + 1
      pcall(scene._finish32, scene, p.stopped)
    end
  end
  local cz = scene._close32
  if cz and not cz.done then
    cz.born = cz.born or now
    if now - cz.born > W.close then cz.done = true; M.stats.dogs = (M.stats.dogs or 0) + 1; pcall(cz.orig, scene) end
  end
end
-- (draw) the field going to black, then black
function M.pre(scene, L)
  local p = scene._pre35
  if not p then return false end
  local al = math.min(1, p.t / M.PRE_FADE_FRAMES)
  if al < 1 then pcall(scene.f._evo30d3, scene.f, L) end
  local g = love.graphics
  g.setColor(0, 0, 0, al)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  g.setColor(1, 1, 1, 1)
  scene._fade34 = { col = M.BLACK, al = al }
  M.stats.pre = (M.stats.pre or 0) + 1
  return true
end
function M.dropLine(scene)
  local ev = scene.f and scene.f.events
  local h = scene._line34
  if not h or scene._line34off then return end
  scene._line34off = true
  if ev and ev.box == h then ev.box = nil end
end
-- xd34: after the end / stop sequence the line waits (MEASURED, Dolphin frames/evo_full2 + evo_cancel; the wait's code not
-- read): evolved - the box goes with the end sequence (f1190) and 50202 starts 126 frames later (f1316); stopped - the
-- box goes in the white and 50203 starts when the stop sequence ends (Dolphin: B at f492, 50203 at f835 = +343; the
-- port's cancel_a, with the POKeMON's motion row, ends at +332)
M.LINE_GAP = { done = 126, stopped = 0 }
-- (pure) the sequence counts as over when its own elements are and its camera (frames at 0.5 a tick) has run out
-- (Dolphin: wzx_evolution_end's box goes 342 frames after the reveal = its camera's 169 frames x 2)
function M.seqOver(alive, t, camFrames)
  if alive then return false end
  return (t or 0) * 30 >= (camFrames or 0)
end
-- the scene's 50202 / 50203: the fanfare codes (0x5D play, 0x5E wait) show nothing (MsgTable's "..." for an unknown code)
function M.sayCodes(codes)
  if type(codes) == "table" then codes[0x5D] = codes[0x5D] or ""; codes[0x5E] = codes[0x5E] or "" end
  return codes
end
-- advance the post-run timeline; returns the post state
function M.post(scene, e)
  local p = scene._post32
  if not p or p.done then return p end
  local now = love.timer.getTime()
  p.t = p.t + math.min(6, (now - p.last) * 60)
  p.last = now
  -- the line once the end / stop sequence has run to its end (0x802358A0 waits for 0x801D0230)
  if p.stopped and p.t >= M.SWAP_AT then M.dropLine(scene) end -- xd34: stopped, the box goes in the white (Dolphin f592-602)
  local cam = e and e.name ~= M.NAMES.run and M.camOf(scene.f, e.id)
  if not p.seqEnd and p.t >= M.revealAt(p) and e and e.name ~= M.NAMES.run and e.t > 0.1 and M.seqOver(e.alive, e.t, cam and cam.frames) then
    p.seqEnd = p.t
    M.dropLine(scene) -- the evolved scene's box goes with the end sequence (a stopped one's went in the white)
    -- xd35: the new POKeMON's cry right there (Dolphin's audio dump: a cry-like sound at f1200-1280, the wait before 50202)
    if not p.stopped and M.CRY ~= false then
      local okC = pcall(require("src.xd.Xd19Audio").cry, scene.f.cache, scene.target)
      if okC then M.stats.cries = (M.stats.cries or 0) + 1 end
    end
    M.stats.seqEnds = (M.stats.seqEnds or 0) + 1
  end
  local gap = M.LINE_GAP[p.stopped and "stopped" or "done"] or 0
  if p.seqEnd and p.t >= p.seqEnd + gap then
    p.done = true
    M.dropLine(scene)
    pcall(scene._finish32, scene, p.stopped)
    M.stats.lines = (M.stats.lines or 0) + 1
  elseif p.t >= M.revealAt(p) + 1200 then -- a sequence that never ends (missing data): the line after 20 s
    p.done = true
    M.dropLine(scene)
    pcall(scene._finish32, scene, p.stopped)
  end
  return p
end

-- xd32: the sequences' own CAMERAS (Xd17Import -> colosseum_cam36.lua seqs[id].cam: eye / interest tracks, fov 55,
-- 299 frames for the start, 169 for the end; clip frames at 0.5 a tick) through EventCamera.at
M.CAM_PATH = "data/generated/colosseum_cam36.lua"
M.POST_CAM, M.POST_CAM_FRAME = true, 0 -- xd42m: the view after the end sequence (see M.draw)
function M.camOf(f, id)
  if f._cam32 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, M.CAM_PATH)
    f._cam32 = ok and type(d) == "table" and d or false
  end
  local d = f._cam32
  local s = d and d.seqs and d.seqs[id]
  return s and s.cam or nil
end
-- xd32: the scale path (a role-7 path record: start #10, 300 frames, 1.0 .. 1.15 pulsing then down to 0.11; end #7,
-- 139 frames, 0 -> 1.1 -> 1.0): the 3 x 4 row of the path at the sequence's clock (0.5 a tick) as a 4 x 4 matrix
function M.pathMatrix(s)
  for _, p in pairs(s and s.paths or {}) do
    if p.r and p.r.role == 7 and p.path and p.path.m then
      local fr = math.max(0, math.min(p.path.frames - 1, math.floor(((s.clock or 0) - (p.t0 or 0)) * 0.5)))
      local m, o = p.path.m, fr * 12
      return { m[o + 1], m[o + 2], m[o + 3], m[o + 4], m[o + 5], m[o + 6], m[o + 7], m[o + 8], m[o + 9], m[o + 10], m[o + 11], m[o + 12], 0, 0, 0, 1 }
    end
  end
  return nil
end

M.BOX_K = 0.5
function M.boxOffset(def, rec, K)
  if not (def and rec and rec.bmin and rec.bmax) or math.floor((def.flags or 0) / 0x4000) % 2 == 0 then return { 0, 0, 0 } end
  K = K or M.BOX_K
  return { (rec.bmin[1] + rec.bmax[1]) * K, (rec.bmin[2] + rec.bmax[2]) * K, (rec.bmin[3] + rec.bmax[3]) * K }
end
-- xd34: THE SIZE CLASS SCALE (0x801A6EA8 -> 0x801D42C4; the constants read from start.dol at import: Xd34EvoCam ->
-- colosseum_cam36.lua evo34; K at r2 - 0x5A20 = the 0.5 above, now READ): the camera animation's eye and interest are
-- scaled about the placed position by the scale of the POKeMON's size class (the .pkx header +0x14, XdBattleImport's
-- pkx.models[archive].size; TEDDIURSA -1, URSARING 0), unless the head's flags hold 0x20000000 (scale 1).
function M.evoK(f)
  if f._cam32 == nil then M.camOf(f, -1) end
  local d = f._cam32
  return d and type(d.evo34) == "table" and d.evo34 or nil
end
-- (pure) the scale for a size class and a head's flags (ev = evo34 or nil)
function M.sizeScale(ev, cls, flags)
  if math.floor((flags or 0) / 0x20000000) % 2 == 1 then return 1 end
  local t = ev and ev.size
  if not t then return 1 end
  return t[cls or 0] or t[0] or 1
end
function M.sizeClass(f, archive)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local info = ok and d and d.pkx and d.pkx.models and archive and d.pkx.models[archive]
  return info and tonumber(info.size) or 0
end
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }

-- render the member (st: FieldSummary17's view state) inside the stage, with the sequence's models / tints / camera
function M.render(hold, st, stage, w, h, e, scene)
  local g = love.graphics
  if not hold._evo30cv or hold._evo30cv:getWidth() ~= w or hold._evo30cv:getHeight() ~= h then
    if hold._evo30cv then hold._evo30cv:release() end
    hold._evo30cv = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 })
    hold._evo30cv:setFilter("linear", "linear")
  end
  local S = require("src.colosseum.field.FieldSummary17")
  local now = love.timer.getTime()
  local dt = math.min(0.1, math.max(0, now - (st.t or now)))
  st.t = now
  if st.clip then st.frame = (st.frame + dt * 30) % math.max(1, st.clip.frames) end
  local c = st.cam
  local view, proj, R
  local cam = e and M.camOf(scene.f, e.id)
  if cam then scene._camLast32 = { cam = cam, frame = math.min(cam.frames, (e.s.clock or 0) * 0.5) } end
  local cl = scene._camLast32
  -- xd42m: AFTER THE END SEQUENCE Dolphin (evo_full2 f1250 / 1446 / 1701) cuts away from the sequence's close last frame to
  -- a higher, wider view (the new POKeMON centred and small on the floor disc, as the run's opening shot f193); the port held
  -- the end camera's last frame. RECONSTRUCTED: the start sequence's camera at M.POST_CAM_FRAME (the scene DAT's own camera
  -- is not read); a stopped evolution keeps its camera.
  local p42 = scene and scene._post32
  if cl and M.POST_CAM ~= false and p42 and p42.seqEnd and not p42.stopped then
    local D = SP().data(scene.f)
    local sid = D and D.names and D.names[M.NAMES.run]
    local sc0 = sid and M.camOf(scene.f, sid)
    if sc0 then cl = { cam = sc0, frame = M.POST_CAM_FRAME }; M.stats.postCam = (M.stats.postCam or 0) + 1 end
  end
  if cl and M.SEQ_CAM ~= false then
    local ex, ey, ez, ax, ay, az, fov = require("src.colosseum.EventCamera").at(cl.cam, cl.frame)
    -- xd33: a sequence with head flag 0x4000 (wzx_evolution_start / _end) places its camera at the battler's BOX CENTRE
    -- (BattleCam36.shot: pos + (box min + max) x K[-0x54A8]; K = 0.5 RECONSTRUCTED for XD), so the camera frames the model
    local ev = M.evoK(scene.f)
    local def = e and e.s and e.s.def
    local off = M.boxOffset(def, st.rec, ev and ev.box)
    local sc = M.SIZE_SCALE ~= false and M.sizeScale(ev, M.sizeClass(scene.f, st.archive), def and def.flags) or 1 -- xd34
    M.stats.camScale = sc
    ex, ey, ez, ax, ay, az = off[1] + ex * sc, off[2] + ey * sc, off[3] + ez * sc, off[1] + ax * sc, off[2] + ay * sc, off[3] + az * sc
    view = MM.lookAt(ex, ey, ez, ax, ay, az)
    proj = MM.perspective(math.rad(fov), w / h, cl.cam.near or 0.1, 2000)
    R = IDENT
    M.stats.cam = { ex, ey, ez, ax, ay, az, fov }
  else
    view = MM.lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
    proj = MM.perspective(c.fovy, w / h, math.max(0.05, c.dist * 0.02), 2000)
    R = S.rotation(c.rotX, c.rotY)
  end
  local P = e and M.pathMatrix(e.s)
  local Rw = P and MM.mul4(R, P) or R
  local vp = MM.mul4(proj, view)
  local vw = MM.mul4(view, Rw)
  local amb = c.ambient
  local lights = { amb = { amb, amb, amb }, inf = { { 0, 0.5, 0.87, c.white, c.white, c.white } } }
  local screen, tints, stageTint
  if e and (e.alive or (e.t or 0) <= 0.1 or M.KEEP_TINT) then screen, tints, stageTint = SP().colours({ e.s }) end -- xd34: an ended sequence lets go of the room / POKeMON colours (Dolphin: the room comes back when wzx_evolution_end ends)
  local tint = tints and e and tints[e.a]
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ hold._evo30cv, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  if stage and stage.mesh then
    if stageTint then g.setColor(stageTint[1] / 128, stageTint[2] / 128, stageTint[3] / 128, 1) else g.setColor(1, 1, 1, 1) end
    pcall(stage.mesh.draw, stage.mesh, vp, { flipY = -1, texMatrix = true, view = view, lights = { amb = { 1, 1, 1 }, inf = {} } })
    M.stats.stage = M.stats.stage + 1
  end
  g.setColor(1, 1, 1, 1)
  if not (scene and scene._hide32) then
    local mesh = st.model.mesh
    if mesh.skin then mesh:setPose(st.clip, st.frame) end
    mesh:draw(MM.mul4(proj, vw), { flipY = -1, texMatrix = true, view = vw, lights = lights })
    if tint then -- the target-2 colour over the drawn model (battle/fx/Tint4's multiply / add passes, as in battle)
      local okT = pcall(require("src.colosseum.battle.fx.Tint4").apply, { m = st.model, world = function() return Rw end }, vp, tint)
      if okT then M.stats.tintPasses = (M.stats.tintPasses or 0) + 1 end
    end
  end
  g.setColor(1, 1, 1, 1)
  if e then
    for _, ma in ipairs(SP().liveModels({ e.s })) do
      pcall(ma.draw, ma, vp, view, { flipY = -1, texMatrix = true })
      M.stats.models = (M.stats.models or 0) + 1
    end
  end
  g.setCanvas()
  g.pop()
  M.stats.renders = M.stats.renders + 1
  return hold._evo30cv, vp, screen
end

-- xd32: the member's idle clip (Xd11Summary.modelView's pick; a model whose idle row names no clip takes its first)
function M.idle(st)
  if st and st.model and not st.clip and st.model.anims and #st.model.anims.clips >= 1 then
    st.clipIx = 1
    st.clip = require("src.colosseum.field.FieldActor").clip(st.model, 1)
    M.stats.idleFallback = (M.stats.idleFallback or 0) + 1
  end
  if st then M.stats.clipIx, M.stats.clipFrames = st.clipIx, st.clip and st.clip.frames end
end

-- Xd25Evo's draw3d: true = drawn (the stage found and the member's model rendered); the sequence's particles over it
function M.draw(scene, L, m, hold, white)
  if not M.ON then return false end
  local f = scene.f
  local stage = M.stage(f)
  if not stage then return false end
  scene._fade34 = nil -- xd35: no stale fade over the box when this draw stops early
  M.wrap(scene)
  M.fadeTop(f) -- xd34: the fades over the box too
  pcall(M.advance, scene) -- xd35: also here (every timer is wall-clock based: a second call in a frame adds nothing); the update wrapper moves it when nothing draws
  if M.pre(scene, L) then return true end -- xd35: the field to black, the black
  local e = scene._e35 -- xd35: advanced in the update (M.advance)
  local p = scene._post32
  -- xd32: which model: the old until the swap in the black, then the new (XD-STORY's own choice only without the post state)
  if p then
    if not p.stopped and p.t >= M.SWAP_AT then m, hold = { species = scene.target, pid = scene.m.pid }, scene.holdNew
    else m, hold = scene.m, scene.holdOld end
    if p.done and not p.stopped then m, hold = { species = scene.target, pid = scene.m.pid }, scene.holdNew end
  elseif scene.phase == "run" then m, hold = scene.m, scene.holdOld end
  local okV, st = pcall(require("src.xd.Xd11Summary").modelView, hold, m)
  if not (okV and st and st.model and st.cam) then return false end
  M.idle(st)
  if e and e.a and e.a.st34 == st then e.a.clip, e.a.frame = st.clip, st.frame end -- xd34: the battler's pose for its joints
  local w, h = math.max(32, math.floor(L.view.w)), math.max(32, math.floor(L.view.h))
  local ok, cv, vp, screen = pcall(M.render, hold, st, stage, w, h, e, scene)
  if not (ok and cv) then M.err = cv; return false end
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.draw(cv, L.view.x, L.view.y)
  if e and vp then
    -- the particles (ParticleDraw1 through SeqPlayer1.draw) projected with the scene's camera
    e.app.vp = vp
    e.app.project = function(_, _, _, px, py, pz)
      local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
      local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
      local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
      if cw <= 0.001 then return nil end
      return L.view.x + (cx / cw * 0.5 + 0.5) * w, L.view.y + (0.5 - cy / cw * 0.5) * h
    end
    g.push("all")
    local okD, errD = pcall(SP().draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
    if not okD then M.err = errD end
    g.pop()
    if screen and (screen[4] or 0) > 0 then
      g.setColor(screen[1] / 255, screen[2] / 255, screen[3] / 255, screen[4] / 255)
      g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    end
  elseif white and white > 0 then -- no sequence data (an older cache): round 25's pulses
    g.setBlendMode("add"); g.setColor(white, white, white, 0.5); g.draw(cv, L.view.x, L.view.y); g.setBlendMode("alpha")
  end
  -- xd32: the screen fades (0x801A7854 / 0x801A7AA4)
  local col, al = nil, 0
  local cz = scene._close32
  if cz then -- xd33: then XD-STORY's close (xd35: its timer in M.closeTick, the update)
    col, al = M.CLOSE_COLOUR, math.min(1, cz.t / M.FADE_FRAMES) -- xd34: to BLACK (flags 3)
  end
  if cz then -- (set above)
  elseif scene.phase == "run" then col, al = M.runFade(scene.frame or 0)
  elseif p and not p.done then col, al = M.postFade(p.t, p.stopped) end -- xd35: the stopped hold
  -- xd34: the screen fade covers the line's box too (Dolphin: the box fades in / out with the scene): drawn after the
  -- field's events (M.fadeTop); here only until that wrapper has drawn once
  scene._fade34 = (col and al > 0) and { col = col, al = al } or nil
  if col and al > 0 and not scene._fadeTop34 then
    g.setColor(col[1], col[2], col[3], al)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  end
  if col and al > 0 then M.stats.fades = (M.stats.fades or 0) + 1 end
  g.setColor(1, 1, 1, 1)
  return true
end

-- xd34: the field's events:draw (the boxes) wrapped once per events object: the current scene's fade over everything
function M.fadeTop(f)
  local ev = f and f.events
  if not ev or ev._fade34 or M.FADE_TOP == false then return end
  ev._fade34 = true
  local od = ev.draw
  ev.draw = function(self, L, ...)
    local r = od(self, L, ...)
    local s = f.evo30
    if s then
      s._fadeTop34 = true
      local fd = s._fade34      if fd then
        local g = love.graphics
        g.push("all"); g.origin(); g.setScissor()
        g.setColor(fd.col[1], fd.col[2], fd.col[3], fd.al)
        g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight())
        g.pop()
        M.stats.topFades = (M.stats.topFades or 0) + 1
      end
    end
    return r
  end
end

return M
