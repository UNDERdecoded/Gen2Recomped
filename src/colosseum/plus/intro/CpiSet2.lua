-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro2): ACT 1's SET PIECES, built in code (original; no disc geometry):
--   drone()   the Aerie's capture drone: a white-and-gunmetal saucer pod, four rotor arms, a red sensor eye, a cyan
--             emitter under its belly                                    (~12 u across)
--   lattice() the STASIS LATTICE: a sphere of glowing hexagon frames (unit radius; the shot scales it)
--   beam()    an open unit cylinder (tractor column) and an open unit cone (searchlights)
--   petal()   one blade of the belly hatch's iris (drawn 8 times, turned)
--   peak()    the glacier peak under the aurora: snow, ice and dark rock, a summit plateau at y = 0
--   pylon()   a DAMPER PYLON: a hexagonal mast with violet field bands and a spike (~40 u tall)
-- Original code. -- cpintro2

local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local M = {}
local sin, cos, pi, sqrt = math.sin, math.cos, math.pi, math.sqrt
local C = Set.C

function M.drone(low)
  local body, glow = Gfx.geo(), Gfx.geo()
  local seg = low and 14 or 22
  body:sphere(0, 0, 0, 4.2, seg, low and 4 or 6, C.white, 0, 0, pi / 2, 0.55)
  body:sphere(0, 0, 0, 4.2, seg, low and 4 or 6, C.gunmetal, 0, -pi / 2, 0, 0.7)
  body:cyl(0, 0, 4.4, 4.4, -0.4, 0.4, seg, C.gold, 0.3)
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local f = function(p) local c, s = cos(a), sin(a); return { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c } end
    body:box(3.5, -0.4, -0.5, 8.2, 0.4, 0.5, C.gunmetal, 0, f)
    body:torus(cos(a) * 8.6, 0.6, sin(a) * 8.6, 2.4, 0.35, 12, 4, C.pearl, 0)
    glow:cyl(cos(a) * 8.6, sin(a) * 8.6, 2.1, 2.1, 0.5, 0.7, 12, C.cyan, 0.7, true)
  end
  glow:sphere(0, 0.3, -4.0, 1.0, 10, 6, C.red, 1) -- the sensor eye (front = -z)
  glow:cyl(0, 0, 1.6, 0.6, -3.6, -2.6, 12, C.cyan, 1, true) -- the emitter
  -- cpintro7 detail pass (USER: "polish the models even further"): seam rings and an armoured top plate, rotor motors with
  -- hubs and two blades each, nav lights on the arm tips (red port / green starboard / white aft), a sensor turret round
  -- the eye, an antenna mast with a beacon, two landing skids, an emitter shroud and belly vent slats
  local dark = { C.gunmetal[1] * 0.6, C.gunmetal[2] * 0.6, C.gunmetal[3] * 0.65 }
  body:torus(0, 1.2, 0, 3.95, 0.12, seg, 4, dark, 0)
  body:torus(0, -1.3, 0, 3.75, 0.12, seg, 4, dark, 0)
  body:cyl(0, 0, 2.2, 1.6, 2.15, 2.6, seg, C.gunmetal, 0, true)
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local mx, mz = cos(a) * 8.6, sin(a) * 8.6
    body:cyl(mx, mz, 0.75, 0.6, -0.6, 0.9, low and 6 or 10, dark, 0, true) -- the motor
    body:cyl(mx, mz, 0.3, 0.3, 0.9, 1.25, 6, C.steel, 0, true) -- the hub
    if not low then for b = 0, 1 do -- two blades, blurred thin
      local ba = a + b * pi + 0.4
      body:box(-0.18, 1.1, 0.25, 0.18, 1.18, 2.1, C.steel, 0, function(p) local c, s = cos(ba), sin(ba); return { mx + p[1] * c - p[3] * s, p[2], mz + p[1] * s + p[3] * c } end)
    end end
    local tip = (i == 0 or i == 3) and { 1.0, 0.15, 0.1 } or { 0.2, 1.0, 0.35 }
    if i == 1 then tip = { 1, 1, 1 } end
    glow:sphere(cos(a) * 11.2, 0.6, sin(a) * 11.2, 0.28, 6, 3, tip, 1)
  end
  body:box(-1.4, -0.2, -4.6, 1.4, 1.2, -3.2, dark, 0) -- the sensor turret round the eye
  body:cyl(0.9, 1.0, 0.08, 0.05, 2.5, 4.6, 4, C.steel, 0)
  glow:sphere(0.9, 4.7, 1.0, 0.22, 6, 3, { 1, 0.2, 0.15 }, 1) -- the beacon
  for sx = -1, 1, 2 do -- the skids
    body:box(sx * 2.4 - 0.15, -3.9, -2.6, sx * 2.4 + 0.15, -3.7, 2.6, C.steel, 0)
    body:box(sx * 2.4 - 0.1, -3.7, -1.4, sx * 2.4 + 0.1, -2.2, -1.2, C.steel, 0)
    body:box(sx * 2.4 - 0.1, -3.7, 1.2, sx * 2.4 + 0.1, -2.2, 1.4, C.steel, 0)
  end
  body:cyl(0, 0, 2.0, 1.8, -2.7, -2.3, seg, dark, 0) -- the emitter shroud
  if not low then for v = -2, 2 do body:box(-1.5, -3.0, v * 0.5 + 1.0, 1.5, -2.8, v * 0.5 + 1.22, dark, 0) end end
  return { body = body:mesh(), glow = glow:mesh() }
