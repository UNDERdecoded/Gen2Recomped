-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro3): ACT 3 "THE FALL" (3.1 FIGHT, 3.2 THE CORE, 3.3 LISTING) and ACT 4's 4.3 IMPACT
-- and 4.5 HAND-OFF (docs/colosseum/CPLUS_INTRO.md 4). The user (2026-12-26): mewtwo and mew "break out and start
-- fighting the people who held them captive and destroying the base eventually leading to them destroying it and knocking
-- it from the sky the ruins of this should be found deep in the desert". Shot format: CpiShots.lua's header; CpiShots.lua
-- installs these (M.install) with its helpers. The captors are the disc's own characters (CpiShots2.CHARS, by index row
-- at run time); everyone stays on clear floor (CpiShots2.labClear) - thrown captors land short of the wall and fall
-- backward away from the console ring. Original code. -- cpintro3

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Shots2 = require("src.colosseum.plus.intro.CpiShots2")
local Anime = require("src.colosseum.plus.intro.CpiAnime") -- cpintro9
local M = {}
local sin, cos, pi, rad, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.rad, math.min, math.max, math.abs, math.sqrt
local ramp = Cam.ramp

local function rnd(a, b) return a + (b - a) * love.math.random() end

M.TWO_AT = { -20, 18, -32 } -- Mewtwo hovering in front of his burst tube (3.1; clear of the tube caps: 33 u from its axis)
M.BARRIER_R = 15
M.WAVE = 2.9 -- 3.1: the psychic wave that throws the captors (s)

-- (pure) a thrown captor at time t after the wave: start spot, outward, landing out to `land` (u from the hall centre),
-- falling backward by up to `tilt` rad. -> pos, fwd, up
M.THROW = { dur = 0.75, hop = 9, tilt = rad(62) }
function M.thrown(spot, t, land, tilt)
  local r0 = sqrt(spot[1] * spot[1] + spot[3] * spot[3])
  local d = { spot[1] / r0, 0, spot[3] / r0 }
  local k = Cam.clamp01(t / M.THROW.dur)
  local e = Cam.easeOut(k)
  local r = r0 + (land - r0) * e
  local y = M.THROW.hop * 4 * k * (1 - k)
  local th = (tilt or M.THROW.tilt) * Cam.smooth(min(1, k * 1.15))
  local up = { sin(th) * d[1], cos(th), sin(th) * d[3] }
  local fwd = { -cos(th) * d[1], sin(th), -cos(th) * d[3] }
  return { d[1] * r, y, d[3] * r }, fwd, up
end
-- (pure) where each captor lands: researchers 10 u back from their console stand, guards / the officer 2 u back; all with
-- body + head inside the hall (the head ends up at r + 17 sin(tilt) at height 17 cos(tilt), clear of the wall panels at
-- r 105 and above the skirting (r 101, 4 u high))
function M.landing(c)
  if c.con then return Shots2.CON_STAND + 10, rad(62) end
  return (c.r or 86) + 2, rad(52)
end

local function fireball(S, p, k, n, fa) -- cpintro10: fa = the fire puffs' alpha (default 0.75)
  n = S.low and math.floor(n * 0.45) or n
  for _ = 1, n do
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-1, 1) * 40 * k, rnd(-0.3, 1.2) * 40 * k, rnd(-1, 1) * 40 * k }, life = rnd(0.5, 1.1), size = rnd(3, 6) * k, grow = 2.2, drag = 2.2,
      col = { 1.0, rnd(0.45, 0.7), 0.2, fa or 0.75 }, add = true })
  end
  for _ = 1, math.floor(n * 0.6) do
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-1, 1) * 18 * k, rnd(0.4, 1.4) * 18 * k, rnd(-1, 1) * 18 * k }, life = rnd(1.4, 2.6), size = rnd(4, 8) * k, grow = 2.6, drag = 1.2,
      col = { 0.07, 0.05, 0.06, 0.5 } })
  end
  for _ = 1, math.floor(n * 0.5) do -- sparks
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-1, 1) * 70 * k, rnd(0, 1.4) * 70 * k, rnd(-1, 1) * 70 * k }, life = rnd(0.4, 0.9), size = rnd(0.25, 0.6), stretch = 3, grav = 60, drag = 0.6,
      col = { 1.0, 0.85, 0.5, 1 }, add = true })
  end
end
local function consoleSparks(S, ix, k)
  local c = Set.CONSOLES and Set.CONSOLES[ix]
  if not c then return end
  for _ = 1, S.low and 6 or 14 do
    Gfx.emit(S.pool, { pos = { c[1] + rnd(-3, 3), c[2] + rnd(-2, 4), c[3] + rnd(-3, 3) }, vel = { rnd(-30, 30) * k, rnd(10, 45) * k, rnd(-30, 30) * k }, life = rnd(0.35, 0.8), size = rnd(0.2, 0.45),
      stretch = 3, grav = 70, col = { 0.7, 0.95, 1.0, 1 }, add = true })
  end
end

-- the reactor column at the hall's centre (3.2), built once per player
local function core(S)
  if S.sets.core == nil then
    local body, glow = Gfx.geo(), Gfx.geo()
    body:cyl(0, 0, 7, 7, 5, 9, 24, { 0.32, 0.34, 0.38 }, 0, true)
    body:cyl(0, 0, 7, 7, Set.LAB_H - 10, Set.LAB_H, 24, { 0.32, 0.34, 0.38 }, 0, true)
    glow:cyl(0, 0, 4.2, 4.2, 9, Set.LAB_H - 10, 24, { 0.28, 0.62, 0.88 }, 1) -- cpintro11: was 0.6/0.95/1.0 (x2.4 emissive = a flat white bar on phones)
    glow:cyl(0, 0, 2.2, 2.2, 9, Set.LAB_H - 10, 16, { 0.55, 0.85, 1.0 }, 1) -- cpintro11: a hotter inner filament (seen through the bars)
    for y = 14, Set.LAB_H - 14, 8 do body:torus(0, y, 0, 5.4, 0.9, 24, 4, { 0.55, 0.58, 0.62 }, 0) end
    for k = 0, 7 do -- cpintro11: the containment cage's bars break the column up
      local a = k / 8 * 2 * math.pi
      body:cyl(math.cos(a) * 4.9, math.sin(a) * 4.9, 0.45, 0.45, 9, Set.LAB_H - 10, 6, { 0.26, 0.28, 0.32 }, 0)
    end
    S.sets.core = { body = body:mesh(), glow = glow:mesh() }
  end
  return S.sets.core
