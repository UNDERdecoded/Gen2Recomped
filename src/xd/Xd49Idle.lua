-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 49 (XD-STORY, -- xd49s): XD's BATTLE IDLE CAMERA and the WILD INTRO's real shot.
-- FROM CODE (start.dol, kit xd29s tools49/d.py):
--   * 0x801A59DC (every frame) runs the camera state [r13 - 0x478B]: 1 = an idle shot is on -> when its tween ends
--     (0x801973B4) the state goes to 3 -> 0x801A5BA8 picks the next one; 2 = a sequence's code-built shot (0x801A7464,
--     Xd40Cam's 0x801A6EA8); the idle camera runs only while [r13 - 0x478A] is set. 0x801EEE80 (1, 0) from the battle
--     flow (0x801EF208 / 274 / 3D0, 0x80206DE4 ...) starts it again (0x801A5BA8).
--   * 0x801A5BA8 the battler: the list at 0x80478170 = 4 groups of 0x10 (+0 the trainer's handler, +4 / +8 its
--     POKeMON), count u16 +0x42 = the POKeMON out; rand % count, never the last index [r13 - 0x7954] (count 1: index 0);
--     count 0 -> no battler. MEASURED (Dolphin RAM, states xd44c150 / 250): group 0 = the foe (its trainer slot +
--     GLIGAR), group 1 = the player (trainer + EEVEE once out).
--   * 0x801A5CD0 the shot: 12 kinds with a POKeMON (+0x56 set), else 10; rand % n, never one of the last two
--     ([r13 - 0x7950] / [r13 - 0x794F]); kind 3 only when the battle row's byte +0x01 is set (0x801F7810: MEASURED in
--     RAM it is 0 exactly for the row kinds 0 / 12 / 13 = the wild battles). Kinds 0..9 are fixed lines in the
--     world (camera type 2: the eye tweens A -> B, looking at a fixed point): 0..4 are x the layout spacing (the
--     POKeMON's x / 40 = Layout4.XD's s, 0x801A3204 / 0x801A31EC) and look at the origin with fov 60, in 4 / 2.5 s,
--     either way at 50 %; 5..9 use the POKeMON's x (P = 40 s) and the trainer's (T = 65 s), a random side, fov 40 / 30 /
--     60 / 20 / 15, in 3 + rand s. Kinds 10 / 11 orbit the battler (camera type 7, 0x801A53D8's record of mode 0 =
--     Xd40Cam.record): a height in its pair, a distance pair rolled twice (10: a dolly out from the nearer to the
--     farther; 11: one distance and a pan between two yaws), the zoom by 0x801A4CE8 (= Xd40Cam.fovPair) at the start
--     and end distances (rand % 3: 1 narrows, 2 widens, 0 holds), in 3 + rand s.
--   * THE WILD INTRO'S SHOT IS NOT AN IDLE SHOT. MEASURED (states xd44c150 / 200): the camera state is 2 (a sequence's
--     code-built shot), the picker never ran ([r13 - 0x7954] = -1), the camera is type 7 on GLIGAR (look point its
--     position + a joint offset that moves with it), the eye tween's length is 4.000 s with start = end (a held shot)
--     and 2.202 -> 3.871 s elapsed between the two states (50 dumped frames = 1.67 s). 4.000 = GLIGAR's motion row 1's
--     last timing (480 / 120) - row 1 = event 0x9F's head kind (wzx_noeffect_kime) - and a held eye = Xd40Cam's kind 3
--     (0x801A37DC). So the intro shot is Xd40Cam's code-built shot of the kime sequence: M.intro starts it, and
--     Xd43Wild's replayed draw (REL46) stays only as the fallback.
-- RECONSTRUCTED: the port runs the idle camera in the command phase (the battle flow's start calls are not pinned
-- to the port's phases); the next shot is picked the frame the tween ends (the game: one frame later, state 3); the
-- battler order (foe side first, as in RAM); the orbit's look point = the battler's box centre at the pick (the game
-- snapshots a model joint, 0x8019801C (0x4E20, model, 0x800F9414 (+0x94)), then detaches it); the tweens are linear
-- (the eases 0x801979DC / 0x801979B4 / 0x8019798C are not applied, as in Xd40Cam); [r13 - 0x4540] (MEASURED 1 in the
-- POKe SPOT battle) is taken as set. Env XD49IDLE=0 / XD49INTRO=0: the port's camera as before.

local M = {}
M.ON = not (os.getenv and os.getenv("XD49IDLE") == "0")
M.INTRO49 = not (os.getenv and os.getenv("XD49INTRO") == "0")
M.stats = { picks = 0, cases = {}, intro = 0, introKind = nil, introSecs = nil, lastError = nil }

-- the game's own random stream is not the port's: a private generator keeps the shared one (the "?!" spot, the
-- aura wisps: Xd40Cam.startOut's note) untouched
local gen
local function rnd()
  if not gen then
    gen = (love and love.math and love.math.newRandomGenerator) and love.math.newRandomGenerator(os.time and os.time() or 49) or nil
  end
  if gen then return gen:random() end
  return math.random()
end
function M.setRandom(f) rnd = f end
local function rint(n) return math.floor(rnd() * 65536) % n end -- 0x8025CA08 (u16) % n
local function lerp(a, b, t) return a + (b - a) * t end

-- kinds 0..4: { A, B, secs } (x the layout spacing), looking at the origin, fov 60 (0x801A5F04 .. 0x801A63F8)
M.LINES = {
  [0] = { { -20, 27.5, 110 }, { 20, 27.5, 110 }, 4 },
  [1] = { { 110, 27.5, 0 }, { 110, 27.5, 20 }, 2.5 },
  [2] = { { -110, 27.5, 20 }, { -110, 27.5, 0 }, 2.5 },
  [3] = { { -65, 27.5, 100 }, { -100, 27.5, 65 }, 4 },
  [4] = { { 100, 27.5, 65 }, { 65, 27.5, 100 }, 4 },
}
M.FOV_LINE = 60
M.P, M.T = 40, 65 -- 0x801A3204 (1) / (0) before the spacing

-- the last two kinds (static in the game: they carry over between battles) and the last battler index
M.last = { 0, 7 } -- MEASURED: [r13 - 0x7950] / [r13 - 0x794F] in the state xd44c150
function M.reset() M.lastIdx = -1 end
M.reset()

-- (pure) 0x801A5CD0's kind roll: hasMon = a POKeMON battler; r27 = the battle row's +0x01 (trainer battles)
-- xd50s (film aid only): env XD50KINDS="0,11,6,8" plays these kinds in order (to sit beside a Dolphin hold's shots)
M.FORCE50 = nil
do
  local s = os.getenv and os.getenv("XD50KINDS")
  if s and s ~= "" then M.FORCE50 = {}; for v in s:gmatch("%d+") do M.FORCE50[#M.FORCE50 + 1] = tonumber(v) end; M.FORCE50.i = 0 end
end
function M.pickKind(hasMon, r27, last)
  last = last or M.last
  local n = hasMon and 12 or 10
  local c
  if M.FORCE50 and #M.FORCE50 > 0 then -- xd50s
    M.FORCE50.i = M.FORCE50.i % #M.FORCE50 + 1
    c = M.FORCE50[M.FORCE50.i]
    if c >= n then c = 0 end
    last[2], last[1] = last[1], c
    return c
  end
  for _ = 1, 1000 do
    c = rint(n)
    local again = (c == last[1] or c == last[2])
    if not r27 and c == 3 then again = true end
    if not again then break end
  end
  last[2], last[1] = last[1], c
  return c
end

-- (pure) 0x801A5BA8's battler index among n (never the last one)
function M.pickIndex(n)
  if n <= 0 then return nil end
  local i = 0
  if n > 1 then
    for _ = 1, 1000 do i = rint(n); if i ~= M.lastIdx then break end end
  end
  M.lastIdx = i
  return i
end

-- (pure) kinds 0..9 in game axes: { eye0, eye1, at, fov, secs }; s = the layout spacing; r27 / r31 the side flags
function M.lineShot(c, s, r27, r31)
  s = s or 1
  if c <= 4 then
    local L = M.LINES[c]
    local A = { L[1][1] * s, L[1][2] * s, L[1][3] * s }
    local B = { L[2][1] * s, L[2][2] * s, L[2][3] * s }
    if rnd() >= 0.5 then A, B = B, A end
    return { eye0 = A, eye1 = B, at = { 0, 0, 0 }, fov = M.FOV_LINE, secs = L[3] }
  end
  local P, T = M.P * s, M.T * s
  local function side(gated) if gated and not (r27 or r31) then return 1 end; return rnd() < 0.5 and -1 or 1 end
  if c == 5 then -- 0x801A63FC
    local g = side(true)
    return { at = { -P * g, 5, 0 }, eye0 = { P * g, 5, P }, eye1 = { 0.2 * P * g, 5, P }, fov = 40, secs = 3 + rnd() }
  elseif c == 6 then -- 0x801A64C0
    local g = side(false)
    return { at = { -T * g, 0, 0 }, eye0 = { (P + T) * g, 5, 0.7 * P }, eye1 = { (P + T) * g, 5, -0.7 * P }, fov = 30, secs = 3 + rnd() }
  elseif c == 7 then -- 0x801A6588
    local g = side(true)
    return { at = { -T * g, 5, 0 }, eye0 = { 0, 5, 0.7 * P }, eye1 = { 0, 5, -0.7 * P }, fov = 60, secs = 3 + rnd() }
  elseif c == 8 then -- 0x801A6658: two depths 5..7 on one side of the line, rising from 5 to 20
    local z0, z1 = 2 * rnd() + 5, 2 * rnd() + 5
    local r = rnd()
    if r < 0.5 then z0 = -z0 end
    if not (r > 0.5) then z1 = -z1 end
    local g = side(false)
    return { at = { -P * g, 0, 0 }, eye0 = { (P + T) * g, 5, z0 }, eye1 = { (P + T) * g, 20, z1 }, fov = 20, secs = 3 + rnd() }
  else -- 9, 0x801A6768
    local g = side(false)
    return { at = { -T * g, 5, 0 }, eye0 = { (P + T) * g, 2, 0.25 * P }, eye1 = { (P + T) * g, 2, -0.25 * P }, fov = 15, secs = 3 + rnd() }
  end
end

-- (pure) kinds 10 / 11 over a record S (Xd40Cam.record of mode 0): { d0, d1, h, y0, y1, fov0, fov1, secs }
function M.orbitShot(c, K, S, far)
  local XC = require("src.xd.Xd40Cam")
  local d0 = lerp(S.d0, S.d1, rnd())
  local d1 = d0
  if c == 10 then
    d1 = lerp(S.d0, S.d1, rnd())
    if d0 >= d1 then d0, d1 = d1, d0 end
  end
  local h = lerp(S.h0, S.h1, rnd())
  local function yaw()
    if far then return (S.turn - S.a0) - (S.a1 - S.a0) * rnd() end
    return (S.turn + S.a0) + (S.a1 - S.a0) * rnd()
  end
  local y0 = yaw()
  local y1 = (c == 11) and yaw() or y0
  local a0, b0 = XC.fovPair(K, S, math.sqrt(d0 * d0 + h * h))
  local a1, b1 = XC.fovPair(K, S, math.sqrt(d1 * d1 + h * h))
  local m = rint(3)
  local f0, f1
  if m == 1 or m == 2 then
    f0, f1 = lerp(a0, b0, rnd()), lerp(a1, b1, rnd())
    if (m == 1 and f0 < f1) or (m == 2 and f0 > f1) then f0, f1 = f1, f0 end
  else
    f0 = lerp(a0, b0, rnd()); f1 = f0
  end
  return { d0 = d0, d1 = d1, h = h, y0 = y0, y1 = y1, fov0 = f0, fov1 = f1, secs = 3 + rnd(), zoom = m }
end

-- xd50s FROM CODE: the orbit kinds' EASED TWEEN. 0x801A6DF0 / 6E20 / 6E50 give the fov (+0x104), eye (+0x148) and
-- +0x50 tweens an ease e = secs x 0.25 / [0x804E6BA8 + 0x59] (= 60) through 0x8019AB90 (flags +6/+7/+8). Their update
-- 0x8019A934, once per game tick (30 fps mode: [0x804E6BA8 + 0x88] = 1, dt = 1/30): time += dt x speed; state 0: speed += e
-- until >= 1 (not clamped), then decel point = len - time; state 1: at time >= that point -> state 2: speed -= e (floor e);
-- done at time >= len (0x801973B4 waits for all three). MEASURED (Dolphin states cmh50a / b, kind 11): e 0.01626 = 3.903 x
-- 0.25 / 60, speed 0.7806 at time 0.612 (48 ticks), decel point 2.877; the shot ran 166 dumps (D961 -> D1127) = this
-- rule's 166 ticks for len 3.903. So an orbit shot lasts ~5.3 .. 5.7 s, not its 3 .. 4. Lines (kinds 0..9) have no ease.
-- Env XD50EASE=0: linear, as round 49.
M.EASE50 = not (os.getenv and os.getenv("XD50EASE") == "0")
M.TICK50 = 1 / 30
function M.newEase(len, fps) return { e = len * 0.25 / (fps or 60), st = 0, spd = 0, tau = 0, len = len } end
-- (pure) one game tick of 0x8019A934; returns the tween time advanced
function M.easeTick(E, dt)
  dt = dt or M.TICK50
  local t0 = E.tau
  E.tau = E.tau + dt * E.spd
  if E.tau >= E.len then E.done = true; return E.tau - t0 end
  if E.st == 0 then
    E.spd = E.spd + E.e
    if E.spd >= 1 then E.st = 1; E.dec = E.len - E.tau end
  elseif E.st == 1 then
    if E.tau >= E.dec then E.st = 2 end
  else
    E.spd = E.spd - E.e
    if E.spd < E.e then E.spd = E.e end
  end
  return E.tau - t0
end
-- (pure) ticks an eased tween of length len takes (166 for 3.903)
function M.easeTicks(len)
  local E, n = M.newEase(len), 0
  repeat n = n + 1; M.easeTick(E) until E.done or n > 100000
  return n
end

-- game axes -> the port's (the battle world turned by Xd40Bfx's yaw, unit scale: xd46s)
function M.toPort(g, yaw, oy)
  yaw = yaw or math.pi / 2
  local c, s = math.cos(yaw), math.sin(yaw)
  return { g[1] * c + g[3] * s, g[2] + (oy or 0), -g[1] * s + g[3] * c }
end

-- ---- the battle side -------------------------------------------------------------------------------------------
local function battlers(self)
  local out = {}
  for _, k in ipairs({ 2, 1 }) do
    local sd = self.b and self.b.sides and self.b.sides[k]
    for _, m in ipairs(sd and sd.active or {}) do
      local a = self.actors and self.actors[m]
      if a and not (m.hp and m.hp <= 0) then out[#out + 1] = { m = m, a = a, side = k } end
    end
  end
  return out
end

local function trainerBattle(self)
  local row = self.xdBattle -- XdBattle.new: the battle row (kind = byte +0x00)
  local k = row and row.kind
  if k == nil then return not self.xdWild end
  return not (k == 0 or k == 12 or k == 13)
end

-- pick and start the next idle shot
function M.pick(self)
  local st = self.xd49
  local list = battlers(self)
  local i = M.pickIndex(#list)
  local b = i and list[i + 1]
  local XC = require("src.xd.Xd40Cam")
  local D = XC.data(self.f)
  local h = b and D and XC.handler(self, b.a, b.side, "idle") or nil
  local r27 = trainerBattle(self)
  local c = M.pickKind(h ~= nil, r27)
  M.stats.picks = M.stats.picks + 1
  M.stats.cases[c] = (M.stats.cases[c] or 0) + 1
  local okY, yaw = pcall(function() return require("src.xd.Xd40Bfx").worldYaw() end)
  yaw = okY and yaw or nil
  local oy = 0
  for _, e in ipairs(list) do oy = math.min(oy, e.a.y or 0) end
  local shot
  if c <= 9 then
    local s = self.fx4layout and self.fx4layout.s or 1
    local L = M.lineShot(c, s, r27, true)
    shot = { c = c, t = 0, secs = L.secs, fov0 = L.fov, fov1 = L.fov,
      eye0 = M.toPort(L.eye0, yaw, oy), eye1 = M.toPort(L.eye1, yaw, oy), at = M.toPort(L.at, yaw, oy) }
  else
    local S = XC.record(D.K, h, 0)
    local O = M.orbitShot(c, D.K, S, h.far)
    local CamM = require("src.colosseum.battle.BattleCam36")
    local cam = CamM.newCam(D.K)
    cam.type, cam.anim, cam.tw, cam.moving = 7, nil, {}, false
    cam.base = { h.pos[1], h.pos[2], h.pos[3] }
    local bx = h.box
    cam.off = bx and { (bx.min[1] + bx.max[1]) * 0.5, (bx.min[2] + bx.max[2]) * 0.5, (bx.min[3] + bx.max[3]) * 0.5 } or { 0, 10, 0 }
    cam:setDist(O.d0); cam:setHeight(O.h); cam:setYaw(O.y0)
    cam:update(0)
    if c == 10 and cam.eye and cam.at then
      local k = O.d1 / math.max(1e-6, O.d0)
      local e, a = cam.eye, cam.at
      cam:tween("eye", { a[1] + (e[1] - a[1]) * k, e[2], a[3] + (e[3] - a[3]) * k }, O.secs)
    elseif c == 11 then
      cam:tween("rot", { 0, O.y1, 0 }, O.secs)
    end
    cam:setFov(O.fov0)
    shot = { c = c, t = 0, secs = O.secs, fov0 = O.fov0, fov1 = O.fov1, cam = cam, O = O }
    if M.EASE50 then shot.ease, shot.acc = M.newEase(O.secs), 0 end -- xd50s
  end
  st.shot = shot
  M.stats.last = { c = c, secs = shot.secs, fov0 = shot.fov0, fov1 = shot.fov1, idx = i, n = #list, r27 = r27 }
  return shot
end

-- is the idle camera the one to show? (the command phase, nothing else on)
function M.active(self)
  if not (M.ON and self and self.xd17) then return false end
  if self.phase ~= "command" then return false end
  if self.xd40shot then return false end
  local okS, cam = pcall(function() return require("src.xd.Xd17Battle").seqCam(self) end)
  if okS and cam then return false end
  return true
end

function M.update(self, dt)
  self.xd49 = self.xd49 or {}
  local st = self.xd49
  if not M.active(self) then st.shot = nil; return end
  local sh = st.shot
  if not sh or sh.t >= sh.secs or (sh.ease and sh.ease.done) then sh = M.pick(self) end
  if sh.ease then -- xd50s: the eased orbit, stepped per game tick (1/30 s); the camera gets the tween time
    sh.acc = sh.acc + dt
    local dtau = 0
    while sh.acc >= M.TICK50 and not sh.ease.done do sh.acc = sh.acc - M.TICK50; dtau = dtau + M.easeTick(sh.ease) end
    sh.t = math.min(sh.ease.tau, sh.secs)
    if sh.ease.done then sh.t = sh.secs end
    sh.cam:update(dtau)
    sh.cam:setFov(lerp(sh.fov0, sh.fov1, math.min(1, sh.t / math.max(1e-6, sh.secs))))
    return
  end
  sh.t = sh.t + dt
  if sh.cam then
    sh.cam:update(dt)
    sh.cam:setFov(lerp(sh.fov0, sh.fov1, math.min(1, sh.t / math.max(1e-6, sh.secs))))
  end
end

function M.view(self)
  local st = self.xd49
  local sh = st and st.shot
  if not (sh and M.active(self)) then return nil end
  local u = math.min(1, sh.t / math.max(1e-6, sh.secs))
  if sh.cam then
    local c = sh.cam
    if not (c.eye and c.at) then return nil end
    return { c.eye[1], c.eye[2], c.eye[3] }, { c.at[1], c.at[2], c.at[3] }, c.fov or sh.fov0, true
  end
  local e0, e1 = sh.eye0, sh.eye1
  return { lerp(e0[1], e1[1], u), lerp(e0[2], e1[2], u), lerp(e0[3], e1[3], u) }, { sh.at[1], sh.at[2], sh.at[3] }, sh.fov0, true
end

-- the wild intro: Xd40Cam's code-built shot of the 0x9F (kime) sequence, its motion row = the head kind (row 1)
-- xdbfx34: THE INTRO'S DISTANCE ("GLIGAR ~0.6-0.7x height"). MEASURED: Dolphin xd44c150 + 4 re-timed runs (kit bfx34
-- gi1..gi4, camera object [r13-0x7970] = 0x80475580: +4 eye, +0x1C base, +0x44 horizontal distance, +0x48 fov) all hold
-- the same shot: GLIGAR at game (35, 0, 0), eye 53.93 away (horizontal), 7.75 high, fov 47.49. Port (kit runs w34a/w34b):
-- the shot was rolled right (r0 35.6 / 43.8 -> 1.25 d = 44 / 54) but on the appear frame the new wild actor still stood at
-- its default spot (22, 0, -36): Layout4.apply (the XD layout, game x 40 s) only runs after BattleApp.update, after this
-- call. Kind 3 holds the eye in the world while the base follows the battler to (0, 0, -35) -> the eye ended 61.7 / 74.5
-- away = GLIGAR 0.6-0.7x. In the game the handler is placed before its 0x9F sequence starts. So the layout is applied
-- first (idempotent: it runs every frame). Env XDBFX34_LAYOUT=0: as before.
M.LAYOUT34 = not (os.getenv and os.getenv("XDBFX34_LAYOUT") == "0") -- xdbfx34
function M.intro(self)
  if not (M.INTRO49 and self and self.xdWild and self.xd17) then return false end
  local X18 = require("src.xd.Xd18Battle")
  local id = X18.eventArchive(self.f, 0x9F)
  local wild = {}
  for _, m in ipairs(self.b.sides[2].active) do local a = self.actors and self.actors[m]; if a then wild[a] = true end end
  local list = self.fx1seqs or {}
  for k = #list, 1, -1 do
    local s = list[k]
    if s and wild[s.a] and (s.id == id or tostring(s.def and s.def.name or ""):find("noeffect_kime", 1, true)) then
      local XC = require("src.xd.Xd40Cam")
      if M.LAYOUT34 then pcall(function() local L4 = require("src.colosseum.battle.fx.Layout4"); if L4.ON then L4.apply(self); M.stats.layout34 = (M.stats.layout34 or 0) + 1 end end) end -- xdbfx34
      local lm = love and love.math
      local rs = lm and lm.getRandomState and lm.getRandomState()
      local ok, act = pcall(XC.start, self, s, "throw") -- BattleApp.MOTION.throw = 1 = the kime head's kind (motion row 1)
      if rs then lm.setRandomState(rs) end
      if ok and act then
        M.stats.intro = M.stats.intro + 1
        M.stats.introKind, M.stats.introSecs = act.kind, act.secs
        return true
      end
      M.stats.lastError = ok and "no shot" or tostring(act)
      return false
    end
  end
  M.stats.lastError = "no kime sequence"
  return false
end

-- ITEM 2 (the ground lightning + purple column at a wild battle's start): run w49c logged the sequences live at the
-- wild appear: [wzx_monsterball_open, wzx_noeffect_kime] then wzx_monsterball_out - SnagFx1's send-out stages (no
-- trainer -> no throw, but OPEN + OUT on the POKeMON) = the electric burst and the column. FROM CODE: the intro
-- 0x8020AD90's wild branch (0x801EFA74 false: 0x8020AED4 .. 0x8020AF1C) only plays 0x801D0298 (battler, 0x9F, 4, 0) on
-- each foe battler and jumps past the trainer path (0x8020AF20 ..: the entry events) to 0x8020AFFC - no ball sequence;
-- the POKeMON is out from the first frame (Dolphin spb3). So the wild side's ball stages, the port's pending OUT and
-- its entry motion are dropped and the POKeMON shown. Env XD49WILDBALL=0: as before.
M.WILDBALL49 = not (os.getenv and os.getenv("XD49WILDBALL") == "0")
local function isBallSeq(s) return tostring(s and s.def and s.def.name or ""):find("^wzx_%a+_open$") or tostring(s and s.def and s.def.name or ""):find("^wzx_%a+_out$") end
function M.wildNoBall(self, e)
  if not (M.WILDBALL49 and self and self.xdWild and e and e.t == "appear" and e.side == 2) then return 0 end
  local wild = {}
  for _, m in ipairs(self.b.sides[2].active) do local a = self.actors and self.actors[m]; if a then wild[a] = m end end
  local n = 0
  local keep = {}
  for _, s in ipairs(self.fx1seqs or {}) do
    if wild[s.a] and isBallSeq(s) then n = n + 1 else keep[#keep + 1] = s end
  end
  if self.fx1seqs then self.fx1seqs = keep end
  e.fxSendOut = nil
  for a in pairs(wild) do a.hidden = false end
  local X = self.xd17
  if X and X.pending then
    local kp = {}
    for _, p in ipairs(X.pending) do if not (p.mon and wild[self.actors[p.mon]]) then kp[#kp + 1] = p end end
    X.pending = kp
  end
  M.stats.wildBall = (M.stats.wildBall or 0) + n
  return n
end

-- XdBattle.new (after Xd43Wild.apply)
function M.apply(self)
  if not self then return false end
  M.reset() -- (installed by Xd17Battle.install, innermost: every other camera wrapper wins over the idle shots)
  if self.xdWild and (M.INTRO49 or M.WILDBALL49) then
    local oNext = self.next
    self.next = function(s, ...)
      local r = oNext(s, ...)
      local e = s.cur
      if e and e.t == "appear" and e.side == 2 and not e.xd49ball then e.xd49ball = true; pcall(M.wildNoBall, s, e) end
      if M.INTRO49 and s.xd43t0 and not s.xd49intro then
        s.xd49intro = true
        if M.intro(s) then s.xd43done = true end -- Xd43Wild's replayed draw (REL46) yields to the real shot
      end
      return r
    end
  end
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oUpd = BA.update
  BA.update = function(self, dt, ...)
    local res = oUpd(self, dt, ...)
    if self and self.xd17 and M.ON then
      local ok, err = pcall(M.update, self, math.min(dt or 0, 1 / 20))
      if not ok then M.stats.lastError = tostring(err); if self.xd49 then self.xd49.shot = nil end end
    end
    return res
  end
  local X17 = require("src.xd.Xd17Battle")
  local oT = X17.target
  X17.target = function(self, ...)
    local ok, e, a, fov, cut = pcall(M.view, self)
    if ok and e then return e, a, fov, cut end
    return oT(self, ...)
  end
end

return M
