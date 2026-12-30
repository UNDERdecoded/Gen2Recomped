-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17: THE BATTLE PRESENTATION ON THE COLOSSEUM PLAYERS (run time).
-- XdBattle runs XD's battles on BattleApp; round 17's import (Xd17Import) gives its cache the documents the
-- Colosseum effect players read (colosseum_fx1 / fx8 / wzx33 / cam36 in Colosseum's shapes, built from XD's
-- own sequences). What this module adds for XD battles only (self.xd):
--   * XD particle banks (GSparticle 3.2) in battle/fx/SeqPlayer1: Xd17Bank's stand-in systems, and XD's .pkx
--     motion rows (Cam36's shape) for the sequences' timing words (Colosseum reads them from Cam36's data,
--     which stays off for XD: XD's shot code / constants are not ported - its camera code at 0x801A6EA8
--     (0x801A53D8 / 0x801A51D0 / 0x801A37DC / 0x801A4790, timelines 0x8040B548 / 0x8040B6E8 in 0x34-byte rows)
--     differs from Colosseum's).
--   * THE SEND-OUT: the ball's OPEN sequence (its camera animation) then OUT on the POKeMON (Colosseum's order,
--     battle/Cam37Battle: 0x80208C18), the ball by the POKeMON's own ball (Monster Ball when none), the
--     POKeMON's ENTRY motion (row 1) as it comes out (RECONSTRUCTED timing: when OUT starts).
--   * THE CAMERA (RECONSTRUCTED, XD's own shot code not ported): a sequence's camera animation (the wzx head's
--     DAT: ball open, Earthquake ...) is played at the battler (EventCamera, rate 0.5 a tick, turned with the
--     battler, as Colosseum's 0x801D30BC with a camera reference); between them a framing per event - the
--     intro sweep (the stage's colosseum fly-over sequence when the disc has one: wzx_colo_intro_<stage>),
--     the attacker over its shoulder toward the target, the target on a hit, the fainting / sent-out POKeMON,
--     the wide shot at the command - eased, with a short shake on each hit.

local M = {}
M.OFF = false
M.HOLD40 = true -- xd40b4
M.EASE = 4.0          -- the framing's ease (1 / s)
M.SHAKE, M.SHAKE_T = 1.6, 0.35
-- xdcatch8: the battle cameras' near plane. FROM DOLPHIN RAM (kit bfx10 mem1): every live HSD camera object, the fov-55
-- battle ones included, has near 0.1 / far 32768; the port's 2 cut the floor in the low ball land / shake shots (eye ~1 u
-- up) -> a black band at the bottom. XDCATCH8_NEAR=0 = the old 2.
M.NEAR68 = (os.getenv("XDCATCH8_NEAR") == "0") and 2 or 0.1
M.ANIM_RATE = 60      -- camera animation frames a second (xd40b4: ONE a 60 Hz tick, MEASURED - Dolphin bfx1 mvA: wzx_jisin_damage's 100-frame camera runs f126..~f226, then holds; round 17 had 0.5 a tick)
-- xd40b17: XD's Dolphin frame dumps are 30 a second, not 60 (MEASURED from Dolphin's own movie headers: bfx1 b224a.dtm VI
-- count 1201 / input count 2400 = the pad polled twice a VI, 600 dumped PNGs = ONE dumped frame per 2 VIs; mvA 4972 VIs /
-- 2486 PNGs; every bfx1 dump = records / 4; COLO-BFX-7's audio dump gives the same for Colosseum). So xd40b4's "100 camera
-- frames over 100 dumped frames" is 100 frames in 200 ticks = 0.5 a tick = 30 a second - the same rate as the battle
-- clips (MotionRate1 0.5 a tick, FROM CODE) and as Colosseum's battle camera (BattleCam36.ANIM_RATE 0.5, FROM CODE
-- 0x80176C78), and the spot look shows camera and clip in step (Xd22Spot). Every xd40b3..b11 rate that was measured on
-- dumped frames read as ticks was 2x: the camera (60 -> 30), the motion words (quarter -> half ticks, as Xd56Timing found
-- from the sound log in real seconds), the snag steps' half-tick records / one-frame-a-tick clips / camera (Xd40Bfx),
-- the colour keys (Xd40Cam.COLRATE11 4 -> 2). XD17RATE=0 (env) or M.RATE17 = false restores the xd40b4..b16 rates.
M.RATE17 = not (os.getenv and os.getenv("XD17RATE") == "0")
if M.RATE17 then M.ANIM_RATE = 30 end -- xd40b17
M.stats = { sendOuts = 0, camAnims = 0, banks = 0, shakes = 0, entries = 0, intro = 0 }

local function lerp(a, b, t) return a + (b - a) * t end

-- ---- data ---------------------------------------------------------------------------------------------
function M.camDoc(f)
  if not f then return nil end
  if f._xd17cam == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Cam36Import").PATH)
    f._xd17cam = ok and type(v) == "table" and v.xd and v or false
  end
  return f._xd17cam or nil
end

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

-- xd40b5: XD's .pkx motion-row TIMING WORDS are quarter clip frames (MEASURED: pkx_rinto_1102 row 6 ends at 340 = 4 x clip
-- 64's 85 frames, row 7 at 600 = 4 x clip 63's 150; the snag throw's release word 458 -> tick 114.5, Dolphin sn9: the ball
-- leaves the hand at sequence tick ~115), and XD's clips run one frame a tick (xd40b3) - so a word is a quarter tick. The
-- sequences read them as ticks (Colosseum's unit): the throw's ball path started at tick 306 (after the 162-tick step had
-- ended - no ball flight), every sequence lasted to its row's last word (the 8 s cap). Only the rows SeqPlayer1 reads
-- (the record starts, the sequence's length); the joint words and the raw document are unchanged.
M.WORD_TICKS = 0.25
if M.RATE17 then M.WORD_TICKS = 0.5 end -- xd40b17: a word is a quarter clip frame and a clip frame 2 ticks (clips at 0.5 a tick; Dolphin's dumped frames are 2 ticks) = half a tick (Xd56Timing's MOVE_WORD_TICKS, sound log in seconds; sn9's release word 458 -> 229 ticks = dumped frame ~115)
-- xd40b5: the records stay on the sequence's own clock - the camera animation and the battler's motion start at 0, so a
-- record whose aligned key falls before 0 (the throw's ball path: release key 152 on word 458 / 4 = tick 114.5) starts at
-- once part-way, instead of every record being pushed later by that amount (WzxWalk's shift: the release came 37 ticks
-- after the camera's follow shot). MEASURED: Dolphin sn9 - the ball leaves the hand at sequence tick ~115-118.
M.NO_SHIFT = true
M.KEEP_LOST14 = true -- xd40b14: see M.unshift
-- xd40b18: a sequence's camera animation is scaled about its battler by the battler's SIZE CLASS (FROM CODE 0x801A6EA8:
-- 0x801A711C -> 0x801D42C4; 1 when the head's flags hold 0x20000000; world-placed heads (flag 4) keep 1). Same table as
-- the evolution's (Xd30Evo.sizeScale / colosseum_cam36 evo34: -2 0.5, -1 0.75, 0 1, 1 1.333, 2 2, 3 3.25). Off: XD18SEQSCALE=0.
M.SEQSCALE18 = not (os.getenv and os.getenv("XD18SEQSCALE") == "0")
function M.seqScale(self, s)
  local a = s and s.a
  if not (self and self.f and a and a.archive) then return 1 end
  local E = require("src.xd.Xd30Evo")
  local okK, ev = pcall(E.evoK, self.f)
  local cls = a.info and tonumber(a.info.size)
  if cls == nil then local okC, c = pcall(E.sizeClass, self.f, a.archive); cls = okC and c or 0 end
  local sc = E.sizeScale(okK and ev or nil, cls, s.def and s.def.flags)
  M.stats.seqScale18 = sc
  return sc
end
M.DEDUPE15 = not (os.getenv and os.getenv("XD15DEDUPE") == "0") -- xd40b15: the send-out's OPEN / OUT once (SnagFx1's phases), not again from M.sendOut
M.AURA_KEEP = false -- xd40b6: the plain Shadow aura is not kept on (M.update; Dolphin sn9 / l401a)
function M.unshift(s)
  local W = require("src.colosseum.battle.fx.WzxWalk")
  local st = W.starts(s.def, s.row and s.row.t, true)
  if M.KEEP_LOST14 then -- xd40b14: a record that would END before the clock's 0 (wzx_monsterball_out's 18-joint lightning model, align key 1 = 88 -> -88..0, never shown; Dolphin b224g 596..622 shows it as the POKeMON lands) keeps the shifted starts
    for i, r in ipairs(s.def.recs) do local l = W.length(r); if l > 0 and st[i] + l <= 0 then M.stats.keptShift14 = (M.stats.keptShift14 or 0) + 1; return end end
  end
  local len = 0
  for i, r in ipairs(s.def.recs) do local e = st[i] + W.length(r); if e > len then len = e end end
  local mt = 0
  if s.row and s.row.t then for k = 0, 15 do local v = s.row.t[k] or 0; if v > mt then mt = v end end end
  s.starts, s.len = st, math.max(len, mt)
  M.stats.unshifted = (M.stats.unshifted or 0) + 1
end
function M.rowsDoc(f)
  local D = M.camDoc(f)
  if not (D and M.WORD_TICKS and M.WORD_TICKS ~= 1) then return D end
  if f._xd40rows == nil then
    local pkx = {}
    for nm, rows in pairs(D.pkx or {}) do
      local o = {}
      for k, r in pairs(rows) do
        if type(r) == "table" and type(r.t) == "table" then
          local c = {}
          for kk, v in pairs(r) do c[kk] = v end
          local t = {}
          for kk, v in pairs(r.t) do t[kk] = type(v) == "number" and v * M.WORD_TICKS or v end
          c.t = t
          o[k] = c
        else o[k] = r end
      end
      pkx[nm] = o
    end
    f._xd40rows = setmetatable({ pkx = pkx }, { __index = D })
  end
  return f._xd40rows
end

local startSeq -- (below)

-- ---- hooks into the shared players (installed once; they act only on XD data) --------------------------
function M.install()
  if M._installed then return end
  M._installed = true
  -- the Colosseum effect players (sequences, particles, colours, shakes, faint / snag sequences, the hit
  -- gate): the field runtime installs them for Colosseum (field/FieldScripts); XD's field does not
  pcall(function() require("src.colosseum.battle.fx.Fx1").install() end)
  pcall(function() require("src.xd.Xd37Fx").install() end) -- xd37b: XD's generator scale (size class), the snag throw's clip
  pcall(function() require("src.xd.Xd18Battle").install() end) -- xd40b5: the 3.2 banks' PICTURES (Xd18Battle's SeqPlayer1.image hook) were installed only by a battle's attach - the chamber / ceremony / evolution (Xd17Battle.install alone) ran the particles with no images: nothing drawn
  pcall(function() require("src.xd.Xd49Idle").install() end) -- xd49s: XD's idle camera (0x801A5BA8 / 0x801A5CD0) in the command phase; installed first = innermost, every other camera wrapper wins
  pcall(function() require("src.xd.Xd40Bfx").install() end) -- xd40b: the stage turned to XD's axes, the snag's HUD / steps, the tutorial snag
  pcall(function() require("src.xd.Xd60Catch").install() end) -- xdcatch1: world snag steps' ball turned with the world camera (not sideways); a wild catch's land hides the POKeMON (camera no longer inside it)
  pcall(function() require("src.xd.Xd40Cam").install() end) -- xd40b7: XD's code-built attack / damage shot (0x801A6EA8) for sequences with no camera (needs cam36 `xd40`)
  pcall(function() require("src.xd.Xd40Open").install() end) -- xd40b19: the send-out OPEN on the throwing trainer (Dolphin RAM), its shot's box centre + player-side mirror (0x801A6EA8)
  pcall(function() require("src.xd.Xd40Strip").install() end) -- xd40b8: type-6 particles drawn as ribbons (PSYCHIC's rings)
  pcall(function() require("src.xd.Xd40Mesh30").install() end) -- xd40b30: type-2 mesh rows ('rp' blocks: HYPER BEAM's beam)
  pcall(function() require("src.xd.Xd61Throw").install() end) -- xdthrow2: the throw's ball held in the trainer's hand (the locator's JObj reference) until the release
  local P = SP()
  P.xdRows = function(f) return M.rowsDoc(f) end -- xd40b5: the timing words in ticks (M.WORD_TICKS)
  do local oNew = P.new; P.new = function(app, ...) local s = oNew(app, ...); if s and app and app.xd17 and M.NO_SHIFT then pcall(M.unshift, s) end; return s end end -- xd40b5
  pcall(function() require("src.xd.Xd56Timing").install() end) -- xdaud4: a move's sequences re-timed from Dolphin's sound log (half-tick words, the end-marker gate, the damage shift)
  pcall(function() require("src.xd.XdMoves1").install() end) -- xdmoves1: the Shadow moves' sequence row = move row +0x34 (move - 1; FROM DATA), XDMOVES1ROW=0 = old
  pcall(function() require("src.colosseum.battle.Effects3").installXd() end) -- xdrules1: the rules Colosseum's field installs (Turns2, Weather1's rules, TRANSFORM) + the not-ported status moves (battle/Effects3); a failed move plays no animation
  P.xdBank = function(app, s, i, r, src, groups)
    local W = require("src.colosseum.battle.fx.WzxWalk")
    local ok18, done18 = pcall(require("src.xd.Xd18Battle").bank, app, s, i, r, src, groups) -- xd18: the real 3.2 particles / GPT1 banks on Ps35
    if ok18 and done18 ~= nil then return end -- xd18
    if not ok18 then M.lastError = tostring(done18) end -- xd18
    local sys = require("src.xd.Xd17Bank").new(groups, r, W.length(r))
    if sys:generator(r.gen or 0) then
      s.systems[#s.systems + 1] = { sys = sys, groups = groups, r = r, done = 0, t0 = s.starts[i] }
      M.stats.banks = M.stats.banks + 1
      P.stats.gens = (P.stats.gens or 0) + 1
    end
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext, oCamera, oUpdate = BA.next, BA.camera, BA.update
  function BA:next(...)
    local r = oNext(self, ...)
    if self.xd17 and self.cur then
      local ok, err = pcall(M.onEvent, self, self.cur)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    if self.xd17 then
      local ok, err = pcall(M.update, self, dt)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  function BA:camera(vw, vh, ...)
    if self.xd17 and not M.OFF then
      local ok, proj, view = pcall(M.view, self, vw, vh)
      if ok and proj then return proj, view end
      if not ok then M.lastError = tostring(proj) end
    end
    return oCamera(self, vw, vh, ...)
  end
end

function M.attach(self)
  M.install()
  self.xd17 = { cam = nil, shake = 0, pending = {}, ui = { s = 1, ox = 0, oy = 0 } }
  -- the stage's fly-over (wzx_colo_intro_<arena>: the battle-event rows 137..143 / 318..320) on the
  -- stage's own place (RECONSTRUCTED: which battles play it is not traced - here every battle on a stage
  -- whose archive names the arena)
  local arena = tostring(self.stageName or ""):match("^%u%d_(%a+)_colo")
  if arena then
    local stub = { x = 0, y = 0, z = 0, facing = 0, hidden = true }
    local s = M.startSeq(self, "wzx_colo_intro_" .. arena, stub)
    if s then self.xd17.intro = s; M.stats.intro = M.stats.intro + 1 end
  end
  do local ok18, e18 = pcall(require("src.xd.Xd18Battle").attach, self); if not ok18 then M.lastError = tostring(e18) end end -- xd18: the trainer entry / intro, the catch, win / lose
  return self.xd17
end

-- ---- events ---------------------------------------------------------------------------------------------
function startSeq(self, name, actor, other)
  local D = SP().data(self.f)
  local id = D and D.names and D.names[name]
  if not (id and actor) then return nil end
  local s = SP().new(self, id, actor, other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
  end
  return s
end
M.startSeq = startSeq

local BALLS = { [1] = "masterball", [2] = "hyperball", [3] = "superball", [4] = "monsterball", [5] = "safariball", [6] = "netball",
  [7] = "diveball", [8] = "nestball", [9] = "repeatball", [10] = "timerball", [11] = "gorgeousball", [12] = "puremiyaball" }
function M.ballName(m)
  local b = m and (m.ball or (m.src and m.src.ball))
  return BALLS[tonumber(b) or 4] or "monsterball"
end

-- xd40b14: NO Shadow event at the send-out. FROM CODE: 0x80205C9C (the aura event by kind: 0 -> 0x3A, 1 -> 0x88,
-- 2 -> 0x57, else 0xD9) has 12 direct callers (0x80226350..0x802269D0), all with kind 0 / 1 / 2 - never 0xD9; the
-- send-out plays none of them (Dolphin b224g 561..681: TEDDIURSA orange, the aura only from the "?!" look, 841..).
-- The port's 0xD9 / 0x88 at every Shadow send-out turned TEDDIURSA pink (Tint4 keys). true = the old behaviour.
M.SHADOW_OUT14 = false -- xd40b14
function M.sendOut(self, m, side)
  local a = self.actors[m]
  if not a then return end
  local ball = M.ballName(m)
  local D = SP().data(self.f)
  local open = "wzx_" .. ball .. "_open"
  if not (D and D.names and D.names[open]) then ball = "monsterball"; open = "wzx_monsterball_open" end
  local BA = require("src.colosseum.battle.BattleApp")
  local okS, SF = pcall(require, "src.colosseum.battle.fx.SnagFx1")
  if M.DEDUPE15 and BA._fxSnag1 and okS and not SF.OFF then -- xd40b15: SnagFx1 (the send-out phases: OPEN waited, then OUT, the POKeMON shown at OUT) already plays both sequences; here only the entry motion, when OUT shows the POKeMON
    M.stats.sendOuts = M.stats.sendOuts + 1; M.stats.dedupe15 = (M.stats.dedupe15 or 0) + 1
    self.xd17.pending[#self.xd17.pending + 1] = { at = self.t + 4, mon = m, show15 = true }
    return
  end
  local s = startSeq(self, open, a)
  M.stats.sendOuts = M.stats.sendOuts + 1
  local wait = s and math.min(1.2, (s.len or 30) / 60) or 0
  self.xd17.pending[#self.xd17.pending + 1] = { at = self.t + wait, mon = m, out = "wzx_" .. ball .. "_out" }
end

function M.onEvent(self, e)
  local X = self.xd17
  if e.t == "appear" then
    for _, m in ipairs(self.b.sides[e.side].active) do M.sendOut(self, m, e.side) end
    X.focus = { kind = "appear", side = e.side, t = self.t }
  elseif e.t == "switch" then
    M.sendOut(self, e.mon, e.side)
    X.focus = { kind = "appear", mon = e.mon, t = self.t }
  elseif e.t == "motion" then
    X.focus = { kind = e.motion, mon = e.mon, target = e.targets and e.targets[1], t = self.t }
    if e.motion == "damage" then X.shake = M.SHAKE_T; M.stats.shakes = M.stats.shakes + 1 end
  elseif e.t == "faint" then
    X.focus = { kind = "faint", mon = e.mon, t = self.t }
  elseif e.t == "command" then
    X.focus = { kind = "wide", t = self.t }
  end
end

function M.update(self, dt)
  local X = self.xd17
  X.shake = math.max(0, (X.shake or 0) - dt)
  local keep = {}
  for _, p in ipairs(X.pending) do
    if self.t >= p.at or (p.show15 and self.actors[p.mon] and not self.actors[p.mon].hidden and self.t >= (p.t15 or 0)) then -- xd40b15: show15 = when SnagFx1's OUT shows it (at = a safety net)
      local a = self.actors[p.mon]
      if a then
        if p.out then startSeq(self, p.out, a) end -- xd40b15: (show15 entries have no OUT of their own)
        pcall(function() require("src.xd.Xd40Cam").startOut(self, a) end) -- xd40b16: OUT's code-built shot (0x801A6EA8; Dolphin b224g 586..626)
        -- a Shadow POKeMON's send-out: the battle event 0xD9 (wzx_dark_pokemon_battle02, loaded by 0x80205C9C;
        -- Colosseum's send-out uses its kind 3 = this sequence for a Shadow POKeMON, 0x8022E6F0)
        if M.SHADOW_OUT14 and p.mon.shadowId and not p.mon.purified then M.startSeq(self, "wzx_dark_pokemon_battle02", a); M.stats.shadowOuts = (M.stats.shadowOuts or 0) + 1 end -- xd18: through M (Xd18Battle: Reverse Mode's 0x88)
        -- the ENTRY motion (row 1) as it comes out (RECONSTRUCTED timing)
        local BA = require("src.colosseum.battle.BattleApp")
        if a.info and a.info.mot and a.info.mot[1] then
          BA.MOTION.entry17 = 1
          self:play(a, "entry17")
          M.stats.entries = M.stats.entries + 1
        end
      end
    else keep[#keep + 1] = p end
  end
  X.pending = keep
  -- THE SHADOW AURA (RECONSTRUCTED: which code keeps it on is not traced): a Shadow POKeMON in battle keeps the
  -- battle event 0x25 (wzx_dark_pokemon) running on itself, 0x87 (wzx_hyper_pokemon) while in REVERSE MODE
  -- (Xd7Heart's m.reverse7) - the two sequences front/ShadowAura3 names for the same marks
  -- xd40b6: MEASURED against Dolphin - the plain Shadow aura is NOT kept on: battle 224's TEDDIURSA is orange with no
  -- flames in the command's wide shot (bfx2 frames sn9 1..50) and gets them only from the spot look's event 0xD1 on
  -- (b224i 930..); XD001 (battle 401, l401a) has flames only under the AURA READER line (757), none in its attack or
  -- command shots (820..1450). The aura comes from the events (the spot's 0xD1, the send-out's 0xD9) only. Reverse
  -- Mode's 0x87 (wzx_hyper_pokemon) is still kept on (not filmed).
  X.aura = X.aura or {}
  for side = 1, 2 do
    for _, m in ipairs(self.b and self.b.sides[side] and self.b.sides[side].active or {}) do
      local a = self.actors[m]
      local want = m.shadowId and not m.purified and (m.hp or 1) > 0 and a and not a.hidden and (a.fade or 1) >= 1
        and (m.reverse7 and "wzx_hyper_pokemon" or (M.AURA_KEEP and "wzx_dark_pokemon")) or nil -- xd40b6: the plain aura no longer kept on (M.AURA_KEEP)
      local cur = X.aura[m]
      local live = false
      if cur then for _, sq in ipairs(self.fx1seqs or {}) do if sq == cur.s then live = true end end end
      if want and (not live or cur.name ~= want) then
        local sq = startSeq(self, want, a)
        X.aura[m] = sq and { s = sq, name = want } or nil
        if sq then M.stats.auras = (M.stats.auras or 0) + 1; if want == "wzx_hyper_pokemon" then M.stats.reverseAuras = (M.stats.reverseAuras or 0) + 1 end end
      end
    end
  end
end

-- ---- the camera -------------------------------------------------------------------------------------------
local function pos(self, m)
  local a = m and self.actors[m]
  if not a then return nil end
  return a.x or 0, (a.y or 0), a.z or 0, a
end

-- the camera animation of a live sequence (the latest one that has one)
function M.seqCam(self)
  local D = M.camDoc(self.f)
  if not D then return nil end
  for k = #(self.fx1seqs or {}), 1, -1 do
    local s = self.fx1seqs[k]
    local h = D.seqs and D.seqs[s.id]
    if h and h.cam and s.a then
      local frame = (self.t - s.t0) * (s.camRate40 or M.ANIM_RATE) -- xd40b: the snag sequences' cameras at 1 frame a tick (Xd40Bfx.stepTiming)
      if frame <= (h.cam.frames or 0) then return h.cam, frame, s end
      if s.camRate40 or (M.HOLD40 and (self.t - s.t0) * 60 < (s.waitLen or s.len or 0)) then return h.cam, h.cam.frames or 0, s end -- xd40b4: + every sequence's shot holds its last frame until the sequence's wait ends (Dolphin mvA f226..f250) -- xd40b: a snag step's shot holds its last frame while its sequence is held (Dolphin sn9: the ball shot stays between the shakes)
    end
  end
  return nil
end

local function rotY(x, z, yaw) local c, s = math.cos(yaw), math.sin(yaw); return x * c + z * s, -x * s + z * c end

function M.target(self)
  local BA = require("src.colosseum.battle.BattleApp")
  local X = self.xd17
  local cam, frame, s = M.seqCam(self)
  if cam then
    local EC = require("src.colosseum.EventCamera")
    local ex, ey, ez, ax, ay, az, fov = EC.at(cam, frame)
    local a = s.a
    local yaw = math.rad(a.facing or 0)
    local bx, bz = a.x or 0, a.z or 0
    -- xd18: Colosseum's axis rules (battle/fx/CamAxes3, FROM CODE there; RECONSTRUCTED for XD's 0x801A6EA8 path):
    -- a WORLD-placed animation (the sequence head's flag 4: the snag land / shake / miss, the weather "_all", the
    -- colosseum intros) is the game's world turned by R = RotY(-90) at the origin; a battler-placed one turns with
    -- its battler; the far side's mirror (handler +0x76 = -1) is set only with Colosseum's battle-mode flag (FORMATS
    -- round 38), so a story battle mirrors nothing (M.MIRROR_FAR = true would mirror the foe's across port x)
    local CA = require("src.colosseum.battle.fx.CamAxes3")
    local world = math.floor(((s.def and s.def.flags) or 0) / 4) % 2 == 1
    local mir = 1
    if world then yaw, bx, bz = CA.R_YAW, 0, 0; M.stats.worldCams = (M.stats.worldCams or 0) + 1
      do local ok40, y40 = pcall(require("src.xd.Xd40Bfx").worldYaw); if ok40 and y40 then yaw = y40 end end -- xd40b: XD's world -> port turn is RotY(+90) (the stage's, Xd39Krane's), not Colosseum's -90
      do local ok37, wx, wz = pcall(require("src.xd.Xd37Fx").worldAt, self, s); if ok37 and wx then bx, bz = wx, wz end end -- xd37b: the snag steps' world shots on the ball (it lands at the POKeMON here)
    elseif M.MIRROR_FAR and (a.z or 0) < 0 then mir = -1; M.stats.mirrorCams = (M.stats.mirrorCams or 0) + 1 end
    if not world and M.SEQSCALE18 then -- xd40b18: FROM CODE 0x801A711C: a battler-placed camera animation is scaled by 0x801D42C4 (the size class) unless the head's flags hold 0x20000000; world shots (flag 4) keep 1 (0x801A70B8)
      local sc = M.seqScale(self, s)
      if sc ~= 1 then ex, ey, ez, ax, ay, az = ex * sc, ey * sc, ez * sc, ax * sc, ay * sc, az * sc end
    end
    local e1, e3 = rotY(ex, ez, yaw)
    local a1, a3 = rotY(ax, az, yaw)
    e1, a1 = e1 * mir, a1 * mir -- xd18
    if not world then -- xd40b19: FROM CODE 0x801A6EA8 + Dolphin RAM: the send-out OPEN's base += box centre (flag 0x4000), player-side x mirror (Xd40Open)
      local okO, ox, oy, oz, m19 = pcall(function() return require("src.xd.Xd40Open").camAdjust(self, s) end)
      if okO and ox then e1, a1 = e1 * m19 + ox, a1 * m19 + ox; e3, a3 = e3 + oz, a3 + oz; ey, ay = ey + oy, ay + oy end
    end
    M.stats.camAnims = M.stats.camAnims + 1
    return { bx + e1, (world and 0 or (a.y or 0)) + ey, bz + e3 }, { bx + a1, (world and 0 or (a.y or 0)) + ay, bz + a3 }, fov, true
  end
  local c = BA.CAM
  local f = X.focus or { kind = "wide" }
  local age = self.t - (f.t or 0)
  if self.t < 3.2 and f.kind ~= "motion" then
    local t = math.min(1, self.t / 3.2)
    t = t * t * (3 - 2 * t)
    local ls = self.fx4layout and self.fx4layout.s or 1 -- xd35: ends on the scaled wide shot
    return { lerp(0, c.eye[1] * ls, t), lerp(70, c.eye[2] * ls, t), lerp(-150, c.eye[3] * ls, t) }, { lerp(0, c.at[1] * ls, t), lerp(10, c.at[2] * ls, t), lerp(-40, c.at[3] * ls, t) }, c.fov
  end
  -- distances scale with the framed battler's height (its model box: FieldActor.height, 17 when unknown)
  local function k(a) return math.max(0.45, math.min(2.2, ((a and a.height) or 17) / 20)) end
  if (f.kind == "attack" or f.kind == "special") and f.mon then
    local x, y, z, a = pos(self, f.mon)
    local tx, ty, tz, ta = pos(self, f.target)
    if x then
      tx, tz = tx or -x, tz or -z
      local dx, dz = tx - x, tz - z
      local d = math.sqrt(dx * dx + dz * dz); if d < 1 then d = 1 end
      dx, dz = dx / d, dz / d
      local s = math.max(k(a), k(ta))
      -- beside and behind the attacker, the target in view (the trainers stand further back)
      return { x - dx * 30 * s - dz * 46 * s, 22 * s, z - dz * 30 * s + dx * 46 * s }, { x + dx * d * 0.5, 9 * s, z + dz * d * 0.5 }, 40
    end
  elseif (f.kind == "damage" or f.kind == "faint") and f.mon then
    local x, y, z, a = pos(self, f.mon)
    if x then
      local sg = (z >= 0) and 1 or -1
      local s = k(a)
      return { x + 30 * s * sg, 16 * s, z - 44 * s * sg }, { x, 9 * s, z }, 36
    end
  elseif f.kind == "appear" then
    local m = f.mon or (f.side and self.b.sides[f.side].active[1])
    local x, y, z, a = pos(self, m)
    if x then
      local sg = (z >= 0) and 1 or -1
      local s = k(a)
      return { x - 26 * s * sg, 18 * s, z - 52 * s * sg }, { x, 10 * s, z }, 36
    end
  end
  local sway = math.sin(self.t * 0.25) * 6
  do local ls = self.fx4layout and self.fx4layout.s or 1; if ls ~= 1 then return { (c.eye[1] + sway) * ls, c.eye[2] * ls, c.eye[3] * ls }, { c.at[1] * ls, c.at[2] * ls, c.at[3] * ls }, c.fov end end -- xd35: the wide shot scales with XD's layout spacing (Layout4.XD: real size classes from cache 27 spread the battlers; this framing is the port's, the game's idle camera is not ported)
  return { c.eye[1] + sway, c.eye[2], c.eye[3] }, c.at, c.fov
end

function M.view(self, vw, vh)
  local X = self.xd17
  local eye, at, fov, cut = M.target(self)
  local k = cut and 1 or (1 - math.exp(-M.EASE * math.min(0.1, love and love.timer and love.timer.getDelta() or 1 / 60)))
  if not X.eye or cut then
    X.eye, X.at, X.fov = { eye[1], eye[2], eye[3] }, { at[1], at[2], at[3] }, fov
  else
    for j = 1, 3 do X.eye[j] = lerp(X.eye[j], eye[j], k); X.at[j] = lerp(X.at[j], at[j], k) end
    X.fov = lerp(X.fov or fov, fov, k)
  end
  local e, t = X.eye, X.at
  if (X.shake or 0) > 0 then
    local amp = M.SHAKE * (X.shake / M.SHAKE_T)
    local w = self.t * 60
    e = { e[1] + math.sin(w * 1.7) * amp, e[2] + math.sin(w * 2.3) * amp * 0.6, e[3] }
    t = { t[1] + math.sin(w * 1.7) * amp, t[2] + math.sin(w * 2.3) * amp * 0.6, t[3] }
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local view = MM.lookAt(e[1], e[2], e[3], t[1], t[2], t[3])
  return MM.mul4(MM.perspective(math.rad(X.fov or 40), vw / vh, X.near39 or M.NEAR68, 4000), view), view -- xd39o: Xd39Krane's close-up sets a nearer plane while it runs; xdcatch8: M.NEAR68
end

return M