end
local function barrier(S)
  if S.sets.barrier == nil then
    local g = Gfx.geo()
    g:sphere(0, 0, 0, 1, S.low and 18 or 28, S.low and 10 or 16, { 1, 1, 1 }, 1)
    S.sets.barrier = g:mesh()
  end
  return S.sets.barrier
end

-- the Aerie with its outer rotor ring on its own transform (3.3: it shears off)
local function drawAerieBroken(R, model, ringM, t, dim)
  local A = R.sets.aerie
  if not A then return end
  R:lit(A.hull, model); R:lit(A.belly, model); R:lit(A.trim, model)
  local fl = (sin(t * 23) > -0.2 and 1 or 0.25) * (0.5 + 0.5 * dim)
  R:lit(A.lights, model, 1, 0.8 * fl)
  R:lit(A.glow, model, 1, 0.3 + 0.6 * dim * (0.7 + 0.3 * sin(t * 11)))
  if ringM then R:lit(A.ring, ringM) end
  R:lit(A.ring2, Cam.mul4(model, { cos(-t * 0.2), 0, -sin(-t * 0.2), 0, 0, 1, 0, 0, sin(-t * 0.2), 0, cos(-t * 0.2), 0, 0, 0, 0, 1 }))
end
local function hullFire(S, H, model, dt, rate, big)
  if love.math.random() < dt * rate then
    local e = H.apply(model, { rnd(-230, 230), rnd(-30, 25), rnd(-230, 230) })
    Gfx.emit(S.pool, { pos = e, vel = { rnd(-6, 6), rnd(12, 28), rnd(-6, 6) }, life = rnd(2.2, 3.8), size = rnd(12, 24) * big, grow = 2.6, col = { 0.07, 0.05, 0.06, 0.55 } })
    Gfx.emit(S.pool, { pos = e, vel = { rnd(-10, 10), rnd(10, 30), rnd(-10, 10) }, life = rnd(0.5, 1.0), size = rnd(7, 13) * big, grow = 0.8, col = { 1.0, 0.55, 0.2, 0.8 }, add = true })
  end
end

