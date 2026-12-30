-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro8): THE NEXT DETAIL PASS (the user: "Add more details to the cutscenes and polish
-- the models even further"). Built in code into CpiSet's own geometry buffers (original shapes, no disc data):
--   * aerieBelly(g, low): the underside the camera looks up at in 1.2 / 1.4 / 1.7 read as a flat dark disc (the
--     gunmetal ribs of cpintro6 vanish against the backlit sky). Now: lighter steel belly plates in three offset rings
--     with dark seams, thin cyan seam lights along the 24 radial ribs, three rings of runway lamps (warm / cyan dashes),
--     the belly hatch's amber hazard lamps and hazard-striped collar, heat fins and a hot core on each engine pod, red /
--     white beacon bands down the spire, weathering streaks (soot behind each pod, a darker rain band at the rim);
--   * hullWear(g, low): the white top's wear: soot streaks aft of the vents, darker grime round the dome collar;
--   * shafts(low): the hall's light shafts - eight soft beams from spot fixtures on the ceiling ring down to the dais
--     edge (crossed vertical planes, bright on the axis and fading to black at the edges and the floor, so additive
--     blending gives soft edges with no extra pass); fixtures(g): their lamp housings.
-- Phones (low) build about half. -- cpintro8

local M = {}
local sin, cos, pi, rad, sqrt, max, min, atan = math.sin, math.cos, math.pi, math.rad, math.sqrt, math.max, math.min, math.atan

local function rotY(a) local c, s = cos(a), sin(a); return function(p, n) local q = { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c }; if n then return q, { n[1] * c - n[3] * s, n[2], n[1] * s + n[3] * c } end; return q end end
-- yaw a, then lift to y and tilt about the local z axis by `tilt` round the pivot radius r0 (CpiSet6's helper)
local function onSlope(a, r0, y0, tilt)
  local f = rotY(a)
  local ct, st = cos(tilt), sin(tilt)
  return function(p)
    local x, y = p[1], p[2] -- (p in the piece's own frame: x along the radius from the pivot, y off the surface)
    return f({ r0 + x * ct - y * st, y0 + x * st + y * ct, p[3] })
  end
end
M.onSlope = onSlope

M.stats = { bellyVerts = 0, wearVerts = 0, shaftVerts = 0 }
M.STEEL = { { 0.54, 0.56, 0.61 }, { 0.47, 0.49, 0.54 }, { 0.6, 0.61, 0.65 } }
M.SEAM_LIGHT = { 0.2, 0.5, 0.6 } -- (x 2.4 emissive: a soft cyan line, not a neon tube)

-- (pure) the belly's height at radius r (CpiSet.aerie: the lower lens is a sphere cap squashed to 0.34)
function M.bellyY(R, r) return -R * 0.34 * sqrt(max(0, 1 - (r / R) ^ 2)) end

function M.aerieBelly(g, low, C, R)
  local belly, lights, glow, trim = g.belly, g.lights, g.glow, g.trim
  local v0 = #belly.v + #lights.v + #glow.v + #trim.v
  local function bY(r) return M.bellyY(R, r) end
  local function tiltAt(r) return atan((bY(r + 2) - bY(r - 2)) / 4) end
  -- 1. the belly plates: three offset rings, lighter steel in three tones so the underside has value contrast
  local rings = low and { { 64, 104, 10 }, { 108, 150, 14 }, { 154, 196, 18 } } or { { 64, 104, 14 }, { 108, 150, 20 }, { 154, 196, 26 }, { 200, 236, 32 } }
  for ri, rr in ipairs(rings) do
    local r0, r1, n = rr[1], rr[2], rr[3]
    local rm = (r0 + r1) / 2
    local tilt = tiltAt(rm)
    for i = 0, n - 1 do
      local a = (i + (ri % 2) * 0.5) / n * 2 * pi
      local half = rm * math.tan(pi / n) * 0.86
      local f = onSlope(a, rm, bY(rm) - 0.1, tilt)
      local col = M.STEEL[(i * 7 + ri) % 3 + 1]
      belly:box(r0 - rm + 1.2, -1.4, -half, r1 - rm - 1.2, 0, half, col, 0, f)
      if not low and (i + ri) % 5 == 0 then -- an access hatch: a darker inset with four bolt heads
        belly:box(-5, -1.9, -half * 0.4, 5, -1.4, half * 0.4, C.gunmetal, 0, f)
        for _, q in ipairs({ { -4, -1 }, { 4, -1 }, { -4, 1 }, { 4, 1 } }) do belly:box(q[1] - 0.5, -2.2, q[2] * half * 0.32 - 0.5, q[1] + 0.5, -1.9, q[2] * half * 0.32 + 0.5, C.steel, 0, f) end
      end
    end
  end
  -- 2. seam lights along the radial ribs (thin, dim cyan), just proud of the plates
  local nR = low and 12 or 24
  for i = 0, nR - 1 do
    local a = i / nR * 2 * pi
    for _, seg in ipairs({ { 66, 104 }, { 108, 150 }, { 154, 196 }, { 200, 234 } }) do
      if not (low and seg[1] > 196) then
        local rm = (seg[1] + seg[2]) / 2
        local f = onSlope(a, rm, bY(rm) - 0.1, atan((bY(seg[2]) - bY(seg[1])) / (seg[2] - seg[1])))
        glow:box(seg[1] - rm, -1.75, -0.45, seg[2] - rm, -1.45, 0.45, M.SEAM_LIGHT, 1, f)
      end
    end
  end
  -- 3. runway lamp rings (dashes): warm white inner, cyan middle, warm outer near the rim
  for k, ring in ipairs({ { 106, 24, { 1.0, 0.86, 0.6 } }, { 152, 36, { 0.45, 0.9, 1.0 } }, { 198, 48, { 1.0, 0.8, 0.5 } } }) do
    local r, n, col = ring[1], low and math.floor(ring[2] / 2) or ring[2], ring[3]
    for i = 0, n - 1 do
      local a = (i + 0.5 * (k % 2)) / n * 2 * pi
      local f = onSlope(a, r, bY(r) - 0.1, tiltAt(r))
      lights:box(-1.6, -2.1, -0.9, 1.6, -1.3, 0.9, col, 1, f)
    end
  end
  -- 4. the belly hatch collar (round the spire at r 44-56): hazard stripes and twelve amber lamps
  local yc = bY(50)
  for i = 0, (low and 15 or 31) do
    local a0 = i / (low and 16 or 32) * 2 * pi
    local f = onSlope(a0, 50, yc - 0.2, 0)
    belly:box(-6, -1.2, -4.2, 6, -0.2, 4.2, (i % 2 == 0) and { 0.85, 0.66, 0.12 } or { 0.08, 0.08, 0.09 }, 0, f)
  end
  for i = 0, 11 do
    local a = (i + 0.5) / 12 * 2 * pi
    local p = rotY(a)({ 58, 0, 0 })
    lights:sphere(p[1], bY(58) - 1.6, p[3], 1.5, 6, 3, { 1.0, 0.6, 0.12 }, 1)
  end
  -- 5. engine pods (CpiSet.aerie: at r 0.62 R, y -78..-48, r 22 -> 18): 10 heat fins each, a hot core, soot aft
  local nF = low and 6 or 10
  for p = 0, 3 do
    local a = p * pi / 2
    local x, z = cos(a) * R * 0.62, sin(a) * R * 0.62
    for i = 0, nF - 1 do
      local fa = i / nF * 2 * pi
      local fr = rotY(fa)
      belly:box(17.5, -74, -0.7, 24.5, -54, 0.7, C.gunmetal, 0, function(q) local w = fr(q); return { w[1] + x, w[2], w[3] + z } end)
    end
    glow:cyl(x, z, 10, 10, -80.6, -80.2, 16, { 1.0, 0.95, 0.85 }, 1, true) -- the white-hot core inside the cyan nozzle ring
    trim:torus(x, -66, z, 20.5, 1.2, 20, 4, C.steel, 0) -- a mid band
    if not low then -- soot streaks fanning out behind the pod over the belly (darker slabs, flush)
      for s = -1, 1 do
        local sa = a + s * 0.06
        local r = R * 0.62 + 34
        local f = onSlope(sa, r, bY(r) - 0.05, tiltAt(r))
        belly:box(-18, -1.5, -3, 18, -1.42, 3, { 0.16, 0.16, 0.17 }, 0, f)
      end
    end
  end
  -- 6. the spire (CpiSet.aerie: y -110 .. -210, r 44 -> 6): beacon bands (red / white alternate) and a ladder of lamps
  for k, y in ipairs({ -124, -148, -172, -196 }) do
    local u = (y + 110) / -100 -- 0 at the top .. 1 at the tip
    local r = 44 + (6 - 44) * u
    lights:torus(0, y, 0, r + 0.6, 0.9, low and 16 or 28, 4, (k % 2 == 1) and C.red or { 1.0, 0.97, 0.9 }, 1)
  end
  -- 7. the rim's rain band: a darker grime ring just under the rim (weathering)
  for i = 0, 47 do -- (48 in both qualities: wider chords sink into the steep rim curve)
    local a = i / 48 * 2 * pi
    local r = R - 14
    local f = onSlope(a, r, bY(r) - 0.05, tiltAt(r))
    belly:box(-7, -1.0, -R * math.tan(pi / 48) * 0.95, 7, -0.9, R * math.tan(pi / 48) * 0.95,
      (i % 3 == 0) and { 0.22, 0.22, 0.24 } or { 0.28, 0.28, 0.3 }, 0, f)
  end
  M.stats.bellyVerts = #belly.v + #lights.v + #glow.v + #trim.v - v0
end

-- the white top's wear: soot streaks aft of the vent hatches (radially outward) and grime round the dome collar
function M.hullWear(g, low, C, R)
  local hull = g.hull
  local v0 = #hull.v
  local function hY(r) return R * 0.2 * sqrt(max(0, 1 - (r / R) ^ 2)) end
  local function tiltAt(r) return atan((hY(r + 2) - hY(r - 2)) / 4) end
  local n = low and 10 or 24
  for i = 0, n - 1 do
    local a = (i + 0.37) / n * 2 * pi
    local r = 150 + (i % 3) * 26
    local len = 10 + (i % 4) * 4
    local f = onSlope(a, r, hY(r) + 1.32, tiltAt(r))
    hull:box(-len, 0, -1.6 - (i % 2), len, 0.08, 1.6 + (i % 2), { 0.62, 0.62, 0.64 }, 0, f) -- (on the plates: their tops at +1.3)
  end
  for i = 0, (low and 11 or 23) do -- grime ring at the collar's foot
    local a = i / (low and 12 or 24) * 2 * pi
    local f = onSlope(a, 101, hY(101) + 0.05, tiltAt(101))
    hull:box(-4, 0, -12, 4, 0.12, 12, (i % 2 == 0) and { 0.7, 0.7, 0.72 } or { 0.76, 0.76, 0.78 }, 0, f)
  end
  M.stats.wearVerts = #hull.v - v0
end

-- ---- the glacier summit (1.5 / 1.6) -------------------------------------------------------------------------------------
-- the peak's radial grid is coarse round the summit ledge (rings at r 17, 30, 46, 67 ...): big flat facets in the close
-- orbit. Dressing on CpiSet2.peakHeight: faceted boulders with wind-packed snow caps, snow cornices (long flattened
-- drifts), leaning ice shards, all kept off Mewtwo's ledge (r < 27), the three damper pylons' footings (r 44 at 90 / 210 /
-- 330 deg), the 1.6 orbit (r 45-110, 190-345 deg) and the 1.5 push-in line (245-275 deg out to r 450).
M.PYLONS = { 90, 210, 330 }
function M.summitClear(x, z, s)
  local r = sqrt(x * x + z * z)
  if r < 27 + s then return false end
  for _, d in ipairs(M.PYLONS) do local px, pz = cos(rad(d)) * 44, sin(rad(d)) * 44; if sqrt((x - px) ^ 2 + (z - pz) ^ 2) < 12 + s then return false end end
  local a = math.deg(math.atan2(z, x)) % 360
  if r > 45 - s and r < 110 + s and a > 190 and a < 345 then return false end
  if r < 450 and a > 245 and a < 275 then return false end
  return true
end
function M.summit(Gfx, low)
  local Set2 = require("src.colosseum.plus.intro.CpiSet2")
  local Land = require("src.colosseum.plus.intro.CpiBeastLand")
  local g = Gfx.geo()
  local seed = 0
  local function h01(a, b) local s = sin(a * 127.1 + b * 311.7) * 43758.5453; return s - math.floor(s) end
  local function place(rMin, rMax, s)
    for _ = 1, 10 do
      seed = seed + 1
      local a, r = h01(seed, 1.3) * 2 * pi, rMin + (rMax - rMin) * sqrt(h01(seed, 7.7))
      local x, z = cos(a) * r, sin(a) * r
      if M.summitClear(x, z, s) then return x, Set2.peakHeight(x, z), z end
    end
  end
  local ROCK, SNOW, ICE = { 0.2, 0.22, 0.27 }, { 0.88, 0.92, 1.0 }, { 0.62, 0.78, 0.95 }
  for k = 1, (low and 14 or 30) do -- boulders round the ledge (the part the shots see) and down the shoulders, snow on top
    local near = k <= (low and 10 or 18)
    local s = (near and 1.4 or 2.2) + h01(k, 3) * (near and 3 or 9)
    local x, y, z = place(near and 28 or 60, near and 46 or 240, s)
    if x then Land.rock(g, x, y + s * 0.2, z, s, k + 300, ROCK, SNOW, low) end
  end
  for k = 1, (low and 6 or 16) do -- cornices: long low drifts, wind from +x
    local s = 3 + h01(k, 9) * 5
    local x, y, z = place(30, 180, s * 2)
    if x then
      local n = low and 6 or 10
      for i = 0, n - 1 do -- a flattened lens of snow (a squashed fan), long along x
        local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
        local p0 = { x + cos(a0) * s * 2.4, y + 0.2, z + sin(a0) * s }
        local p1 = { x + cos(a1) * s * 2.4, y + 0.2, z + sin(a1) * s }
        local top = { x - s * 0.5, y + s * 0.45, z }
        g:tri(p0, top, p1, SNOW)
        g:tri(p0, p1, { x, y - s * 0.3, z }, SNOW)
      end
    end
  end
  for k = 1, (low and 8 or 20) do -- leaning ice shards (thin 4-sided spikes)
    local s = 1.2 + h01(k, 5) * 2.2
    local L = s * (4 + h01(k, 6) * 4)
    local x, y, z = place(32, 200, s * 2)
    if x then
      local lx, lz = (h01(k, 8) - 0.5) * 0.6, (h01(k, 9) - 0.5) * 0.6
      local tip = { x + lx * L, y + L, z + lz * L }
      local b = { { x - s, y - 1, z }, { x, y - 1, z - s }, { x + s, y - 1, z }, { x, y - 1, z + s } }
      for i = 1, 4 do g:tri(b[i], b[i % 4 + 1], tip, (i % 2 == 0) and ICE or { ICE[1] * 0.8, ICE[2] * 0.85, ICE[3] * 0.95 }) end
    end
  end
  M.stats.summitVerts = #g.v
  return g:mesh(), g
end

-- ---- the hall's light shafts -------------------------------------------------------------------------------------------
M.SHAFTS = { n = 8, rTop = 64, yTop = 61, rBot = 50, yBot = 0.4, wTop = 2.6, wBot = 9.5 }
-- (pure) shaft i's top and bottom centres
function M.shaftEnds(i)
  local Sf = M.SHAFTS
  local a = (i + 0.5) / Sf.n * 2 * pi
  return { cos(a) * Sf.rTop, Sf.yTop, sin(a) * Sf.rTop }, { cos(a) * Sf.rBot, Sf.yBot, sin(a) * Sf.rBot }, a
end
function M.shafts(Gfx, low)
  local g = Gfx.geo()
  local Sf = M.SHAFTS
  local planes = low and 2 or 3
  for i = 0, Sf.n - 1 do
    local T, B = M.shaftEnds(i)
    for p = 0, planes - 1 do
      local th = p / planes * pi + i * 0.4
      local s = { cos(th), 0, sin(th) }
      local nrm = { -s[3], 0, s[1] }
      local c0, cT, cB = { 0, 0, 0 }, { 1, 1, 1 }, { 0.22, 0.22, 0.22 } -- bright on the axis at the top, fading toward the floor
      local Tl, Tr = { T[1] - s[1] * Sf.wTop, T[2], T[3] - s[3] * Sf.wTop }, { T[1] + s[1] * Sf.wTop, T[2], T[3] + s[3] * Sf.wTop }
      local Bl, Br = { B[1] - s[1] * Sf.wBot, B[2], B[3] - s[3] * Sf.wBot }, { B[1] + s[1] * Sf.wBot, B[2], B[3] + s[3] * Sf.wBot }
      -- left half: Tl T B Bl ; right half: T Tr Br B (vertex colours carry the falloff)
      g:vert(Tl, nrm, c0, 1); g:vert(T, nrm, cT, 1); g:vert(B, nrm, cB, 1)
      g:vert(Tl, nrm, c0, 1); g:vert(B, nrm, cB, 1); g:vert(Bl, nrm, c0, 1)
      g:vert(T, nrm, cT, 1); g:vert(Tr, nrm, c0, 1); g:vert(Br, nrm, c0, 1)
      g:vert(T, nrm, cT, 1); g:vert(Br, nrm, c0, 1); g:vert(B, nrm, cB, 1)
    end
  end
  M.stats.shaftVerts = #g.v
  return g:mesh(), g
end
-- the spot fixtures the shafts come from (housings into shell, lamp faces into glow)
function M.fixtures(g, C, low)
  for i = 0, M.SHAFTS.n - 1 do
    local T = M.shaftEnds(i)
    g.shell:cyl(T[1], T[3], 2.4, 3.4, M.SHAFTS.yTop + 0.4, M.SHAFTS.yTop + 4.5, low and 8 or 14, C.gunmetal, 0, true)
    g.shell:box(T[1] - 0.5, M.SHAFTS.yTop + 4.5, T[3] - 0.5, T[1] + 0.5, 70.5, T[3] + 0.5, C.steel, 0) -- the hanger rod (up into the sloped ceiling: y ~69.8 at r 64)
    g.glow:cyl(T[1], T[3], 2.2, 2.2, M.SHAFTS.yTop + 0.2, M.SHAFTS.yTop + 0.5, low and 8 or 14, { 0.9, 0.97, 1.0 }, 1, true)
  end
end

return M