end

-- the hexagon cage: hexagon frames centred on Fibonacci-sphere points, tangent to the sphere; flat ribbons (double sided)
function M.lattice(low)
  local g = Gfx.geo()
  local n = low and 26 or 42
  local hexR = 2.1 / sqrt(n) * 1.25
  local w = hexR * 0.16
  local ga = pi * (3 - sqrt(5))
  for i = 0, n - 1 do
    local y = 1 - (i + 0.5) / n * 2
    local r = sqrt(1 - y * y)
    local th = ga * i
    local nrm = { cos(th) * r, y, sin(th) * r }
    local t1 = math.abs(nrm[2]) < 0.9 and { 0, 1, 0 } or { 1, 0, 0 }
    -- tangent basis
    local ax = { t1[2] * nrm[3] - t1[3] * nrm[2], t1[3] * nrm[1] - t1[1] * nrm[3], t1[1] * nrm[2] - t1[2] * nrm[1] }
    local l = sqrt(ax[1] ^ 2 + ax[2] ^ 2 + ax[3] ^ 2); ax = { ax[1] / l, ax[2] / l, ax[3] / l }
    local ay = { nrm[2] * ax[3] - nrm[3] * ax[2], nrm[3] * ax[1] - nrm[1] * ax[3], nrm[1] * ax[2] - nrm[2] * ax[1] }
    local function pt(a, rr) return { nrm[1] + (ax[1] * cos(a) + ay[1] * sin(a)) * rr, nrm[2] + (ax[2] * cos(a) + ay[2] * sin(a)) * rr, nrm[3] + (ax[3] * cos(a) + ay[3] * sin(a)) * rr } end
    for k = 0, 5 do
      local a0, a1 = k / 6 * 2 * pi, (k + 1) / 6 * 2 * pi
      local col = (i % 5 == 0) and C.gold or C.cyan
      g:quad(pt(a0, hexR), pt(a1, hexR), pt(a1, hexR - w), pt(a0, hexR - w), col, 1)
    end
  end
  return g:mesh()
end

function M.beam(low)
  local col, cone = Gfx.geo(), Gfx.geo()
  local seg = low and 18 or 32
  col:cyl(0, 0, 1, 1, 0, 1, seg, { 0.45, 0.9, 1.0 }, 1)
  cone:cyl(0, 0, 0.04, 1, 0, 1, seg, { 0.85, 0.92, 1.0 }, 1)
  return { column = col:mesh(), cone = cone:mesh() }
