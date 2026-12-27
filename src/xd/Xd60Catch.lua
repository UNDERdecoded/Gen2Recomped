-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CATCH-1 (-- xdcatch1): the snag / catch sequence against Dolphin (kit scratch_claude/xd/catch1;
-- Dolphin frames xd/bfx1 sn9 = battle 224's snag). Installed by Xd17Battle.install (one tagged line). XD battles only
-- (app.xd17); Colosseum's paths untouched. Every rule has an env switch (=0 = before).
--
-- 1. WORLD60 - THE BALL SIDEWAYS (user: "the POKe BALL looks sideways when the POKeMON is in it"). The snag steps'
--    LAND / SHAKE / MISS sequences (wzx_snatch_ball_land_* / _shake_* / _miss_*, head flag 4) are WORLD-placed: FROM
--    CODE 0x801A704C (the sequence camera, 0x801A6EA8) - flag 4 zeroes the handler's position and turn, so the camera
--    keys are in the game's world axes (the port draws them turned by Xd40Bfx.worldYaw = +90, Xd17Battle.target). Their
--    ball path (record flags 4) and the ball riding it were placed by SeqPlayer1 turned with the BATTLER (the foe's
--    facing 0), a quarter turn from the camera: the shot looked at the ball's side (band diagonal, no button), where
--    Dolphin sn9 348..444 shows the button to the lens. Now a world sequence's paths / models / generators are turned
--    with the camera's world turn. RECONSTRUCTED: that the models share the camera's world frame (the model placer
--    0x801DB624 is not traced); confirmed by eye on Dolphin sn9 364 (sheet out/b60_ball_sbs.jpg).
-- 2. WILDHIDE60 - INSIDE THE POKeMON's BODY (user: "sometimes inside its body when the ball hits it"). A wild
--    (POKe SPOT) catch's LAND (wzx_yasei_ball_land_*, battler-placed, head flag 0x20000000 = not size-scaled) films the
--    ball from 5 .. 10 units in front of the battler's feet at 0.6 .. 1.1 units up (FROM DATA: its camera keys), and
--    its ball path falls from (0, 7.5, 7.9) onto the battler's own spot (0, 0.5, 0) - so the game cannot be drawing
--    the POKeMON then (any POKeMON taller than a unit would fill the lens). The port hid it only AFTER the land step
--    (Xd18Battle.steps hideAfter): a SNORLAX filled the screen (run w1 c0066..c0090). Now hidden as the land starts,
--    the wild twin of the snag's snatch hide (Xd40Bfx stepTiming). RECONSTRUCTED: the hide's tick (the game's absorb
--    is code; no Dolphin wild-catch dump yet).

-- 3. ORDER61 (XD-CATCH-2, -- xdcatch2) - THE WILD BALL FLIGHT + ABSORB. FROM CODE: the ball row getters 0x8015EBD4..
--    0x8015EEAC (one per field, +0x3C .. +0x04); the throw 0x801FD478 (battle kind 0x801F7898 = 0x0C / 0x0D: the row's
--    +0x14 THROW on the trainer, shot byte 1 = the code-built shot; else the snag's +0x18 ATTACK); the catch steps
--    0x80206014: when 0x801F7810 = 0 (wild) the row's +0x38 / +0x3C / +0x30 / +0x34 take the snag's SNATCHED / POKE OUT
--    / LAND / SHAKE slots (MISS = 0). Mode 1 plays, each with shot byte 1 and waited to its end: +0x38 first, then (when
--    the shake event is set) +0x30 LAND and min(3, checks) x +0x34 SHAKE; mode 2 (a break-out) +0x3C POKE OUT; a catch
--    (checks >= 4) goes on to 0x80203EBC with no further sequence. So +0x38 (wzx_yasei_get_monster: the ball path from
--    49.6 units out onto the POKeMON, a camera from the thrower's side zooming 30 -> 13, the x669 burst, the show /
--    hide records) is the wild ball's FLIGHT and ABSORB, played straight after the throw - the port (Xd18Battle.steps,
--    its "wGet") played it LAST, after the shakes, so a wild catch had no flight and the ball appeared at the land.
--    Battle kind 0x0D drops the LAND / SHAKE steps (r28 = 0; not ported: the port has no kind 0x0D battle).
local M = { ON = true, stats = { worldTurns = 0, wildHides = 0, wildOrders = 0 } }
local function env(k) return os.getenv and os.getenv(k) end
M.WORLD60 = env("XDCATCH1_WORLD") ~= "0"
M.WILDHIDE60 = env("XDCATCH1_HIDE") ~= "0"
M.ORDER61 = env("XDCATCH2_ORDER") ~= "0" -- xdcatch2
-- 4. BOXC61 (-- xdcatch2) - HEAD FLAG 0x4000: THE CAMERA ON THE MODEL's BOX CENTRE. FROM CODE 0x801A6EA8 at 0x801A7134:
--    when the sequence head's flags hold 0x4000, the shot's origin (the handler's position, vtable +0x10 -> sp+0x68) gets
--    + 0.5 x (box min + box max) (0x801A14E8 on the model's bound box 0x800F7AA4, flags 1, 1, 0, 0: turned / scaled, no
--    translation; 0.5 = r2 - 0x5A20) before the camera keys are added. wzx_yasei_get_monster (0x4848) frames a flying
--    GLIGAR's body (Dolphin wc9 284..344: GLIGAR mid-frame, the ball coming in at its height); the port aimed at its feet
--    (the body above the frame). Snag / catch steps only here (wzx_snatch_snatch / wzx_yasei_get_*: the steps that hold
--    0x4000); other XD sequences are XD-BFX's. RECONSTRUCTED: the static model box (field record bmin / bmax) stands for
--    the game's per-frame box (bound flag 0x8 picks an animated box by frame).
M.BOXC61 = env("XDCATCH2_BOXC") ~= "0"
function M.boxCentre(a) -- the actor's model box centre, turned with its facing (x, y, z offsets from its root)
  local rec = a and a.m and a.m.rec
  if not (rec and rec.bmin and rec.bmax) then return nil end
  local cx, cy, cz = (rec.bmin[1] + rec.bmax[1]) * 0.5, (rec.bmin[2] + rec.bmax[2]) * 0.5, (rec.bmin[3] + rec.bmax[3]) * 0.5
  local y = math.rad(a.facing or 0)
  local c, s = math.cos(y), math.sin(y)
  return cx * c + cz * s, cy, -cx * s + cz * c
end
-- 5. WAIT61 (-- xdcatch2) - A WILD STEP LASTS TO ITS END MARKER. 0x80206014 waits each wild step on 0x801D0230 (the
--    handle's +0x14 set and +0x17 clear); Colosseum's twin (0x801DA94C, fx/Fx8 / Snag9) ends a sequence at its first
--    type-1 timer. The port ended the wild steps at their last record (s.len): the get 109 ticks vs its marker 130
--    (rec 7, 130 ticks); MEASURED Dolphin wc9: the get shot runs dumped frames ~282..~346 = ~128 ticks. RECONSTRUCTED
--    for XD (the +0x17 setter not traced). wzx_yasei_* only.
M.WAIT61 = env("XDCATCH2_WAIT") ~= "0"
function M.wait61(app, s)
  s.wait61 = true
  if not tostring(s.def.name or ""):find("^wzx_yasei_") then return end
  local w = require("src.colosseum.battle.fx.Fx8").waitLen(app.f, s)
  if w and w > 0 then s.waitLen = w; M.stats.waits = (M.stats.waits or 0) + 1 end
end
-- 6. JOINT16_61 (-- xdcatch2) - a box step's records on joint 0x10 (the get's ball path #1 / #8, the snatch's) sit on
--    the same box centre the camera aims at (SeqPlayer1 put joint 0x10 at the root + 12, P.HEIGHT). MEASURED Dolphin wc9
--    300..344: the ball meets GLIGAR at the frame's centre and the fov-13 close-up is on the glowing ball there.
--    RECONSTRUCTED (joint 0x10's meaning in the record placer is not traced). And the get's ball (the model riding the
--    path) stays to the step's end marker (Dolphin 336..346: the closed ball glowing in the close-up; the port dropped
--    it at the path's last key).
M.JOINT16_61 = env("XDCATCH2_J16") ~= "0"
-- 7. SHOW61 (-- xdcatch2) - THE POKE OUT EMERGE TICK. The port showed the POKeMON as a POKE OUT step began (showAt);
--    the step's own type-6 "small 3" record shows it (Place2: s.a.hidden = false) - FROM DATA its start:
--    wzx_yasei_poke_out_monster #2 at 15 ticks. MEASURED Dolphin wc9: the shot cuts at ~432, the ball sparkles at ~440
--    (16 ticks), GLIGAR shows white in the burst from ~452 and is normal by ~476 (#1's target-2 colour: white 60 frames,
--    then 15 to normal). XD-CATCH-1's "colour command at cmdTime 155 = the emerge tick" was a misreading: cmdTime is the
--    command's whole length (= the sum of its keys' frames in all six snag / catch colour commands: 200 = 120 + 80,
--    155 = 40 + 15 + 100, 75 = 60 + 15, 140 = 80 + 60). Fallback: still hidden when the next event starts -> shown.
M.SHOW61 = env("XDCATCH2_SHOW") ~= "0"
--    Place2 runs the type-6 records only for sequences with its fx2 placement data (Colosseum's import; XD's snag /
--    catch sequences have none - the get's "hide" #9 and the POKE OUT's "show" #2 never ran: run c2e show61Fallback),
--    so a snag / catch step's type-6 small 2 / 3 (hide / show the battler: Place2's codes) run here as they start.
function M.smalls61(s)
  local nm = tostring(s.def.name or "")
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_")) or not s.started then return end
  s.small61 = s.small61 or {}
  for i, r in ipairs(s.def.recs) do
    if r.type == 6 and s.started[i] and not s.small61[i] and not (s.fx2done6 and s.fx2done6[i]) then
      s.small61[i] = true
      if r.small == 2 then s.a.hidden = true; M.stats.smallHides = (M.stats.smallHides or 0) + 1
      elseif r.small == 3 then s.a.hidden = false; s.a.fade = 1; M.stats.smallShows = (M.stats.smallShows or 0) + 1 end
    end
  end
end
-- 8. SHOT62 (XD-CATCH-3, -- xdcatch3) - THE CODE-BUILT SHOT ON THE WILD THROW AND THE POKE OUT. FROM CODE: the throw
--    0x801FD478 and the POKE OUT (0x80206014 mode 2: 0x80206304 li r5 4 -> 0x801D2358, then li r4 1 -> 0x801D06E8)
--    start their sequence with the shot byte set; 0x801D06E8 -> 0x801D0F98 runs 0x801A6EA8 when it is (Xd40Cam OUT16's
--    trace), and wzx_throw_monster (head 0x440) / wzx_yasei_poke_out_* (0x40202868) have NO camera of their own - so
--    both get XD's code-built battle shot (Xd40Cam.start: the trainer's close pan for the throw, mode 6 + 0x80; the
--    POKeMON's low shot for the POKE OUT, mode 3 + 0x100). The port kept the wide idle camera for both. MEASURED:
--    Dolphin wc9 258..282 a low side shot of MICHAEL throwing, 430..510 a low shot on the ground where GLIGAR comes out.
--    The shot's random rolls keep the shared random stream (as Xd40Cam.startOut).
M.SHOT62 = env("XDCATCH3_SHOT") ~= "0"
M.SHOT62_STEPS = { throw = true, wPokeOut = true }
-- 9. MSG62 (-- xdcatch3) - "Aww! It appeared to be caught!" WITH THE POKE OUT. FROM CODE 0x802062E8..0x8020631C: mode 2
--    starts the POKE OUT and returns at once (b 0x802067AC) - no 0x801D0230 wait loop, unlike every mode-1 step - so
--    the battle goes on to its line while the POKeMON comes out. MEASURED Dolphin wc9: the line and the shot cut come
--    in the same frame (430), the sparkle at ~440 and GLIGAR out by ~484 under the line, which closes ~508. The port
--    waited the POKE OUT to its end and only then typed the line. Now a POKE OUT step (wild and snag) is done as it
--    starts, and the line after it stays up until the POKE OUT has played to its end marker (RECONSTRUCTED: the line's
--    hold; the game's message box timing is not traced). The snag's held ball models go when the POKE OUT ends (Snag9).
M.MSG62 = env("XDCATCH3_MSG") ~= "0"
-- 10. LINE62 (-- xdcatch3) - A WILD CATCH's LINES. FROM CODE 0x802197B0..0x80219810 (after the POKE OUT's mode 2): battle
--    kind 0x0C / 0x0D (wild) takes its line from the table 0x802F905C by checks passed = { 20444, 20474, 20475, 20447 }
--    ("No! It broke free of the BALL!", "Aww! It appeared to be caught!", "Aargh! Almost had it!", "Shoot! ..."), a snag
--    from 0x802F9048 = { 20444, 20445, 20446, 20447 }; caught: 20473 (wild, 0x80219744) / 20448 (snag, 0x8021975C).
--    The port showed the snag's lines on a wild catch ("Oh, no! That one looked like it was securely snagged!" where
--    Dolphin wc9 430 shows "Aww! It appeared to be caught!"). Raw XD ids (XdBattle's fight table passes them through).
M.LINE62 = env("XDCATCH3_LINE") ~= "0"
M.WILD_LINES = { 20444, 20474, 20475, 20447 }
M.WILD_GOTCHA = 20473
function M.wildLines(ev, n0, text) -- (pure) rewrite a wild catch's shake / caught lines in ev[n0+1 ..]
  local n = 0
  for i = (n0 or 0) + 1, #ev do
    local e = ev[i]
    if e.t == "msg" then
      for k, id in ipairs(text.ALMOST or {}) do if e.id == id then e.id = M.WILD_LINES[k]; n = n + 1; break end end
      if text.GOTCHA and e.id == text.GOTCHA then e.id = M.WILD_GOTCHA; n = n + 1 end
    end
  end
  return n
end
-- 11. GOTBOX62 (-- xdcatch3; coordinator's item) - THE FOE's HP BOX AFTER "Gotcha!". MEASURED Dolphin bfx1 sn9 (battle
--    224's snag): the target's box stays through the whole "Gotcha! TEDDIURSA was caught!" line (459 .. 586) and goes in
--    the same frame as the line (588 / 590: box and line luminance drop together, the cut to the end scene). The port
--    kept the box (Xd26Hud's snag rule: the target's box stays while snag40) through the lines after it ("sent to the
--    PC STORAGE", XdRun's pcLine; sheet xd/xdrun1/shots/sheet_xdrun3_r3c.jpg). Now the caught POKeMON's box is not
--    drawn once its Gotcha line (snag 30495 -> 20448, wild 20473) is done, until the next command. RECONSTRUCTED: the
--    hide's code (0x80237188 after the line, 0x8021977C..) is not traced; the wild catch is assumed to match the snag.
M.GOTBOX62 = env("XDCATCH3_GOTBOX") ~= "0"
-- xdcatch12: GOTBOX72 - MEASURED Dolphin wc12 (wild GLIGAR caught, POKe SPOT): the foe's box stays through the Gotcha line
-- (505 .. 639) and the nickname prompt (640 .. 760+); GOTBOX62's hide is the snag's (sn9) only. XDCATCH12_GOTBOX=0 = before.
M.GOTBOX72 = env("XDCATCH12_GOTBOX") ~= "0"
function M.isGotchaLine(e, text)
  if not (e and e.t == "msg") then return false end
  return e.id == (text and text.GOTCHA) or e.id == M.WILD_GOTCHA or e.id == 20448
end
-- 12. GROW64 (XD-CATCH-4, -- xdcatch4) - THE POKeMON GROWS OUT OF THE BALL. FROM DATA: the POKE OUT sequences
--    (wzx_yasei_poke_out_* #9, wzx_snatch_poke_out #8) hold a type-2 PATH record with no model on role 6 (Place2:
--    position + scale) whose joint-2 matrices are the battler's scale: 0 to path frame ~20, 0.30 at 24, 0.70 at 27,
--    1 from ~31 (74 frames). The port never read it: the POKeMON showed full size at the type-6 "show" (15 ticks).
--    At the path clock's 0.5 frame a tick (SeqPlayer1; Xd40Bfx RATE17) it is a speck until ~42 ticks and full at ~62.
--    MEASURED Dolphin wc9: POKE OUT from 430, GLIGAR first seen tiny in the burst at 454-456 (48-52 ticks), full size
--    by ~462 (64 ticks). The scale is the matrix's column length (uniform), about the battler's root (translation 0).
--    RECONSTRUCTED: role 6 = the sequence's own battler (Place2's codes; 0x801D8E48's role table not traced). Snag /
--    catch sequences only (the send-out / recall wzx_*ball_out / _in rows carry the same kind of record: not changed).
M.GROW64 = env("XDCATCH4_GROW") ~= "0"
function M.pathScale(p, fr) -- (pure) the uniform scale of path p at frame fr (0-based, clamped)
  if not (p and p.m and p.frames) then return nil end
  fr = math.max(0, math.min(p.frames - 1, math.floor(fr)))
  local m, b = p.m, fr * 12
  if not m[b + 9] then return nil end
  return math.sqrt(m[b + 1] ^ 2 + m[b + 5] ^ 2 + m[b + 9] ^ 2)
end
function M.growRec(def) -- (pure) the first role-6 path record of a snag / catch sequence, and its index
  local nm = tostring(def and def.name or "")
  local ball18 = M.GROW18 and M.isBallGrow18(nm) -- xdcatch18: + the send-out OUT / recall IN rows
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_") or ball18) then return nil end
  for i, r in ipairs(def.recs or {}) do
    if r.type == 2 and r.path and not r.model and (r.role == 6 or (r.role == 7 and not ball18)) then return r, i end
  end
  return nil
end
-- xdcatch18: GROW18 (XDCATCH18_GROW=0 off) - THE SEND-OUT / RECALL SCALE. FROM DATA (kit tools18/recs18.lua, cache v35):
--   wzx_monsterball_out #4 = a type-2 role-6 path, no model, anchored on #1 (start 0 with #1): scale 0 at frame 0, .30 at 4,
--   .57 at 6, .82 at 8, 1 from ~11 (44 frames) - the POKeMON grows out of the burst over ~22 ticks at 0.5 frame/tick;
--   every wzx_*ball_in (recall) #N role 6 (49 frames): 1 to frame 28, .5 at 34, 0 from 40 (shrinks ~56..80 ticks);
--   wzx_monsterball_downin #12 likewise. Before this the port showed the POKeMON full size at OUT's start.
M.GROW18 = env("XDCATCH18_GROW") ~= "0"
function M.isBallGrow18(nm) -- (pure)
  nm = tostring(nm or "")
  return nm:find("^wzx_%w+ball_out$") ~= nil or nm:find("^wzx_%w+ball_in$") ~= nil or nm:find("^wzx_%w+ball_downin$") ~= nil
end
function M.grow64(app, s, alive)
  local a = s and s.a
  if not a then return end
  local r, i = M.growRec(s.def)
  if not r then return end
  local k
  if alive ~= false then
    local clock = (app.t - (s.t0 or app.t)) * 60
    local t0 = s.starts and s.starts[i] or 0
    if clock >= t0 then k = M.pathScale(r.path, (clock - t0) * (s.pathRate40 or 0.5)) end
  end
  if k and k < 0.999 then
    a.grow64 = k
    a.grow64c = nil
    if r.role == 7 and r.joint == 0x10 then -- the get's shrink (#8): about the model box centre (JOINT16_61 / BOXC61)
      local dx, dy, dz = M.boxCentre(a)
      if dx then a.grow64c = { dx * (1 - k), dy * (1 - k), dz * (1 - k) } end
    end
    if not a._x64world then
      a._x64world = true
      local ow = a.world
      a.world = function(self) local w0 = ow(self); local q = self.grow64; if not q then return w0 end
        local c = self.grow64c or { 0, 0, 0 }
        return { w0[1] * q, w0[2] * q, w0[3] * q, w0[4] + c[1], w0[5] * q, w0[6] * q, w0[7] * q, w0[8] + c[2], w0[9] * q, w0[10] * q, w0[11] * q, w0[12] + c[3], 0, 0, 0, 1 } end
    end
    M.stats.grows64 = (M.stats.grows64 or 0) + 1
  else
    a.grow64 = nil -- full size (or the sequence is over)
  end
end
-- 13. PTCL65 (XD-CATCH-5, -- xdcatch5) - THE GET's GLASS BUBBLE ABOVE THE BALL. The get close-up (Dolphin wc9 336..346:
--    a big glass bubble with the closed ball inside it) is the x669 generator #2 (flags 1, anchor 1 = it rides the ball
--    path #1, joint 0x10); the ball you see is #4 (a 0.9-unit POKe BALL sphere, kit tools5/cmdl.py), riding the same
--    path. XD-CATCH-4 guessed the reverse. Both ride path #1, but the particle's anchor went through Xd40Bfx.pathPoint
--    with the anchorOf Xd40Bfx captured at ITS install (SeqPlayer1's: joint 0x10 = root + 12, P.HEIGHT), the ball's
--    through JOINT16_61's box centre (GLIGAR 7.0): the bubble drew ~5 units above the ball. Now a box step's particle
--    riding a joint-0x10 path takes the path point on the same box centre. Joint 0x10's meaning stays RECONSTRUCTED
--    (JOINT16_61); that bubble and ball share one point is FROM DATA (both anchor record 1).
M.PTCL65 = env("XDCATCH5_PTCL") ~= "0"
--    FOUND (xdcatch5, not changed) - THE POKE OUT's SHOT "2.5x TOO FAR": the code-built shot (Xd40Cam, kind 1 m 0x103 in
--    run c5a) framed GLIGAR's posed JOINT box 0 .. 15.8 (fov 68, aim 12.4 up). Tried: the box at the battler's scale
--    (0 after the get, 0x801A14E8 scales the box) -> fov at its lower clamp 15, the ball filling the screen (run c5b,
--    out/c5b_out_sbs.jpg) - REFUTED by Dolphin wc9 438..476 (horizon and the whole GLIGAR in view). By GLIGAR's size
--    Dolphin's frame is ~1.7x tighter than c5a's (MEASURED), i.e. a box ~0.6x the joint box: the game's per-frame
--    animated bound box (model flag 8, not in the cache) is smaller than the joint-box stand-in (Xd40Cam.jointBox) -
--    a cache item (v34 candidate) for XD-BFX, not a catch rule.
function M.isPokeOutStep(e) return e and e.t == "snagseq" and (e.step == "wPokeOut" or e.step == "pokeOut") or false end
function M.pokeOutLeft(app, p) -- (ticks) how long the pending POKE OUT still runs; <= 0 = over
  local s = p and p.s
  if not s then return 0 end
  local live = false
  for _, q in ipairs(app.fx1seqs or {}) do if q == s then live = true end end
  if not live then return 0 end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  return (s.tail14 or s.waitLen or s.len or 0) - (app.t - (s.t0 or app.t)) * SP.TICK -- xdcatch14: tail14 = its length before TAIL14's hold
end

function M.isBoxStep(def)
  if not def then return false end
  local nm = tostring(def.name or "")
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_")) then return false end
  local f = def.flags or 0
  return math.floor(f / 0x4000) % 2 == 1 and math.floor(f / 4) % 2 == 0
end

-- (pure) the wild catch steps in the game's order (0x80206014 mode 1 / 2): throw, get (flight + absorb), land, shakes,
-- then POKE OUT on a break-out; n = checks passed (4 = caught). arch(ev) -> archive id. xdcatch2
function M.wildSteps(row, n, arch)
  local out = {}
  if not row then return out end
  local function add(field, who, extra)
    local id = arch(row[field])
    if id then local e = { t = "snagseq", seq = id, who = who, step = field, xd18 = true, xdcatch2 = true }; for k, v in pairs(extra or {}) do e[k] = v end; out[#out + 1] = e end
  end
  add("throw", "trainer")
  add("wGet", "mon")
  if row.wShake then
    add("wLand", "mon", { hideAfter = true })
    for _ = 1, math.max(1, math.min(3, n)) do add("wShake", "mon") end
  end
  if n < 4 then add("wPokeOut", "mon", M.SHOW61 and { show61 = true } or { showAt = true }) end -- xdcatch2: SHOW61
  if n >= 4 and M.CAUGHT71 then local id = arch(M.CAUGHT_EVENT71); if id then out[#out + 1] = { t = "snagseq", seq = id, who = "trainer", step = "caught", xd18 = true, xdcatch2 = true, caught71 = true } end end -- xdcatch11: CAUGHT71
  return out
end

-- 14. HOLD68 (XD-CATCH-8, -- xdcatch8) - THE BALL BLINKED OUT BETWEEN SHAKES. A world step's ball (the land / shake /
--    miss sequences' role-7 model, wzx_yasei_shake_monster #3) was dropped when its clip ended (~shake@60 of the 75-tick
--    wait, WAIT61), so the ball vanished for the last ~15 ticks of every shake (run k8p c0164-0168). MEASURED Dolphin
--    wc9: the ball is on screen in every dumped frame 358..428 (land, both shakes, until the POKE OUT). Now those models
--    hold their last frame up to the step's end marker, like the box steps' riding ball (JOINT16_61 above) and
--    Colosseum's HOLD8 rule (a running type-1 record keeps the sequence's scene models; FROM CODE 0x801DB988 there).
--    RECONSTRUCTED for XD (its sequence runner's model lifetime not traced). XDCATCH8_HOLD=0 = before.
M.HOLD68 = env("XDCATCH8_HOLD") ~= "0"
function M.isBallStep68(def) -- (pure) a catch / snag LAND, SHAKE or MISS step (the wild ones are battler-placed, flags 0x20002000: not head flag 4)
  local nm = tostring(def and def.name or "")
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_")) then return false end
  return (nm:find("_ball_land_") or nm:find("_shake_") or nm:find("_miss_")) and true or false
end

-- 15. CAUGHT71 (XD-CATCH-11, -- xdcatch11) - THE BALL VANISHED AFTER THE 3rd SHAKE ON A CAUGHT WILD RUN (empty stage
--    ~40 ticks before "Gotcha!", kit run n10b c0244-c0260). FROM CODE (the ball command 0x80219380.., disassembly kit
--    tmp11/): after 0x80206014 mode 1 (GET, LAND, the shakes; the last shake torn down at its marker, 0x801D04BC) a
--    caught POKeMON goes straight to 0x801FD478 mode 4 = event 0x57 started on the player's trainer WITHOUT a wait
--    (0x801D2358 + 0x801D06E8), then the Gotcha line (20473 wild / 20448 snag, 0x80237264), the jingle (0x80183334
--    0x36B) and only then mode 5 = wait for 0x57's end, mode 6 = its teardown. That path is the same for a wild catch
--    and a snag. The port had no 0x57 step for a wild catch and played a 0.6 s "faint" fade between the shakes and the
--    line. MEASURED Dolphin wc12 (GLIGAR caught, HARNESS AID: the roll patched 0x8021954C -> caught): the ball is on
--    screen until dumped frame 504 (3rd shake 467.5 + 37.5 = its 75-tick marker), frame 505 cuts to the trainer +
--    partner shot with "Gotcha! GLIGAR was caught!". Now: a caught wild catch adds the 0x57 step on the trainer; the
--    caught step ends its event at once (its sequence plays on under the line, held like the POKE OUT by MSG62's
--    pend62: the line closes when both are done); the caught faint is instant (the foe is already hidden in the
--    ball); the caught step gets SHOT62's code-built shot (mode 4 starts 0x57 with 0x801D06E8(handle, 1), the shot
--    byte, like the throw). XDCATCH11_CAUGHT=0 = before.
M.CAUGHT71 = env("XDCATCH11_CAUGHT") ~= "0"
M.CAUGHT_EVENT71 = 0x57
function M.isCaughtStep71(e) return e and e.t == "snagseq" and e.step == "caught" or false end

-- 16. FULL14 / TAIL14 (XD-CATCH-14, -- xdcatch14) - THE CATCH RESULT LINES. MEASURED Dolphin catch1 dol/frames/sn14
--    (battle 224's snag, HARNESS AID: the roll and the sure-catch path 0x80219460 patched to a 2-shake break-out; sheet
--    out/sn14_break.jpg, out/sn14_text.jpg): cut to the ball 336, shake 1 337..370, shake 2 376..410, the miss burst
--    416..430 (30 ticks, = the port's miss step), cut 431 to the POKE OUT with "Aargh! Almost had it!" WHOLE in its
--    first frame (431; Dolphin wc12 505 / sn9 459: the Gotcha line too), the line gone at 531 (200 ticks), the next
--    line 534. FROM CODE: the break-out lines and the Gotcha line go through the same 0x80237264 (MSG62, CAUGHT71).
--    FULL14: a shake / break-out / Gotcha line (wild and snag) is drawn whole from its first frame (UsedBox10's way).
--    TAIL14: the snag POKE OUT is 150 ticks (wzx_snatch_poke_out) but the game's line stays 200: the line is held
--    TAIL14_TICKS more after the POKE OUT ends (FITTED on sn14; the wait's source is not traced - a cry or the line's own
--    minimum?), and the POKE OUT sequence (its shot) lives on to the line's end (MEASURED sn14 499..530: the same shot
--    until the line goes; the port cut to the idle camera). Wild break-outs unchanged (c3c/c4c matched).
--    XDCATCH14_FULL=0 / XDCATCH14_TAIL=0 = before.
M.FULL14 = env("XDCATCH14_FULL") ~= "0"
M.TAIL14 = env("XDCATCH14_TAIL") ~= "0"
M.TAIL14_TICKS = 50
M.SNAG_LINES14 = { 20444, 20445, 20446, 20447 } -- 0x802F9048
function M.isResultLine14(e, text) -- (pure) a shake / break-out / Gotcha line (wild or snag)?
  if not (e and e.t == "msg") then return false end
  if M.isGotchaLine(e, text) then return true end
  for _, t in ipairs({ text and text.ALMOST or {}, M.WILD_LINES, M.SNAG_LINES14 }) do
    for _, id in ipairs(t) do if e.id == id then return true end end
  end
  return false
end
-- 17. GEN15 / ORI15 (XD-CATCH-15, -- xdcatch15) - THE MISS BURST. MEASURED Dolphin catch1 sn14 419..427 vs port s15a
--    (sheet out/s15a_miss.jpg): the snag miss burst (wzx_snatch_miss_*, record #2 = x164 GPT1 gen 8: rings 121..127 + gen
--    128's gold sparkle beam) drew its rings at half Dolphin's size, and the beam ran sideways (screen left) instead of
--    rising from the ball. (a) GEN15: the port scaled the generator by the battler's size class (Xd37Fx, 0x801D42C4:
--    TEDDIURSA class -2 = 0.5); a WORLD step (head flag 4) keeps 1, as its camera does (0x801A70B8, Xd17Battle.target) -
--    Dolphin's rings are 2.0x the port's at 0.5 (D423 ~0.53 vs P ~0.26 frame width). RECONSTRUCTED from the
--    measurement (0x801DAD20's handler for a world head not traced). (b) ORI15: the record is role 7 anchored (flags
--    bit 0) on path #1, so FROM CODE (0x801DB490, Xd40Ori's rule: role 7 = all from the joint; flags bit 0 = the anchor
--    scene's joint, Place2) the generator takes the ball path's turn - FROM DATA a ~35-42 degree tilt about x, so gen
--    128's beam velocity (0, 0.1, 0.3) rises up and toward the camera. Xd40Ori.matrix used the hidden POKeMON's joint
--    instead (the beam went left). Now a world step's anchored generator is turned by its anchor path's joint at the
--    path's frame, then the world turn (SeqPlayer1's ride rule; the XD cache has no Place2 table, so no fx2place).
--    XDCATCH15_GEN=0 / XDCATCH15_ORI=0 = before.
M.GEN15 = env("XDCATCH15_GEN") ~= "0"
M.ORI15 = env("XDCATCH15_ORI") ~= "0"
function M.anchorRot15(s, r) -- the 3x3 rows of the anchor path's joint at its frame, turned with s.a.facing (SeqPlayer1's ride rule), or nil
  if not (s and r and r.type == 3 and (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0 and s.paths) then return nil end
  local pth = s.paths[r.anchor] -- the XD cache has no Place2 table (fx2place): the path itself, as SeqPlayer1 rides it
  local p = pth and pth.path
  if not (p and p.m and p.frames) then return nil end
  local fr = math.max(0, math.min(p.frames - 1, math.floor(((s.clock or 0) - (pth.t0 or 0)) * (s.pathRate40 or 0.5))))
  local o, m = fr * 12, p.m
  local function n(x, y, z) local l = math.sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 0, 0 end; return x / l, y / l, z / l end
  local c1x, c1y, c1z = n(m[o + 1] or 1, m[o + 5] or 0, m[o + 9] or 0)
  local c2x, c2y, c2z = n(m[o + 2] or 0, m[o + 6] or 1, m[o + 10] or 0)
  local c3x, c3y, c3z = n(m[o + 3] or 0, m[o + 7] or 0, m[o + 11] or 1)
  local yaw = math.rad((s.a and s.a.facing) or 0)
  local c, sn = math.cos(yaw), math.sin(yaw)
  local function y(x, yy, z) return c * x + sn * z, yy, -sn * x + c * z end
  local a1x, a1y, a1z = y(c1x, c1y, c1z)
  local a2x, a2y, a2z = y(c2x, c2y, c2z)
  local a3x, a3y, a3z = y(c3x, c3y, c3z)
  return { { a1x, a2x, a3x }, { a1y, a2y, a3y }, { a1z, a2z, a3z } }
end

-- (pure) is this a world-placed (head flag 4) snag / catch step sequence?
function M.isWorldStep(def)
  if not def then return false end
  local nm = tostring(def.name or "")
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_")) then return false end
  return math.floor((def.flags or 0) / 4) % 2 == 1
end

-- the facing (degrees) a world step's models use: the camera's world turn (Xd40Bfx.worldYaw, radians)
function M.worldFacing()
  local ok, y = pcall(function() return require("src.xd.Xd40Bfx").worldYaw() end)
  if ok and y then return math.deg(y) end
  return nil
end

-- run fn with the sequence battler's facing set to the world turn (the paths / models / generators read s.a.facing)
function M.withWorld(app, s, fn, ...)
  if not (M.ON and M.WORLD60 and app and app.xd17 and s and s.a and M.isWorldStep(s.def)) then return fn(app, s, ...) end
  local wf = M.worldFacing()
  if not wf then return fn(app, s, ...) end
  local a = s.a
  local f0 = a.facing
  a.facing = wf
  local ok, r1, r2 = pcall(fn, app, s, ...)
  a.facing = f0
  if not s.world60 then s.world60 = true; M.stats.worldTurns = M.stats.worldTurns + 1 end
  if not ok then error(r1, 0) end
  return r1, r2
end

function M.install()
  if M._installed then return end
  M._installed = true
  pcall(function() require("src.xd.Xd72Nick").install() end) -- xdcatch12: NICK72 / HOLD72 (first: its eventDone sits inside GOTBOX62's, so the snag's box goes with the held line)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oUpdate, oDraw = SP.update, SP.draw
  local oNew18 = SP.new
  SP.new = function(app, ...) -- xdcatch18: GROW18 - the send-out's scale from the OUT's first drawn frame (the stage shows the POKeMON before the sequence's first update)
    local s = oNew18(app, ...)
    if M.ON and M.GROW64 and M.GROW18 and app and app.xd17 and s and s.def and s.a and M.isBallGrow18(s.def.name) then
      pcall(M.grow64, app, s, true); M.stats.grow18 = (M.stats.grow18 or 0) + 1
      if os.getenv and os.getenv("XDCATCH18_LOG") == "1" then local _, i = M.growRec(s.def); print(("xdcatch18 grow %s start %s k %s"):format(tostring(s.def.name), tostring(i and s.starts and s.starts[i]), tostring(s.a.grow64))) end
    end
    return s
  end
  SP.update = function(app, s, ...)
    if M.ON and M.WAIT61 and app and app.xd17 and s and s.def and not s.wait61 then pcall(M.wait61, app, s) end -- xdcatch2
    if M.ON and M.JOINT16_61 and app and app.xd17 and s and s.waitLen and s.models and M.isBoxStep(s.def) then -- xdcatch2: the riding ball to the marker
      if (s.len or 0) < s.waitLen then s.len = s.waitLen; M.stats.lenHolds = (M.stats.lenHolds or 0) + 1 end -- still models live to s.len
      for _, e in ipairs(s.models) do if e.ride and not e.still and e.t1 and e.t1 < s.waitLen then e.t1 = s.waitLen; M.stats.ballHolds = (M.stats.ballHolds or 0) + 1 end end
    end
    if M.ON and M.HOLD68 and app and app.xd17 and s and s.waitLen and s.models and M.isBallStep68(s.def) then -- xdcatch8: HOLD68
      for _, e in ipairs(s.models) do if not e.still and e.t1 and e.t1 < s.waitLen then e.t1 = s.waitLen; M.stats.hold68 = (M.stats.hold68 or 0) + 1 end end
    end
    if M.ON and M.TAIL14 and app and app.xd17 and s and s.def and not s.tail14 and tostring(s.def.name or ""):find("^wzx_snatch_poke_out") then -- xdcatch14: TAIL14 - the POKE OUT's shot stays through the line's tail (MEASURED sn14 499..530: the same shot until the line goes)
      s.tail14 = s.waitLen or s.len or 0
      s.len = math.max(s.len or 0, s.tail14 + M.TAIL14_TICKS)
    end
    local alive, x2 = M.withWorld(app, s, oUpdate, ...)
    if M.ON and M.SHOW61 and app and app.xd17 and s and s.def and s.a then pcall(M.smalls61, s) end -- xdcatch2
    if M.ON and M.GROW64 and app and app.xd17 and s and s.def and s.a then pcall(M.grow64, app, s, alive) end -- xdcatch4
    return alive, x2
  end
  local oAnchor = SP.anchorOf
  SP.anchorOf = function(app, s, r, ...) -- xdcatch2: JOINT16_61
    if M.ON and M.PTCL65 and M.JOINT16_61 and app and app.xd17 and s and s.a and r and r.type == 3 and (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0 -- xdcatch5: PTCL65
      and s.paths and s.paths[r.anchor] and s.paths[r.anchor].r and s.paths[r.anchor].r.joint == 0x10 and M.isBoxStep(s.def) then
      local ok, x, y, z = pcall(function() return require("src.xd.Xd40Bfx").pathPoint(app, s, s.paths[r.anchor], SP.anchorOf) end)
      if ok and x then M.stats.ptcl65 = (M.stats.ptcl65 or 0) + 1; return x, y, z end
    end
    if M.ON and M.JOINT16_61 and app and app.xd17 and s and s.a and r and r.joint == 0x10 and (r.role or 0) ~= 0 and M.isBoxStep(s.def) then
      local dx, dy, dz = M.boxCentre(s.a)
      if dx then return (s.a.x or 0) + dx, (s.a.y or 0) + dy, (s.a.z or 0) + dz end
    end
    return oAnchor(app, s, r, ...)
  end
  SP.draw = function(app, s, ...) return M.withWorld(app, s, oDraw, ...) end
  pcall(function() require("src.xd.Xd76BallShadow").install() end) -- xdcatch16: the ball's drop shadow in the land / shake / miss shots (XDCATCH16_SHADOW=0 = none)
  do -- xdcatch15: GEN15 (a world step's generators at scale 1) + ORI15 (an anchored generator turned with its anchor scene)
    local oGen = SP.genScale
    SP.genScale = function(app, s, ...)
      if M.ON and M.GEN15 and app and app.xd17 and s and M.isWorldStep(s.def) then M.stats.gen15 = (M.stats.gen15 or 0) + 1; return 1 end
      return oGen(app, s, ...)
    end
    local okO, O = pcall(require, "src.xd.Xd40Ori")
    if okO and O and O.matrix then
      local oMat = O.matrix
      O.matrix = function(app, s, r, ...)
        if M.ON and M.ORI15 and app and app.xd17 and s and M.isWorldStep(s.def) then
          local R = M.anchorRot15(s, r)
          if R then M.stats.ori15 = (M.stats.ori15 or 0) + 1; return R end
        end
        return oMat(app, s, r, ...)
      end
    end
  end
  do -- xdcatch2: ORDER61 (Xd18Battle.doBall calls M.steps through its module table)
    local X18 = require("src.xd.Xd18Battle")
    local oSteps = X18.steps
    X18.steps = function(row, wild, caught, shakes, arch, ...)
      if not (M.ON and M.ORDER61 and wild and row) then
        local out = oSteps(row, wild, caught, shakes, arch, ...)
        if M.ON and M.SHOW61 and not wild and type(out) == "table" then -- xdcatch2: SHOW61 on the snag's POKE OUT too
          for _, e in ipairs(out) do if e.step == "pokeOut" and e.showAt then e.showAt, e.show61 = nil, true end end
        end
        return out
      end
      M.stats.wildOrders = M.stats.wildOrders + 1
      return M.wildSteps(row, caught and 4 or math.max(0, math.min(3, shakes or 0)), arch)
    end
  end
  do -- xdcatch2: BOXC61 (Xd17Battle.target's sequence-camera branch, snag / catch steps with head flag 0x4000)
    local X17 = require("src.xd.Xd17Battle")
    local oTarget = X17.target
    X17.target = function(self, ...)
      local eye, at, fov, anim = oTarget(self, ...)
      if M.ON and M.BOXC61 and anim and eye and at and self and self.xd17 then
        local ok, cam, _, s = pcall(X17.seqCam, self)
        if ok and cam and s and s.a and M.isBoxStep(s.def) then
          local dx, dy, dz = M.boxCentre(s.a)
          if dx then
            eye = { eye[1] + dx, eye[2] + dy, eye[3] + dz }; at = { at[1] + dx, at[2] + dy, at[3] + dz }
            M.stats.boxCentres = (M.stats.boxCentres or 0) + 1
          end
        end
      end
      return eye, at, fov, anim
    end
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext = BA.next
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if M.ON and M.WILDHIDE60 and self.xd17 and e and e.t == "snagseq" and e.step == "wLand" and e.mon and self.actors and self.actors[e.mon] then
      self.actors[e.mon].hidden = true
      M.stats.wildHides = M.stats.wildHides + 1
    end
    if M.ON and M.SHOT62 and self.xd17 and e and e.t == "snagseq" and e.fx1seq and (M.SHOT62_STEPS[e.step] or (M.CAUGHT71 and e.step == "caught")) then -- xdcatch3: SHOT62 (xdcatch11: + the caught 0x57, 0x801FD478 mode 4 starts it with 0x801D06E8(.., 1) = the shot byte)
      local lm = love and love.math
      local st = lm and lm.getRandomState and lm.getRandomState()
      local ok, act = pcall(function() return require("src.xd.Xd40Cam").start(self, e.fx1seq, nil) end)
      if st then lm.setRandomState(st) end
      if ok and act then M.stats.shots62 = (M.stats.shots62 or 0) + 1; M.stats["shot62_" .. e.step] = act.kind .. "/" .. string.format("0x%X", act.mode) elseif not ok then M.lastError = tostring(act) end
    end
    if self.xd17 and self.show61 and self.show61 ~= e and not (self.pend62 and self.pend62.e == self.show61) then -- xdcatch2: SHOW61 fallback - the POKE OUT is over: the POKeMON is out (xdcatch3: not while it still plays under its line)
      local a = self.actors and self.actors[self.show61.mon]
      if a and a.hidden then a.hidden = false; a.fade = 1; M.stats.show61Fallback = (M.stats.show61Fallback or 0) + 1 end
      self.show61 = nil
    end
    if M.ON and self.xd17 and e and e.t == "snagseq" and e.show61 then self.show61 = e; M.stats.show61 = (M.stats.show61 or 0) + 1 end
    if self.xd17 and e and e.t == "command" then for _, a in pairs(self.actors or {}) do if a.grow64 then a.grow64 = nil end end end -- xdcatch4: GROW64 never outlives its turn
    return r
  end
  do -- xdcatch3: LINE62 (outside Xd18Battle's doBall, which reads the ALMOST ids for the shake count)
    local B19 = require("src.colosseum.battle.Battle19")
    local oBall = B19.doBall
    B19.doBall = function(self, ch, ev, ...)
      local n0 = ev and #ev or 0
      local wild = self and self.xd17 and self.xdWild and ch and ch.target and not ch.target.shadowId
      local r = oBall(self, ch, ev, ...)
      if M.ON and M.LINE62 and wild and ev then M.stats.lines62 = (M.stats.lines62 or 0) + M.wildLines(ev, n0, B19.TEXT or {}) end
      return r
    end
  end
  do -- xdcatch3: GOTBOX62
    local oDone0 = BA.eventDone
    BA.eventDone = function(self, e, dt, ...)
      local done = oDone0(self, e, dt, ...)
      if done and M.ON and M.GOTBOX62 and self.xd17 and not (M.GOTBOX72 and self.xdWild) and M.isGotchaLine(e, require("src.colosseum.battle.Battle19").TEXT) then -- xdcatch12: GOTBOX72 (a wild catch keeps the box)
        local m = e.vars and e.vars[0x16]
        if m then self.got62 = m; M.stats.gotBox62 = (M.stats.gotBox62 or 0) + 1 end
      end
      return done
    end
    local okH, H = pcall(require, "src.xd.Xd26Hud")
    if okH and H and H.box then
      local oBox = H.box
      H.box = function(me, doc, gu, win, m, ...)
        if me and me.boxoff14 then -- xdcatch14: Xd72Nick BOXOFF14 (the box goes 32 ticks into the nickname prompt)
          local N = package.loaded["src.xd.Xd72Nick"]
          if ((me.t or 0) - me.boxoff14.t) * 60 >= ((N and N.BOXOFF14_TICKS) or 32) then me.got62 = me.boxoff14.mon; me.boxoff14 = nil end
        end
        if me and me.got62 then
          if me.phase == "command" then me.got62 = nil
          elseif m == me.got62 then return end
        end
        return oBox(me, doc, gu, win, m, ...)
      end
    end
  end
  local oDone = BA.eventDone -- xdcatch3: MSG62
  BA.eventDone = function(self, e, dt, ...)
    if not (M.ON and M.MSG62 and self.xd17 and e) then return oDone(self, e, dt, ...) end
    if M.isPokeOutStep(e) and e.fx1seq then
      if not self.pend62 then self.pend62 = { e = e, s = e.fx1seq }; M.stats.msg62 = (M.stats.msg62 or 0) + 1 end
      return true
    end
    local p = self.pend62
    if not p then return oDone(self, e, dt, ...) end
    local left = M.pokeOutLeft(self, p)
    if M.TAIL14 and p.e.step == "pokeOut" then -- xdcatch14: TAIL14 (the line and the POKE OUT's shot stay on; Snag9.onStepDone - which ends the sequence - after the tail)
      if left <= 0 then p.tail14 = p.tail14 or self.t; left = M.TAIL14_TICKS - (self.t - p.tail14) * 60 end
      if left > 0 then M.stats.tail14 = (M.stats.tail14 or 0) + 1 end
    end
    if left > 0 and self.phase ~= "command" then
      if e.t == "msg" then oDone(self, e, dt, ...); M.stats.msgHolds62 = (M.stats.msgHolds62 or 0) + 1; return false end
      return oDone(self, e, dt, ...)
    end
    self.pend62 = nil -- the POKE OUT has played out
    if p.e.step == "pokeOut" and not p.done14 then pcall(function() require("src.colosseum.battle.fx.Snag9").onStepDone(self, p.e, p.s) end) end -- xdcatch14: not twice
    if self.show61 == p.e then
      local a = self.actors and self.actors[p.e.mon]
      if a and a.hidden then a.hidden = false; a.fade = 1; M.stats.show61Fallback = (M.stats.show61Fallback or 0) + 1 end
      self.show61 = nil
    end
    return oDone(self, e, dt, ...)
  end
  local oDone71 = BA.eventDone -- xdcatch11: CAUGHT71 (outermost: the caught step / faint end at once)
  BA.eventDone = function(self, e, dt, ...)
    if M.ON and M.CAUGHT71 and self.xd17 and e then
      if M.isCaughtStep71(e) and e.fx1seq then
        if M.MSG62 and not self.pend62 then self.pend62 = { e = e, s = e.fx1seq } end
        M.stats.caught71 = (M.stats.caught71 or 0) + 1
        return true
      end
      if e.t == "faint" and e.caught then
        local a = self.actors and self.actors[e.mon]
        if a then a.hidden = true; a.fading = 1 end
        M.stats.faint71 = (M.stats.faint71 or 0) + 1
        return true
      end
    end
    return oDone71(self, e, dt, ...)
  end
  local oNext14 = BA.next -- xdcatch14: FULL14 (the result line whole from its first frame)
  BA.next = function(self, ...)
    local r = oNext14(self, ...)
    if M.ON and M.FULL14 and self.xd17 and self.msg and M.isResultLine14(self.cur, require("src.colosseum.battle.Battle19").TEXT) then
      self.msg.full = true -- drawn whole; m.t still runs, so the line's own done (typed time + BA.HOLD) is unchanged
      M.stats.full14 = (M.stats.full14 or 0) + 1
    end
    return r
  end
  pcall(function() require("src.xd.Xd78Recall").install() end) -- xdcatch18: the switch's recall (IN) before the throw (XDCATCH18_RECALL=0 = none); last, so its SP.update sees GROW18's scale
end

return M
