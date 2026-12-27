-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro1): THE SHOTS (docs/colosseum/CPLUS_INTRO.md 4). Each shot is
--   { id = "2.3", name, dur, run = function(S, lt, dt) }
-- `run` fills the frame state S for local time lt (seconds):
--   S.cam = { eye, at, fov, roll }      S.sky = sky params (CpiGfx.drawSky)      S.env = light / fog (CpiGfx.beginLit)
--   S.set = function(R) ... end          (opaque set pieces; R:lit(mesh, model?, alpha?, emit?))
--   S.glass = function(R) ... end        (translucent set pieces, drawn after the actors)
--   S.actors = { { who = "mewtwo" | "mew", pos, fwd, up?, h (height, u), shadow = 0..1, sweep = 0..1, clip = "idle" | n } }
--   S.ribbons = { { pts, w, col, a } }   S.grade = post grade (CpiGfx.final)   S.card = { lines, a }   S.shake = amp
-- Shot-owned state lives in S.mem[id] (reset when the shot starts); particles go to S.pool (cleared between shots).
-- Only the shots in M.LIST play (round 1 builds the ones marked; the rest of the storyboard follows in later rounds).
-- Original code. -- cpintro1

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Anime = require("src.colosseum.plus.intro.CpiAnime") -- cpintro9
local M = {}
local sin, cos, pi, rad, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.rad, math.min, math.max, math.abs, math.sqrt
local ramp, smooth = Cam.ramp, Cam.smooth

M.H = { mewtwo = 22, mew = 9 } -- on-screen heights (u)
M.MEW_ROLL_C = 7 -- cpintro9: Mew's body centre above its origin (u): its barrel rolls turn about it
M.SOUND = { zap = 0x41, clank = 0x44, splash = 0x47, chime = 0x3CA } -- the disc's sound rows by reference (round 2: chosen by ear)
-- cpintro6: 0x47 is the menus' 0.26 s "refuse" buzz and 0x3CA a song row (agb_fanfa1b: plays nothing as an effect), so the
-- events now use CpiAudio.SE's move sounds (every key of it is a key here too; zap / clank keep their round-2 ids)
for k, v in pairs(require("src.colosseum.plus.intro.CpiAudio").SE) do M.SOUND[k] = v end
M.SOUND.splash, M.SOUND.chime = M.SOUND.shatter, nil

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function rotYm(a, pos, k)
  k = k or 1
  local c, s = cos(a) * k, sin(a) * k
  return { c, 0, -s, pos and pos[1] or 0, 0, k, 0, pos and pos[2] or 0, s, 0, c, pos and pos[3] or 0, 0, 0, 0, 1 }
end
M.rotYm = rotYm
-- a model matrix with a tilt (about z) then a yaw, then a translation
local function tiltM(yaw, tilt, pos, k)
  local cy, sy, ct, st = cos(yaw), sin(yaw), cos(tilt), sin(tilt)
  k = k or 1
  -- R = Ry(yaw) * Rz(tilt)
  return { cy * ct * k, -cy * st * k, -sy * k, pos[1], st * k, ct * k, 0, pos[2], sy * ct * k, -sy * st * k, cy * k, pos[3], 0, 0, 0, 1 }
end

-- ---- the looks of the three skies ---------------------------------------------------------------------------------------
local SKY_DAWN = { zenith = { 0.2, 0.34, 0.62 }, horizon = { 1.0, 0.72, 0.52 }, sunCol = { 1.0, 0.78, 0.55 }, cloudLit = { 1.0, 0.86, 0.76 },
  cloudDark = { 0.42, 0.42, 0.6 }, cloudY = 0, cloudK = 0.0011, cirrus = 0.7 }
local SKY_SUNSET = { zenith = { 0.1, 0.14, 0.34 }, horizon = { 1.0, 0.52, 0.3 }, sunCol = { 1.0, 0.6, 0.35 }, cloudLit = { 1.0, 0.68, 0.5 },
  cloudDark = { 0.3, 0.24, 0.4 }, cloudY = -900, cloudK = 0.0009, cirrus = 0.8 }
local SKY_DESERT = { zenith = { 0.16, 0.22, 0.45 }, horizon = { 0.98, 0.66, 0.42 }, sunCol = { 1.0, 0.7, 0.45 }, cloudY = 0, desert = 1,
  sandA = { 0.98, 0.74, 0.48 }, sandB = { 0.42, 0.26, 0.2 }, cirrus = 0.5 }
local function sky(base, sunDir, extra)
  local s = {}
  for k, v in pairs(base) do s[k] = v end
  for k, v in pairs(extra or {}) do s[k] = v end
  s.sunDir = sunDir
  return s
end
local function envOut(sunDir, sunCol, fogCol, fogDen, ambTop, ambBot)
  return { sunDir = sunDir, sunCol = sunCol, ambTop = ambTop or { 0.42, 0.48, 0.62 }, ambBot = ambBot or { 0.3, 0.25, 0.28 }, fogCol = fogCol, fogDen = fogDen or 0.00012 }
end
local SUN_DAWN = Cam.norm({ -0.55, -0.16, 0.82 })
local SUN_SET = Cam.norm({ 0.7, -0.12, 0.7 })
local SUN_DESERT = Cam.norm({ 0.6, -0.22, -0.76 })

