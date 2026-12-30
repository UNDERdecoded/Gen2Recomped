-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro2): ACT 1 "THE HUNT" (1.2 - 1.7, normal colours) and ACT 2's 2.2 THE LAB (the
-- captors: the disc's own researcher / Cipher characters by index row, at run time) and 2.4 THE EYE (the red eyes close
-- up, the glass cracks). Shot format: CpiShots.lua's header. CpiShots.lua installs these (M.install) with its helpers.
-- Clips (1-based, the battle models' own; kit cplus/intro2 sheets clips_*): MEW 1 idle, 6 curled (stunned, held at 0.15),
-- 8 forward dash; MEWTWO 1 idle, 3 arms-up psychic, 7 flinch, 8 faint (limp, held), 10 crouch.
-- Original code. -- cpintro2

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Set2 = require("src.colosseum.plus.intro.CpiSet2")
local Anime = require("src.colosseum.plus.intro.CpiAnime") -- cpintro9
local M = {}
local sin, cos, pi, rad, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.rad, math.min, math.max, math.abs, math.sqrt
local ramp = Cam.ramp

-- (Mew's 8 "dash" carries ~39 u of root motion over the clip: not usable on a scripted flight path; 2 spins in place)
M.CLIP = { mew = { idle = 1, spin = 2, attack = 3, curl = 6, dash = 8 }, mewtwo = { idle = 1, psychic = 3, flinch = 7, limp = 8, crouch = 10 } }
M.CHARS = { 29, 30, 31 } -- index.characters rows: kenkyuin_b1 (researcher), agent_m_b1 / agent_f_b1 (Cipher)
M.CURL_HOLD = 0.15

-- cpintro3: the lab captors (2.2) and the floor check. ang/r = polar spot on the hall floor (deg, u); con = stands behind
-- that console at r M.CON_STAND facing the dais. NPC_R = body half-width + the idle clip's arm / lean reach (17 u tall
-- characters: ~2.2 u shoulders + ~2.5 u reach + margin).
M.NPC_R = 5
M.CON_STAND = 76
M.CREW = {
  -- (researchers at consoles 1 / 4 / 5: consoles 2 / 3 sit under the dolly's path, a researcher there filled the frame's corner)
  -- cpintro9: the first researcher moved from console 1 to console 6 - at console 1 he stood 40 u under 2.2's opening
  -- camera and only his head and shoulders showed in the bottom-right corner (kit intro9 py/crew22.py projects every
  -- captor along the dolly); the right guard steps back to 322 deg so the two don't stack at the frame's left third
  { who = "npc29", con = 6, phase = 0.0 }, { who = "npc29", con = 4, phase = 0.37 }, { who = "npc29", con = 5, phase = 0.71 },
  { who = "npc30", ang = 214, r = 86, fwd = { 0.55, 0, -0.85 }, phase = 0.2 }, -- the left guard, between consoles 1 / 2 and the wall
  { who = "npc30", ang = 322, r = 86, fwd = { -0.55, 0, -0.85 }, phase = 0.55 }, -- the right guard, behind consoles 5 / 6 -- cpintro9: was 334
  { who = "npc31", ang = 298, r = 88, fwd = { -0.47, 0, 0.88 }, phase = 0.4 }, -- the officer, watching the tubes from behind consoles 4 / 5
  -- cpintro8: two on the FAR side of the dais (between the tubes as 2.2 / 2.3 / 2.5 look across the hall), so the
  -- captors are seen reacting: a researcher logging the procedure and a Cipher agent overseeing it
  { who = "npc29", ang = 82, r = 86, fwd = { -0.14, 0, -0.99 }, phase = 0.6, far = true },
  { who = "npc31", ang = 70, r = 86, fwd = { -0.34, 0, -0.94 }, phase = 0.15, far = true },
}
M.FAR_CREW = { 7, 8 } -- cpintro8: their CREW rows
-- cpintro10: the captors' OWN clips (the field models' animation tables, catalogued clip by clip in a kit harness;
-- clip numbers only - the motion stays on the disc). Researcher kenkyuin_b1 (12): 2 idle, 3 walk, 4 run, 6 startled (arms
-- flung out), 7 head-down stagger, 8 collapsed flat on the floor, 10 adjusting the glasses, 11 explaining. Cipher agents
-- (9): 2 idle, 3 walk, 4 run; agent_m 6 the shock leap (arms up), 7 arms wide / stagger back, 8 a sideways dive into a
-- crouch; agent_f 6 startled, 7 the shock leap, 8 arms wide. They replace cpintro9's hand-keyed cower / flail where they fit.
M.CREW_CLIP = {
  npc29 = { idle = 2, walk = 3, run = 4, startle = 6, stagger = 7, down = 8, glasses = 10, explain = 11 },
  npc30 = { idle = 2, walk = 3, run = 4, shock = 6, recoil = 7, dive = 8 },
  npc31 = { idle = 2, walk = 3, run = 4, startle = 6, shock = 7, recoil = 8 },
}
-- (pure) a captor's clip for a reaction: startle | shock | thrown (in the air) | down (landed) | idle / run ...
function M.crewClip(who, kind)
  local C = M.CREW_CLIP[who]
  if not C then return nil end
  if kind == "startle" then return C.startle or C.recoil end
  if kind == "shock" then return C.shock or C.startle end
  if kind == "thrown" then return C.dive or C.shock or C.startle end
  if kind == "down" then return C.down or C.recoil end
  return C[kind]