end

function M.petal()
  local g = Gfx.geo()
  -- a curved blade in the xz plane from the centre to the rim (unit radius), slightly domed
  local a = { 0, 0.05, 0 }
  local b = { 1.0, 0, -0.18 }
  local c = { 0.92, 0, 0.42 }
  g:tri(a, b, c, C.gunmetal, 0)
  g:tri(a, c, { 0.5, 0.02, 0.48 }, C.pearl, 0)
  g:box(0.9, -0.02, -0.2, 1.0, 0.04, 0.42, C.gold, 0.6)
  return g:mesh()
end

-- the glacier peak: a polar grid (dense near the summit), heights from a profile + ridged noise
local function hnoise(x, z)
  local v = sin(x * 0.011 + 1.7) * cos(z * 0.013 - 0.4) + 0.5 * sin(x * 0.031 - z * 0.027 + 2.1) + 0.25 * sin(x * 0.083 + z * 0.071)
  return v
end
function M.peakHeight(x, z)
  local r = sqrt(x * x + z * z)
  local k = math.max(0, r - 26) / 1700
  -- a wind-scoured summit ledge (r 26: Mewtwo's perch and the pylons' footing), broken shoulders, then the long faces
  local rough = math.abs(hnoise(x * 3.1 + 40, z * 3.1)) * (r < 26 and 2.5 or 12) + math.max(0, hnoise(x * 6, z * 6) - 0.6) * 5
  return -1450 * k ^ 0.8 - math.abs(hnoise(x, z)) * 160 * math.min(1, k * 4) - rough - math.max(0, r - 26) * 0.4
