-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 16 (FISHING; user 2026-12-18: "The OLD ROD doesn't work; there should be an ANIMATION for Wes that
-- makes him look like he's FISHING with a ROD that has a LINE and a BOBBER that goes into the water, and he should
-- have the game's ALERT MARKER on his head when there's something on the line, or nothing if there's not even a
-- nibble."). COLOSSEUM_PLUS.md 16.21.
--
-- A rod USED from the bag (items/PlusItems: OLD / GOOD / SUPER ROD) facing water (fishing/FishSpots) plays:
--   OUT    Wes's fishing pose blends in (fishing/FishPose on his rig) with the rod in his right hand (fishing/FishGear);
--   CAST   the wind-up and the swing; the bobber leaves the tip on an arc and lands where FishSpots says (a splash, a
--          ripple, a plop);
--   WAIT   a random wait per rod (FishTables.RODS), the bobber bobbing, ripples, now and then a nibble (a twitch);
--   BITE   (the rod's bite chance, rolled at the cast) the bobber is pulled under and jerks, the game's own "spotted"
--          mark over Wes's head (field/Spot60: the disc's bikkuri00 model + sound 0x47, story r60) - a HOOK WINDOW
--          (per rod) for A (keyboard Enter / Space / Z, pad A, a tap anywhere on the field);
--   HOOK   A in time: the strike (rod snaps up, splash), "It's on the hook!" and the wild battle (PlusField.startWild:
--          round 15's presentation) from the rod's share of the table (PlusItems.rodTable);
--   MISS   no bite, A too late, A / B before a bite: the reel-in (the bobber skims back, the crank turns) and
--          "Not even a nibble..." - no mark;
--   BACK   the pose blends out.
-- The sequence runs as an interactive + script (Wes locked, the field's menu keys held) and ticks every frame from
-- the session (wrapped per session instance here: no PlusBoot edit). Sounds: the cast whoosh, the splash, the reel
-- clicks are ORIGINAL (synthesised at run time); the bite is the game's mark sound.

local T = require("src.colosseum.plus.fishing.FishTables")
local Spots = require("src.colosseum.plus.fishing.FishSpots")
local Pose = require("src.colosseum.plus.fishing.FishPose")
local Gear = require("src.colosseum.plus.fishing.FishGear")

local M = {}
M.cur = nil
M.last = nil
M.stats = { started = 0, bites = 0, hooked = 0, missed = 0, none = 0, early = 0, cancelled = 0, noSpot = 0, battles = 0, marks = 0, input = {} }
M.random = math.random

-- timings (s)
M.EASE = 0.28
M.WIND_AT, M.TOP_AT, M.SWING_AT, M.RELEASE_AT, M.SETTLE_AT = 0.30, 0.85, 1.00, 1.14, 1.30
M.ROD_LEN = 24
M.HOOK_T = 0.45   -- the strike before the line
M.REEL_T = 0.85
M.OUT_T = 0.30

local sin, cos, sqrt, max, min = math.sin, math.cos, math.sqrt, math.max, math.min
local function smooth(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end

-- ---- original sounds (made once) ----------------------------------------------------------------------------------
local sounds = {}
local function noise(seed) seed = (seed * 1103515245 + 12345) % 2147483648; return seed, seed / 2147483648 * 2 - 1 end
local function synth(kind)
  if sounds[kind] ~= nil then return sounds[kind] or nil end
  local ok, src = pcall(function()
    local rate = 22050
    local len = ({ splash = 0.42, whoosh = 0.32, click = 0.05, plop = 0.18, strike = 0.30 })[kind] or 0.2
    local n = math.floor(rate * len)
    local sd = love.sound.newSoundData(n, rate, 16, 1)
    local seed, lp, lp2 = 7, 0, 0
    for i = 0, n - 1 do
      local t = i / rate
      local r
      seed, r = noise(seed)
      local v = 0
      if kind == "splash" then
        lp = lp + (r - lp) * 0.35
        v = lp * math.exp(-t * 9) * 0.9 + sin(2 * math.pi * (260 - 300 * t) * t) * math.exp(-t * 22) * 0.35
      elseif kind == "plop" then
        v = sin(2 * math.pi * (520 - 900 * t) * t) * math.exp(-t * 26) * 0.6
      elseif kind == "whoosh" then
        local f = 0.05 + 0.25 * sin(math.pi * t / len)
        lp = lp + (r - lp) * f; lp2 = lp2 + (lp - lp2) * f
        v = lp2 * sin(math.pi * t / len) * 1.6
      elseif kind == "click" then
        v = r * math.exp(-t * 160) * 0.55
      elseif kind == "strike" then
        lp = lp + (r - lp) * 0.5
        v = lp * math.exp(-t * 14) * 0.8 + sin(2 * math.pi * 180 * t) * math.exp(-t * 18) * 0.25
      end
      sd:setSample(i, max(-1, min(1, v)))
    end
    return love.audio.newSource(sd, "static")
  end)
  sounds[kind] = ok and src or false
  return sounds[kind] or nil
end
M.synth = synth
local function play(kind, vol)
  local s = synth(kind)
  if not s then return end
  pcall(function() local c = s:clone(); c:setVolume((vol or 0.5) * M.volume()); c:play() end)
end
-- the field sound effects' volume (OPTIONS) when one is known, else a moderate level
function M.volume()
  local okO, v = pcall(function() local O = package.loaded["src.colosseum.ColosseumAudio"]; return O and O.seVolume end)
  if okO and type(v) == "number" then return v end
  return 0.8
end

-- ---- the sequence --------------------------------------------------------------------------------------------------
local function rodDef(rod) return T.RODS[rod] or T.RODS[1] end

-- the world point of a model-space point of the player (FieldActor: T(x, y, z) * Ry(facing))
local function toWorld(p, q)
  local r = math.rad(p.facing or 0)
  local c, s = cos(r), sin(r)
  return { p.x + c * q[1] + s * q[3], p.y + q[2], p.z - s * q[1] + c * q[3] }
end
local function dirWorld(p, pitch, yaw)
  local r = math.rad((p.facing or 0) + yaw)
  local cp = cos(math.rad(pitch))
  return { sin(r) * cp, sin(math.rad(pitch)), cos(r) * cp }
end

-- the key pose at sequence time (+ the rod raised for a near landing: its tip stays short of the bobber)
local K = Pose.KEYS
local poseAt0
local function poseAt(c)
  local P = poseAt0(c)
  if (c.rodAdd or 0) > 0 and P ~= K.WIND then
    P = Pose.copy(P)
    P.rod = P.rod + c.rodAdd
  end
  return P
end
poseAt0 = function(c)
  local t = c.t
  if c.phase == "cast" then
    if t < M.WIND_AT then return K.HOLD end
    if t < M.TOP_AT then return Pose.mix(K.HOLD, K.WIND, smooth((t - M.WIND_AT) / (M.TOP_AT - M.WIND_AT))) end
    if t < M.SWING_AT then return K.WIND end
    if t < M.RELEASE_AT then return Pose.mix(K.WIND, K.FLING, smooth((t - M.SWING_AT) / (M.RELEASE_AT - M.SWING_AT))) end
    if t < M.SETTLE_AT + 0.4 then return Pose.mix(K.FLING, K.HOLD, smooth((t - M.RELEASE_AT) / (M.SETTLE_AT + 0.4 - M.RELEASE_AT))) end
    return K.HOLD
  elseif c.phase == "wait" then
    local P = K.HOLD
    if c.nib and c.nib.t < 0.3 then P = Pose.mix(K.HOLD, K.HOOK, 0.12 * sin(c.nib.t / 0.3 * math.pi)) end
    return P
  elseif c.phase == "bite" then
    return Pose.mix(K.HOLD, K.HOOK, 0.18 + 0.08 * sin(c.pt * 30))
  elseif c.phase == "hook" then
    return Pose.mix(K.HOLD, K.HOOK, smooth(c.pt / 0.16))
  elseif c.phase == "reel" then
    local P = Pose.mix(K.HOLD, K.REEL, smooth(c.pt / 0.2))
    P.L = { P.L[1], P.L[2] + 0.55 * sin(c.pt * 18), P.L[3] + 0.55 * cos(c.pt * 18) } -- the reel hand turns the crank
    return P
  end
  return K.HOLD
end

-- the rod's butt (the right hand) and tip, world
local function rodEnds(c)
  local p = c.p
  local P = c.pose.P or K.HOLD
  local hand = c.pose.hand
  local butt
  if hand then butt = toWorld(p, hand)
  else butt = toWorld(p, { -3.2, 9.5, 4.5 }) end -- (no rig: in front of his right hip)
  local d = dirWorld(p, P.rod, P.yaw)
  return butt, { butt[1] + d[1] * M.ROD_LEN, butt[2] + d[2] * M.ROD_LEN, butt[3] + d[3] * M.ROD_LEN }
end

local function addRipple(c, x, y, z, r1, life)
  c.gear.rip[#c.gear.rip + 1] = { x = x, y = y + 0.18, z = z, r0 = 0.6, r1 = r1 or 7, t = 0, life = life or 1.4 }
end
local function splash(c, x, y, z, n, up)
  for i = 1, n or 12 do
    local a = i * 2.399 + c.t
    local sp = 6 + (i * 37 % 9)
    c.gear.drops[#c.gear.drops + 1] = { x = x, y = y + 0.4, z = z, vx = cos(a) * sp, vy = (up or 18) + (i * 13 % 10), vz = sin(a) * sp, s = 0.35 + (i % 3) * 0.12, life = 0.55, floor = y }
  end
  addRipple(c, x, y, z, 6, 1.1)
  addRipple(c, x, y, z, 9, 1.6)
end

-- start fishing: s = the + session, f = the field, rod 1..3. Returns true when the sequence started.
function M.start(s, f, rod, opts)
  opts = opts or {}
  if M.cur then return false end
  -- on the bike (an open road's ride mode): no fishing - off the bike first
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local rs = RP and RP.state; if rs and rs.f == f and rs.mode == "ride" then return false, "ride" end end
  local R = rodDef(rod)
  local spot = Spots.find(s, f, R.cast)
  if not spot then M.stats.noSpot = M.stats.noSpot + 1; return false, "no water" end
  M.install(s)
  local c = { s = s, f = f, p = f.player, rod = rod, R = R, spot = spot, t = 0, pt = 0, phase = "cast", w = 0,
    gear = { rip = {}, drops = {}, holes = {} }, pose = { t = 0, w = 0 } }
  -- the roll at the cast (as the GBA games: bite or not is decided before the wait)
  local rnd = opts.random or M.random
  if opts.forceBite ~= nil then c.bites = opts.forceBite and true or false else c.bites = rnd() < R.bite end
  c.wait = opts.wait or (R.wait[1] + (R.wait[2] - R.wait[1]) * rnd())
  c.window = opts.window or R.window
  c.nibAt = (not c.bites or rnd() < T.NIBBLE) and (0.5 + rnd() * max(0.2, c.wait - 0.9)) or nil
  -- a near landing (a basin, a channel): the rod held higher so its tip stands ~6 u short of the bobber
  do
    local want = (spot.dist or 40) - 6
    local horiz = M.ROD_LEN * math.cos(math.rad(K.HOLD.rod))
    if want < horiz then
      local p = math.deg(math.acos(math.max(0.2, want / M.ROD_LEN)))
      c.rodAdd = math.max(0, p - K.HOLD.rod)
    end
  end
  c.pose.P = K.HOLD
  Pose.start(c.p, c.pose)
  M.cur = c
  M.stats.started = M.stats.started + 1
  M.last = { rod = rod, area = spot.area, ref = spot.ref, why = spot.why, src = spot.src, bites = c.bites, wait = c.wait }
  return true, c
end

-- the bite's mark: the game's "spotted" mark over Wes (field/Spot60 through the cutscene's list)
local function mark(c)
  local cut = c.f.scripts and c.f.scripts.cut
  local okS, shown = pcall(function() return require("src.colosseum.field.Spot60").add(cut, c.p) end)
  if okS and shown then M.stats.marks = M.stats.marks + 1; c.marked = true
  else pcall(function() require("src.colosseum.ColosseumAudio").play(0x47, c.f.cache) end); c.marked = "sound" end
end

local function setPhase(c, ph) c.phase, c.pt = ph, 0 end

-- per frame (session tick)
function M.update(dt)
  local c = M.cur
  if not c then return end
  c.t = c.t + dt
  c.pt = c.pt + dt
  local p = c.p
  -- the blend in / out
  if c.phase == "out" then c.w = max(0, c.w - dt / M.OUT_T) else c.w = min(1, c.w + dt / M.EASE) end
  c.pose.w = smooth(c.w)
  c.pose.t = c.t
  c.pose.P = poseAt(c)
  local spot = c.spot
  local wy = spot.y
  local butt, tip = rodEnds(c)
  c.gear.rod = { butt = butt, tip = tip, def = c.R, show = c.w > 0.4, crank = c.crank or 0 }
  c.gear.line = c.gear.line or { show = false }
  c.gear.bob = c.gear.bob or { p = { tip[1], tip[2], tip[3] }, show = false, r = 1.05 }
  local bob = c.gear.bob
  if c.phase == "cast" then
    if c.t < M.RELEASE_AT then
      bob.p = { tip[1], tip[2] - 2.2, tip[3] }; bob.show = c.w > 0.6
      c.gear.line = { show = c.w > 0.6, sag = 0, w = 0.24 }
      if not c.whoosh and c.t >= M.SWING_AT then c.whoosh = true; play("whoosh", 0.45) end
    else
      -- the flight: tip at release -> the spot (a parabola)
      if not c.fly then
        local d = sqrt((spot.x - tip[1]) ^ 2 + (spot.z - tip[3]) ^ 2)
        c.fly = { from = { tip[1], tip[2], tip[3] }, T = 0.32 + d / 150, apex = 7 + d * 0.16 }
      end
      local u = min(1, (c.t - M.RELEASE_AT) / c.fly.T)
      local a = c.fly.from
      bob.p = { a[1] + (spot.x - a[1]) * u, a[2] + (wy - a[2]) * u + c.fly.apex * 4 * u * (1 - u), a[3] + (spot.z - a[3]) * u }
      bob.show = true
      c.gear.line = { show = true, sag = 0.5 + 2 * u, w = 0.24 }
      if u >= 1 then
        splash(c, spot.x, wy, spot.z, 12, 16)
        play("splash", 0.55)
        setPhase(c, "wait")
      end
    end
  elseif c.phase == "wait" then
    local bobY = wy + 0.1 + 0.22 * sin(c.pt * 2.6)
    local dx = 0
    if c.nibAt and not c.nib and c.pt >= c.nibAt then c.nib = { t = 0 }; addRipple(c, spot.x, wy, spot.z, 4, 0.8); play("plop", 0.25) end
    if c.nib then
      c.nib.t = c.nib.t + dt
      if c.nib.t < 0.3 then bobY = bobY - 0.7 * sin(c.nib.t / 0.3 * math.pi); dx = 0.3 * sin(c.nib.t * 40) end
    end
    bob.p = { spot.x + dx, bobY, spot.z }
    c.gear.line = { show = true, sag = 2.6 + 0.3 * sin(c.pt * 1.3), w = 0.24 }
    c.ripT = (c.ripT or 0) + dt
    if c.ripT > 1.5 then c.ripT = 0; addRipple(c, spot.x, wy, spot.z, 5, 1.6) end
    if c.pt >= c.wait then
      if c.bites then
        setPhase(c, "bite"); M.stats.bites = M.stats.bites + 1
        mark(c)
        splash(c, spot.x, wy, spot.z, 6, 9)
        play("plop", 0.5)
      else
        c.result = "none"; M.stats.none = M.stats.none + 1
        setPhase(c, "reel")
      end
    end
  elseif c.phase == "bite" then
    -- pulled under, tugging
    local dip = min(1, c.pt / 0.08)
    bob.p = { spot.x + 0.45 * sin(c.pt * 47), wy - 0.6 - 1.4 * dip + 0.35 * sin(c.pt * 31), spot.z + 0.45 * cos(c.pt * 39) }
    c.gear.line = { show = true, sag = 0.4, w = 0.24 }
    c.ripT = (c.ripT or 0) + dt
    if c.ripT > 0.22 then c.ripT = 0; addRipple(c, spot.x, wy, spot.z, 4.5, 0.7) end
    if c.pt >= c.window then c.result = "missed"; M.stats.missed = M.stats.missed + 1; setPhase(c, "reel") end
  elseif c.phase == "hook" then
    if c.pt < dt * 1.5 then splash(c, spot.x, wy, spot.z, 16, 24); play("strike", 0.6) end
    local u = smooth(c.pt / 0.3)
    bob.p = { spot.x, wy - 1.8 + u * 1.2 + 0.4 * sin(c.pt * 50), spot.z }
    c.gear.line = { show = true, sag = 0, w = 0.26 }
    if c.pt >= M.HOOK_T then setPhase(c, "hooked") end
  elseif c.phase == "hooked" then
    bob.p = { spot.x + 0.4 * sin(c.t * 41), wy - 0.8 + 0.3 * sin(c.t * 29), spot.z }
    c.gear.line = { show = true, sag = 0, w = 0.26 }
  elseif c.phase == "reel" then
    -- the bobber skims back to the tip
    if not c.reelFrom then c.reelFrom = { bob.p[1], bob.p[2], bob.p[3] } end
    local u = smooth(c.pt / M.REEL_T)
    local a = c.reelFrom
    local surf = u < 0.75
    bob.p = { a[1] + (tip[1] - a[1]) * u, (surf and (wy - 0.2) or (wy + (tip[2] - 2.2 - wy) * ((u - 0.75) / 0.25))), a[3] + (tip[3] - a[3]) * u }
    c.gear.line = { show = true, sag = 1.2 * (1 - u), w = 0.24 }
    c.crank = (c.crank or 0) + dt * 18
    c.clickT = (c.clickT or 0) + dt
    if c.clickT > 0.07 then c.clickT = 0; play("click", 0.3) end
    if surf then c.ripT = (c.ripT or 0) + dt; if c.ripT > 0.12 then c.ripT = 0; addRipple(c, bob.p[1], wy, bob.p[3], 2.5, 0.6) end end
    if c.pt >= M.REEL_T then setPhase(c, "landed") end
  elseif c.phase == "landed" then
    bob.p = { tip[1], tip[2] - 2.2, tip[3] }
    c.gear.line = { show = true, sag = 0, w = 0.24 }
  elseif c.phase == "out" then
    bob.p = { tip[1], tip[2] - 2.2, tip[3] }
    bob.show = c.w > 0.5
    c.gear.line = { show = c.w > 0.5, sag = 0, w = 0.24 }
    if c.w <= 0 then M.stop() return end
  end
  -- the mark's clock: a + room has no disc script VM, so FieldScripts never runs the cutscene's update (Spot60's
  -- clock) there - the mark stood at its clip's first frame (unseen) and never left. Advance OUR entry when nobody
  -- else did since the last frame, then let Spot60 drop what has run its time.
  local cut = c.f.scripts and c.f.scripts.cut
  if cut and cut.spot60 then
    for _, e in ipairs(cut.spot60) do
      if e.a == p then
        if e._fishT == e.t then e.t = e.t + dt end
        e._fishT = e.t
      end
    end
    pcall(require("src.colosseum.field.Spot60").update, cut, 0)
  end
  -- ripples / drops age
  local keep = {}
  for _, r in ipairs(c.gear.rip) do r.t = r.t + dt; if r.t < r.life then keep[#keep + 1] = r end end
  c.gear.rip = keep
  keep = {}
  for _, d in ipairs(c.gear.drops) do
    d.x, d.y, d.z = d.x + d.vx * dt, d.y + d.vy * dt, d.z + d.vz * dt
    d.vy = d.vy - 70 * dt
    d.life = d.life - dt
    if d.y < d.floor then d.life = 0 end
    if d.life > 0 then keep[#keep + 1] = d end
  end
  c.gear.drops = keep
end

-- A / B during the sequence (true = taken)
function M.press(btn, how)
  local c = M.cur
  if not c then return false end
  M.stats.input[how or "?"] = (M.stats.input[how or "?"] or 0) + 1
  if c.phase == "bite" and btn == "a" then
    c.result = "hooked"; M.stats.hooked = M.stats.hooked + 1
    setPhase(c, "hook")
    return true
  end
  if (c.phase == "wait" or c.phase == "cast") and (btn == "a" or btn == "b") and (c.phase == "wait" or c.t > M.RELEASE_AT + 0.3) then
    c.result = btn == "a" and "early" or "cancelled"
    if btn == "a" then M.stats.early = M.stats.early + 1 else M.stats.cancelled = M.stats.cancelled + 1 end
    setPhase(c, "reel")
    return true
  end
  if c.phase == "bite" and btn == "b" then c.result = "cancelled"; M.stats.cancelled = M.stats.cancelled + 1; setPhase(c, "reel"); return true end
  return true -- every other key is held while the line is out
end

-- the end of the sequence (the pose off, the gear gone)
function M.stop()
  local c = M.cur
  if not c then return end
  Pose.stop(c.pose)
  -- the mark leaves with the sequence (a + room's frozen cutscene list would keep it)
  local cut = c.f and c.f.scripts and c.f.scripts.cut
  if cut and cut.spot60 then
    local keep = {}
    for _, e in ipairs(cut.spot60) do if e.a ~= c.p then keep[#keep + 1] = e end end
    cut.spot60 = #keep > 0 and keep or nil
  end
  M.cur = nil
end

-- the + script that waits on the sequence and says the lines / starts the battle (PlusItems.fish)
function M.script(c, startBattle)
  return function(p)
    p.lock()
    for _ = 1, 60 * 120 do
      if M.cur ~= c then return end
      if c.phase == "hooked" or c.phase == "landed" then break end
      p.wait(0)
    end
    if M.cur ~= c then return end
    if c.phase == "hooked" then
      p.say("items.fish_hooked")
      M.stop()
      M.stats.battles = M.stats.battles + 1
      p.unlock()
      startBattle(c)
      return
    end
    p.say("items.fish_none")
    setPhase(c, "out")
    for _ = 1, 120 do if M.cur ~= c then break end; p.wait(0) end
    if M.cur == c then M.stop() end
    p.unlock()
  end
end

-- ---- the session hooks (per instance: update / input / draw) --------------------------------------------------------
local A_KEYS = { ["return"] = true, space = true, z = true, kpenter = true }
local B_KEYS = { escape = true, backspace = true, x = true }
local function boxOpen(c) local ev = c and c.f and c.f.events; return ev and (ev.box or ev.choiceBox) end

function M.install(s)
  if not s or rawget(s, "_fish16") then return end
  s._fish16 = true
  local oU, oD, oK, oG, oT = s.update, s.draw, s.keypressed, s.gamepadpressed, s.touchpressed
  s.update = function(self, dt)
    local r = oU(self, dt)
    if M.cur and M.cur.s == self then
      local f = self.field and self.field:field()
      if f ~= M.cur.f or f.battle then M.stop() else pcall(M.update, dt) end
    end
    M.tickHoles(self, dt)
    return r
  end
  s.draw = function(self)
    local r = oD(self)
    pcall(M.draw2d, self)
    return r
  end
  s.keypressed = function(self, key)
    local c = M.cur
    if c and c.s == self and not boxOpen(c) then
      if A_KEYS[key] then return M.press("a", "key") end
      if B_KEYS[key] then return M.press("b", "key") end
      return true
    end
    return oK(self, key)
  end
  s.gamepadpressed = function(self, b)
    local c = M.cur
    if c and c.s == self and not boxOpen(c) then
      if b == "a" then return M.press("a", "pad") end
      if b == "b" then return M.press("b", "pad") end
      return true
    end
    return oG(self, b)
  end
  s.touchpressed = function(self, id, x, y)
    local c = M.cur
    if c and c.s == self and not boxOpen(c) then return M.press("a", "touch") end
    return oT(self, id, x, y)
  end
end

-- the room's ice holes (always drawn in their room)
function M.tickHoles(s, dt)
  local f = s.field and s.field:field()
  local name = f and f.rec and f.rec.name
  local spots = name and T.SPOTS[name]
  M.holes = spots and spots.holes or nil
  M.holesF = f
end

-- the gear for a field: the sequence's (if any) + the room's holes
local function gearFor(f)
  local c = M.cur
  local g = { holes = {}, rip = {}, drops = {} }
  if c and c.f == f then g = c.gear; g.holes = {} end
  if M.holes and M.holesF == f and f.player then
    for _, h in ipairs(M.holes) do
      local hx, hz = Spots.holeWorld(f, h)
      if (hx - f.player.x) ^ 2 + (hz - f.player.z) ^ 2 < 1400 * 1400 then g.holes[#g.holes + 1] = { x = hx, y = h.y or 0, z = hz, r = h.r or 6 } end
    end
  end
  return g
end

-- in a + room's / a road's 3D pass (one "-- plus16" line each): light = the room's light set (tint)
function M.draw3d(f, vp, view, light)
  local g = gearFor(f)
  if not ((M.cur and M.cur.f == f) or #g.holes > 0) then return end
  local tint = { 1, 1, 1 }
  local L = light and light.lights
  if L and L.amb then
    local sun = L.inf and L.inf[1]
    for i = 1, 3 do tint[i] = min(1.05, (L.amb[i] or 0.5) + (sun and (sun[3 + i] or 0) or 0.5) * 0.8) end
  end
  Gear.draw3d(g, vp, view, tint)
  -- the bite's mark over Wes (Field.draw3d draws field/Spot60 itself; these passes do not)
  local cut = f.scripts and f.scripts.cut
  if cut and cut.spot60 then
    local okM, eM = pcall(require("src.colosseum.field.Spot60").draw3d, f, vp, view, { flipY = -1, texMatrix = true })
    if not okM then M.markErr = tostring(eM) end
  end
  if M.cur and M.cur.f == f then M.cur.drawn3d = love.timer.getTime() end
end

-- cpfxp2: a disc room's 3D pass (fx/FieldFx.flush, a canvas bound): the same rod, line, bobber, rings and drops as in our own rooms,
-- behind what stands in front of them (the projected lines below stay for a pass without a canvas)
function M.disc3d(f, vp, view)
  local c = M.cur
  if not (c and c.f == f and c.gear) or (c.drawn3d and not c.disc and love.timer.getTime() - c.drawn3d < 0.2) then return end
  c.disc = true
  if Gear.draw3d(c.gear, vp, view, nil) then c.drawn3d = love.timer.getTime() end
end

-- over a disc room (no 3D hook there): the projected gear
function M.draw2d(s)
  local c = M.cur
  if not (c and c.s == s) then return end
  if c.drawn3d and love.timer.getTime() - c.drawn3d < 0.2 then return end
  local f = c.f
  if not (f.viewProj and f.viewMat) or f.battle then return end
  local L = f:layout()
  Gear.draw2d(c.gear, f.viewProj, f.viewMat, L.view)
end

return M