-- the Aerie, drawn whole (rings turning); burn = 0..1 adds smoke / fire (particles are the shot's)
local function drawAerie(R, model, t)
  local A = R.sets.aerie
  if not A then return end
  R:lit(A.hull, model); R:lit(A.belly, model); R:lit(A.trim, model)
  R:lit(A.lights, model, 1, 0.8 + 0.2 * sin(t * 6))
  R:lit(A.glow, model, 1, 0.9 + 0.1 * sin(t * 2.3))
  R:lit(A.ring, Cam.mul4(model, rotYm(t * 0.35)))
  R:lit(A.ring2, Cam.mul4(model, rotYm(-t * 0.6)))
end
local function apply(m, p) return { m[1] * p[1] + m[2] * p[2] + m[3] * p[3] + m[4], m[5] * p[1] + m[6] * p[2] + m[7] * p[3] + m[8], m[9] * p[1] + m[10] * p[2] + m[11] * p[3] + m[12] } end
M.apply = apply

-- the hall's lights: the ceiling ring, the tube glow (cyan -> violet), the alarm (red, turning)
local function labEnv(conv, alarm, t)
  local tube = Cam.lerp3({ 0.3, 0.9, 1.0 }, { 0.7, 0.15, 1.0 }, conv)
  local pts = {
    { { Set.TUBES[1][1], 26, 6 }, Cam.scale(tube, 0.9) }, { { Set.TUBES[2][1], 26, 6 }, Cam.scale(tube, 0.9) }, -- cpintro2: the tubes moved
    { { 0, 58, 0 }, { 0.55, 0.62, 0.7 } },
  }
  if alarm > 0 then
    local a = t * 5
    pts[4] = { { cos(a) * 80, 50, sin(a) * 80 }, { 1.6 * alarm, 0.1, 0.05 } }
  else
    pts[4] = { { 0, 20, -70 }, { 0.2, 0.45, 0.55 } }
  end
  return { sunDir = Cam.norm({ 0.2, -1, 0.3 }), sunCol = { 0.25, 0.28, 0.32 }, ambTop = { 0.2, 0.24, 0.3 }, ambBot = { 0.06, 0.07, 0.09 },
    fogCol = { 0.02, 0.03, 0.05 }, fogDen = 0.0016, points = pts }
end
local LAB_SKY = { zenith = { 0.02, 0.025, 0.04 }, horizon = { 0.03, 0.04, 0.06 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0 }

local function drawLab(R, S, conv, alarm, t, burst)
  local L = R.sets.lab
  if not L then return end
  R:lit(L.floor); R:lit(L.shell); R:lit(L.dais); R:lit(L.cons)
  R:lit(L.glow, nil, 1, 0.85 + 0.15 * sin(t * 1.7))
  R:lit(L.screens, nil, 1, alarm > 0 and (0.75 + 0.25 * sin(t * 9 + 1)) or (0.42 + 0.04 * sin(t * 9 + 1))) -- cpintro2: calmer screens (bloomed white up close)
  R:lit(L.beacons, nil, 1, alarm > 0 and (0.4 + 0.6 * max(0, sin(t * 10))) or 0.08)
  if L.tlights then -- cpintro11: the capsules' status lights (green -> amber / violet with the conversion -> red blinking)
    local c, e = require("src.colosseum.plus.intro.CpiSet11").lightState(conv, burst, t)
    R:lit(L.tlights, nil, 1, e, c)
  end
  if (burst or 0) >= 1 then R:lit(L.tstubs) else R:lit(L.tstruts) end -- cpintro11: the struts, torn by the burst
  if (burst or 0) >= 1 and L.tstump then -- cpintro11: what the burst left: the spill, glass teeth in the rings, pieces
    local dm, dw = love.graphics.getDepthMode()
    love.graphics.setDepthMode("lequal", false)
    R:lit(L.tpuddle, nil, 0.78, 0.25, { 0.7, 0.6, 0.75 })
    R:lit(L.tstump, nil, 0.5, 0.45, { 0.8, 0.95, 1.0 })
    love.graphics.setDepthMode(dm or "lequal", dw ~= false)
  end
end
-- translucent: glass and fluid (the fluid is lit by the conversion: teal -> violet, from the bottom up)
-- cpintro8: the ceiling spots' soft light shafts (CpiSet8.shafts; additive): cool white, violet with the conversion, a
-- red pulse under the alarm (alarm > 0), flickering once the base is breaking up (burst = 1)
local function drawShafts(R, conv, alarm, t, burst)
  local L = R.sets.lab
  if not (L and L.shafts) then return end
  local col = Cam.lerp3({ 0.62, 0.8, 1.0 }, { 0.62, 0.3, 1.0 }, conv or 0)
  local a = 0.13
  if (alarm or 0) > 0 then col = Cam.lerp3(col, { 1.0, 0.22, 0.2 }, 0.55 * (0.5 + 0.5 * max(0, sin(t * 6)))); a = 0.1 end
  if (burst or 0) >= 1 then a = a * (sin(t * 31) > -0.4 and 1 or 0.3) end
  love.graphics.setBlendMode("add")
  R:lit(L.shafts, nil, a, 1, col)
  love.graphics.setBlendMode("alpha")
end
local function drawLabGlass(R, conv, burst, t, alarm)
  local L = R.sets.lab
  if not L then return end
  drawShafts(R, conv, alarm, t, burst) -- cpintro8
  if (burst or 0) < 1 then
    R:lit(L.fluid, nil, (L.tglass and 0.09 or 0.13) + 0.12 * conv, 0.18 + 0.35 * conv, Cam.lerp3({ 0.25, 0.8, 0.85 }, { 0.42, 0.08, 0.7 }, conv)) -- cpintro11: thinner calm fluid (the frosted capsule veiled 1.8's sleepers)
    R:lit(L.glass, nil, 0.09, 0.08)
    if L.tglass then -- cpintro11: the capsule glass (tinted with the conversion), frost + condensation, specular strips
      local tint = Cam.lerp3({ 0.9, 1.0, 1.0 }, { 0.85, 0.7, 1.0 }, conv)
      R:lit(L.tglass, nil, 0.08, 0.08, tint)
      R:lit(L.tfrost, nil, 0.26, 0.3, tint)
      love.graphics.setBlendMode("add")
      R:lit(L.thigh, nil, 0.09, 1, Cam.lerp3({ 0.75, 0.9, 1.0 }, { 0.8, 0.65, 1.0 }, conv))
      love.graphics.setBlendMode("alpha")
    end
  end
end

-- cpintro2: a Pokemon in its tube: the idle clip's measured reach over every frame (CpIntro loadActor -> S.fit) is centred
-- on the tube axis and, if it would touch the glass, the Pokemon is drawn smaller (fwd must be { 0, 0, -1 })
M.TUBE_MARGIN = 4.5 -- u kept clear of the glass (joints are not the skin: the tail's thickness, the hands; 2.4 let Mewtwo's tail swing reach the glass on screen)
M.MEW_Y = 4 -- Mew's float height in its tube (12 let its idle bob lift its head into the top fitting)
function M.inTube(S, who, ix, yOff)
  local tb = Set.TUBES[ix]
  local H = M.H[who]
  local h = H
  local pos = { tb[1], Set.TUBE_Y0 + (yOff or 3), tb[2] }
  local f = S.fit and S.fit[who]
  if f then
    local room = Set.TUBE_R - M.TUBE_MARGIN
    local need = f.half * f.k
    if need > room then h = H * room / need end
    local s = f.k * h / H
    pos[1], pos[3] = pos[1] + f.cx * s, pos[3] + f.cz * s
  end
  return pos, h
end
M.TUBE_FWD = { 0, 0, -1 }

-- the tube bubbles (normal) / the dark wisps (conversion)
local function tubeBubbles(S, dt, dark)
  for _, tb in ipairs(Set.TUBES) do
    if love.math.random() < dt * 22 then
      local a, r = rnd(0, 2 * pi), rnd(0, Set.TUBE_R - 2) -- cpintro2
      Gfx.emit(S.pool, { pos = { tb[1] + cos(a) * r, Set.TUBE_Y0 + 1, tb[2] + sin(a) * r }, vel = { 0, rnd(6, 12), 0 }, life = 3.2, size = rnd(0.25, 0.6),
        col = dark and { 0.55, 0.2, 1.0, 0.7 } or { 0.8, 1.0, 1.0, 0.55 }, add = true })
    end
  end
end

-- cpintro8: the far-side captors (CpiShots2.FAR_CREW) reacting. mode "watch" (2.3): they face the tubes; when the
-- conversion flares (from `flare` s) they step back from the dais and the researcher half-turns away. mode "blast" (2.5):
-- at `flare` (the burst) the shockwave throws them back (CpiShots3.thrown, landing short of the wall).
local function farCrew(S, lt, mode, flare)
  local S2 = require("src.colosseum.plus.intro.CpiShots2")
  local S3 = require("src.colosseum.plus.intro.CpiShots3")
  local out = {}
  for n, ix in ipairs(S2.FAR_CREW or {}) do
    local c = S2.CREW[ix]
    if c and c.ang then
      local a = rad(c.ang)
      local spot = { cos(a) * c.r, 0, sin(a) * c.r }
      local inward = { -cos(a), 0, -sin(a) }
      local pos, fwd, up = spot, inward, nil
      local rate = 1
      if mode == "watch" then
        local back = ramp(lt, flare + 0.15 * n, flare + 0.15 * n + 0.8, Cam.easeOut) * 4 -- a step back (stays inside r 90)
        pos = { spot[1] - inward[1] * back, 0, spot[3] - inward[3] * back }
        if n == 1 then local tw = ramp(lt, flare + 0.3, flare + 1.0) * 0.5; fwd = Cam.norm({ inward[1] + sin(a) * tw, 0, inward[3] - cos(a) * tw }) end
        rate = 1 + ramp(lt, flare, flare + 0.5)
      elseif mode == "blast" and lt > flare then
        pos, fwd, up = S3.thrown(spot, lt - flare - 0.04 * n, c.r + 4, rad(50))
      end
      -- cpintro9: hand-keyed poses - watching, the researcher shrinks back (cower) and the agent points at the tubes; in
      -- the blast both flail as they're thrown and end cowering
      local fx
      local cl, hold, blend, once -- cpintro10: the captors' own clips (CpiShots2.CREW_CLIP) where they fit
      if mode == "watch" then
        if n == 1 then
          fx = Anime.crewFx("cower", ramp(lt, flare + 0.3, flare + 0.9) * 0.35, lt) -- cpintro10: half over his startled clip
          if lt > flare + 0.3 then cl, once = S2.crewClip(c.who, "startle"), true end
        else fx = Anime.crewFx("point", ramp(lt, flare - 0.4, flare + 0.1), lt) end
      elseif mode == "blast" and lt > flare then
        local tw = lt - flare - 0.04 * n
        fx = Anime.crewFx(tw < 0.75 and "flail" or "cower", tw < 0.75 and 0.55 or ramp(tw, 0.75, 1.15), lt + n)
        local up2, fwd2
        cl, hold, blend, up2, fwd2 = S2.crewThrown(c.who, tw, { -inward[1], 0, -inward[3] }, up, fwd)
        if up2 then up, fwd, fx = up2, fwd2, nil end
      end
      out[#out + 1] = { who = c.who, pos = pos, fwd = fwd, up = up, phase = (not cl) and c.phase or nil, light = mode == "blast" and { 1.0, 0.6, 0.65 } or { 0.8, 0.7, 0.95 }, rate = rate, fx = fx, clip = cl, hold = hold, blend = blend, once = once }
    end
  end
  return out
end
M.farCrew = farCrew

-- ===== the shots =========================================================================================================
local shots = {}

-- 1.1 DAWN SEA OF CLOUDS: MEW loops through the cloud tops (normal colours), a light pink trail
shots["1.1"] = { name = "DAWN SEA OF CLOUDS", dur = 7.0, run = function(S, lt, dt)
  local m = S.mem
  -- Mew's path: a long lazy loop above the cloud sea, toward the sun
  local function mewAt(t) local a = t * 0.9; return { sin(a) * 70 + t * 18, 46 + sin(t * 1.7) * 10 + cos(a) * 8, cos(a) * 40 - t * 30 } end
  local p, q = mewAt(lt), mewAt(lt + 0.05)
  m.trail = m.trail or {}
  m.trail[#m.trail + 1] = p; if #m.trail > 46 then table.remove(m.trail, 1) end
  local eye = { p[1] + (-90 + lt * 6) * 0.62, 64 - lt * 3, p[3] + (110 - lt * 4) * 0.62 } -- cpintro11: closer (Mew was a speck on phones)
  S.cam = { eye = eye, at = Cam.lerp3(p, { p[1] + 60, 30, p[3] - 200 }, 0.15), fov = 42 - lt * 0.8, roll = sin(lt * 0.6) * 2 }
  S.sky = sky(SKY_DAWN, SUN_DAWN)
  S.env = envOut(SUN_DAWN, { 1.15, 0.92, 0.72 }, SKY_DAWN.horizon, 0.00008, { 0.55, 0.6, 0.78 }, { 0.6, 0.5, 0.45 })
  S.actors = { { who = "mew", pos = p, fwd = Cam.sub(q, p), up = { 0.15 * sin(lt), 1, 0 }, shadow = 0, light = { 0.85, 0.78, 0.8 } } }
  S.ribbons = { { actor = "mew", len = 46, w = 1.3, col = { 1.0, 0.55, 0.78 }, a = 0.7 } }
  local cm = S.centers and S.centers.mew or p
  if love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = { cm[1], cm[2], cm[3] }, vel = { rnd(-3, 3), rnd(-3, 3), rnd(-3, 3) }, life = 1.4, size = rnd(0.4, 1.0), col = { 1.0, 0.75, 0.9, 0.9 }, add = true }) end
  S.grade = { bloom = 0.6, thresh = 0.8, lift = { 0.02, 0.01, 0.04 }, gain = { 1.0, 0.97, 0.95 }, sat = 1.12, vig = 0.45,
    fade = 1 - ramp(lt, 0, 1.8) + ramp(lt, 6.4, 7.0) }
end }

-- 1.8 SEALED: the two tubes, MEW and MEWTWO asleep in the fluid (normal colours); card "THE AERIE"
shots["1.8"] = { name = "SEALED", dur = 5.5, run = function(S, lt, dt)
  local x = -34 + lt * 12
  S.cam = { eye = { x, 22 + lt * 1.2, -78 + lt * 3 }, at = { x * 0.25, 26, 0 }, fov = 38 }
  S.sky = LAB_SKY
  S.env = labEnv(0, 0, lt)
  S.set = function(R) drawLab(R, S, 0, 0, lt) end
  S.glass = function(R) drawLabGlass(R, 0, 0, lt) end
  local bob = sin(lt * 1.1) * 0.6
  local p2, h2 = M.inTube(S, "mewtwo", 1, 4 + bob) -- cpintro2: sized / centred to stay inside the glass
  local p1, h1 = M.inTube(S, "mew", 2, M.MEW_Y - bob)
  S.actors = {
    { who = "mewtwo", pos = p2, h = h2, fwd = M.TUBE_FWD, shadow = 0, light = { 0.6, 0.85, 0.95 }, rate = 0.35 },
    { who = "mew", pos = p1, h = h1, fwd = M.TUBE_FWD, shadow = 0, light = { 0.6, 0.85, 0.95 }, rate = 0.35 },
  }
  tubeBubbles(S, dt, false)
  S.card = { lines = { "THE AERIE" }, a = ramp(lt, 1.2, 2.2) * (1 - ramp(lt, 4.3, 5.2)), sub = "a floating laboratory, far beyond Orre",
    lowY = 0.79, plate = 0.9 } -- cpintro9: was centred - it sat over Mew's tube; now the lower band over the dais rim, on a soft plate
  S.grade = { bloom = 1.0, thresh = 0.6, lift = { 0.0, 0.02, 0.04 }, gain = { 0.9, 1.0, 1.08 }, sat = 0.9, vig = 0.55, fade = 1 - ramp(lt, 0, 1.0) }
end }

-- 2.1 THE AERIE: the floating lab at sunset, a slow flyby over the cloud sea
shots["2.1"] = { name = "THE AERIE", dur = 7.0, run = function(S, lt, dt)
  local a = rad(-30) + lt * 0.07
  local eye = { cos(a) * 820, 140 - lt * 6, sin(a) * 820 }
  S.cam = { eye = eye, at = { 0, -10 + lt * 2, 0 }, fov = 36 - lt * 0.6, roll = -2 }
  S.sky = sky(SKY_SUNSET, SUN_SET)
  S.env = envOut(SUN_SET, { 1.25, 0.82, 0.56 }, SKY_SUNSET.horizon, 0.00005, { 0.45, 0.45, 0.65 }, { 0.5, 0.3, 0.25 })
  local bob = sin(lt * 0.8) * 3
  local model = tiltM(lt * 0.02, rad(1.5) * sin(lt * 0.5), { 0, bob, 0 })
  S.set = function(R) drawAerie(R, model, S.T) end
  S.glass = function(R) R:lit(R.sets.aerie.glass, model, 0.32, 0.4) end
  -- engine exhaust: soft cyan plumes dropping into the clouds
  if S.sets and S.sets.aerie then
    for _, e in ipairs(S.sets.aerie.engines) do
      if love.math.random() < dt * 26 then
        local w = apply(model, e)
        Gfx.emit(S.pool, { pos = w, vel = { rnd(-2, 2), rnd(-40, -28), rnd(-2, 2) }, life = 1.8, size = rnd(3.5, 6), grow = 2.0, col = { 0.45, 0.85, 1.0, 0.16 }, add = true })
      end
    end
  end
  S.actors = {}
  S.grade = { bloom = 1.0, thresh = 0.68, lift = { 0.04, 0.02, 0.05 }, gain = { 1.06, 0.98, 0.92 }, sat = 1.08, vig = 0.45, fade = 1 - ramp(lt, 0, 1.2) + ramp(lt, 6.4, 7) }
  S.card = { lines = { "COLOSSEUM", "HEART OF ORRE" }, a = ramp(lt, 2.0, 3.0) * (1 - ramp(lt, 5.2, 6.2)), small = true, low = true } -- cprename1 / coordtitle: no "POKeMON" in the cutscene title (user)
end }

-- 2.3 CONVERSION: the darkness concentrate climbs the tubes; the Shadow look spreads over MEW, then MEWTWO, feet first
shots["2.3"] = { name = "CONVERSION", dur = 8.5, run = function(S, lt, dt)
  local a = rad(250) + lt * 0.11
  local r = 62 - lt * 1.5
  S.cam = { eye = { cos(a) * r, 20 + lt * 1.5, sin(a) * r }, at = { 0, 26, 0 }, fov = 44 - lt * 0.9 }
  local conv = ramp(lt, 0.5, 6.5)
  S.sky = LAB_SKY
  S.env = labEnv(conv, 0, lt)
  S.set = function(R) drawLab(R, S, conv, 0, lt) end
  S.glass = function(R) drawLabGlass(R, conv, 0, lt) end
  local bob = sin(lt * 1.1) * 0.6
  local mewK = ramp(lt, 0.8, 4.8)
  local twoK = ramp(lt, 2.6, 7.0)
  local p2, h2 = M.inTube(S, "mewtwo", 1, 4 + bob) -- cpintro2
  local p1, h1 = M.inTube(S, "mew", 2, M.MEW_Y - bob)
  S.actors = {
    { who = "mewtwo", pos = p2, h = h2, fwd = M.TUBE_FWD, shadow = twoK > 0 and 1 or 0, sweep = twoK, light = Cam.lerp3({ 0.6, 0.85, 0.95 }, { 0.75, 0.5, 1.0 }, twoK), rate = 0.35, eye = ramp(lt, 7.0, 7.6) },
    { who = "mew", pos = p1, h = h1, fwd = M.TUBE_FWD, shadow = mewK > 0 and 1 or 0, sweep = mewK, light = Cam.lerp3({ 0.6, 0.85, 0.95 }, { 0.9, 0.5, 0.85 }, mewK), rate = 0.35, eye = ramp(lt, 5.0, 5.6) },
  }
  for _, c in ipairs(farCrew(S, lt, "watch", 6.6)) do S.actors[#S.actors + 1] = c end -- cpintro8: the captors watch, then back off as it flares
  tubeBubbles(S, dt, conv > 0.3)
  -- dark wisps curling up inside the tubes
  for i, tb in ipairs(Set.TUBES) do
    local k = i == 1 and twoK or mewK
    if k > 0.02 and k < 0.98 and love.math.random() < dt * 40 then
      local an = rnd(0, 2 * pi)
      Gfx.emit(S.pool, { pos = { tb[1] + cos(an) * (Set.TUBE_R - 3), Set.TUBE_Y0 + 2 + k * 34, tb[2] + sin(an) * (Set.TUBE_R - 3) }, vel = { -sin(an) * 4, rnd(4, 9), cos(an) * 4 }, life = 1.6, size = rnd(0.6, 1.3), grow = 1.2, stretch = 2.5, -- cpintro2: thin wisps (bloomed into pink blobs)
        col = i == 1 and { 0.45, 0.2, 1.0, 0.22 } or { 1.0, 0.25, 0.7, 0.22 }, add = true })
    end
  end
  S.shake = lt > 6.6 and 0.25 or 0
  S.grade = { bloom = 1.1, thresh = 0.55, lift = Cam.lerp3({ 0, 0.02, 0.04 }, { 0.05, 0.0, 0.07 }, conv), gain = Cam.lerp3({ 0.9, 1.0, 1.08 }, { 1.05, 0.88, 1.08 }, conv),
    sat = 0.95, vig = 0.55 + 0.15 * conv, aberr = 0.004 * conv, fade = 1 - ramp(lt, 0, 0.8) }
  if lt > 7.3 then S.grade.flash = ramp(lt, 7.3, 8.4) * 0.9 end
end }

-- 2.5 BREAKOUT: both tubes burst - glass, fluid, a white flash, the alarm starts; a beat of slow motion
shots["2.5"] = { name = "BREAKOUT", dur = 5.5, run = function(S, lt, dt)
  local m = S.mem
  local BURST = 0.9
  local burst = lt >= BURST and 1 or 0
  if burst == 1 and not m.burst then
    m.burst = true
    S.sound(M.SOUND.shatter); S.sound(M.SOUND.boom2, 0.8) -- cpintro6
    for _, tb in ipairs(Set.TUBES) do
      for _ = 1, S.low and 90 or 220 do -- glass shards (stretched along their flight)
        local an, y = rnd(0, 2 * pi), rnd(Set.TUBE_Y0, Set.TUBE_Y1)
        local sp = rnd(40, 120)
        Gfx.emit(S.pool, { pos = { tb[1] + cos(an) * Set.TUBE_R, y, tb[2] + sin(an) * Set.TUBE_R }, vel = { cos(an) * sp, rnd(-10, 40), sin(an) * sp }, life = rnd(1.2, 2.4), size = rnd(0.3, 0.9),
          stretch = rnd(1.5, 3.5), grav = 60, drag = 0.8, col = { 0.66, 0.9, 1.0, 0.88 } }) -- cpintro11: the capsule glass's tint
      end
      for _ = 1, S.low and 10 or 24 do -- cpintro11: big curved panes off the capsule wall (slower, tumbling) + frost flecks off the bands
        local an, y = rnd(0, 2 * pi), rnd(Set.TUBE_Y0 + 3, Set.TUBE_Y1 - 3)
        local sp = rnd(25, 60)
        Gfx.emit(S.pool, { pos = { tb[1] + cos(an) * Set.TUBE_R, y, tb[2] + sin(an) * Set.TUBE_R }, vel = { cos(an) * sp, rnd(0, 25), sin(an) * sp }, life = rnd(1.4, 2.2), size = rnd(1.2, 2.2),
          stretch = rnd(1.0, 1.6), grav = 55, drag = 0.6, col = { 0.55, 0.85, 1.0, 0.32 } })
      end
      for _ = 1, S.low and 14 or 34 do
        local an = rnd(0, 2 * pi)
        local y = love.math.random() < 0.5 and rnd(Set.TUBE_Y0, Set.TUBE_Y0 + 2.8) or rnd(Set.TUBE_Y1 - 2.4, Set.TUBE_Y1)
        local sp = rnd(15, 45)
        Gfx.emit(S.pool, { pos = { tb[1] + cos(an) * Set.TUBE_R, y, tb[2] + sin(an) * Set.TUBE_R }, vel = { cos(an) * sp, rnd(-5, 15), sin(an) * sp }, life = rnd(0.8, 1.4), size = rnd(0.25, 0.5),
          grav = 30, drag = 1.5, col = { 0.92, 0.97, 1.0, 0.8 }, add = true })
      end
      for _ = 1, S.low and 30 or 60 do -- the fluid burst (dark concentrate: alpha, not additive)
        local an = rnd(0, 2 * pi)
        local sp = rnd(20, 70)
        Gfx.emit(S.pool, { pos = { tb[1], rnd(Set.TUBE_Y0, Set.TUBE_Y1), tb[2] }, vel = { cos(an) * sp, rnd(0, 30), sin(an) * sp }, life = rnd(0.8, 1.6), size = rnd(1.5, 3.0), grow = 1.4,
          grav = 50, drag = 1.2, col = { 0.32, 0.1, 0.55, 0.5 } })
      end
    end
  end
  -- slow motion right after the burst, then full speed
  local slow = (lt > BURST and lt < BURST + 0.9) and 0.25 or 1
  S.timeScale = slow
  local k = ramp(lt, BURST, BURST + 3.5)
  S.cam = { eye = { 0 + sin(lt * 0.3) * 6, 18 + k * 6, -78 + k * 10 }, at = { 0, 26 + k * 4, 0 }, fov = 50 - k * 6 }
  S.sky = LAB_SKY
  S.env = labEnv(1, ramp(lt, BURST + 0.2, BURST + 0.8), lt)
  S.set = function(R) drawLab(R, S, 1, burst, lt, burst) end
  S.glass = function(R) drawLabGlass(R, 1, burst, lt, burst > 0 and 1 or 0) end -- cpintro8: the shafts pulse red with the alarm
  local rise = ramp(lt, BURST, BURST + 2.5) * 10
  local p2, h2 = M.inTube(S, "mewtwo", 1, 4) -- cpintro2: from inside the tubes (they stay in the glass until it bursts)
  local p1, h1 = M.inTube(S, "mew", 2, M.MEW_Y)
  local grow = ramp(lt, BURST, BURST + 1.2) -- free of the tube: back to full size
  h2, h1 = Cam.lerp(h2, M.H.mewtwo, grow), Cam.lerp(h1, M.H.mew, grow)
  S.actors = {
    { who = "mewtwo", pos = { p2[1], p2[2] + rise, p2[3] - rise * 0.6 }, h = h2, fwd = { 0.1, 0, -1 }, shadow = 1, light = { 1.0, 0.55, 0.6 }, eye = 1, rate = burst == 1 and 0.8 or 0.35 },
    { who = "mew", pos = { p1[1], p1[2] + rise * 0.8, p1[3] - rise * 0.4 }, h = h1, fwd = { -0.1, 0, -1 }, shadow = 1, light = { 1.0, 0.55, 0.65 }, eye = 1, rate = burst == 1 and 0.9 or 0.35 },
  }
  for _, c in ipairs(farCrew(S, lt, "blast", BURST)) do S.actors[#S.actors + 1] = c end -- cpintro8: the burst throws the far-side captors back
  -- cpintro9 (USER: "custom animations ... live action anime"): the breakout - MEWTWO's arms burst outward through the
  -- glass (a coil just before, both hands flung wide on the burst, the tail lashing), MEW corkscrews out of its tube (a
  -- full barrel roll in the slow-mo), a crash zoom + hit-stop + an inverted impact frame on the burst, speed lines,
  -- glints on the flying glass
  if not Anime.OFF then
    local coil = ramp(lt, BURST - 0.5, BURST - 0.05) * (1 - ramp(lt, BURST - 0.05, BURST))
    local fling = ramp(lt, BURST - 0.04, BURST + 0.05) * (1 - ramp(lt, BURST + 1.2, BURST + 2.2))
    local fx = { { "whip", "tail", 0.18 + 0.5 * Anime.bump(lt, BURST - 0.05, 0.9), lt * 6 } }
    if coil > 0 then fx[#fx + 1] = { "bend", "spine", 0.2 * coil, { 1, 0, 0 } }; fx[#fx + 1] = { "aim", "armL", { 0.3, -0.2, 0.9 }, 0.5 * coil }; fx[#fx + 1] = { "aim", "armR", { -0.3, -0.2, 0.9 }, 0.5 * coil } end
    if fling > 0 then fx[#fx + 1] = { "bend", "spine", -0.15 * fling, { 1, 0, 0 } }; fx[#fx + 1] = { "aim", "armL", { 1, 0.4, 0.25 }, 0.9 * fling }; fx[#fx + 1] = { "aim", "armR", { -1, 0.4, 0.25 }, 0.9 * fling } end
    S.actors[1].fx = fx
    local ang = Anime.roll(lt, BURST + 0.05, 0.75, -1)
    Anime.rollAbout(S.actors[2], ang, M.MEW_ROLL_C)
    S.cam.fov = S.cam.fov - (Anime.crash(lt, BURST - 0.02, 0.22, 0, 7) - 7 * ramp(lt, BURST + 0.9, BURST + 2.0))
    if lt > BURST and lt < BURST + 0.9 then
      Anime.lines(S, { 0, 30, 0 }, 0.12)
      for i, tb in ipairs(Set.TUBES) do if (math.floor(lt * 20) + i) % 3 == 0 then Anime.glint(S, { tb[1] + sin(lt * 9 + i) * 14, 30 + cos(lt * 7 + i) * 10, tb[2] - 10 }, 0.8, 0.8) end end
    end
  end
  Anime.hit(S, "c25_burst", lt, BURST, { stop = 0.1, invert = 0.05, kick = 2.0, lines = 0.3, zoom = 0.08, at = { 0, 30, 0 } })
  S.shake = lt > BURST and (1.6 * (1 - ramp(lt, BURST, BURST + 1.5))) + 0.2 or 0
  -- cpintro10: the burst flash ran in slowed shot time (0.45 s x the 0.25 slow-mo = ~1.8 s of white-out): now a short
  -- bright pop (0.55, ~0.5 s real) with a dimmer tail, bloom held back while the shards fly, so both silhouettes, the
  -- tubes and the crew stay readable through the burst
  local pop = lt > BURST and (1 - ramp(lt, BURST, BURST + 0.12)) or 0
  local tail = lt > BURST and (1 - ramp(lt, BURST + 0.12, BURST + 0.5)) or 0
  S.grade = { bloom = 0.85 - 0.3 * tail, thresh = 0.68 + 0.12 * tail, lift = { 0.04, 0.0, 0.02 }, gain = Cam.lerp3({ 1.05, 0.86, 0.92 }, { 0.92, 0.8, 0.9 }, tail), sat = 1.0, vig = 0.6 + 0.1 * tail, aberr = burst == 1 and 0.006 or 0,
    flash = (1 - ramp(lt, 0, 0.5)) * 0.9 + 0.55 * pop + 0.12 * tail, fade = ramp(lt, 5.0, 5.5) }
end }

-- 4.1 DOUBLE HELIX: the two Shadow streaks spiral up round each other, pinching together in a clash every PINCH s; the
-- burning Aerie drops away below
M.PINCH = 1.6
function M.helixAt(t, s)
  local w = 2.4
  local a = w * t + s * pi
  local r = 46 * (0.12 + 0.88 * abs(sin(pi * t / M.PINCH)))
  return { cos(a) * r, 60 + 120 * t, sin(a) * r }
end
shots["4.1"] = { name = "DOUBLE HELIX", dur = 9.0, run = function(S, lt, dt)
  local m = S.mem
  local p2, p1 = M.helixAt(lt, 0), M.helixAt(lt, 1)
  local q2, q1 = M.helixAt(lt + 0.04, 0), M.helixAt(lt + 0.04, 1)
  m.t2, m.t1 = m.t2 or {}, m.t1 or {}
  m.t2[#m.t2 + 1] = p2; m.t1[#m.t1 + 1] = p1
  if #m.t2 > 70 then table.remove(m.t2, 1); table.remove(m.t1, 1) end
  -- clashes: a flash, a shockwave ring and sparks every PINCH s
  local n = math.floor(lt / M.PINCH)
  if n > (m.clash or 0) then
    m.clash = n
    local c = Cam.scale(Cam.add(p1, p2), 0.5)
    m.flashT = lt
    S.sound(M.SOUND.clash, 0.85) -- cpintro6: PSYCHO BOOST's hit
    for i = 1, S.low and 40 or 90 do
      local an = i / (S.low and 40 or 90) * 2 * pi
      Gfx.emit(S.pool, { pos = { c[1], c[2], c[3] }, vel = { cos(an) * 160, rnd(-12, 12), sin(an) * 160 }, life = 0.7, size = 2.2, drag = 2.5, col = { 0.75, 0.4, 1.0, 0.4 }, add = true })
    end
    for _ = 1, S.low and 30 or 70 do
      Gfx.emit(S.pool, { pos = { c[1], c[2], c[3] }, vel = { rnd(-90, 90), rnd(-90, 90), rnd(-90, 90) }, life = rnd(0.4, 0.9), size = rnd(0.5, 1.2), stretch = 3, drag = 1.5, col = { 1.0, 0.8, 1.0, 1 }, add = true })
    end
    -- cpintro2: the clash must read at the orbit's distance: a core burst (violet + magenta halves) and a hot white heart
    Gfx.emit(S.pool, { pos = { c[1], c[2], c[3] }, vel = { 0, 0, 0 }, life = 0.25, size = 6, grow = 1.4, col = { 1.0, 0.92, 1.0, 0.6 }, add = true })
    Gfx.emit(S.pool, { pos = Cam.lerp3(c, p2, 0.25), vel = { 0, 0, 0 }, life = 0.4, size = 7, grow = 1.0, col = { 0.55, 0.25, 1.0, 0.35 }, add = true })
    Gfx.emit(S.pool, { pos = Cam.lerp3(c, p1, 0.25), vel = { 0, 0, 0 }, life = 0.4, size = 6, grow = 1.0, col = { 1.0, 0.25, 0.7, 0.35 }, add = true })
  end
  local mid = Cam.scale(Cam.add(p1, p2), 0.5)
  -- the Aerie: tilting, falling, burning
  local fall = 20 * lt * lt
  local apos = { 30, -200 - fall, -40 }
  local amodel = tiltM(0.4, rad(8 + lt * 3), apos, 0.9)
  -- the camera: first the burning Aerie with the two rising out of it, then it tilts up and climbs with them
  local follow = ramp(lt, 0.6, 3.4)
  local ca = rad(200) + lt * 0.2 -- cpintro6: slower orbit (0.32): the view stays side-on, the strands read as crossing waves
  -- cpintro2: side-on to the helix (from below, the additive trails piled up into one white disc and hid the clashes)
  local rr = Cam.lerp(760, 210, follow) -- cpintro6: 100 -> 210: about one turn of the twin strands in frame below them
  local eyeY = Cam.lerp(60, mid[2] - 30, follow) + sin(lt * 0.7) * 6
  S.cam = { eye = { cos(ca) * rr, eyeY, sin(ca) * rr }, at = Cam.lerp3({ apos[1], apos[2] + 120, apos[3] }, { 0, mid[2] - 28, 0 }, follow), fov = Cam.lerp(52, 48, follow), roll = sin(lt * 0.5) * 4 }
  S.sky = sky(SKY_SUNSET, SUN_SET, { cloudY = -800 })
  S.env = envOut(SUN_SET, { 1.2, 0.8, 0.55 }, SKY_SUNSET.horizon, 0.00004, { 0.45, 0.45, 0.65 }, { 0.5, 0.3, 0.25 })
  S.set = function(R) drawAerie(R, amodel, S.T) end
  if love.math.random() < dt * (S.low and 25 or 60) then
    local e = apply(amodel, { rnd(-200, 200), rnd(-30, 20), rnd(-200, 200) })
    Gfx.emit(S.pool, { pos = e, vel = { rnd(-6, 6), rnd(10, 25), rnd(-6, 6) }, life = rnd(2, 3.5), size = rnd(10, 20), grow = 2.5, col = { 0.08, 0.06, 0.07, 0.55 } })
    Gfx.emit(S.pool, { pos = e, vel = { rnd(-10, 10), rnd(10, 30), rnd(-10, 10) }, life = rnd(0.5, 1.0), size = rnd(6, 12), grow = 0.8, col = { 1.0, 0.55, 0.2, 0.8 }, add = true })
  end
  S.actors = {
    -- cpintro2: their attack clips (Mewtwo 3 arms-up psychic, Mew 3 arm thrust: both stay near their roots), timed so the
    -- strike lands on each crossing
    { who = "mewtwo", pos = p2, fwd = Cam.sub(q2, p2), up = Cam.norm(Cam.sub({ 0, p2[2], 0 }, p2)), shadow = 1, eye = 1, light = { 1.1, 0.8, 0.75 }, clip = 3, rate = 110 / 30 / M.PINCH },
    { who = "mew", pos = p1, fwd = Cam.sub(q1, p1), up = Cam.norm(Cam.sub({ 0, p1[2], 0 }, p1)), shadow = 1, eye = 1, light = { 1.1, 0.8, 0.8 }, clip = 3, rate = 96 / 30 / M.PINCH },
  }
  -- cpintro9 (USER: "custom animations ... live action anime"): every clash is a strike - MEWTWO's hands thrust at MEW
  -- (aimed through his own frame), his tail lashing, MEW barrel-rolls into each crossing; slow-mo into the crossing,
  -- hit-stop + speed lines + a crash-zoom smear on it, a fast ramp out; the 2nd and 4th clashes get an inverted impact
  -- frame; QUICK CUTS for clash 3 (over Mewtwo's shoulder onto Mew) and clash 4 (a low angle up the helix)
  local P = M.PINCH
  local nextC = (math.floor(lt / P) + 1) * P
  local lastC = math.floor(lt / P) * P
  if not Anime.OFF then
    local s2 = S.actors[1]
    local toMew = Anime.toModel(Cam.norm(Cam.sub(p1, p2)), s2.fwd, s2.up)
    local strike = max(ramp(lt, nextC - 0.22, nextC - 0.02), lastC > 0 and (1 - ramp(lt, lastC + 0.05, lastC + 0.5)) or 0)
    s2.fx = { { "whip", "tail", 0.25 + 0.4 * strike, lt * 8 },
      { "aim", "armR", toMew, 0.9 * strike }, { "aim", "armL", { toMew[1] + 0.3, toMew[2] + 0.2, toMew[3] }, 0.6 * strike },
      { "bend", "spine", 0.14 * strike, { 1, 0, 0 } } }
    local ang = Anime.roll(lt, nextC - 0.6, 0.55, (math.floor(lt / P) % 2 == 0) and 1 or -1)
    Anime.rollAbout(S.actors[2], ang, M.MEW_ROLL_C)
    local ci = math.floor((lt + 0.25) / P) -- the clash this moment belongs to
    local cc = ci * P
    if (ci == 3 or ci == 4) and lt >= cc - 0.25 and lt < cc + 0.45 then
      local c = Cam.scale(Cam.add(M.helixAt(cc, 0), M.helixAt(cc, 1)), 0.5)
      if ci == 3 then -- over Mewtwo's shoulder
        local back = Cam.norm(Cam.sub(p2, p1))
        local side = Cam.norm(Cam.cross(back, { 0, 1, 0 }))
        S.cam = { eye = Cam.add(p2, Cam.add(Cam.add(Cam.scale(back, 48), Cam.scale(side, 14)), { 0, 16, 0 })), at = Cam.lerp3(p1, c, 0.5), fov = Anime.crash(lt, cc - 0.1, 0.2, 50, 40), roll = 5 } -- (26 u filled half the frame with his back)
      else -- low, up the strands
        S.cam = { eye = { c[1] * 0.4 + 30, c[2] - 120, c[3] * 0.4 + 60 }, at = c, fov = Anime.crash(lt, cc - 0.1, 0.2, 40, 30), roll = -8 }
      end
    end
  end
  do
    local segs = {}
    for c = P, S.dur or 9, P do segs[#segs + 1] = { c - 0.3, c, 0.5 }; segs[#segs + 1] = { c + 0.1, c + 0.9, 1.35 } end
    Anime.slow(S, lt, segs)
  end
  if lastC > 0 then
    local ci = math.floor(lt / P)
    local c = Cam.scale(Cam.add(M.helixAt(lastC, 0), M.helixAt(lastC, 1)), 0.5)
    Anime.hit(S, "c41_" .. ci, lt, lastC, { stop = 0.07, invert = (ci == 2 or ci == 4) and 0.045 or nil, kick = 1.4, lines = 0.28, zoom = 0.06, at = c, glint = c })
  end
  S.ribbons = { { actor = "mewtwo", len = 45, w = 2.2, col = { 0.5, 0.2, 1.0 }, a = 0.85 }, { actor = "mew", len = 45, w = 1.8, col = { 1.0, 0.25, 0.7 }, a = 0.85 } } -- cpintro2: thinner, shorter
  -- cpintro6 (helix readability): each flyer leaves a strand of slow-fading afterimage motes along its own path, so the
  -- last ~2 s of the two spirals stay on screen as a twisted double strand (the ribbons alone showed only short arcs),
  -- with a brighter bead every 0.2 s; and the ribbons' fading tails run longer
  S.ribbons[1].len, S.ribbons[2].len = S.low and 60 or 80, S.low and 60 or 80
  for i, pp in ipairs({ p2, p1 }) do
    local col = i == 1 and { 0.62, 0.35, 1.0, 0.42 } or { 1.0, 0.4, 0.78, 0.42 }
    if love.math.random() < dt * (S.low and 30 or 60) then
      Gfx.emit(S.pool, { pos = { pp[1] + rnd(-1, 1), pp[2] + rnd(-1, 1), pp[3] + rnd(-1, 1) }, vel = { 0, -4, 0 }, life = S.low and 1.8 or 2.4, size = rnd(0.9, 1.4), grow = 0.35, col = col, add = true })
    end
    local bk = "bead" .. i
    if lt - (m[bk] or -1) >= 0.2 then
      m[bk] = lt
      Gfx.emit(S.pool, { pos = { pp[1], pp[2], pp[3] }, vel = { 0, -2, 0 }, life = S.low and 2.0 or 2.6, size = 2.4, grow = 0.3, col = { col[1], col[2], col[3], 0.75 }, add = true })
    end
  end
  local fl = m.flashT and (1 - ramp(lt, m.flashT, m.flashT + 0.35)) or 0
  S.shake = fl * 1.2
  S.grade = { bloom = 0.95, thresh = 0.72, lift = { 0.04, 0.01, 0.05 }, gain = { 1.06, 0.95, 0.98 }, sat = 1.05, vig = 0.5, flash = fl * 0.3, fade = 1 - ramp(lt, 0, 0.6) }
end }

-- 4.2 THE SPLIT: a last clash at the top, then they break apart - MEWTWO west, MEW east
shots["4.2"] = { name = "THE SPLIT", dur = 4.5, run = function(S, lt, dt)
  local m = S.mem
  local c = { 0, 1200, 0 }
  local k = ramp(lt, 0.5, 4.5, Cam.easeIn)
  local function path(s) -- s = -1 west (Mewtwo), +1 east (Mew): curving away and up
    return { c[1] + s * (600 * k + 30 * ramp(lt, 0, 0.5)), c[2] + 160 * k - 40 * k * k, c[3] - 120 * k * s }
  end
  local p2, p1 = path(-1), path(1)
  m.t2, m.t1 = m.t2 or {}, m.t1 or {}
  m.t2[#m.t2 + 1] = p2; m.t1[#m.t1 + 1] = p1
  if #m.t2 > 60 then table.remove(m.t2, 1); table.remove(m.t1, 1) end
  if not m.boom then m.boom = true; S.sound(M.SOUND.boom) -- cpintro6
    for i = 1, S.low and 60 or 140 do local an = i / (S.low and 60 or 140) * 2 * pi
      Gfx.emit(S.pool, { pos = { c[1], c[2], c[3] }, vel = { cos(an) * 260, sin(an * 3) * 20, sin(an) * 260 }, life = 1.0, size = 3, drag = 2, col = { 1.0, 0.7, 1.0, 0.32 }, add = true }) end -- the shockwave ring (edge-on: a thin band)
  end
  S.cam = { eye = { 0, c[2] - 30 + lt * 4, 130 - lt * 6 }, at = { 0, c[2] + 10 + 30 * k, 0 }, fov = 40 + k * 22 }
  S.sky = sky(SKY_SUNSET, SUN_SET, { cloudY = -800 })
  S.env = envOut(SUN_SET, { 1.2, 0.8, 0.55 }, SKY_SUNSET.horizon, 0.00004)
  S.actors = {
    { who = "mewtwo", pos = p2, fwd = { -1, 0.3, 0.2 }, shadow = 1, eye = 1, light = { 1.1, 0.8, 0.75 }, rate = 1.0 },
    { who = "mew", pos = p1, fwd = { 1, 0.3, -0.2 }, shadow = 1, eye = 1, light = { 1.1, 0.8, 0.8 }, rate = 1.0 },
  }
  S.ribbons = { { actor = "mewtwo", len = 60, w = 3.4, col = { 0.5, 0.2, 1.0 }, a = 1 }, { actor = "mew", len = 60, w = 2.8, col = { 1.0, 0.25, 0.7 }, a = 1 } }
  -- cpintro9: the last clash - hit-stop + inverted impact frame + speed lines on the first frame; Mewtwo recoils (arms
  -- thrown back, tail lashing) and Mew tumbles away in a barrel roll; a whip-pan smear as the camera snaps up after them
  if not Anime.OFF then
    local rec = Anime.bump(lt, 0.0, 1.1)
    S.actors[1].fx = { { "whip", "tail", 0.3 + 0.4 * rec, lt * 9 }, { "aim", "armL", { 0.8, 0.4, -0.5 }, 0.7 * rec }, { "aim", "armR", { -0.8, 0.4, -0.5 }, 0.7 * rec }, { "bend", "spine", -0.2 * rec, { 1, 0, 0 } } }
    local ang = Anime.roll(lt, 0.15, 0.8, 1)
    Anime.rollAbout(S.actors[2], ang, M.MEW_ROLL_C)
    local _, wv = Anime.whip(lt, 0.45, 0.5)
    if wv > 0.05 then Anime.smear(S, 0, 0.02 * wv) end
  end
  Anime.slow(S, lt, { { 0.08, 0.5, 0.55 }, { 0.5, 1.3, 1.3 } })
  if lt > 4.05 and S.sets and S.sets.dunes43 == nil then -- cpintro9: 4.3's dune floor built under this shot's fade-out (a 60 ms phone hitch on 4.3's first frame)
    local S3 = require("src.colosseum.plus.intro.CpiShots3")
    if S3.dunes43 then pcall(S3.dunes43, S) end
  end
  Anime.hit(S, "c42_split", lt, 0.02, { stop = 0.12, invert = 0.06, kick = 2.4, lines = 0.45, zoom = 0.1, at = c })
  S.shake = 1.5 * (1 - ramp(lt, 0, 0.8))
  S.grade = { bloom = 1.25, thresh = 0.6, lift = { 0.04, 0.01, 0.05 }, gain = { 1.06, 0.95, 0.98 }, sat = 1.05, vig = 0.5, flash = 1 - ramp(lt, 0, 0.6), fade = ramp(lt, 3.9, 4.5) }
end }

-- 4.4 THE RUINS: dusk over the dunes, the wreck half-buried; "Years later - deep in the Orre desert"
shots["4.4"] = { name = "THE RUINS", dur = 7.5, run = function(S, lt, dt)
  local k = ramp(lt, 0, 7.5, smooth)
  S.cam = { eye = { -330 + k * 100, 40 + k * 30, 400 - k * 80 }, at = { 40, 28, 0 }, fov = 42 }
  S.sky = sky(SKY_DESERT, SUN_DESERT)
  S.env = envOut(SUN_DESERT, { 1.25, 0.86, 0.6 }, SKY_DESERT.horizon, 0.00022, { 0.45, 0.48, 0.65 }, { 0.6, 0.45, 0.32 })
  S.env.clipY = 0
  S.set = function(R) local W = R.sets.wreck; if W then R:lit(W.hull); R:lit(W.arch) end end
  if love.math.random() < dt * 18 then -- blowing sand
    Gfx.emit(S.pool, { pos = { rnd(-500, 500), rnd(1, 18), rnd(-300, 400) }, vel = { 60, rnd(-1, 4), -20 }, life = 3, size = rnd(4, 9), grow = 1.5, col = { 0.95, 0.75, 0.5, 0.18 } })
  end
  -- cpintro5 (the user: "polish the crash site ... more detailed"): sand streaming off the dune crests in thin ribbons,
  -- dust motes hanging in the low sun, heat shimmer low over the trench, the wreck's last lights flickering and a cable
  -- still sparking (CpiWreckLayout.FX through CpiSet.wreckGlb)
  local low = S.low
  if love.math.random() < dt * (low and 10 or 26) then -- crest streamers (long, thin, fast)
    Gfx.emit(S.pool, { pos = { rnd(-450, 450), rnd(2, 10), rnd(-250, 350) }, vel = { rnd(70, 110), rnd(0, 3), rnd(-34, -20) }, life = 1.6, size = rnd(1.2, 2.4), grow = 2.2, stretch = 5, col = { 1.0, 0.82, 0.58, 0.16 } })
  end
  if love.math.random() < dt * (low and 6 or 16) then -- motes in the light
    Gfx.emit(S.pool, { pos = { rnd(-200, 300), rnd(10, 90), rnd(-150, 250) }, vel = { rnd(4, 10), rnd(-1, 2), rnd(-3, 3) }, life = 4, size = rnd(0.5, 1.1), grow = 1.0, col = { 1.0, 0.9, 0.7, 0.35 }, add = true })
  end
  if not low and love.math.random() < dt * 8 then -- heat shimmer over the trench (soft, wide, faint)
    Gfx.emit(S.pool, { pos = { rnd(150, 560), rnd(2, 8), rnd(120, 320) }, vel = { rnd(-2, 2), rnd(5, 9), 0 }, life = 2.2, size = rnd(14, 26), grow = 1.4, col = { 1.0, 0.86, 0.66, 0.05 } })
  end
  local W = S.sets and S.sets.wreck
  for i, f in ipairs(W and W.fx or {}) do
    if f.kind == "spark" then
      if love.math.random() < dt * 2.2 then -- a burst every half second or so
        for _ = 1, (low and 4 or 9) do
          Gfx.emit(S.pool, { pos = { f.pos[1], f.pos[2], f.pos[3] }, vel = { rnd(-22, 22), rnd(4, 26), rnd(-22, 22) }, grav = 60, drag = 1.2, life = rnd(0.35, 0.8), size = rnd(0.5, 0.9), stretch = 2.5, col = { 1.0, 0.85, 0.5, 0.9 }, add = true })
        end
        Gfx.emit(S.pool, { pos = { f.pos[1], f.pos[2], f.pos[3] }, vel = { 0, 0, 0 }, life = 0.12, size = 5, grow = 0.5, col = { 0.7, 0.85, 1.0, 0.7 }, add = true })
      end
    else -- glow / flicker: a soft halo every frame; flicker drops out in irregular beats
      local on = 1
      if f.kind == "flicker" then local q = math.sin(S.T * 23 + i * 7) + math.sin(S.T * 9.1 + i); on = q > -0.6 and (0.6 + 0.4 * math.sin(S.T * 61 + i)) or 0.05 end
      if on > 0.04 then Gfx.emit(S.pool, { pos = { f.pos[1], f.pos[2], f.pos[3] }, vel = { 0, 0, 0 }, life = dt * 0.9, size = 5, col = { 0.5, 0.92, 1.0, 0.22 * on }, add = true }) end
    end
  end
  S.actors = {}
  S.card = { lines = { "Years later -", "deep in the Orre desert" }, a = ramp(lt, 1.5, 2.6) * (1 - ramp(lt, 5.6, 6.6)),
    lowY = 0.8, plate = 0.8 } -- cpintro11: was centred over the wreck's bright hull (hard to read on phones): the low band, on a soft plate
  S.grade = { bloom = 0.85, thresh = 0.72, lift = { 0.04, 0.02, 0.02 }, gain = { 1.06, 0.98, 0.9 }, sat = 1.0, vig = 0.45, fade = 1 - ramp(lt, 0, 1.2) + ramp(lt, 6.8, 7.5) }
end }

-- cpintro2: ACT 1 (1.2 - 1.7), 2.2 THE LAB, 2.4 THE EYE (CpiShots2), with this file's helpers
require("src.colosseum.plus.intro.CpiShots2").install(M, shots, { sky = sky, envOut = envOut, drawAerie = drawAerie, apply = apply, tiltM = tiltM,
  rotYm = rotYm, labEnv = labEnv, drawLab = drawLab, drawLabGlass = drawLabGlass, tubeBubbles = tubeBubbles, LAB_SKY = LAB_SKY,
  SKY_DAWN = SKY_DAWN, SUN_DAWN = SUN_DAWN, SOUND = M.SOUND })
-- cpintro3: ACT 3 THE FALL (3.1 - 3.3), 4.3 IMPACT, 4.5 HAND-OFF (CpiShots3)
require("src.colosseum.plus.intro.CpiShots3").install(M, shots, { sky = sky, envOut = envOut, apply = apply, tiltM = tiltM, rotYm = rotYm,
  labEnv = labEnv, drawLab = drawLab, LAB_SKY = LAB_SKY, SKY_SUNSET = SKY_SUNSET, SUN_SET = SUN_SET, SKY_DESERT = SKY_DESERT,
  SUN_DESERT = SUN_DESERT, SOUND = M.SOUND, drawShafts = drawShafts }) -- cpintro8: drawShafts
M.drawShafts = drawShafts -- cpintro8
-- cpintro6: THE BEASTS (1.4a RAIKOU, 1.4b ENTEI, 1.4c SUICUNE) between Mew's capture and the glacier (CpiShots4)
require("src.colosseum.plus.intro.CpiShots4").install(M, shots, { envOut = envOut, SOUND = M.SOUND })
-- cpchase1a: THE CHASES (1.4a0 / 1.4b0 / 1.4c0: each beast run down before its fight; CpiChase)
require("src.colosseum.plus.intro.CpiChase").install(M, shots, { envOut = envOut, SOUND = M.SOUND })

-- the storyboard order; round 1 builds these (the others are in the doc and come next)
M.ORDER = { "1.1", "1.2", "1.3", "1.4", "1.4a0", "1.4a", "1.4b0", "1.4b", "1.4c0", "1.4c", "1.5", -- cpintro6: + the beasts; cpchase1a: + their chases
 "1.6", "1.7", "1.8", "2.1", "2.2", "2.3", "2.4", "2.5", "3.1", "3.2", "3.3", "4.1", "4.2", "4.3", "4.4", "4.5" }
M.shots = shots
function M.list()
  local out = {}
  for _, id in ipairs(M.ORDER) do local s = shots[id]; if s then s.id = id; out[#out + 1] = s end end
  return out
end
M.BUILT = {}
for _, s in ipairs(M.list()) do M.BUILT[#M.BUILT + 1] = s.id end
function M.total() local t = 0; for _, s in ipairs(M.list()) do t = t + s.dur end; return t end

return M