end
-- (pure) the facing that lays the researcher's collapse clip (head toward his model -x) with the head along d (outward)
function M.lieFwd(d) return { d[3], 0, -d[1] } end
-- (pure) a thrown captor's clip fields after the throw started tw s ago: in the air the thrown clip (its first half,
-- held through), landing the down clip (researcher: flat, the model turned upright as the clip lies him down, head
-- outward along d) or the recoil's last frame (agents, who stay propped up on the thrown tilt). Returns clip, hold,
-- blend, and the up / fwd overrides (nil = keep the throw's)
function M.crewThrown(who, tw, d, up, fwd)
  local C = M.CREW_CLIP[who]
  if not C then return nil end
  if tw < 0.55 then return M.crewClip(who, "thrown"), 0.12 + 0.4 * Cam.clamp01(tw / 0.55), 0.15 end
  if C.down then
    local k = ramp(tw, 0.55, 0.9, Cam.smooth)
    return C.down, 0.5, 0.35, Cam.norm(Cam.lerp3(up, { 0, 1, 0 }, k)), Cam.norm(Cam.lerp3(fwd, M.lieFwd(d), k))
  end
  return C.recoil or C.idle, 1, 0.3
end
-- (pure) is a body of radius rad at (x, z) on clear lab floor? -> ok, what it hits
function M.labClear(x, z, rad0)
  local r = sqrt(x * x + z * z)
  if r + rad0 > Set.LAB_R - 9 then return false, "wall" end -- the skirting starts at R - 9
  if r - rad0 < 58 then return false, "dais" end
  for _, t in ipairs({ { 52, 58, 11 }, { -52, 58, 11 } }) do -- the concentrate tanks' bases
    local dx, dz = x - t[1], z - t[2]
    if sqrt(dx * dx + dz * dz) < t[3] + rad0 then return false, "tank" end
  end
  for i = 0, 5 do -- the console boxes: r 60..70 (the tilted top to ~70), +-8 u sideways, at 200 + 28 i deg
    local a = rad(200 + i * 28)
    local u = x * cos(a) + z * sin(a) -- along the radius
    local v = -x * sin(a) + z * cos(a) -- sideways
    if u > 60 - rad0 and u < 70 + rad0 and abs(v) < 8 + rad0 then return false, "console " .. (i + 1) end
  end
  return true
end
-- (pure) every captor's floor spot (the same rule 2.2 uses)
function M.crewSpots()
  local out = {}
  for _, c in ipairs(M.CREW) do
    local pos
    if c.con then local a = rad(200 + (c.con - 1) * 28); pos = { cos(a) * M.CON_STAND, 0, sin(a) * M.CON_STAND }
    elseif c.ang then local a = rad(c.ang); pos = { cos(a) * c.r, 0, sin(a) * c.r } end
    out[#out + 1] = { who = c.who, pos = pos }
  end
  return out
end

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function sets(S)
  local A = S.sets
  if not A.act1 then
    local low = S.low
    A.act1 = { drone = Set2.drone(low), lattice = Set2.lattice(low), beam = Set2.beam(low), petal = Set2.petal() }
  end
  return A.act1
end
local function peakSet(S)
  if not S.sets.peak then S.sets.peak = Set2.peak(S.low); S.sets.pylon = Set2.pylon(S.low) end
  if S.sets.summit == nil then -- cpintro8: boulders, cornices and ice shards round the summit (CpiSet8.summit)
    local ok, m = pcall(require("src.colosseum.plus.intro.CpiSet8").summit, Gfx, S.low)
    S.sets.summit = ok and m or false
  end
  return S.sets.peak, S.sets.pylon
end
local function colM(top, r, L) return { r, 0, 0, top[1], 0, -L, 0, top[2], 0, 0, r, top[3], 0, 0, 0, 1 } end
local function coneM(p, d, L, r)
  local ref = abs(d[2]) < 0.9 and { 0, 1, 0 } or { 1, 0, 0 }
  local x = Cam.norm(Cam.cross(d, ref))
  local z = Cam.cross(x, d)
  return { x[1] * r, d[1] * L, z[1] * r, p[1], x[2] * r, d[2] * L, z[2] * r, p[2], x[3] * r, d[3] * L, z[3] * r, p[3], 0, 0, 0, 1 }
end
local function drawDrone(R, A, pos, away, t)
  local m = Cam.model(pos, away, { 0, 1, 0 }, 1)
  R:lit(A.drone.body, m)
  R:lit(A.drone.glow, m, 1, 0.75 + 0.25 * sin(t * 13))
end
local function addGlass(R, fn) local g = love.graphics; g.setBlendMode("add"); fn(); g.setBlendMode("alpha") end
local function burst(S, p, n, col, sp, life, size, grav)
  for _ = 1, n do
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-sp, sp), rnd(0, sp * 1.2), rnd(-sp, sp) }, life = rnd(life * 0.6, life), size = rnd(size * 0.5, size),
      grow = 1.8, grav = grav or 30, drag = 1.2, col = col })
  end
end
-- the belly iris: 8 blades; open = 1 (pulled out under the collar) .. 0 (shut)
local function drawIris(R, A, H, centre, open, scale)
  for k = 0, 7 do
    local m = Cam.mul4(H.rotYm(k * pi / 4 + open * 0.55, centre, scale), { 1, 0, 0, open * 0.95, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 })
    R:lit(A.petal, m)
  end
end