end
function M.peak(low)
  local g = Gfx.geo()
  local NR, NS = low and 22 or 36, low and 40 or 72 -- cpintro8: tried 50 rings ^2.35 (finer summit): it exposed the ledge noise as dark pits and a pillar-like drop - kept the original
  local function P(i, j)
    local r = 1800 * (i / NR) ^ 1.9
    local a = j / NS * 2 * pi
    local x, z = cos(a) * r, sin(a) * r
    return { x, M.peakHeight(x, z), z }
  end
  -- cpintro9 (coordinator: "glacier summit flat facets"): the same grid and heights (Mewtwo's perch, the pylons' footing
  -- and every placement on peakHeight unchanged), but SMOOTH: each vertex gets an averaged normal (the area-weighted
  -- normals of the faces round it) and its own colour from that normal's slope - snow -> ice -> rock blended by
  -- smoothstep, the rock patches by a soft noise mask - so the summit reads as one surface instead of flat-shaded
  -- quads with hard colour steps. (cpintro8's finer grid is not used: it exposed the ledge noise as pits.)
  local V, Nn = {}, {}
  for i = 0, NR do V[i], Nn[i] = {}, {}; for j = 0, NS - 1 do V[i][j] = P(i, j); Nn[i][j] = { 0, 0, 0 } end end
  local function addN(n, f) n[1], n[2], n[3] = n[1] + f[1], n[2] + f[2], n[3] + f[3] end
  for i = 0, NR - 1 do
    for j = 0, NS - 1 do
      local j1 = (j + 1) % NS
      local a, b, c, d = V[i][j], V[i + 1][j], V[i + 1][j1], V[i][j1]
      local f1 = { (b[2] - a[2]) * (c[3] - a[3]) - (b[3] - a[3]) * (c[2] - a[2]), (b[3] - a[3]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[3] - a[3]), (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1]) }
      local f2 = { (c[2] - a[2]) * (d[3] - a[3]) - (c[3] - a[3]) * (d[2] - a[2]), (c[3] - a[3]) * (d[1] - a[1]) - (c[1] - a[1]) * (d[3] - a[3]), (c[1] - a[1]) * (d[2] - a[2]) - (c[2] - a[2]) * (d[1] - a[1]) }
      if f1[2] < 0 then f1 = { -f1[1], -f1[2], -f1[3] } end -- (up-facing whatever the winding)
      if f2[2] < 0 then f2 = { -f2[1], -f2[2], -f2[3] } end
      addN(Nn[i][j], f1); addN(Nn[i + 1][j], f1); addN(Nn[i + 1][j1], f1)
      addN(Nn[i][j], f2); addN(Nn[i + 1][j1], f2); addN(Nn[i][j1], f2)
    end
  end
  local function ss(e0, e1, x) local t = math.max(0, math.min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end
  local SNOW, ICE, ROCK = { 0.9, 0.94, 1.0 }, { 0.62, 0.74, 0.9 }, { 0.18, 0.2, 0.25 }
  local NC = {}
  for i = 0, NR do
    NC[i] = {}
    for j = 0, NS - 1 do
      local n = Nn[i][j]
      local l = sqrt(n[1] * n[1] + n[2] * n[2] + n[3] * n[3])
      n = l > 1e-9 and { n[1] / l, n[2] / l, n[3] / l } or { 0, 1, 0 }
      Nn[i][j] = n
      local p = V[i][j]
      local slope = sqrt(math.max(0, 1 - n[2] * n[2])) / math.max(0.05, n[2]) -- tan of the surface's tilt
      local ice = ss(0.55, 0.95, slope)
      local rock = math.max(ss(1.05, 1.45, slope), i > 3 and ss(1.05, 1.3, hnoise(p[1] * 3, p[3] * 3)) or 0)
      local c = { SNOW[1] + (ICE[1] - SNOW[1]) * ice, SNOW[2] + (ICE[2] - SNOW[2]) * ice, SNOW[3] + (ICE[3] - SNOW[3]) * ice }
      NC[i][j] = { c[1] + (ROCK[1] - c[1]) * rock, c[2] + (ROCK[2] - c[2]) * rock, c[3] + (ROCK[3] - c[3]) * rock }
    end
  end
  for i = 0, NR - 1 do
    for j = 0, NS - 1 do
      local j1 = (j + 1) % NS
      g:vert(V[i][j], Nn[i][j], NC[i][j], 0); g:vert(V[i + 1][j], Nn[i + 1][j], NC[i + 1][j], 0); g:vert(V[i + 1][j1], Nn[i + 1][j1], NC[i + 1][j1], 0)
      g:vert(V[i][j], Nn[i][j], NC[i][j], 0); g:vert(V[i + 1][j1], Nn[i + 1][j1], NC[i + 1][j1], 0); g:vert(V[i][j1], Nn[i][j1], NC[i][j1], 0)
    end
  end
  -- three ice spires on the shoulders
  for k = 0, 2 do
    local an = k * 2.1 + 0.6
    local x, z = cos(an) * 170, sin(an) * 170
    g:cyl(x, z, 14, 0.5, M.peakHeight(x, z) - 10, M.peakHeight(x, z) + 95, 7, { 0.7, 0.85, 1.0 }, 0.05)
  end
  return g:mesh()
end

function M.pylon(low)
  local body, glow = Gfx.geo(), Gfx.geo()
  body:cyl(0, 0, 2.6, 2.2, 0, 34, 6, C.gunmetal, 0, true)
  body:cyl(0, 0, 3.6, 3.6, 30, 33, 6, C.pearl, 0, true)
  body:cyl(0, 0, 2.2, 0.1, -10, 0, 6, C.steel, 0) -- the spike driven into the ice
  for _, y in ipairs({ 8, 16, 24 }) do glow:cyl(0, 0, 2.75, 2.75, y, y + 1.6, 6, { 0.65, 0.3, 1.0 }, 1) end
  glow:sphere(0, 35.5, 0, 2.4, 10, 6, { 0.75, 0.45, 1.0 }, 1)
  return { body = body:mesh(), glow = glow:mesh() }
end

return M