function M.install(Sh, shots, H)
  local LAB_SKY = H.LAB_SKY
  local crew = Shots2.CREW

  -- 3.1 FIGHT: handheld round MEWTWO above the dais; the guards' fire splashes off his psychic barrier; MEW darts
  -- through the hall; at WAVE a psychic wave throws every captor across the floor and the consoles spark
  shots["3.1"] = { name = "FIGHT", dur = 6.0, run = function(S, lt, dt)
    local m = S.mem
    local two = M.TWO_AT
    -- the hand-held camera: over Mewtwo's shoulder (from the tanks' side) toward the guards, drifting left to right, breathing
    local a = rad(Cam.lerp(40, 75, ramp(lt, 0, 6))) -- (between the two burst tubes, never inside one)
    local rr = 58 - lt * 1.5
    S.cam = { eye = { two[1] + cos(a) * rr, 36 + sin(lt * 1.7) * 1.0, two[3] + sin(a) * rr }, at = { two[1] + 4 + sin(lt * 1.1) * 1.5, 20, two[3] - 34 }, fov = 54, roll = sin(lt * 0.9) * 2.5 }
    S.sky = LAB_SKY
    S.env = H.labEnv(1, 1, lt)
    -- cpintro7: 3.1 read washed-out pink/white (the dais under the camera blown out by the two violet tube lights 10 u
    -- below the lens + the red alarm sweep + bloom 0.9 / thresh 0.66): the tube lights at 45 %, the alarm a deeper red
    -- pulse instead of a constant pink wash, a cool overhead fill so Mewtwo and the captors keep their own colours
    do
      local P = S.env.points
      P[1][2], P[2][2] = Cam.scale(P[1][2], 0.45), Cam.scale(P[2][2], 0.45)
      local pulse = 0.55 + 0.45 * max(0, sin(lt * 6))
      P[4][2] = { 1.05 * pulse, 0.06 * pulse, 0.03 * pulse }
      P[3][2] = { 0.34, 0.4, 0.52 } -- (right over the dais: brighter lit the floor lavender)
      S.env.ambTop, S.env.ambBot = { 0.16, 0.19, 0.25 }, { 0.05, 0.05, 0.07 }
    end
    S.set = function(R) H.drawLab(R, S, 1, 1, lt, 1) end
    -- Mew darts round the hall (a figure-eight over the dais)
    local ma = lt * 1.9
    -- cpintro8: the eight was centred at (0, 26, 10), right under the lens (Mew filled the frame's corner as a pink blur
    -- at 1.1 / 5.2 s); now it is beyond Mewtwo, between him and the guards (20-40 u past him, 60+ u from the camera)
    local mewP = { -8 + sin(ma) * 30, 30 + sin(ma * 2) * 6, -62 + sin(ma * 2) * 10 }
    local mewQ = { -8 + sin(ma + 0.1) * 30, 30 + sin(ma * 2 + 0.2) * 6, -62 + sin(ma * 2 + 0.2) * 10 }
    local actors = {
      { who = "mewtwo", pos = two, fwd = { 0.15, 0, -1 }, shadow = 1, eye = 1, light = { 1.2, 0.85, 0.95 }, clip = lt >= M.WAVE - 0.5 and 3 or 1, once = lt >= M.WAVE - 0.5, rate = lt >= M.WAVE - 0.5 and 1.6 or 0.7 }, -- cpintro7: light was 1.0, .6, .65 (sank into the pink)
      { who = "mew", pos = mewP, fwd = Cam.sub(mewQ, mewP), shadow = 1, eye = 1, light = { 1.0, 0.6, 0.7 }, clip = 2, rate = 1.4 },
    }
    -- cpintro9 (USER: "custom animations ... live action anime"): MEWTWO coils for the wave (arms drawn in, head down) and
    -- throws it with both hands flung wide, the tail lashing; MEW barrel-rolls on each pass of the eight; a QUICK CUT to a
    -- low angle under Mewtwo for the coil, a crash zoom and hit-stop + an inverted impact frame on the wave, then back to
    -- the hand-held wide as the captors fly. Slow-mo into the wave, a fast ramp through the barrage before it.
    if not Anime.OFF then
      local W = M.WAVE
      local coil = ramp(lt, W - 0.6, W - 0.08) * (1 - ramp(lt, W - 0.08, W))
      local fling = ramp(lt, W - 0.06, W + 0.06) * (1 - ramp(lt, W + 0.9, W + 1.6))
      local fx = { { "whip", "tail", 0.2 + 0.45 * Anime.bump(lt, W - 0.1, 0.6), lt * 7 } }
      if coil > 0 then
        fx[#fx + 1] = { "bend", "spine", 0.22 * coil, { 1, 0, 0 } }; fx[#fx + 1] = { "bend", "head", 0.2 * coil, { 1, 0, 0 } }
        fx[#fx + 1] = { "aim", "armL", { 0.2, -0.3, 0.9 }, 0.6 * coil }; fx[#fx + 1] = { "aim", "armR", { -0.2, -0.3, 0.9 }, 0.6 * coil }
      end
      if fling > 0 then
        fx[#fx + 1] = { "bend", "spine", -0.16 * fling, { 1, 0, 0 } }
        fx[#fx + 1] = { "aim", "armL", { 1, 0.25, 0.35 }, 0.9 * fling }; fx[#fx + 1] = { "aim", "armR", { -1, 0.25, 0.35 }, 0.9 * fling }
      end
      actors[1].fx = fx
      local rp = (lt * 1.9) % (2 * pi) -- a roll at each end of the eight
      local ang = Anime.roll(rp, 1.2, 0.7, 1) + Anime.roll(rp, 4.35, 0.7, -1)
      Anime.rollAbout(actors[2], ang, 7) -- (about its body centre: CpiShots.MEW_ROLL_C)
      -- (a low quick cut here was tried: every low eye clear of Mew's eight (cpintro8 test: > 45 u) sat inside the dais
      -- set; the hand-held camera crash-zooms onto him instead and eases back out)
      S.cam.fov = S.cam.fov - Anime.crash(lt, W - 0.14, 0.2, 0, 12) + 12 * ramp(lt, W + 0.15, W + 0.9)
      S.cam.at = Cam.lerp3(S.cam.at, { two[1], two[2] + 4, two[3] }, Anime.bump(lt, W - 0.3, 1.3) * 0.7)
    end
    Anime.slow(S, lt, { { 0.4, 1.9, 1.3 }, { M.WAVE - 0.6, M.WAVE, 0.55 } }) -- (net about the same length)
    Anime.hit(S, "c31_wave", lt, M.WAVE, { stop = 0.1, invert = 0.05, flash = 0.25, kick = 2.0, lines = 0.38, zoom = 0.09, at = { two[1], two[2] + 4, two[3] } })
    -- the captors: on their floor spots, firing; after the wave, thrown
    local spots = Shots2.crewSpots()
    for i, c in ipairs(crew) do
      local sp = spots[i].pos
      local pos, fwd, up = sp, nil, nil
      local tw = lt - M.WAVE - 0.05 * i
      local fx -- cpintro9: hand-keyed poses (the captors have no fight clips): researchers cower, guards fire, all flail when thrown
      local cl, hold, blend, once -- cpintro10: their own clips where they fit (CpiShots2.CREW_CLIP)
      if tw > 0 then
        local land, tilt = M.landing(c)
        pos, fwd, up = M.thrown(sp, tw, land, tilt)
        fx = Anime.crewFx(tw < 0.7 and "flail" or "cower", tw < 0.7 and 0.55 or ramp(tw, 0.7, 1.1), lt + i) -- cpintro10: flail 1 -> 0.55 over the thrown clip
        local up2, fwd2
        local r0 = sqrt(sp[1] * sp[1] + sp[3] * sp[3])
        cl, hold, blend, up2, fwd2 = Shots2.crewThrown(c.who, tw, { sp[1] / r0, 0, sp[3] / r0 }, up, fwd)
        if up2 then up, fwd, fx = up2, fwd2, nil end -- (the researcher lies flat in his collapse clip)
      else
        local d = Cam.norm({ two[1] - sp[1], 0, two[3] - sp[3] })
        fwd = c.con and { -sp[1], 0, -sp[3] } or d -- researchers cower at their consoles, the guards aim at Mewtwo
        if c.con then
          fx = Anime.crewFx("cower", ramp(lt, 0.1 * i, 0.4 + 0.1 * i) * 0.5, lt + i) -- cpintro10: half the hand-keyed hunch over his startled clip
          cl, once = Shots2.crewClip(c.who, "startle"), true
        else fx = Anime.crewFx("fire", ramp(lt, 0.0, 0.25), lt + i * 0.37, Anime.toModel(Cam.norm(Cam.sub({ two[1], two[2] + 4, two[3] }, { sp[1], 12, sp[3] })), fwd)) end
      end
      actors[#actors + 1] = { who = c.who, pos = pos, fwd = fwd, up = up, phase = (not cl) and c.phase or nil, light = { 1.0, 0.55, 0.55 }, rate = 1, fx = fx, clip = cl, hold = hold, blend = blend, once = once } -- (no phase offset on a held / once clip)
    end
    S.actors = actors
    -- the guards' fire (until the wave): orange bolts that die on the barrier, a violet splash where they hit
    m.bolts = m.bolts or {}
    if lt < M.WAVE - 0.2 then
      m.nextBolt = m.nextBolt or 0.25
      while lt >= m.nextBolt do
        m.nextBolt = m.nextBolt + rnd(0.09, 0.2)
        local gi = ({ 4, 5, 6 })[love.math.random(1, 3)]
        local g = spots[gi].pos
        local from = { g[1], 11, g[3] }
        local to = { two[1] + rnd(-4, 4), two[2] + rnd(-5, 5), two[3] + rnd(-4, 4) }
        local dir = Cam.norm(Cam.sub(to, from))
        local dist = Cam.len(Cam.sub(to, from)) - M.BARRIER_R
        local sp = 240
        Gfx.emit(S.pool, { pos = from, vel = Cam.scale(dir, sp), life = dist / sp, size = 0.6, stretch = 6, col = { 1.0, 0.6, 0.25, 1 }, add = true })
        m.bolts[#m.bolts + 1] = { at = lt + dist / sp, p = Cam.add(from, Cam.scale(dir, dist)), n = Cam.scale(dir, -1) }
        if love.math.random() < 0.4 and lt - (m.lastShot or -1) > 0.35 then m.lastShot = lt; S.sound(Sh.SOUND.shot, 0.6) end -- cpintro6: at most ~3 a second (the real app stacked them)
      end
    end
    m.hit = m.hit or 0
    for i = #m.bolts, 1, -1 do
      local b = m.bolts[i]
      if lt >= b.at then
        table.remove(m.bolts, i)
        m.hit = 1
        for _ = 1, S.low and 6 or 14 do
          local v = Cam.add(Cam.scale(b.n, rnd(20, 50)), { rnd(-30, 30), rnd(-30, 30), rnd(-30, 30) })
          Gfx.emit(S.pool, { pos = b.p, vel = v, life = rnd(0.25, 0.5), size = rnd(0.3, 0.7), stretch = 2.5, drag = 2, col = { 1.0, 0.75, 0.4, 1 }, add = true })
        end
        Gfx.emit(S.pool, { pos = b.p, vel = { 0, 0, 0 }, life = 0.3, size = 4.5, grow = 1.3, col = { 0.6, 0.3, 1.0, 0.45 }, add = true })
      end
    end
    m.hit = max(0, m.hit - dt * 5)
    -- the barrier (until the wave): a faint violet shell that brightens with each hit, then the wave ring
    local wv = ramp(lt, M.WAVE, M.WAVE + 0.6, Cam.easeOut)
    S.glass = function(R)
      if H.drawShafts then H.drawShafts(R, 1, 1, lt, 1) end -- cpintro8: the ceiling spots' shafts, red-pulsing, flickering
      if lt < M.WAVE + 0.6 then
        local rB = M.BARRIER_R * (1 + wv * 5)
        local mB = { rB, 0, 0, two[1], 0, rB, 0, two[2], 0, 0, rB, two[3], 0, 0, 0, 1 }
        love.graphics.setBlendMode("add")
        R:lit(barrier(S), mB, (0.05 + 0.12 * m.hit) * (1 - wv), 0.9, { 0.55, 0.3, 1.0 })
        love.graphics.setBlendMode("alpha")
      end
    end
    if lt >= M.WAVE and not m.wave then
      m.wave = true
      S.sound(Sh.SOUND.psycast) -- cpintro6
      for i = 1, S.low and 70 or 160 do
        local an = i / (S.low and 70 or 160) * 2 * pi
        Gfx.emit(S.pool, { pos = { two[1], 6, two[3] }, vel = { cos(an) * 120, rnd(0, 6), sin(an) * 120 }, life = 0.8, size = 3, drag = 1.6, col = { 0.6, 0.3, 1.0, 0.35 }, add = true })
      end
    end
    -- the consoles spark after the wave (each once, staggered)
    m.sparked = m.sparked or {}
    for ix = 1, 6 do
      local t0 = M.WAVE + 0.15 + ix * 0.12
      if lt >= t0 and not m.sparked[ix] then m.sparked[ix] = true; consoleSparks(S, ix, 1) end
    end
    if lt > M.WAVE and love.math.random() < dt * 6 then consoleSparks(S, love.math.random(1, 6), 0.6) end
    S.ribbons = { { actor = "mew", len = 22, w = 0.9, col = { 1.0, 0.25, 0.7 }, a = 0.7 } }
    -- cpintro7: depth in the hall air: dust motes drifting through the alarm light; after the wave, smoke curls off the
    -- sparked consoles and grit rains from the ceiling truss
    if love.math.random() < dt * (S.low and 6 or 16) then
      Gfx.emit(S.pool, { pos = { two[1] + rnd(-50, 50), rnd(8, 50), two[3] + rnd(-60, 20) }, vel = { rnd(-1.5, 1.5), rnd(-0.5, 1), rnd(-1.5, 1.5) }, life = 3, size = rnd(0.15, 0.3), col = { 1.0, 0.75, 0.7, 0.55 }, add = true })
    end
    if lt > M.WAVE and love.math.random() < dt * (S.low and 4 or 10) then
      local an = rnd(0, 2 * pi)
      Gfx.emit(S.pool, { pos = { cos(an) * 64, 12, sin(an) * 64 }, vel = { rnd(-2, 2), rnd(6, 10), rnd(-2, 2) }, life = 2.5, size = rnd(3, 5), grow = 2, col = { 0.1, 0.08, 0.1, 0.35 } })
      Gfx.emit(S.pool, { pos = { rnd(-60, 60), 60, rnd(-60, 60) }, vel = { 0, -20, 0 }, grav = 30, life = 2, size = 0.3, col = { 0.4, 0.35, 0.38, 0.9 } })
    end
    S.shake = 0.12 + 0.9 * (lt > M.WAVE and (1 - ramp(lt, M.WAVE, M.WAVE + 0.9)) or 0)
    S.grade = { bloom = 0.55, thresh = 0.8, lift = { 0.015, 0.005, 0.02 }, gain = { 1.0, 0.92, 0.96 }, sat = 1.02, vig = 0.62, aberr = 0.004, -- cpintro7: was bloom 0.9 / thresh 0.66 / lift .05 / gain 1.06,.86,.9 (washed out)
      flash = lt > M.WAVE and (1 - ramp(lt, M.WAVE, M.WAVE + 0.35)) * 0.35 or 0, fade = 1 - ramp(lt, 0, 0.35) }
  end }

  -- 3.2 THE CORE: low on the reactor column; MEWTWO gathers a dark sphere and drives it through the core; the core
  -- whites out and chain explosions run round the console ring; the hall goes white
  M.CORE_FIRE, M.CORE_BOOM = 1.5, 2.0
  shots["3.2"] = { name = "THE CORE", dur = 5.0, run = function(S, lt, dt)
    local m = S.mem
    local two = { -26, 40, -40 } -- (clear of tube 1's cap: 40 u from its axis; left of the core in frame)
    local hit = { 0, 32, 0 }
    local k = ramp(lt, 0, 5, Cam.smooth)
    -- low on the dais (top at y 5) on the tanks' side, looking past the core at Mewtwo and the console ring beyond
    S.cam = { eye = { -6 + k * 4, 8 + k * 1.5, 44 - k * 4 }, at = Cam.lerp3({ -6, 34, -20 }, { -3, 28, -10 }, k), fov = 58 - k * 4, roll = -3 }
    S.sky = LAB_SKY
    local boom = ramp(lt, M.CORE_BOOM, M.CORE_BOOM + 0.25)
    S.env = H.labEnv(1, 1, lt)
    S.env.points = S.env.points or {}
    S.env.points[3] = { hit, { 0.4 + 3.0 * boom, 0.7 + 1.4 * boom, 1.0 + 0.6 * boom } } -- (the lit shader takes 4 points: the core replaces the ceiling light)
    local C = core(S)
    S.set = function(R)
      H.drawLab(R, S, 1, 1, lt, 1)
      R:lit(C.body)
      R:lit(C.glow, nil, 1, (0.9 + 0.1 * sin(lt * 30)) * (1 + 1.4 * boom) * (lt > M.CORE_BOOM + 0.9 and 0.15 or 1)) -- cpintro10: 1 + 2.5 boom bloomed to white
    end
    S.glass = nil
    -- the dark sphere gathering at Mewtwo's hands, then the shot
    local hand = { two[1] + 4, two[2] + 2, two[3] + 5 }
    if lt < M.CORE_FIRE and love.math.random() < dt * (S.low and 50 or 120) then
      local an, el = rnd(0, 2 * pi), rnd(-1, 1)
      local off = { cos(an) * 14, el * 10, sin(an) * 14 }
      Gfx.emit(S.pool, { pos = Cam.add(hand, off), vel = Cam.scale(off, -2.6), life = 0.38, size = rnd(0.5, 1.0), stretch = 2, col = { 0.6, 0.3, 1.0, 0.8 }, add = true })
    end
    local ribbons = {}
    if lt >= M.CORE_FIRE and lt < M.CORE_BOOM + 0.5 then
      local kb = ramp(lt, M.CORE_FIRE, M.CORE_FIRE + 0.18, Cam.easeOut)
      local tip = Cam.lerp3(hand, hit, kb)
      local fadeB = 1 - ramp(lt, M.CORE_BOOM, M.CORE_BOOM + 0.5)
      ribbons[#ribbons + 1] = { pts = { hand, Cam.lerp3(hand, tip, 0.5), tip }, w = 3.2, col = { 0.45, 0.15, 1.0 }, a = 0.9 * fadeB }
      ribbons[#ribbons + 1] = { pts = { hand, Cam.lerp3(hand, tip, 0.5), tip }, w = 1.0, col = { 1.0, 0.85, 1.0 }, a = fadeB }
      if not m.fired then m.fired = true; S.sound(Sh.SOUND.darkbeam) end -- cpintro6: SHADOW RUSH
    end
    if lt >= M.CORE_BOOM and not m.boom then
      m.boom = true
      S.sound(Sh.SOUND.boom) -- cpintro6
      fireball(S, hit, 1.8, 60, 0.3) -- cpintro10: 2.2 / 90 additive puffs at 0.75 stacked to a white disc
      Gfx.emit(S.pool, { pos = hit, vel = { 0, 0, 0 }, life = 0.35, size = 16, grow = 1.6, col = { 0.85, 0.7, 1.0, 0.38 }, add = true }) -- cpintro10: smaller, violet, shorter (was a white disc over the frame)
    end
    -- the chain: round the console ring, then the beacons
    m.chain = m.chain or {}
    for ix = 1, 6 do
      local t0 = M.CORE_BOOM + 0.35 + (ix - 1) * 0.28
      local c = Set.CONSOLES and Set.CONSOLES[ix]
      if c and lt >= t0 and not m.chain[ix] then
        m.chain[ix] = true
        fireball(S, { c[1], c[2] - 4, c[3] }, 1.3, 40)
        consoleSparks(S, ix, 1.5)
        if ix % 2 == 1 then S.sound(Sh.SOUND.boom2, 0.75) end -- cpintro6
      end
    end
    S.actors = {
      { who = "mewtwo", pos = two, fwd = Cam.sub(hit, two), shadow = 1, eye = 1, light = Cam.lerp3({ 0.9, 0.55, 0.9 }, { 1.4, 1.2, 1.1 }, boom), clip = 3, once = true, rate = 1.3 },
    }
    -- cpintro9: the sphere gathered between both hands (cupped in front), the drive (right hand thrust at the core, the
    -- body following through), the tail lashing; slow-mo on the gather's last beat, hit-stop on the release and an
    -- inverted impact frame on the core's blast, speed lines toward the core
    if not Anime.OFF then
      local gather = ramp(lt, 0.3, 1.2) * (1 - ramp(lt, M.CORE_FIRE - 0.05, M.CORE_FIRE + 0.02))
      local drive = ramp(lt, M.CORE_FIRE - 0.04, M.CORE_FIRE + 0.08) * (1 - ramp(lt, M.CORE_BOOM + 0.6, M.CORE_BOOM + 1.6))
      local fx = { { "whip", "tail", 0.2 + 0.5 * Anime.bump(lt, M.CORE_FIRE - 0.05, 0.7), lt * 7 } }
      if gather > 0 then fx[#fx + 1] = { "aim", "armL", { -0.25, 0.1, 1 }, 0.7 * gather }; fx[#fx + 1] = { "aim", "armR", { 0.25, 0.1, 1 }, 0.7 * gather }; fx[#fx + 1] = { "bend", "spine", -0.12 * gather, { 1, 0, 0 } } end
      if drive > 0 then fx[#fx + 1] = { "aim", "armR", { -0.05, -0.05, 1 }, drive }; fx[#fx + 1] = { "bend", "spine", 0.2 * drive, { 1, 0, 0 } }; fx[#fx + 1] = { "aim", "armL", { 0.9, 0.1, -0.4 }, 0.6 * drive } end
      S.actors[1].fx = fx
      if lt > M.CORE_FIRE and lt < M.CORE_BOOM then Anime.lines(S, hit, 0.2) end
    end
    Anime.slow(S, lt, { { 1.05, M.CORE_FIRE, 0.5 }, { M.CORE_BOOM + 0.6, M.CORE_BOOM + 1.6, 1.3 } })
    Anime.hit(S, "c32_fire", lt, M.CORE_FIRE, { stop = 0.07, kick = 1.0, lines = 0.2, at = hit })
    Anime.hit(S, "c32_boom", lt, M.CORE_BOOM, { stop = 0.1, invert = 0.05, kick = 2.2, zoom = 0.1, at = hit })
    S.ribbons = ribbons
    S.shake = (lt > M.CORE_BOOM and (2.0 * (1 - ramp(lt, M.CORE_BOOM, M.CORE_BOOM + 1.2)) + 0.5) or 0.08)
    local bh = lt > M.CORE_BOOM and (1 - ramp(lt, M.CORE_BOOM + 0.8, M.CORE_BOOM + 1.8)) or 0 -- cpintro10: bloom held back while the core burns
    S.grade = { bloom = 1.1 - 0.45 * bh, thresh = 0.6 + 0.2 * bh, lift = { 0.05, 0.0, 0.03 }, gain = { 1.08, 0.88, 0.92 }, sat = 1.0, vig = 0.6, aberr = 0.005 + 0.006 * boom,
      flash = (lt > M.CORE_BOOM and ((1 - ramp(lt, M.CORE_BOOM, M.CORE_BOOM + 0.12)) * 0.5 + (1 - ramp(lt, M.CORE_BOOM + 0.12, M.CORE_BOOM + 0.5)) * 0.15) or 0) + ramp(lt, 4.3, 5.0) * 1.0, fade = 1 - ramp(lt, 0, 0.3) } -- cpintro10: a short 0.5 pop + tail (was 0.8 over 0.5 s: the core whited out)
  end }

  -- 3.3 LISTING: outside, wide, sunset; the Aerie heels over burning, explosions in the windows, the outer rotor ring
  -- shears off and tumbles away; the whole lab starts to drop
  M.SHEAR = 2.2
  shots["3.3"] = { name = "LISTING", dur = 6.0, run = function(S, lt, dt)
    local m = S.mem
    local tilt = rad(2 + 16 * ramp(lt, 0.3, 5.5))
    local drop = 6 * lt * lt
    local pos = { 0, -drop, 0 }
    local model = H.tiltM(0.25 + lt * 0.03, tilt, pos, 1)
    -- the ring: on the hull until SHEAR, then it slides off the low side, tumbling and falling
    local ringM
    local ra = S.T * 0.35
    if lt < M.SHEAR then
      ringM = Cam.mul4(model, H.rotYm(ra))
    else
      local ts = lt - M.SHEAR
      local fall = { 160 * ts + 30 * ts * ts, -drop - 55 * ts * ts, -60 * ts }
      local tw = H.tiltM(0.25, tilt + ts * 0.65, { fall[1], fall[2], fall[3] }, 1)
      ringM = Cam.mul4(tw, H.rotYm(ra + ts * 0.4))
    end
    local ca = rad(-58) + lt * 0.035
    S.cam = { eye = { cos(ca) * 1050, 70 - lt * 8, sin(ca) * 1050 }, at = { 40, -30 - drop * 0.6, 0 }, fov = 40 - lt * 0.5, roll = -2 - lt * 0.6 }
    S.sky = H.sky(H.SKY_SUNSET, H.SUN_SET, { cloudY = -800 })
    S.env = H.envOut(H.SUN_SET, { 1.2, 0.8, 0.55 }, H.SKY_SUNSET.horizon, 0.00004, { 0.45, 0.45, 0.65 }, { 0.5, 0.3, 0.25 })
    local dim = 1 - ramp(lt, 1.0, 5.0)
    S.set = function(R) drawAerieBroken(R, model, ringM, S.T, dim) end
    S.glass = function(R) if R.sets.aerie then R:lit(R.sets.aerie.glass, model, 0.28, 0.25 * dim) end end
    hullFire(S, H, model, dt, S.low and 30 or 70, 1)
    -- explosions bursting out of the window band (they light up the rim)
    m.nextX = m.nextX or 0.4
    if lt >= m.nextX then
      m.nextX = lt + rnd(0.35, 0.8)
      local an = rnd(0, 2 * pi)
      local p = H.apply(model, { cos(an) * (Set.HULL_R - 2), -17, sin(an) * (Set.HULL_R - 2) })
      fireball(S, p, 6, 30)
      if love.math.random() < 0.5 then S.sound(Sh.SOUND.boomFar, 0.6) end -- cpintro6
    end
    if lt >= M.SHEAR and not m.shear then
      m.shear = true
      S.sound(Sh.SOUND.shear) -- cpintro6
      for i = 0, 3 do -- the pylons snap: sparks and fire at the four roots
        local f = i * pi / 2 + pi / 4
        local p = H.apply(model, { cos(f) * (Set.HULL_R + 66), 0, sin(f) * (Set.HULL_R + 66) })
        fireball(S, p, 5, 26)
      end
    end
    if lt > M.SHEAR and love.math.random() < dt * 30 then -- the falling ring trails smoke
      local an = rnd(0, 2 * pi)
      local p = H.apply(ringM, { cos(an) * (Set.HULL_R + 70), 0, sin(an) * (Set.HULL_R + 70) })
      Gfx.emit(S.pool, { pos = p, vel = { rnd(-4, 4), rnd(6, 16), rnd(-4, 4) }, life = rnd(1.6, 2.8), size = rnd(10, 18), grow = 2.4, col = { 0.1, 0.08, 0.08, 0.45 } })
    end
    S.actors = {}
    S.shake = 0.35 + (m.shear and 1.4 * (1 - ramp(lt, M.SHEAR, M.SHEAR + 1.0)) or 0)
    S.grade = { bloom = 1.0, thresh = 0.66, lift = { 0.04, 0.01, 0.04 }, gain = { 1.08, 0.94, 0.9 }, sat = 1.05, vig = 0.55,
      flash = m.shear and (1 - ramp(lt, M.SHEAR, M.SHEAR + 0.4)) * 0.35 or 0, fade = 1 - ramp(lt, 0, 0.5) + ramp(lt, 5.5, 6.0) * 0.6 }
  end }

  -- 4.3 IMPACT: very wide over the dunes, the sun low; the burning Aerie comes down toward the horizon trailing smoke;
  -- a white impact dome, a dust plume climbing, the ground ring; the boom arrives late (distance)
  M.IMPACT = 3.4
  M.GROUND = { 900, 0, -4300 }
  function M.aerieFall(t) -- (pure) the falling Aerie's centre: an arc down to the impact point
    local k = Cam.clamp01(t / M.IMPACT)
    local G = M.GROUND
    return { G[1] - 1500 * (1 - k), G[2] + 1600 * (1 - k * k) * (1 - k * 0.15) - 40 * k, G[3] + 700 * (1 - k) }
  end
  -- cpintro9 (coordinator: "4.3 desert floor flat/thin"): a real desert floor under the fall - long crescent dune ridges
  -- (wind from the west: soft windward backs, steeper shaded lee faces), wind ripples painted across the near sand,
  -- darker troughs, scattered rock outcrops and pebbles near the lens; dense rows near the camera, coarse far away
  -- (fog takes the horizon). The impact point stays flat (G, y 0). Built once per player. Original code.
  function M.duneH(x, z)
    local G = M.GROUND
    local w = x * 0.0036 + z * 0.0011 + sin(z * 0.0017 + x * 0.0006) * 1.3
    local ridge = 1 - math.abs(sin(w)) -- sharp crests, round troughs
    local lee = sin(w) > 0 and 1 or 0.6
    local h = ridge ^ 1.6 * 34 * lee + sin(x * 0.011 + z * 0.007) * 4 + sin(x * 0.023 - z * 0.019) * 2
    local dc = sqrt((x + 220) ^ 2 + (z - 300) ^ 2) -- (low by the lens: the eye is 26 u up)
    h = h * (0.25 + 0.75 * Cam.smooth(min(1, dc / 520)))
    local dg = sqrt((x - G[1]) ^ 2 + (z - G[3]) ^ 2) -- the impact basin flat
    return 0.4 + max(0, h + 5) * Cam.smooth(min(1, dg / 700)) -- (>= 0: the shot's clipY = 0 cuts anything lower)
  end
  local function dunes(S)
    if S.sets.dunes43 ~= nil then return S.sets.dunes43 end
    local g = Gfx.geo()
    local low = S.low
    local NX, NZ = low and 46 or 80, low and 60 or 110
    local x0, x1, z0, z1 = -2600, 3600, -5600, 700
    local function Z(j) local t = j / NZ; return z1 - (z1 - z0) * t ^ 1.9 end -- dense near the camera (z ~ 300)
    local function X(i) return x0 + (x1 - x0) * i / NX end
    local V, N, C = {}, {}, {}
    for j = 0, NZ do
      V[j], N[j], C[j] = {}, {}, {}
      for i = 0, NX do
        local x, z = X(i), Z(j)
        local h = M.duneH(x, z)
        local e = 6
        local nx, nz = M.duneH(x - e, z) - M.duneH(x + e, z), M.duneH(x, z - e) - M.duneH(x, z + e)
        local nl = sqrt(nx * nx + (2 * e) ^ 2 + nz * nz)
        V[j][i] = { x, h, z }; N[j][i] = { nx / nl, 2 * e / nl, nz / nl }
        local rip = 0.5 + 0.5 * sin(x * 0.21 + z * 0.06 + sin(z * 0.013) * 2) -- wind ripples (near: the rows are dense)
        local near = 1 - Cam.smooth(min(1, sqrt((x + 220) ^ 2 + (z - 300) ^ 2) / 900))
        local t = Cam.clamp01((h + 4) / 30)
        local k = 0.86 + 0.14 * t - 0.07 * rip * near
        C[j][i] = { 0.8 * k, 0.6 * k, 0.42 * k }
      end
    end
    for j = 0, NZ - 1 do
      for i = 0, NX - 1 do
        local a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]
        g:vert(a, N[j][i], C[j][i], 0); g:vert(b, N[j][i + 1], C[j][i + 1], 0); g:vert(c, N[j + 1][i + 1], C[j + 1][i + 1], 0)
        g:vert(a, N[j][i], C[j][i], 0); g:vert(c, N[j + 1][i + 1], C[j + 1][i + 1], 0); g:vert(d, N[j + 1][i], C[j + 1][i], 0)
      end
    end
    -- rock outcrops (weathered, half-buried) and pebbles, seeded (same every run)
    local seed = 7
    local function rr() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
    for _ = 1, low and 14 or 34 do
      local x, z = -900 + rr() * 2600, 260 - rr() * 2400
      local s = 6 + rr() * 22
      local y = M.duneH(x, z)
      local col = { 0.45 + rr() * 0.08, 0.32, 0.24 }
      g:sphere(x, y - s * 0.25, z, s, 7, 4, col, 0, -0.2, pi / 2, 0.55 + rr() * 0.3)
      if rr() < 0.5 then g:sphere(x + s * 0.9, y - s * 0.2, z + s * 0.3, s * 0.55, 6, 3, { col[1] * 0.85, col[2] * 0.85, col[3] * 0.85 }, 0, -0.2, pi / 2, 0.6) end
    end
    for _ = 1, low and 30 or 90 do
      local x, z = -420 + rr() * 520, 230 - rr() * 420
      local s = 0.6 + rr() * 1.6
      g:sphere(x, M.duneH(x, z), z, s, 5, 2, { 0.38, 0.28, 0.21 }, 0, -0.1, pi / 2, 0.6)
    end
    S.sets.dunes43 = g:mesh() or false
    return S.sets.dunes43
  end
  M.dunes43 = dunes

  shots["4.3"] = { name = "IMPACT", dur = 6.5, run = function(S, lt, dt)
    local m = S.mem
    local G = M.GROUND
    local dn = dunes(S) -- cpintro9
    local k = ramp(lt, 0, 6.5, Cam.smooth)
    S.cam = { eye = { -220 + k * 40, 26 + k * 6, 300 - k * 60 }, at = { 360 + k * 60, 140 - k * 40, -2400 }, fov = 44 - k * 4 }
    S.sky = H.sky(H.SKY_DESERT, H.SUN_DESERT)
    S.env = H.envOut(H.SUN_DESERT, { 1.25, 0.86, 0.6 }, H.SKY_DESERT.horizon, 0.00006, { 0.45, 0.48, 0.65 }, { 0.6, 0.45, 0.32 })
    S.env.clipY = 0
    local p = M.aerieFall(lt)
    local model = H.tiltM(0.6, rad(22 + 18 * Cam.clamp01(lt / M.IMPACT)), p, 0.9)
    if lt < M.IMPACT + 0.6 then
      S.set = function(R) if dn then R:lit(dn) end; drawAerieBroken(R, model, nil, S.T, 0.15) end -- cpintro9: + the dunes
      hullFire(S, H, model, dt, S.low and 25 or 55, 2.2)
      if love.math.random() < dt * 40 then -- the long smoke trail
        Gfx.emit(S.pool, { pos = { p[1] + rnd(-60, 60), p[2] + rnd(-20, 40), p[3] + rnd(-60, 60) }, vel = { rnd(-5, 5), rnd(5, 15), rnd(-5, 5) }, life = rnd(4, 6), size = rnd(50, 90), grow = 2.2,
          col = { 0.12, 0.1, 0.1, 0.4 } })
      end
    else
      S.set = dn and function(R) R:lit(dn) end or nil -- cpintro9: the dunes stay
    end
    if lt >= M.IMPACT and not m.hit then
      m.hit = true
      -- cpintro4: softer (coordinator: the plume read too glowy) - a smaller, shorter additive dome and fireball, the
      -- plume a dusty, darker, alpha-blended column with a shadowed core, and the grade's bloom lowered below
      Gfx.emit(S.pool, { pos = { G[1], 40, G[3] }, vel = { 0, 0, 0 }, life = 0.8, size = 300, grow = 1.5, col = { 1.0, 0.9, 0.78, 0.5 }, add = true }) -- the dome
      Gfx.emit(S.pool, { pos = { G[1], 80, G[3] }, vel = { 0, 0, 0 }, life = 1.4, size = 220, grow = 2.0, col = { 1.0, 0.55, 0.25, 0.32 }, add = true })
      for i = 1, S.low and 40 or 90 do -- the dust plume (sunlit sand; big enough to read at ~4.5 km)
        local core = i % 3 == 0
        Gfx.emit(S.pool, { pos = { G[1] + rnd(-260, 260) * (core and 0.5 or 1), rnd(20, 200), G[3] + rnd(-260, 260) * (core and 0.5 or 1) }, vel = { rnd(-70, 70), rnd(160, 420), rnd(-70, 70) }, life = rnd(3.2, 5.0), size = rnd(300, 560), grow = 1.8, drag = 0.7,
          col = core and { 0.42, 0.33, 0.26, 0.4 } or { 0.66, 0.52, 0.39, 0.3 } })
      end
      for i = 1, S.low and 36 or 80 do -- the ground ring
        local an = i / (S.low and 36 or 80) * 2 * pi
        Gfx.emit(S.pool, { pos = { G[1], 40, G[3] }, vel = { cos(an) * 760, rnd(10, 40), sin(an) * 760 }, life = rnd(2.2, 3.2), size = rnd(220, 360), grow = 2.0, drag = 0.9, col = { 0.72, 0.57, 0.42, 0.28 } }) -- cpintro4: was 0.92 / 0.74 / 0.54, 0.45 (a glowing blob)
      end
    end
    if lt >= M.IMPACT + 0.7 and not m.boom then m.boom = true; S.sound(Sh.SOUND.boomFar); S.sound(Sh.SOUND.rumble, 0.7) end -- cpintro6
    S.actors = {}
    S.shake = m.boom and 0.6 * (1 - ramp(lt, M.IMPACT + 0.7, M.IMPACT + 2.0)) or 0
    S.grade = { bloom = 0.6, thresh = 0.82, lift = { 0.04, 0.02, 0.02 }, gain = { 1.08, 0.97, 0.88 }, sat = 1.02, vig = 0.5, -- cpintro4: bloom 1.0 / thresh 0.7 -> softer
      flash = m.hit and (1 - ramp(lt, M.IMPACT, M.IMPACT + 0.8)) * 0.25 or 0, fade = 1 - ramp(lt, 0, 0.8) + ramp(lt, 5.9, 6.5) }
  end }

  -- 4.5 HAND-OFF: black, a few violet and magenta embers drifting up; the title card; fade out into the prologue
  shots["4.5"] = { name = "HAND-OFF", dur = 6.0, run = function(S, lt, dt)
    S.cam = { eye = { 0, 0, 100 }, at = { 0, 0, 0 }, fov = 40 }
    S.sky, S.set, S.glass = nil, nil, nil
    S.env = { sunDir = { 0, -1, 0 }, sunCol = { 0, 0, 0 }, ambTop = { 0, 0, 0 }, ambBot = { 0, 0, 0 }, fogCol = { 0, 0, 0 }, fogDen = 0 }
    if lt < 4.8 and love.math.random() < dt * (S.low and 10 or 22) then
      local mew = love.math.random() < 0.5
      Gfx.emit(S.pool, { pos = { rnd(-60, 60), rnd(-40, -20), rnd(-20, 20) }, vel = { rnd(-2, 2), rnd(5, 11), 0 }, life = rnd(3.5, 5), size = rnd(0.25, 0.6),
        col = mew and { 1.0, 0.3, 0.7, 0.85 } or { 0.55, 0.3, 1.0, 0.85 }, add = true })
    end
    S.actors = {}
    S.card = { lines = { "COLOSSEUM", "HEART OF ORRE" }, a = ramp(lt, 0.7, 1.8) * (1 - ramp(lt, 4.4, 5.4)) } -- cprename1 / coordtitle: no "POKeMON" in the cutscene title (user)
    S.grade = { bloom = 1.0, thresh = 0.5, lift = { 0, 0, 0 }, gain = { 1, 1, 1 }, sat = 1, vig = 0.6, fade = ramp(lt, 5.0, 6.0) }
  end }
end

return M