function M.install(Sh, shots, H)
  Sh.CHARS = M.CHARS
  Sh.H.npc = 17
  Sh.CLIP = M.CLIP
  local SKY_DAWN, SUN_DAWN = H.SKY_DAWN, H.SUN_DAWN
  local SKY_NIGHT = { zenith = { 0.01, 0.02, 0.07 }, horizon = { 0.05, 0.09, 0.18 }, sunCol = { 0.35, 0.4, 0.55 }, cloudLit = { 0.22, 0.28, 0.42 },
    cloudDark = { 0.03, 0.04, 0.09 }, cloudY = -1700, cloudK = 0.0008, cirrus = 0, night = 1 }
  local MOON = Cam.norm({ 0.35, -0.42, 0.84 })

  -- 1.2 THE SHADOW: low under MEW looking up; the AERIE slides over the sun and the clouds turn blue; three drones drop
  shots["1.2"] = { name = "THE SHADOW", dur = 5.0, run = function(S, lt, dt)
    local A = sets(S)
    local Lsun = Cam.norm({ 0.25, 0.62, -0.74 })
    local side = Cam.norm(Cam.cross(Lsun, { 0, 1, 0 }))
    local p = { sin(lt * 0.8) * 5, 50 + sin(lt * 1.3) * 2.5, -lt * 8 }
    local ac = Cam.add(Cam.scale(Lsun, 1150), Cam.scale(side, -560 + lt * 120))
    ac = Cam.add(ac, { 0, 0, -lt * 8 })
    local amodel = H.tiltM(0.3 + lt * 0.01, rad(3), ac, 1)
    local cm = (S.centers and S.centers.mew) or Cam.add(p, { 0, 8, 0 }) -- Mew's posed centre (its idle hovers above the origin)
    local eye = Cam.add(cm, { -9, -16, 22 - lt * 0.8 })
    local look = Cam.lerp3(cm, ac, 0.28 + 0.06 * ramp(lt, 0, 5))
    S.cam = { eye = eye, at = look, fov = 50 - lt * 1.2, roll = 3 * sin(lt * 0.5) }
    local ang = math.acos(max(-1, min(1, Cam.dot(Cam.norm(Cam.sub(ac, eye)), Lsun))))
    local e = 1 - ramp(ang, 0.06, 0.3) -- the eclipse
    local sunDir = Cam.scale(Lsun, -1)
    S.sky = H.sky(SKY_DAWN, sunDir, { sunCol = Cam.scale(SKY_DAWN.sunCol, 1 - 0.85 * e), cloudLit = Cam.lerp3(SKY_DAWN.cloudLit, { 0.42, 0.52, 0.78 }, e),
      cloudDark = Cam.lerp3(SKY_DAWN.cloudDark, { 0.16, 0.2, 0.38 }, e), horizon = Cam.lerp3(SKY_DAWN.horizon, { 0.55, 0.62, 0.8 }, e * 0.7) })
    S.env = H.envOut(sunDir, Cam.lerp3({ 1.15, 0.92, 0.72 }, { 0.18, 0.22, 0.34 }, e), S.sky.horizon, 0.00006, Cam.lerp3({ 0.55, 0.6, 0.78 }, { 0.3, 0.36, 0.55 }, e), { 0.5, 0.42, 0.42 })
    local drones = {}
    for i, eng in ipairs(S.sets.aerie and S.sets.aerie.engines or {}) do
      if i <= 3 then
        local st = H.apply(amodel, eng)
        local k = ramp(lt, 2.0 + i * 0.25, 5.0 + i * 0.25, Cam.easeIn)
        local tgt = Cam.add(p, { (i - 2) * 70, 120, -260 })
        local dp = Cam.lerp3(st, tgt, k * 0.75)
        drones[i] = dp
        if k > 0 and love.math.random() < dt * 40 then Gfx.emit(S.pool, { pos = dp, vel = { 0, 8, 0 }, life = 0.7, size = rnd(3, 5), grow = 1.5, col = { 0.4, 0.85, 1.0, 0.5 }, add = true }) end
      end
    end
    if lt > 2.2 and not S.mem.drop then S.mem.drop = true; S.sound(H.SOUND.clank) end
    S.set = function(R)
      H.drawAerie(R, amodel, S.T)
      for _, dp in ipairs(drones) do drawDrone(R, A, dp, Cam.norm(Cam.sub(dp, p)), S.T) end
    end
    S.glass = function(R) R:lit(R.sets.aerie.glass, amodel, 0.32, 0.4) end
    S.actors = { { who = "mew", pos = p, fwd = Cam.norm(Cam.add(Cam.sub(ac, p), { 0, -900, 0 })), up = { 0, 1, 0.2 }, shadow = 0, light = Cam.lerp3({ 0.9, 0.82, 0.82 }, { 0.55, 0.62, 0.85 }, e), clip = M.CLIP.mew.idle } }
    S.grade = { bloom = 0.9 - 0.4 * e, thresh = 0.72, lift = Cam.lerp3({ 0.03, 0.01, 0.03 }, { 0.0, 0.02, 0.06 }, e), gain = Cam.lerp3({ 1.02, 0.97, 0.94 }, { 0.88, 0.95, 1.08 }, e),
      sat = 1.08 - 0.2 * e, vig = 0.45 + 0.15 * e, fade = 1 - ramp(lt, 0, 0.5) }
  end }

  -- 1.3 THE CHASE: tracking with MEW over the clouds; the drones' lattice beams; the hexagon STASIS LATTICE closes
  shots["1.3"] = { name = "THE CHASE", dur = 6.0, run = function(S, lt, dt)
    local A = sets(S)
    local TC = 4.5
    local u = lt < TC and lt or TC + (1 - math.exp(-(lt - TC) * 3)) / 3
    local function path(t) return { t * 62, 58 + sin(t * 2.1) * 7 + sin(t * 5.3) * 1.5, sin(t * 1.5) * 16 } end
    local p, q = path(u), path(u + 0.05)
    local caught = lt >= TC
    local cm = (S.centers and S.centers.mew) or Cam.add(p, { 0, 8, 0 })
    S.mem.cm = S.mem.cm and Cam.lerp3(S.mem.cm, cm, min(1, dt * 8)) or cm -- a lagged follow (handheld feel, no jitter)
    cm = S.mem.cm
    S.cam = { eye = { cm[1] - 22 + lt * 1.5, cm[2] + 5 - lt * 0.3, cm[3] - 36 + lt * 0.4 }, at = { cm[1] + 5 - lt, cm[2], cm[3] }, fov = 44 - ramp(lt, 3.8, 6, Cam.smooth) * 6, roll = sin(lt * 1.1) * 3 }
    S.sky = H.sky(SKY_DAWN, SUN_DAWN, { cloudLit = { 0.62, 0.66, 0.82 }, cloudDark = { 0.22, 0.25, 0.42 }, sunCol = { 0.45, 0.4, 0.38 }, cloudY = -10 })
    S.env = H.envOut(SUN_DAWN, { 0.55, 0.55, 0.62 }, { 0.62, 0.62, 0.75 }, 0.00007, { 0.42, 0.48, 0.66 }, { 0.42, 0.38, 0.42 })
    local drones = {}
    for i = 1, 3 do
      local lag = (i - 2) * 0.12
      local pp = path(max(0, u - 0.55 + lag))
      drones[i] = { pp[1] - 8, pp[2] + 12 + 6 * sin(lt * 1.7 + i * 2), pp[3] + (i - 2) * 24 + sin(lt * 1.3 + i) * 5 }
    end
    local lat = ramp(lt, 3.3, TC + 0.15, Cam.easeOut)
    local ribbons = {}
    for i, d in ipairs(drones) do
      local on = lt > 1.0 and lt < TC and (sin(lt * 7 + i * 2.1) > 0.1 or lt > 3.3)
      if on then
        local miss = (1 - ramp(lt, 2.4, 3.4)) * 9
        local hit = { p[1] + sin(lt * 23 + i) * miss, p[2] + 4 + cos(lt * 19 + i) * miss * 0.6, p[3] + sin(lt * 17 + i * 3) * miss }
        local mid = Cam.add(Cam.lerp3(d, hit, 0.5), { rnd(-1, 1), rnd(-1, 1), rnd(-1, 1) })
        ribbons[#ribbons + 1] = { pts = { { d[1], d[2] - 3, d[3] }, mid, hit }, w = 0.9, col = (i == 2) and { 1.0, 0.8, 0.35 } or { 0.4, 0.95, 1.0 }, a = 0.95 }
        if love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = hit, vel = { rnd(-20, 20), rnd(-20, 20), rnd(-20, 20) }, life = 0.35, size = rnd(0.4, 0.9), stretch = 2.5, drag = 2, col = { 0.7, 1.0, 1.0, 1 }, add = true }) end
      end
    end
    S.ribbons = ribbons
    ribbons[#ribbons + 1] = { actor = "mew", len = 30, w = 1.0, col = { 1.0, 0.55, 0.78 }, a = caught and 0 or 0.55 }
    if caught and not S.mem.shut then
      S.mem.shut = lt; S.sound(H.SOUND.lattice, 0.8) -- cpintro6
      burst(S, Cam.add(p, { 0, 4, 0 }), S.low and 30 or 70, { 0.7, 1.0, 1.0, 0.9 }, 30, 0.6, 1.2, 0)
    end
    local cageC = Cam.add(p, { 0, 4.5, 0 })
    local cageR = Cam.lerp(36, 8.2, lat)
    S.set = function(R) for _, d in ipairs(drones) do drawDrone(R, A, d, Cam.norm(Cam.sub(d, p)), S.T) end end
    S.glass = function(R)
      if lat > 0 then addGlass(R, function()
        local bb = R.bodies and R.bodies.mew -- cptrail5: centred on Mew's posed body this frame, never smaller than it
        local cC, cR = cageC, cageR
        if bb and bb.T == R.T then cC, cR = bb.c, max(cageR, bb.r) end
        R:lit(A.lattice, Cam.model(cC, { sin(S.T * 0.7), 0.2, cos(S.T * 0.7) }, { 0, 1, 0 }, cR), 0.3 * lat, 0.55)
      end) end
    end
    local mewSpec = { who = "mew", pos = p, fwd = Cam.sub(q, p), up = { 0.25 * sin(lt * 2), 1, 0 }, shadow = 0, light = { 0.7, 0.72, 0.85 }, clip = caught and M.CLIP.mew.curl or M.CLIP.mew.spin, rate = caught and 0 or 1.1,
      bodyBox = true } -- cptrail5: the posed body box (the lattice centres on it)
    if caught then mewSpec.hold = M.CURL_HOLD; mewSpec.fwd = { 0, 0, -1 } end
    -- cpintro9 (USER: "custom animations ... actiony like a live action anime"): Mew BARREL-ROLLS through the volley (1.55,
    -- 2.75: a full turn about its flight line with a sideways jink away from the bolts), a speed ramp through the chase,
    -- slow-mo as the lattice closes, then the catch hits: hit-stop, an inverted impact frame, speed lines, the cage's kick
    if not caught then
      local ang = Anime.roll(lt, 1.55, 0.55, 1) + Anime.roll(lt, 2.75, 0.5, -1)
      local jk = Anime.bump(lt, 1.5, 0.7) * 3.2 - Anime.bump(lt, 2.7, 0.65) * 2.8 -- (6 / 5 + a lift pushed Mew out of the top of the frame)
      Anime.rollAbout(mewSpec, ang, 7) -- (about its body centre: CpiShots.MEW_ROLL_C)
      mewSpec.pos = { p[1], p[2], p[3] + jk }
      if lt > 1.0 and lt < 3.3 then Anime.lines(S, cm, 0.16) end
      if lt > 1.45 and lt < 1.62 then Anime.smear(S, -0.012, 0) end
    else
      mewSpec.fx = Anime.OFF and nil or { { "bend", "spine", 0.25 * Anime.bump(lt, TC, 0.5), { 1, 0, 0 } } } -- the jolt folds it
    end
    Anime.slow(S, lt, { { 0.3, 1.4, 1.25 }, { 2.0, 2.6, 1.2 }, { TC - 0.45, TC, 0.5 } })
    Anime.hit(S, "c13_catch", lt, TC, { stop = 0.1, invert = 0.05, flash = 0.3, kick = 1.6, lines = 0.35, zoom = 0.06, at = Cam.add(p, { 0, 4, 0 }) })
    S.actors = { mewSpec }
    local fl = S.mem.shut and (1 - ramp(lt, S.mem.shut, S.mem.shut + 0.4)) or 0
    S.shake = fl * 0.8 + 0.15
    S.grade = { bloom = 0.6, thresh = 0.8, lift = { 0.01, 0.02, 0.05 }, gain = { 0.95, 0.98, 1.06 }, sat = 0.98, vig = 0.5, flash = fl * 0.3, fade = 1 - ramp(lt, 0, 0.25) + ramp(lt, 5.6, 6.0) }
  end }

  -- 1.4 REELED IN: wide from below; the lattice is winched up the tractor column into the belly; the iris shuts
  shots["1.4"] = { name = "REELED IN", dur = 5.0, run = function(S, lt, dt)
    local A = sets(S)
    local AC = { 0, 520, 0 }
    local amodel = H.tiltM(0.5 + lt * 0.012, rad(1), AC, 1)
    local irisY = AC[2] - 206
    local cy = Cam.lerp(-30, irisY - 10, ramp(lt, 0.2, 3.7, Cam.smoother))
    local cage = { 0, cy, 0 }
    local open = 1 - ramp(lt, 3.75, 4.45)
    S.cam = { eye = { 150, -170 + lt * 12, -300 }, at = Cam.lerp3({ 0, 60, 0 }, { 0, irisY - 70, 0 }, ramp(lt, 0, 5)), fov = 50 - lt, roll = -4 }
    S.sky = H.sky(SKY_DAWN, SUN_DAWN, { cloudY = -700, cloudLit = { 0.75, 0.72, 0.8 } })
    S.env = H.envOut(SUN_DAWN, { 0.95, 0.82, 0.7 }, SKY_DAWN.horizon, 0.00006, { 0.5, 0.56, 0.75 }, { 0.5, 0.44, 0.45 })
    S.env.points = { { { 0, cy, 0 }, { 0.2, 0.6, 0.8 } } }
    if open < 1 and open > 0 and love.math.random() < dt * 20 then Gfx.emit(S.pool, { pos = { rnd(-14, 14), irisY, rnd(-14, 14) }, vel = { rnd(-8, 8), -10, rnd(-8, 8) }, life = 0.5, size = 0.8, stretch = 2, col = { 1, 0.8, 0.4, 1 }, add = true }) end
    if open <= 0 and not S.mem.shut then S.mem.shut = lt; S.sound(H.SOUND.clank) end
    if love.math.random() < dt * 50 and open > 0.2 then
      Gfx.emit(S.pool, { pos = { rnd(-10, 10), rnd(-200, irisY - 20), rnd(-10, 10) }, vel = { 0, rnd(50, 90), 0 }, life = 1.6, size = rnd(0.8, 1.8), stretch = 3, col = { 0.5, 0.95, 1.0, 0.8 }, add = true })
    end
    S.set = function(R)
      H.drawAerie(R, amodel, S.T)
      drawIris(R, A, H, { 0, irisY, 0 }, open, 17)
    end
    S.glass = function(R)
      R:lit(R.sets.aerie.glass, amodel, 0.32, 0.4)
      addGlass(R, function()
        if open > 0.05 then
          R:lit(A.beam.column, colM({ 0, irisY, 0 }, 13, irisY + 400), 0.07 * open, 1.0)
          R:lit(A.beam.column, colM({ 0, irisY, 0 }, 5, irisY + 400), 0.12 * open, 1.0)
        end
        local bb = R.bodies and R.bodies.mew -- cptrail5: centred on Mew's posed body this frame, never smaller than it
        local cC, cR = Cam.add(cage, { 0, 4.5, 0 }), 8.2
        if bb and bb.T == R.T then cC, cR = bb.c, math.max(8.2, bb.r) end
        R:lit(A.lattice, Cam.model(cC, { sin(S.T * 0.5), 0, cos(S.T * 0.5) }, { 0, 1, 0 }, cR), 0.6, 1.0)
      end)
    end
    S.actors = { { who = "mew", pos = cage, fwd = { 0.3, 0, -1 }, shadow = 0, light = { 0.7, 0.85, 0.95 }, clip = M.CLIP.mew.curl, hold = M.CURL_HOLD, rate = 0, bodyBox = true } } -- cptrail5: bodyBox
    local fl = S.mem.shut and (1 - ramp(lt, S.mem.shut, S.mem.shut + 0.3)) or 0
    S.shake = fl * 1.0
    S.grade = { bloom = 1.0, thresh = 0.66, lift = { 0.02, 0.02, 0.05 }, gain = { 1.0, 0.98, 1.0 }, sat = 1.02, vig = 0.5, flash = fl * 0.3, fade = 1 - ramp(lt, 0, 0.5) + ramp(lt, 4.5, 5.0) }
  end }

  -- the glacier: night, aurora; searchlight cones sweep the snow (sources high above)
  local function glacier(S, lt, dt, extraPoints)
    local peak = peakSet(S)
    S.sky = H.sky(SKY_NIGHT, MOON)
    local tg = {}
    for i = 1, 2 do tg[i] = { cos(lt * 0.45 + i * 2.4) * 60, Set2.peakHeight(cos(lt * 0.45 + i * 2.4) * 60, sin(lt * 0.38 + i * 1.7) * 55) + 1, sin(lt * 0.38 + i * 1.7) * 55 } end
    local pts = { { Cam.add(tg[1], { 0, 30, 0 }), { 0.32, 0.36, 0.45 } }, { Cam.add(tg[2], { 0, 30, 0 }), { 0.32, 0.36, 0.45 } }, { { 0, 420, -500 }, { 0.05, 0.22, 0.12 } } }
    for _, p in ipairs(extraPoints or {}) do pts[#pts + 1] = p end
    S.env = { sunDir = MOON, sunCol = { 0.32, 0.4, 0.62 }, ambTop = { 0.12, 0.17, 0.3 }, ambBot = { 0.05, 0.06, 0.1 }, fogCol = { 0.04, 0.07, 0.14 }, fogDen = 0.00035, points = pts }
    if love.math.random() < dt * (S.low and 25 or 60) then
      Gfx.emit(S.pool, { pos = { rnd(-160, 160), rnd(-10, 90), rnd(-200, 120) }, vel = { 18, rnd(-6, -2), 4 }, life = 3.5, size = rnd(0.3, 0.7), col = { 0.9, 0.95, 1.0, 0.8 } })
    end
    return peak, tg
  end
  local SRC = { { -230, 430, 160 }, { 240, 410, 120 } }
  local function searchlights(R, A, tg)
    addGlass(R, function()
      for i = 1, 2 do
        local d = Cam.sub(tg[i], SRC[i])
        local L = Cam.len(d)
        R:lit(A.beam.cone, coneM(SRC[i], Cam.norm(d), L, 26), 0.05, 1.0)
      end
    end)
  end

  -- 1.5 GLACIER, NIGHT: a slow push in on the peak under the aurora; MEWTWO floats, meditating
  shots["1.5"] = { name = "GLACIER, NIGHT", dur = 5.0, run = function(S, lt, dt)
    local A = sets(S)
    local peak, tg = glacier(S, lt, dt)
    local k = ramp(lt, 0, 5, Cam.smooth)
    S.cam = { eye = Cam.lerp3({ -70, 70, -430 }, { -20, 20, -92 }, k), at = { 0, 15 - 3 * k, 0 }, fov = 36, roll = 1.5 }
    S.set = function(R) R:lit(peak); if S.sets.summit then R:lit(S.sets.summit) end end -- cpintro8: + the summit dressing
    S.glass = function(R) searchlights(R, A, tg) end
    S.actors = { { who = "mewtwo", pos = { 0, 6 + sin(lt * 0.9) * 0.8, 0 }, fwd = { -0.1, 0, -1 }, shadow = 0, light = { 0.6, 0.7, 0.95 }, clip = M.CLIP.mewtwo.idle, rate = 0.3 } }
    S.grade = { bloom = 0.9, thresh = 0.6, lift = { 0.0, 0.02, 0.05 }, gain = { 0.9, 1.0, 1.1 }, sat = 0.95, vig = 0.55, fade = 1 - ramp(lt, 0, 1.0) }
  end }

  -- 1.6 THE DAMPER: an orbit round MEWTWO; a psychic wave throws two drones into the ice; three damper pylons slam in and
  -- raise a field; MEWTWO sinks down
  local PYL = {}
  for i = 0, 2 do local a = rad(90 + i * 120); PYL[i + 1] = { cos(a) * 44, sin(a) * 44 } end
  shots["1.6"] = { name = "THE DAMPER", dur = 6.0, run = function(S, lt, dt)
    local A = sets(S)
    local m = S.mem
    local _, pylon = peakSet(S)
    local field = ramp(lt, 3.5, 4.1)
    local peak, tg = glacier(S, lt, dt, field > 0 and { { { 0, 40, 0 }, { 0.2 * field, 0.08 * field, 0.36 * field } } } or nil) -- cpintro8: .3/.12/.5 blew the snow out white under Mewtwo at 5 s
    local ca = rad(205) + lt * 0.33
    local cr = 92 - lt * 5
    S.cam = { eye = { cos(ca) * cr, 20 + lt * 1.2, sin(ca) * cr }, at = { 0, 14 - ramp(lt, 4.2, 5.6) * 5, 0 }, fov = 40 }
    -- the drones: in, thrown, crashed
    local drones = {}
    local HIT = 1.15
    for i, s in ipairs({ -1, 1 }) do
      local p0, p1 = { s * 300, 140, -260 }, { s * 42, 26, -34 }
      local dp
      if lt < HIT then dp = Cam.lerp3(p0, p1, ramp(lt, 0, HIT, Cam.easeOut))
      else
        local t = min(lt - HIT, 0.85)
        dp = { p1[1] + s * 120 * t, p1[2] + 40 * t - 110 * t * t, p1[3] - 90 * t }
        if lt - HIT >= 0.85 and not m["crash" .. i] then m["crash" .. i] = lt; S.sound(H.SOUND.blast, 0.8); --[[cpintro6]] burst(S, dp, S.low and 30 or 70, { 0.92, 0.96, 1.0, 0.7 }, 26, 1.6, 4, 25) end
      end
      drones[i] = dp
    end
    if lt >= HIT and not m.wave then
      m.wave = lt; S.sound(H.SOUND.psywave) -- cpintro6
      for i = 1, S.low and 50 or 120 do local an = i / (S.low and 50 or 120) * 2 * pi
        Gfx.emit(S.pool, { pos = { 0, 16, 0 }, vel = { cos(an) * 150, rnd(-6, 6), sin(an) * 150 }, life = 0.8, size = 2.6, drag = 2.2, col = { 0.6, 0.8, 1.0, 0.45 }, add = true }) end
    end
    -- the pylons: dropped one after another, driven into the ice
    local pyl = {}
    for i, pp in ipairs(PYL) do
      local t0 = 2.5 + (i - 1) * 0.28
      local y = Cam.lerp(320, Set2.peakHeight(pp[1], pp[2]) - 6, ramp(lt, t0, t0 + 0.32, Cam.easeIn))
      pyl[i] = { pp[1], y, pp[2] }
      if lt >= t0 + 0.32 and not m["p" .. i] then m["p" .. i] = lt; S.sound(H.SOUND.slam, 0.8); if i == 3 then S.sound(H.SOUND.damper, 0.7) end; --[[cpintro6]] burst(S, { pp[1], y + 6, pp[2] }, S.low and 20 or 45, { 0.9, 0.95, 1.0, 0.6 }, 18, 1.2, 3, 20) end
    end
    local ribbons = {}
    if field > 0 then
      for i = 1, 3 do
        local a, b = pyl[i], pyl[i % 3 + 1]
        local ta, tb = { a[1], a[2] + 35.5, a[3] }, { b[1], b[2] + 35.5, b[3] }
        local pts = { ta }
        for k = 1, 5 do local q = Cam.lerp3(ta, tb, k / 6); pts[#pts + 1] = { q[1] + rnd(-3, 3), q[2] + rnd(-4, 4), q[3] + rnd(-3, 3) } end
        pts[#pts + 1] = tb
        ribbons[#ribbons + 1] = { pts = pts, w = 0.7, col = { 0.8, 0.55, 1.0 }, a = field }
        if sin(lt * 31 + i * 2) > 0.3 then
          local tgt = { rnd(-3, 3), rnd(8, 22), rnd(-3, 3) }
          ribbons[#ribbons + 1] = { pts = { ta, Cam.add(Cam.lerp3(ta, tgt, 0.5), { rnd(-4, 4), rnd(-4, 4), rnd(-4, 4) }), tgt }, w = 0.5, col = { 0.85, 0.7, 1.0 }, a = field * 0.8 }
        end
      end
    end
    S.ribbons = ribbons
    S.set = function(R)
      R:lit(peak)
      if S.sets.summit then R:lit(S.sets.summit) end -- cpintro8
      for _, d in ipairs(drones) do drawDrone(R, A, d, { 0, 0.3, -1 }, S.T) end
      for _, p in ipairs(pyl) do local mm = Cam.model(p, { 0, 0, 1 }, { 0, 1, 0 }, 1); R:lit(pylon.body, mm); R:lit(pylon.glow, mm, 1, 0.22 + 0.38 * field) end -- cpintro4: field bands dimmer (were 0.4 + 0.6: blew out in the bloom)
    end
    S.glass = function(R)
      searchlights(R, A, tg)
      if field > 0 then addGlass(R, function() R:lit(A.beam.column, colM({ 0, 42, 0 }, 46, 48), 0.03 * field * (0.8 + 0.2 * sin(S.T * 20)), 0.8, { 0.7, 0.4, 1.0 }) end) end
    end
    local spec = { who = "mewtwo", pos = { 0, 6 + sin(lt * 0.9) * 0.8, 0 }, fwd = { -0.15, 0, -1 }, shadow = 0, light = Cam.lerp3({ 0.6, 0.7, 0.95 }, { 0.8, 0.6, 1.0 }, field), clip = M.CLIP.mewtwo.idle, rate = 0.4 }
    if lt > 0.55 and lt < 2.4 then spec.clip, spec.once, spec.rate = M.CLIP.mewtwo.psychic, true, 1.3 end
    if lt >= 3.6 and lt < 4.6 then spec.clip, spec.rate = M.CLIP.mewtwo.flinch, 1.0 end
    if lt >= 4.6 then spec.clip, spec.once, spec.rate = M.CLIP.mewtwo.limp, true, 0.8; spec.pos = { 0, Cam.lerp(6, 0, ramp(lt, 4.6, 5.6)), 0 } end
    -- cpintro9 (USER: "custom animations ... live action anime"): MEWTWO's psychic blast gets a wind-up (both arms drawn
    -- back and wide, the body coiling), the HAND THRUST at HIT (each hand flung at its drone: drone 1 on its left, 2 on its
    -- right), a tail lash with it and a whipping tail through the fight; the damper field's first jolt (3.6) snaps it back.
    -- Direction: slow-mo into the blast, hit-stop + impact frame + speed lines on it, a fast ramp while the drones fall,
    -- a kick and snow kicked up for each pylon, a smaller hit on the jolt.
    if not Anime.OFF then
      local wind = ramp(lt, 0.55, 1.05) * (1 - ramp(lt, 1.05, 1.18))
      local thrust = ramp(lt, 1.08, 1.2) * (1 - ramp(lt, 1.9, 2.5))
      local fx = {}
      if wind > 0 then
        fx[#fx + 1] = { "aim", "armL", { 0.9, 0.15, -0.45 }, 0.75 * wind }; fx[#fx + 1] = { "aim", "armR", { -0.9, 0.15, -0.45 }, 0.75 * wind } -- cpintro10: 0.55 -> 0.75 (arms 20-27 R / 32-40 L verified by close-up probes)
        fx[#fx + 1] = { "bend", "spine", -0.14 * wind, { 1, 0, 0 } }
      end
      if thrust > 0 then
        fx[#fx + 1] = { "bend", "spine", 0.12 * thrust, { 1, 0, 0 } }
        fx[#fx + 1] = { "aim", "armL", { 0.72, 0.3, 0.62 }, thrust }; fx[#fx + 1] = { "aim", "armR", { -0.72, 0.3, 0.62 }, thrust } -- cpintro10: full aim (0.85 left the hands short of the drones)
      end
      local jolt = lt >= 3.6 and math.exp(-(lt - 3.6) * 4) * ramp(lt, 3.6, 3.68) or 0
      if jolt > 0.01 then fx[#fx + 1] = { "bend", "spine", -0.3 * jolt, { 1, 0, 0 } }; fx[#fx + 1] = { "bend", "head", -0.35 * jolt, { 1, 0, 0.3 } } end
      local lash = Anime.bump(lt, 1.08, 0.5)
      fx[#fx + 1] = { "whip", "tail", 0.22 + 0.5 * lash, lt * (lt < 4.6 and 6 or 2) }
      spec.fx = fx
    end
    Anime.slow(S, lt, { { 0.75, 1.15, 0.55 }, { 1.5, 2.45, 1.45 }, { 4.7, 5.6, 1.15 } })
    Anime.hit(S, "c16_blast", lt, HIT, { stop = 0.1, invert = 0.05, flash = 0.2, kick = 1.8, lines = 0.4, zoom = 0.08, at = { 0, 16, 0 } })
    for i, pp in ipairs(PYL) do
      if m["p" .. i] then Anime.hit(S, "c16_pyl" .. i, lt, m["p" .. i], { kick = 1.0 + (i == 3 and 0.6 or 0), dust = { pos = { pp[1], Set2.peakHeight(pp[1], pp[2]), pp[2] }, n = S.low and 12 or 26, col = { 0.92, 0.95, 1.0, 0.7 }, spread = 10 } }) end
    end
    Anime.hit(S, "c16_jolt", lt, 3.6, { stop = 0.06, flash = 0.18, kick = 1.2, lines = 0.2, at = { 0, 16, 0 } })
    S.actors = { spec }
    local hit = 0
    for _, k in ipairs({ "wave", "crash1", "crash2", "p1", "p2", "p3" }) do if m[k] then hit = max(hit, 1 - ramp(lt, m[k], m[k] + 0.35)) end end
    S.shake = hit * 1.1
    S.grade = { bloom = 0.95, thresh = 0.6, lift = { 0.01, 0.02, 0.05 }, gain = Cam.lerp3({ 0.9, 1.0, 1.1 }, { 1.0, 0.92, 1.1 }, field), sat = 0.98, vig = 0.55,
      flash = m.wave and (1 - ramp(lt, m.wave, m.wave + 0.3)) * 0.45 or 0, fade = 1 - ramp(lt, 0, 0.3) }
  end }

  -- 1.7 TAKEN: straight up the tractor column - MEWTWO rises limp into the belly; the iris shuts
  shots["1.7"] = { name = "TAKEN", dur = 4.0, run = function(S, lt, dt)
    local A = sets(S)
    local AC = { 0, 430, 0 }
    local amodel = H.tiltM(lt * 0.02, 0, AC, 1)
    local irisY = AC[2] - 206
    local y = Cam.lerp(4, irisY - 14, ramp(lt, 0.1, 3.4, Cam.smoother))
    local open = 1 - ramp(lt, 3.35, 3.85)
    S.cam = { eye = { 10, -30 + lt * 20, -24 }, at = { 0, irisY, 0 }, fov = 62, roll = lt * 6 }
    S.sky = H.sky(SKY_NIGHT, MOON)
    -- (the belly is lit from below: the column's glow + the snowfield's bounce, or it reads as a hole in the stars)
    S.env = { sunDir = MOON, sunCol = { 0.3, 0.38, 0.6 }, ambTop = { 0.14, 0.2, 0.32 }, ambBot = { 0.22, 0.28, 0.42 }, fogCol = { 0.04, 0.07, 0.14 }, fogDen = 0.0001,
      points = { { { 0, y + 10, 0 }, { 0.3, 0.8, 1.0 } }, { { 0, irisY - 40, 0 }, { 0.5, 0.9, 1.1 } }, { { 160, irisY - 60, -120 }, { 0.3, 0.35, 0.5 } } } }
    if love.math.random() < dt * 60 and open > 0.2 then
      Gfx.emit(S.pool, { pos = { rnd(-11, 11), rnd(-60, irisY - 20), rnd(-11, 11) }, vel = { 0, rnd(60, 110), 0 }, life = 1.4, size = rnd(0.6, 1.4), stretch = 3, col = { 0.5, 0.95, 1.0, 0.8 }, add = true })
    end
    if open <= 0 and not S.mem.shut then S.mem.shut = lt; S.sound(H.SOUND.clank) end
    S.set = function(R) H.drawAerie(R, amodel, S.T); drawIris(R, A, H, { 0, irisY, 0 }, open, 17) end
    S.glass = function(R)
      addGlass(R, function()
        if open > 0.05 then
          R:lit(A.beam.column, colM({ 0, irisY, 0 }, 15, irisY + 80), 0.07 * open, 1.0)
          R:lit(A.beam.column, colM({ 0, irisY, 0 }, 6, irisY + 80), 0.1 * open, 1.0)
        end
      end)
    end
    S.actors = { { who = "mewtwo", pos = { 0, y, 0 }, fwd = { sin(lt * 0.4), 0, -cos(lt * 0.4) }, shadow = 0, light = { 0.55, 0.85, 1.0 }, clip = M.CLIP.mewtwo.limp, hold = 0.32, rate = 0 } }
    S.shake = S.mem.shut and (1 - ramp(lt, S.mem.shut, S.mem.shut + 0.3)) * 0.8 or 0
    S.grade = { bloom = 1.05, thresh = 0.58, lift = { 0.0, 0.02, 0.06 }, gain = { 0.9, 1.0, 1.1 }, sat = 0.95, vig = 0.6, fade = 1 - ramp(lt, 0, 0.3) + ramp(lt, 3.6, 4.0) }
  end }

  -- 2.2 THE LAB: a dolly along the gallery - researchers at the consoles, Cipher guards at the dais, the two tubes
  -- cpintro3 (USER BUG "one of the npcs in the aerie lab ... is in a desk"): the three Cipher captors stood at r ~64-67
  -- right on consoles 2 / 5 / 3 (the console boxes span r 60-70, +-8 u sideways). Every captor now stands on clear
  -- floor, checked by M.labClear (consoles, dais, tubes, tanks, walls) with a body + animated-reach radius.
  local CREW = M.CREW
  for _, c in ipairs(CREW) do
    if c.ang then local a = rad(c.ang); c.pos = { cos(a) * c.r, 0, sin(a) * c.r } end
  end
  shots["2.2"] = { name = "THE LAB", dur = 5.0, run = function(S, lt, dt)
    local k = ramp(lt, 0, 5, Cam.smooth)
    -- along the gallery between the console ring (r 62-70) and the wall (r 110), high enough to look over the consoles
    local ga = rad(Cam.lerp(222, 262, k))
    S.cam = { eye = { cos(ga) * 94, 28 - 2 * k, sin(ga) * 94 }, at = { Cam.lerp(-24, 10, k), 18, 0 }, fov = 44 } -- cpintro8: eye 23 -> 28 (over the console backs: the crew and the far side read)
    S.sky = H.LAB_SKY
    S.env = H.labEnv(0, 0, lt)
    S.set = function(R) H.drawLab(R, S, 0, 0, lt) end
    S.glass = function(R) H.drawLabGlass(R, 0, 0, lt) end
    local bob = sin(lt * 1.1) * 0.6
    local p2, h2 = Sh.inTube(S, "mewtwo", 1, 4 + bob)
    local p1, h1 = Sh.inTube(S, "mew", 2, Sh.MEW_Y - bob)
    local actors = {
      { who = "mewtwo", pos = p2, h = h2, fwd = Sh.TUBE_FWD, shadow = 0, light = { 0.6, 0.85, 0.95 }, rate = 0.35 },
      { who = "mew", pos = p1, h = h1, fwd = Sh.TUBE_FWD, shadow = 0, light = { 0.6, 0.85, 0.95 }, rate = 0.35 },
    }
    for _, c in ipairs(CREW) do
      local pos, fwd = c.pos, c.fwd
      if c.con and Set.CONSOLES and Set.CONSOLES[c.con] then
        local cp = Set.CONSOLES[c.con]
        local d = Cam.norm({ cp[1], 0, cp[3] })
        pos = { d[1] * M.CON_STAND, 0, d[3] * M.CON_STAND } -- cpintro3: was 74 (hands in the console's back)
        fwd = { -d[1], 0, -d[3] }
      end
      if pos then actors[#actors + 1] = { who = c.who, pos = pos, fwd = fwd, phase = c.phase, light = { 0.75, 0.85, 0.95 }, rate = 1 } end
    end
    S.actors = actors
    H.tubeBubbles(S, dt, false)
    S.grade = { bloom = 0.75, thresh = 0.75, lift = { 0.0, 0.02, 0.04 }, gain = { 0.92, 1.0, 1.06 }, sat = 0.92, vig = 0.5, fade = 1 - ramp(lt, 0, 0.6) }
  end }

  -- 2.4 THE EYE: extreme close-ups - MEW's eye opens red, then MEWTWO's; a crack runs across his glass
  local function crack(seed) -- (a small LCG of our own: loads without LOVE, same path every run)
    local st = seed
    local function rnd01() st = (st * 1103515245 + 12345) % 2147483648; return st / 2147483648 end
    local pts, a, y = {}, -pi / 2 + 0.25, 30
    for i = 0, 14 do
      pts[#pts + 1] = { a, y }
      a = a + (rnd01() - 0.45) * 0.11
      y = y - 1.0 - rnd01() * 1.4
    end
    return pts
  end
  local CR = { crack(150), crack(151), crack(7) }
  shots["2.4"] = { name = "THE EYE", dur = 3.6, run = function(S, lt, dt)
    local mewBeat = lt < 1.4
    local who = mewBeat and "mew" or "mewtwo"
    local ix = mewBeat and 2 or 1
    local p2, h2 = Sh.inTube(S, "mewtwo", 1, 4)
    local p1, h1 = Sh.inTube(S, "mew", 2, Sh.MEW_Y)
    local tb = Set.TUBES[ix]
    local hp = S.heads and S.heads[who]
    if not hp then hp = mewBeat and { p1[1], p1[2] + h1 * 0.75, p1[3] } or { p2[1], p2[2] + h2 * 0.88, p2[3] } end
    local lt2 = mewBeat and lt or lt - 1.4
    local dist = Set.TUBE_R + (mewBeat and 7 or 9) - lt2 * 0.8
    -- (Mewtwo's brow shades his eyes from level: look up into them from a little below)
    S.cam = { eye = { hp[1] + 1.5, hp[2] + (mewBeat and 0.6 or -3.2), tb[2] - dist }, at = mewBeat and hp or { hp[1], hp[2] - 0.6, hp[3] }, fov = mewBeat and 16 or 18 }
    S.sky = H.LAB_SKY
    S.env = H.labEnv(1, 0, lt)
    S.set = function(R) H.drawLab(R, S, 1, 0, lt) end
    S.glass = function(R) H.drawLabGlass(R, 1, 0, lt) end
    S.actors = {
      { who = "mewtwo", pos = p2, h = h2, fwd = Sh.TUBE_FWD, shadow = 1, light = { 0.75, 0.5, 1.0 }, rate = 0.3, eye = mewBeat and 1 or ramp(lt2, 0.3, 0.8) },
      { who = "mew", pos = p1, h = h1, fwd = Sh.TUBE_FWD, shadow = 1, light = { 0.9, 0.5, 0.85 }, rate = 0.3, eye = mewBeat and ramp(lt2, 0.25, 0.75) or 1 },
    }
    local ribbons = {}
    if not mewBeat then
      local g = ramp(lt2, 0.9, 1.9, Cam.easeOut)
      if g > 0 and not S.mem.crack then S.mem.crack = true; S.sound(H.SOUND.crack) end -- cpintro6
      local R0 = Set.TUBE_R + 0.15
      for ci, c in ipairs(CR) do
        local n = math.floor(#c * g * (ci == 1 and 1 or 0.7))
        if n >= 2 then
          local pts = {}
          for i = 1, n do local q = c[i]; local a = q[1] + (ci - 1) * 0.12; pts[i] = { tb[1] + cos(a) * R0, q[2] + (ci - 1) * 2, tb[2] + sin(a) * R0 } end
          ribbons[#ribbons + 1] = { pts = pts, w = ci == 1 and 0.12 or 0.08, col = { 0.85, 0.95, 1.0 }, a = 0.9 }
        end
      end
    end
    S.ribbons = ribbons
    S.shake = (not mewBeat and lt2 > 0.9) and 0.12 or 0
    local cut = (lt > 1.32 and lt < 1.48) and 1 or 0
    S.grade = { bloom = 1.0, thresh = 0.6, lift = { 0.04, 0.0, 0.06 }, gain = { 1.05, 0.86, 1.06 }, sat = 0.95, vig = 0.75, aberr = 0.005,
      fade = max(1 - ramp(lt, 0, 0.3), cut), flash = ramp(lt, 3.25, 3.6) * 0.9 }
  end }
end

return M
