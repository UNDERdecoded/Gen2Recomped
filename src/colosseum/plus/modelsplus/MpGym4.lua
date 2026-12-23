-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 4: the last ROUGH puzzle / HM kinds (COLOSSEUM_PLUS.md 30.4's NEXT list): the BLOB kinds (snow
-- pile, sand mound, sand drift: one lumpy sphere each), the brambles, the float block, the vine bridge / vine ladder / rock
-- steps / silk bridge, the Rock Climb face, the lift deck, the conveyor belt and the fire-gym vent. Same route as MpGym2 /
-- MpGym3: each kind keeps its footprint, height, facing (+z = the camera face) and arguments, built from MpKit in RAW mode
-- (HmModels' 12-number vertex, lit by the field's lights) and joined to MpGym2's HmModels.KINDS patch (MpKit.OFF = the
-- originals). The blob kinds are real SURFACES now (a smooth grid with per-vertex normals, M.surf), not spheres:
--   tp_snow_pile(_done)    a wind-leaned heap with a crusted cornice, side lumps, rocks poking out / a slush pool, ice floes
--   tp_sand_mound(_done)   a soft bell of sand with wind ripples, pebbles, a dry tuft, a marker stake / a dug hollow with
--                          its spoil ring, clods and a shovel
--   tp_sand_drift(_done)   a dune ridge across the way (gentle windward face, steep slip face, ripples) / blown flat
--   tp_brambles(_done)     arching thorned canes, leaf clusters, berries over a mulch bed / an ash patch, charred stubs
--   tp_float_block(_done)  a carved psychic stone with a spiral glyph on shims, a rune ring / set flush in the gap, lit
--   tp_vine_bridge(_done)  a planted seed bed at the edge / a woven vine deck with hand vines and leaves
--   tp_vine_ladder(_done)  the seed bed / leafy treads and twin vine stems up the ramp
--   tp_rock_step(_done)    loose faceted stones / cut stone steps with nosings and cheek stones up the ramp
--   tp_silk_bridge(_done)  wrapped stone anchors / a woven silk deck on sagging cables
--   climb                  strata courses of jittered bevelled slabs, worn carved ledges, hand holds, cracks, tufts
--   lift                   a bevelled deck with tread plate and hazard edges, flanged posts with lamps, tube rails, a
--                          control pedestal, under-deck beams
--   g14_belt               C-channel side frames with bolts, end rollers, a rubber belt with cleats and a worn track
--   vent                   a stone collar, an ember bed, radial grate bars and a hub
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus = K.bbox, K.lathe, K.tube, K.torus
local c8, sh, vc = K.c8, K.sh, K.vc

local function G3() return require("src.colosseum.plus.modelsplus.MpGym3") end
local function TP() return (package.loaded["src.colosseum.plus.puzzle.TypePuzzle"] or {}).PAL or {} end
local function GP() return (package.loaded["src.colosseum.plus.puzzle.GymMech14"] or {}).PAL or {} end
local function HP() return (package.loaded["src.colosseum.plus.hm.HmModels"] or {}).PAL or {} end
local function pal(t, k, d) return c8(t[k] or d) end
local function arg3(a, w, d, h) if type(a) == "table" then return a[1] or w, a[2] or d, a[3] or h end return w, d, h end
local function gapKind(a) return type(a) == "table" and (a.gap or a[4]) or nil end
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] or 1 } end

-- ---- a smooth SURFACE from a point grid P[i][j] (i = 1..ni, j = 1..nj; wrap = j closes round) -----------------------------
-- per-vertex normals from the grid's neighbours (central differences), turned toward +y (mounds / sheets); C(i, j, p) or
-- C[i][j] gives the colour
function M.surf(v, P, C, wrap)
  local ni, nj = #P, #P[1]
  local function at(i, j)
    if wrap then j = (j - 1) % nj + 1 else j = max(1, min(nj, j)) end
    return P[max(1, min(ni, i))][j]
  end
  local N = {}
  for i = 1, ni do
    N[i] = {}
    for j = 1, nj do
      local a, b = at(i + 1, j), at(i - 1, j)
      local c, d = at(i, j + 1), at(i, j - 1)
      local ux, uy, uz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
      local wx, wy, wz = c[1] - d[1], c[2] - d[2], c[3] - d[3]
      local nx, ny, nz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      if l < 1e-6 then nx, ny, nz, l = 0, 1, 0, 1 end
      if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
      N[i][j] = { nx / l, ny / l, nz / l }
    end
  end
  local function col(i, j) if type(C) == "function" then return C(i, j, P[i][j]) end; return C[i][j] end
  local function V(i, j)
    local jj = wrap and ((j - 1) % nj + 1) or j
    local p, n = P[i][jj], N[i][jj]
    return vc(p[1], p[2], p[3], n[1], n[2], n[3], col(i, jj))
  end
  local jEnd = wrap and nj or nj - 1
  for i = 1, ni - 1 do
    for j = 1, jEnd do K.quad(v, V(i, j), V(i + 1, j), V(i + 1, j + 1), V(i, j + 1)) end
  end
  return v
end

-- a smooth hash noise in 2D (value noise, bilinear): -1..1
local function vnoise(x, z, s)
  local x0, z0 = floor(x), floor(z)
  local fx, fz = x - x0, z - z0
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local function h(a, b) return K.hash(a, b, s or 0) * 2 - 1 end
  local a = h(x0, z0) + (h(x0 + 1, z0) - h(x0, z0)) * fx
  local b = h(x0, z0 + 1) + (h(x0 + 1, z0 + 1) - h(x0, z0 + 1)) * fx
  return a + (b - a) * fz
end
M.vnoise = vnoise

-- a MOUND: polar rings from the rim (s = 1) to the top (s = 0); o = { cx, cz, rx, rz, h, y0, rings, sides, jit, seed,
-- lean = { dx, dz } (the top's offset), prof = fn(s) -> 0..1, col = fn(s, a, x, y, z) }
function M.mound(v, o)
  local nr, ns = max(3, K.seg(o.rings or 7)), max(8, K.seg(o.sides or 16))
  local P = {}
  local prof = o.prof or function(s) return 0.5 * (1 + cos(pi * s)) end
  local jit, seed = o.jit or 0.1, o.seed or 1
  for i = 1, nr + 1 do
    local s = 1 - (i - 1) / nr
    local row = {}
    local lx, lz = (o.lean and o.lean[1] or 0) * (1 - s), (o.lean and o.lean[2] or 0) * (1 - s)
    for j = 1, ns do
      local a = (j - 1) / ns * 2 * pi
      local n = vnoise(cos(a) * 1.6 + 7, sin(a) * 1.6 + 3, seed)
      local rr = s * (1 + jit * n)
      local x, z = o.cx + lx + cos(a) * o.rx * rr, o.cz + lz + sin(a) * o.rz * rr
      local bump = (o.bumps or 0.08) * vnoise(x * 0.25, z * 0.25, seed + 5) * sin(pi * min(1, s * 1.1))
      local y = (o.y0 or 0) + o.h * max(0, prof(s) + bump)
      if i == 1 then y = (o.y0 or 0) - 0.2 end
      row[j] = { x, y, z }
    end
    P[i] = row
  end
  M.surf(v, P, function(i, j, p) return o.col((1 - (i - 1) / nr), (j - 1) / ns * 2 * pi, p[1], p[2], p[3]) end, true)
  return v
end

-- a flat LEAF (a diamond with a slight fold) at (x, y, z), length s, pointing at yaw a, tilted up by t
local function leaf(v, x, y, z, s, a, t, c)
  local dx, dz = cos(a) * s, sin(a) * s
  local px, pz = -sin(a) * s * 0.38, cos(a) * s * 0.38
  local tip = { x + dx, y + s * (t or 0.3), z + dz }
  local mid = { x + dx * 0.45, y + s * (t or 0.3) * 0.6 + 0.25, z + dz * 0.45 }
  K.face(v, { { x, y, z }, { mid[1] + px, mid[2] - 0.1, mid[3] + pz }, tip, mid }, { 0, 1, 0 }, c)
  K.face(v, { { x, y, z }, mid, tip, { mid[1] - px, mid[2] - 0.1, mid[3] - pz } }, { 0, 1, 0 }, sh(c, 0.86))
end
M.leaf = leaf
-- a small ball (a 6-sided lathe sphere)
local function ball(v, x, y, z, r, c)
  lathe(v, x, z, { { 0.01, y - r }, { r * 0.75, y - r * 0.6 }, { r, y }, { r * 0.75, y + r * 0.6 }, { 0.01, y + r } }, 6, c, {})
end
M.ball = ball
-- a tapering cane (a tube) along pts with radius r0 -> r1
local function cane(v, pts, r0, r1, seg, c)
  local rs = {}
  for i = 1, #pts do rs[i] = r0 + (r1 - r0) * (i - 1) / max(1, #pts - 1) end
  tube(v, pts, rs, seg, c)
end
-- a stone (rock) from MpGym3, coloured c
local function rock(v, x, z, y0, r, h, c, seed) G3().rock(v, x, z, y0, r, h, c, seed) end

-- ---- FIRE: the snow pile --------------------------------------------------------------------------------------------------
local SNOW, SNOW_SH, SNOW_DK = c8({ 240, 246, 252 }), c8({ 206, 220, 238 }), c8({ 168, 186, 210 })
local function snowCol(s, a, x, y, z, h)
  local t = min(1, max(0, y / max(1, h)))
  local c = mix(SNOW_DK, SNOW_SH, min(1, t * 2.2))
  if t > 0.42 then c = mix(SNOW_SH, SNOW, min(1, (t - 0.42) * 2.4)) end
  return sh(c, 0.97 + 0.05 * K.hash(floor(x), floor(z), 3))
end
function M.snow_pile(v, a, done)
  local w, d, h = arg3(a, 26, 26, 18)
  K.begin(0, { seed = 21, grime = 0.03, aoH = h * 0.6, aoK = 0.18 })
  if done then
    -- slush: a flat pool with a grey-white rim, floating ice floes
    local P = TP()
    local water = pal(P, "water", { 70, 150, 176 })
    M.mound(v, { cx = 0, cz = 0, rx = w * 0.46, rz = d * 0.42, h = 0.5, rings = 3, sides = 16, jit = 0.14, seed = 4, bumps = 0,
      prof = function(s) return s < 0.75 and 1 or (1 - s) * 4 end,
      col = function(s) return s > 0.7 and sh(SNOW_SH, 0.92) or mix(water, SNOW_DK, 0.25) end })
    for i = 1, 4 do
      local an = i * 1.7
      local x, z = cos(an) * w * 0.22, sin(an) * d * 0.2
      local f = {}
      bbox(f, -2.2 - i * 0.2, 0.3, -1.6, 2.2 + i * 0.2, 1.0, 1.6, SNOW, 0.35)
      K.place(f, an, x, 0, z)
      for k = 1, #f do v[#v + 1] = f[k] end
    end
    for i = 1, 6 do -- slush lumps round the rim
      local an = i / 6 * 2 * pi + 0.4
      M.mound(v, { cx = cos(an) * w * 0.44, cz = sin(an) * d * 0.4, rx = 2.6, rz = 2.2, h = 1.4, rings = 3, sides = 8, jit = 0.2, seed = i,
        col = function(s) return sh(SNOW_SH, 0.95) end })
    end
    return v
  end
  local r = w / 2
  -- the main heap, leaned downwind (-x), a crusted crest
  M.mound(v, { cx = 0, cz = 0, rx = r, rz = d / 2, h = h, rings = 8, sides = 20, jit = 0.22, seed = 9, lean = { -r * 0.2, -1 },
    prof = function(s) return (1 - s * s) ^ 0.7 * (1 - 0.18 * s) end, bumps = 0.16,
    col = function(s, an, x, y, z) return snowCol(s, an, x, y, z, h) end })
  -- a cornice lip on the crest (the wind's overhang), two side lumps
  tube(v, { { -r * 0.62, h * 0.62, -d * 0.16 }, { -r * 0.38, h * 0.86, -d * 0.06 }, { -r * 0.1, h * 0.9, d * 0.02 }, { r * 0.12, h * 0.8, d * 0.06 } }, { 1.2, 2.0, 2.2, 1.0 }, 7, SNOW)
  for _, L in ipairs({ { r * 0.7, d * 0.25, 4.5, 6 }, { -r * 0.55, -d * 0.32, 3.6, 4.6 }, { r * 0.3, -d * 0.4, 3, 3.8 } }) do
    M.mound(v, { cx = L[1], cz = L[2], rx = L[3] * 1.3, rz = L[3], h = L[4], rings = 4, sides = 10, jit = 0.2, seed = floor(L[1] + 7),
      col = function(s, an, x, y, z) return snowCol(s, an, x, y, z, h) end })
  end
  -- rocks breaking the snow (dark, cold)
  local stone = c8({ 92, 96, 104 })
  rock(v, r * 0.62, d * 0.38, -0.5, 2.6, 4.2, stone, 3)
  rock(v, -r * 0.82, d * 0.1, -0.5, 1.9, 2.8, sh(stone, 1.1), 5)
  -- a frozen crust: three pale glints at the cornice
  for i = 1, 3 do ball(v, -r * 0.4 + i * 3, h * 0.86 + (i % 2) * 0.8, -d * 0.02 + i * 0.6, 0.5, c8({ 255, 255, 255 })) end
  return v
end

-- ---- GROUND: the sand mound ---------------------------------------------------------------------------------------------
local function sandCols()
  local P = TP()
  return pal(P, "sand", { 214, 182, 132 }), pal(P, "sandDark", { 176, 142, 98 })
end
local function rippleK(x, z) return 0.95 + 0.06 * sin(x * 0.85 + z * 0.35 + 1.3 * sin(z * 0.2)) end
function M.sand_mound(v, a, done)
  local w, d, h = arg3(a, 36, 26, 16)
  local sand, dark = sandCols()
  local r = w / 2
  local rz = max(d / 2, r * 0.8)
  K.begin(0, { seed = 31, grime = 0.05, aoH = h * 0.5, aoK = 0.2 })
  if done then
    -- the dug hollow: a dark pit, its spoil heaped in a ring, clods, a shovel stuck in the spoil
    M.mound(v, { cx = 0, cz = 0, rx = r * 0.98, rz = rz * 0.98, h = 4.2, rings = 7, sides = 20, jit = 0.1, seed = 3, bumps = 0.12,
      prof = function(s) if s < 0.35 then return 0.05 + s * 0.4 end; local t = (s - 0.35) / 0.65; return sin(pi * min(1, t * 1.15)) * 0.95 + 0.05 * (1 - t) end,
      col = function(s, an, x, y, z) if s < 0.33 then return sh(dark, 0.55) end; return sh(mix(dark, sand, min(1, y / 3.5)), rippleK(x, z)) end })
    for i = 1, 6 do
      local an = i * 1.1 + 0.3
      rock(v, cos(an) * r * 0.86, sin(an) * rz * 0.86, -0.3, 1.2 + (i % 3) * 0.4, 1.6 + (i % 2), sh(dark, 1.05), i)
    end
    -- the shovel: a wooden haft, a D grip, a steel blade buried in the spoil
    local wood, steel = c8({ 138, 104, 70 }), c8({ 150, 156, 164 })
    local b0, b1 = { r * 0.55, 2.4, -rz * 0.45 }, { r * 0.12, 6.8, -rz * 0.88 }   -- (laid on the spoil, inside the footprint)
    tube(v, { b0, b1 }, 0.42, 6, wood, { caps = true })
    torus(v, b1[1] + 0.3, b1[2] + 1.2, b1[3] - 0.1, 1.1, 0.25, "z", 8, 4, wood)
    lathe(v, b0[1], b0[3], { { 0.75, b0[2] - 0.6 }, { 0.6, b0[2] + 0.5 }, { 0.42, b0[2] + 0.9 } }, 6, steel, {}) -- (the socket; the blade is in the spoil)
    return v
  end
  M.mound(v, { cx = 0, cz = 0, rx = r, rz = rz, h = h, rings = 8, sides = 20, jit = 0.1, seed = 13, lean = { r * 0.1, -rz * 0.05 }, bumps = 0.05,
    prof = function(s) return (0.5 * (1 + cos(pi * s))) ^ 0.7 * (1 - 0.12 * max(0, 1 - s * 4)) + 0.12 * max(0, 1 - s * 4) * (1 - s * s) end,
    col = function(s, an, x, y, z) return sh(mix(dark, sand, min(1, y / (h * 0.55))), rippleK(x, z)) end })
  -- pebbles at the foot, a dry tuft, a marker stake (the spot to dig)
  local pebble = c8({ 150, 120, 98 })
  for i = 1, 7 do
    local an = i * 0.9 + 0.2
    rock(v, cos(an) * r * 0.95, sin(an) * rz * 0.92, -0.3, 0.8 + (i % 3) * 0.3, 0.9 + (i % 2) * 0.5, sh(pebble, 0.9 + 0.05 * (i % 4)), i + 10)
  end
  local straw = c8({ 168, 150, 92 })
  for k = 0, 6 do
    local an = k / 7 * 2 * pi
    cane(v, { { -r * 0.7, 0.2, rz * 0.45 }, { -r * 0.7 + cos(an) * 1.6, 3.2, rz * 0.45 + sin(an) * 1.2 }, { -r * 0.7 + cos(an) * 3.2, 4.6 + (k % 2), rz * 0.45 + sin(an) * 2.4 } }, 0.22, 0.06, 4, straw)
  end
  local wood = c8({ 120, 90, 60 })
  tube(v, { { r * 0.25, h * 0.75, rz * 0.12 }, { r * 0.22, h + 7, rz * 0.1 } }, 0.45, 5, wood, { caps = true })
  K.face(v, { { r * 0.22 + 0.45, h + 6.6, rz * 0.1 }, { r * 0.22 + 4.4, h + 5.8, rz * 0.1 }, { r * 0.22 + 0.45, h + 4.6, rz * 0.1 } }, { 0, 0, 1 }, c8({ 200, 60, 44 }))
  return v
end

-- ---- FLYING: the sand drift -----------------------------------------------------------------------------------------------
function M.sand_drift(v, a, done)
  local w, d, h = arg3(a, 50, 20, 14)
  local sand, dark = sandCols()
  K.begin(0, { seed = 41, grime = 0.04, aoH = h * 0.6, aoK = 0.18 })
  local nx, nz = max(8, K.seg(16)), max(6, K.seg(10))
  local P = {}
  for i = 1, nx + 1 do
    local u = (i - 1) / nx
    local x = -w / 2 + w * u
    local endK = sin(pi * u) ^ 0.6
    local row = {}
    for j = 1, nz + 1 do
      local t = (j - 1) / nz                          -- 0 = the windward foot (-z) .. 1 = the lee foot (+z)
      local z = -d / 2 + d * t + 1.2 * vnoise(x * 0.12, 2, 7)
      local crest = 0.68 + 0.08 * vnoise(x * 0.1, 5, 3)
      local prof
      if done then prof = 0.18 * sin(pi * t)
      elseif t < crest then prof = (t / crest) ^ 1.3 else prof = ((1 - t) / (1 - crest)) ^ 0.7 end
      local y = (j == 1 or j == nz + 1 or i == 1 or i == nx + 1) and -0.2 or h * endK * prof * (0.82 + 0.18 * vnoise(x * 0.15, 9, 1))
      if done then y = max(-0.5, min(y, 0.7) - 0.3) end -- sanddig1: the blown-flat drift lies IN the floor (it stood ~1 u proud as a pale slab on a dipped trail)
      row[j] = { x, y, z }
    end
    P[i] = row
  end
  M.surf(v, P, function(i, j, p)
    local t = (j - 1) / nz
    local lee = (not done) and t > 0.7 and 0.86 or 1
    local c = mix(dark, sand, min(1, p[2] / (h * 0.5) + (done and 0.6 or 0)))
    return sh(c, lee * (0.94 + 0.07 * sin(p[3] * 1.5 + p[1] * 0.12)))
  end, false)
  -- the ends: a grass tuft / a pebble each
  local grass = c8({ 150, 150, 82 })
  for _, sx in ipairs({ -1, 1 }) do
    for k = 0, 4 do
      local an = k / 5 * 2 * pi
      cane(v, { { sx * w * 0.44, 0.1, d * 0.25 }, { sx * w * 0.44 + cos(an) * 1.2, 2.6, d * 0.25 + sin(an) }, { sx * w * 0.44 + cos(an) * 2.4, 3.8 + (k % 2), d * 0.25 + sin(an) * 2 } }, 0.2, 0.05, 4, grass)
    end
    rock(v, sx * w * 0.38, -d * 0.4, -0.3, 1.2, 1.4, c8({ 150, 120, 98 }), sx + 3)
  end
  return v
end

-- ---- FIRE: brambles ---------------------------------------------------------------------------------------------------------
function M.brambles(v, a, done)
  local w, d, h = arg3(a, 44, 14, 20)
  local P = TP()
  local thorn, thornD = pal(P, "thorn", { 92, 70, 52 }), pal(P, "thornDark", { 64, 48, 36 })
  local lf, lfHi = pal(P, "leaf", { 96, 128, 64 }), pal(P, "leafHi", { 140, 170, 84 })
  K.begin(0, { seed = 51, grime = 0.08, aoH = h * 0.6, aoK = 0.3 })
  if done then
    local ash, coal = pal(P, "ash", { 70, 64, 60 }), pal(P, "coal", { 58, 40, 34 })
    M.mound(v, { cx = 0, cz = 0, rx = w / 2, rz = d / 2 + 2, h = 0.6, rings = 3, sides = 16, jit = 0.15, seed = 6, bumps = 0.3,
      col = function(s, an, x, y, z) return sh(ash, 0.85 + 0.25 * K.hash(floor(x / 2), floor(z / 2), 1)) end })
    for i = 1, 9 do
      local x, z = -w / 2 + (i - 0.5) * w / 9, sin(i * 1.7) * d * 0.3
      cane(v, { { x, 0.2, z }, { x + sin(i) * 0.8, 1.6 + (i % 3), z + cos(i) * 0.6 } }, 0.55, 0.25, 5, coal)
    end
    for i = 1, 7 do ball(v, -w / 2 + i * w / 8, 0.7, cos(i * 2.1) * d * 0.3, 0.45, c8({ 255, 120, 40 })) end
    return v
  end
  -- the mulch bed
  M.mound(v, { cx = 0, cz = 0, rx = w / 2, rz = d / 2 + 1, h = 1.2, rings = 3, sides = 14, jit = 0.15, seed = 2, bumps = 0.3,
    col = function(s, an, x, y, z) return sh(thornD, 0.75 + 0.2 * K.hash(floor(x / 2), floor(z / 2), 4)) end })
  -- the tangle's body: low leafy mounds along the barrier (it reads as a wall of growth, not a few twigs)
  for i = 1, 5 do
    local x = -w / 2 + (i - 0.5) * w / 5
    M.mound(v, { cx = x, cz = sin(i * 2.1) * d * 0.15, rx = w / 8, rz = d * 0.42, h = h * (0.38 + 0.12 * K.hash(i, 4, 51)), rings = 4, sides = 10, jit = 0.25, seed = i + 20, bumps = 0.2,
      col = function(s, an, x2, y, z) return sh((K.hash(floor(x2), floor(y), floor(z)) > 0.5) and lf or thornD, 0.75 + 0.3 * min(1, y / (h * 0.4))) end })
  end
  -- arching canes with thorns, leaf clusters and berries
  local n = 18
  for i = 1, n do
    local x0 = -w / 2 + 2 + (i - 0.5) * (w - 4) / n
    local z0 = sin(i * 1.7) * d * 0.3
    local hh = h * (0.55 + 0.45 * K.hash(i, 1, 51))
    local dir = (i % 2 == 0) and 1 or -1
    local span = 7 + 5 * K.hash(i, 2, 51)
    local dz = (K.hash(i, 3, 51) - 0.5) * d * 0.5
    local pts = {}
    for k = 0, 5 do
      local t = k / 5
      pts[#pts + 1] = { x0 + dir * span * t, hh * sin(pi * (0.1 + 0.8 * t)) * (1 - 0.15 * t) + 0.3, z0 + dz * t }
    end
    local col = (i % 3 == 0) and thornD or thorn
    cane(v, pts, 0.95, 0.3, 5, col)
    for k = 2, 5 do
      local p = pts[k]
      local an = i * 1.3 + k * 2.1
      tube(v, { { p[1], p[2], p[3] }, { p[1] + cos(an) * 1.3, p[2] + 0.6, p[3] + sin(an) * 1.3 } }, { 0.28, 0.02 }, 3, sh(col, 1.2))
    end
    for k = 3, 5, 2 do
      local p = pts[k]
      for m = 0, 2 do leaf(v, p[1], p[2], p[3], 2.4, i + k + m * 2.1, 0.25, (m + i) % 2 == 0 and lf or lfHi) end
    end
    if i % 3 == 1 then local p = pts[4]; ball(v, p[1] + 0.8, p[2] - 0.9, p[3] + 0.6, 0.55, c8({ 70, 24, 60 })); ball(v, p[1] - 0.6, p[2] - 1.1, p[3] + 0.9, 0.5, c8({ 120, 30, 50 })) end
  end
  return v
end

-- ---- PSYCHIC: the float block ------------------------------------------------------------------------------------------------
local function glyphSpiral(v, cx, cy, z, R, c, axis)
  local pts = {}
  for k = 0, 16 do
    local t = k / 16
    local an = t * 3.4 * pi
    local rr = R * (0.15 + 0.85 * t)
    if axis == "y" then pts[#pts + 1] = { cx + cos(an) * rr, z, cy + sin(an) * rr } else pts[#pts + 1] = { cx + cos(an) * rr, cy + sin(an) * rr, z } end
  end
  tube(v, pts, 0.32, 4, c)
end
function M.float_block(v, a, done)
  local w, d = arg3(a, 30, 30)
  local P = TP()
  local stone, stoneD = pal(P, "stone", { 176, 156, 128 }), pal(P, "stoneDark", { 120, 104, 86 })
  local psy, psyD = pal(P, "psy", { 232, 120, 200 }), pal(P, "psyDark", { 150, 70, 140 })
  K.begin(0, { seed = 61, grime = 0.1, aoH = 10, aoK = 0.25 })
  G3().gap(v, w, d, gapKind(a))
  if done then
    -- the block set into the gap: a flush slab of cut stones, a lit rune ring and glyph on top
    local nb = 3
    for i = 0, nb - 1 do
      for j = 0, nb - 1 do
        local x0, x1 = -w / 2 + 0.5 + i * (w - 1) / nb, -w / 2 + 0.5 + (i + 1) * (w - 1) / nb
        local z0, z1 = -d / 2 + 0.5 + j * (d - 1) / nb, -d / 2 + 0.5 + (j + 1) * (d - 1) / nb
        bbox(v, x0 + 0.15, -0.6, z0 + 0.15, x1 - 0.15, 0.9, z1 - 0.15, sh(stone, 0.9 + 0.12 * K.hash(i, j, 6)), 0.35)
      end
    end
    torus(v, 0, 0.95, 0, min(w, d) * 0.3, 0.35, "y", 24, 4, psy)
    glyphSpiral(v, 0, 0, 1.0, min(w, d) * 0.22, psy, "y")
    return v
  end
  -- the carved block beside the gap (its old box: x -w/2-24 .. -w/2-4, y 0..12, z -10..10)
  local cx = -w / 2 - 14
  for _, s in ipairs({ { -7, -7 }, { 7, -7 }, { -7, 7 }, { 7, 7 } }) do bbox(v, cx + s[1] - 2, 0, s[2] - 2, cx + s[1] + 2, 0.8, s[2] + 2, stoneD, 0.25) end
  bbox(v, cx - 10, 0.8, -10, cx + 10, 11, 10, stone, 1.2)
  bbox(v, cx - 10.4, 9.8, -10.4, cx + 10.4, 12, 10.4, sh(stone, 1.06), 0.7)                 -- the capstone band
  bbox(v, cx - 7, 2.4, 9.7, cx + 7, 9, 10.3, sh(stoneD, 0.95), 0.3)                          -- the carved panel (+z)
  glyphSpiral(v, cx, 5.7, 10.45, 2.8, psyD, "z")
  for _, x in ipairs({ cx - 5.6, cx + 5.6 }) do tube(v, { { x, 3, 10.4 }, { x, 8.4, 10.4 } }, 0.25, 4, psyD) end
  glyphSpiral(v, cx, 0, 12.1, 4.2, psyD, "y")
  torus(v, cx, 0.15, 0, 13.5, 0.3, "y", 24, 3, psyD)                                         -- the rune ring on the floor
  return v
end

-- ---- GRASS: the vine bridge / vine ladder; the seed bed -------------------------------------------------------------------------
local function seedBed(v, x, z)
  local P = TP()
  local wood, soil = pal(P, "woodDark", { 96, 70, 48 }), pal(P, "sandDark", { 176, 142, 98 })
  local lfHi, lf = pal(P, "leafHi", { 140, 170, 84 }), pal(P, "leaf", { 96, 128, 64 })
  for k = 0, 3 do -- a planked frame
    local an = k / 4 * 2 * pi
    local b = {}
    bbox(b, -6, 0, -0.7, 6, 3, 0.7, sh(wood, 0.9 + 0.1 * (k % 2)), 0.3)
    K.place(b, an, x + sin(an) * 5.3, 0, z + cos(an) * 5.3)
    for q = 1, #b do v[#v + 1] = b[q] end
  end
  M.mound(v, { cx = x, cz = z, rx = 4.8, rz = 4.8, h = 1.2, y0 = 2.6, rings = 3, sides = 10, jit = 0.05, seed = 3, col = function() return sh(soil, 0.7) end })
  for k = 0, 4 do -- a sprout with leaves
    local an = k / 5 * 2 * pi
    cane(v, { { x + cos(an) * 1.4, 3.6, z + sin(an) * 1.4 }, { x + cos(an) * 2.2, 6.2, z + sin(an) * 2.2 } }, 0.25, 0.12, 4, lf)
    leaf(v, x + cos(an) * 2.2, 6.2, z + sin(an) * 2.2, 2.2, an, 0.35, k % 2 == 0 and lf or lfHi)
  end
end
function M.vine_bridge(v, a, done)
  local w, d = arg3(a, 30, 48)
  K.begin(0, { seed = 71, grime = 0.06, aoH = 8, aoK = 0.2 })
  G3().gap(v, w, d, gapKind(a))
  if not done then seedBed(v, 0, -d / 2 - 6); return v end
  local P = TP()
  local lf, lfHi, stem = pal(P, "leaf", { 96, 128, 64 }), pal(P, "leafHi", { 140, 170, 84 }), c8({ 92, 104, 52 })
  -- the deck: woven stems along the gap, cross ties, leaves over it; hand vines on posts of twisted stems
  local nS = 7
  for i = 0, nS - 1 do
    local x = -w / 2 + 2 + i * (w - 4) / (nS - 1)
    local pts = {}
    for k = 0, 8 do local t = k / 8; pts[#pts + 1] = { x + 0.4 * sin(t * 9 + i), 1.4 - 0.9 * sin(pi * t) + 0.2 * sin(t * 13 + i), -d / 2 - 1 + (d + 2) * t } end
    cane(v, pts, 0.75, 0.6, 5, (i % 2 == 0) and stem or sh(stem, 1.15))
  end
  local nT = max(4, floor(d / 6))
  for k = 0, nT - 1 do -- the woven mat (a walkable deck under the strands), panel by panel along the sag
    local za, zb = -d / 2 + k * d / nT, -d / 2 + (k + 1) * d / nT
    local ya = 1.4 - 0.9 * sin(pi * (k + 0.5) / nT)
    bbox(v, -w / 2 + 1.5, ya - 0.5, za + 0.1, w / 2 - 1.5, ya + 0.1, zb - 0.1, sh((k % 2 == 0) and lf or stem, 0.8), 0.2)
  end
  for k = 0, nT do
    local z = -d / 2 + k * d / nT
    local y = 1.4 - 0.9 * sin(pi * k / nT)
    tube(v, { { -w / 2 + 1, y + 0.3, z }, { w / 2 - 1, y + 0.3, z } }, 0.4, 4, sh(stem, 0.85))
    for m = 0, 2 do leaf(v, -w / 3 + m * w / 3, y + 0.7, z, 2.6, k * 1.7 + m, 0.15, (k + m) % 2 == 0 and lf or lfHi) end
  end
  for _, s in ipairs({ -1, 1 }) do
    local pts = {}
    for k = 0, 8 do local t = k / 8; pts[#pts + 1] = { s * (w / 2 - 1), 8 - 2.2 * sin(pi * t), -d / 2 - 2 + (d + 4) * t } end
    cane(v, pts, 0.5, 0.5, 5, stem)
    for _, e in ipairs({ -1, 1 }) do
      local z = e * (d / 2 + 2)
      cane(v, { { s * (w / 2 - 1), 0, z }, { s * (w / 2 - 1) + 0.5, 4, z + 0.3 }, { s * (w / 2 - 1), 8.4, z } }, 0.9, 0.6, 5, stem)
    end
    for k = 1, 7 do local p = pts[k + 1]; leaf(v, p[1], p[2], p[3], 2.2, k * 2.3 + s, -0.4, k % 2 == 0 and lf or lfHi) end
  end
  return v
end
local function rampGeom(a) a = a or {}; return a[1] or -10, a[2] or -20, a[3] or 10, a[4] or 20, a[5] or 0, a[6] or 30, a[7] == 1 end
-- the ramp's n segments: x0, z0, x1, z1 of segment k and its top height
local function rampSeg(a, n, k, topAtEnd)
  local x0, z0, x1, z1, h0, h1, ax = rampGeom(a)
  local t0, t1 = k / n, (k + 1) / n
  local hk = h0 + (h1 - h0) * (topAtEnd and (k + 1) or (k + 0.5)) / n
  local bx0, bz0, bx1, bz1 = x0, z0, x1, z1
  if ax then bx0, bx1 = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1 else bz0, bz1 = z0 + (z1 - z0) * t0, z0 + (z1 - z0) * t1 end
  return min(bx0, bx1), min(bz0, bz1), max(bx0, bx1), max(bz0, bz1), hk, ax
end
function M.vine_ladder(v, a, done)
  K.begin(0, { seed = 81, grime = 0.06, aoH = 8, aoK = 0.2 })
  if not done then seedBed(v, 0, 0); return v end
  local P = TP()
  local lf, lfHi, stem = pal(P, "leaf", { 96, 128, 64 }), pal(P, "leafHi", { 140, 170, 84 }), c8({ 92, 104, 52 })
  local n = 7
  local x0, z0, x1, z1, h0, h1, ax = rampGeom(a)
  local rails = { {}, {} }
  for k = 0, n - 1 do
    local bx0, bz0, bx1, bz1, hk = rampSeg(a, n, k, false)
    -- a leafy tread: a thin woven mat, its top at hk
    bbox(v, bx0 + 0.3, max(0, hk - 2.5), bz0 + 0.3, bx1 - 0.3, hk - 0.4, bz1 - 0.3, sh(stem, 0.9 + 0.1 * (k % 2)), 0.5)
    local cx, cz = (bx0 + bx1) / 2, (bz0 + bz1) / 2
    for m = 0, 3 do leaf(v, cx + (m - 1.5) * (ax and 1 or (bx1 - bx0) / 5), hk - 0.3, cz + (ax and (m - 1.5) * (bz1 - bz0) / 5 or 0), 2.4, k + m * 1.6, 0.1, (k + m) % 2 == 0 and lf or lfHi) end
    if ax then rails[1][#rails[1] + 1] = { cx, hk + 0.2, bz0 + 0.6 }; rails[2][#rails[2] + 1] = { cx, hk + 0.2, bz1 - 0.6 }
    else rails[1][#rails[1] + 1] = { bx0 + 0.6, hk + 0.2, cz }; rails[2][#rails[2] + 1] = { bx1 - 0.6, hk + 0.2, cz } end
  end
  for _, r in ipairs(rails) do cane(v, r, 0.8, 0.5, 5, stem) end
  return v
end

-- ---- ROCK: loose stones / cut stone steps --------------------------------------------------------------------------------------
function M.rock_step(v, a, done)
  local P = TP()
  local stone, stoneD, rk = pal(P, "stone", { 176, 156, 128 }), pal(P, "stoneDark", { 120, 104, 86 }), pal(P, "rock", { 150, 120, 98 })
  K.begin(0, { seed = 91, grime = 0.1, aoH = 10, aoK = 0.25 })
  if not done then
    for i = 1, 4 do rock(v, (i - 2.5) * 5, sin(i) * 3, -0.3, 3.4, 4 + i, sh(rk, 0.9 + 0.06 * i), i) end
    for i = 1, 5 do rock(v, (i - 3) * 4.2 + 1, cos(i * 2) * 4.5, -0.2, 1.1, 1.3, sh(rk, 0.8), i + 9) end
    return v
  end
  local n = 6
  local _, _, _, _, _, ax = rampSeg(a, n, 0, true)
  for k = 0, n - 1 do
    local bx0, bz0, bx1, bz1, hk = rampSeg(a, n, k, true)
    -- each step: two or three cut stones side by side, a bullnose lip, a cheek stone at each end
    local nb = 2 + (k % 2)
    for b = 0, nb - 1 do
      local u0, u1 = b / nb, (b + 1) / nb
      local sx0, sx1, sz0, sz1 = bx0, bx1, bz0, bz1
      if ax then sz0, sz1 = bz0 + (bz1 - bz0) * u0, bz0 + (bz1 - bz0) * u1 else sx0, sx1 = bx0 + (bx1 - bx0) * u0, bx0 + (bx1 - bx0) * u1 end
      bbox(v, sx0 + 0.15, 0, sz0 + 0.15, sx1 - 0.15, hk, sz1 - 0.15, sh((b + k) % 2 == 0 and stone or stoneD, 0.92 + 0.12 * K.hash(k, b, 9)), 0.6)
    end
  end
  return v
end

-- ---- BUG: silk anchors / the silk bridge -----------------------------------------------------------------------------------------
function M.silk_bridge(v, a, done)
  local w, d = arg3(a, 26, 56)
  local P = TP()
  local silk, stoneD = pal(P, "silk", { 238, 236, 226 }), pal(P, "stoneDark", { 120, 104, 86 })
  K.begin(0, { seed = 101, grime = 0.04, aoH = 8, aoK = 0.2 })
  G3().gap(v, w, d, gapKind(a))
  local function anchor(x, z)
    rock(v, x, z, -0.3, 2.2, 6.4, stoneD, floor(x + z))
    for k = 0, 2 do torus(v, x, 2 + k * 1.5, z, 1.75 - k * 0.15, 0.24, "y", 8, 3, silk) end
  end
  for _, s in ipairs({ -1, 1 }) do anchor(s * (w / 2 - 2), -d / 2 - 3) end
  if not done then
    for _, s in ipairs({ -1, 1 }) do tube(v, { { s * (w / 2 - 2), 5, -d / 2 - 3 }, { s * (w / 2 - 4), 1, -d / 2 + 2 }, { s * (w / 2 - 5), 0.3, -d / 2 + 6 } }, 0.15, 3, silk) end
    return v
  end
  for _, s in ipairs({ -1, 1 }) do anchor(s * (w / 2 - 2), d / 2 + 3) end
  local function y(t) return 0.9 - 0.6 * sin(pi * t) end
  for k = 0, 5 do -- the woven sheet (a walkable deck under the strands)
    local za, zb = -d / 2 + k * d / 6, -d / 2 + (k + 1) * d / 6
    local yy = y(((za + zb) / 2 + d / 2 + 3) / (d + 6))
    bbox(v, -w / 2 + 1.2, yy - 0.45, za + 0.05, w / 2 - 1.2, yy - 0.05, zb - 0.05, sh(silk, 0.78), 0)
  end
  for i = -3, 3 do
    local pts = {}
    for k = 0, 8 do local t = k / 8; pts[#pts + 1] = { i * (w / 7), y(t), -d / 2 - 3 + (d + 6) * t } end
    tube(v, pts, 0.28, 4, silk)
  end
  local n = max(6, floor(d / 5))
  for k = 0, n do
    local t = k / n
    local z = -d / 2 + t * d
    local yy = y((z + d / 2 + 3) / (d + 6))
    tube(v, { { -w / 2 + 1, yy + 0.1, z }, { w / 2 - 1, yy + 0.1, z + 0.5 } }, 0.18, 3, sh(silk, 0.94))
  end
  for _, s in ipairs({ -1, 1 }) do
    local pts = {}
    for k = 0, 8 do local t = k / 8; pts[#pts + 1] = { s * (w / 2 - 1.5), 6.2 - 1.6 * sin(pi * t), -d / 2 - 3 + (d + 6) * t } end
    tube(v, pts, 0.3, 4, silk)
    for k = 1, 7, 2 do local p = pts[k + 1]; tube(v, { p, { p[1] + s * -0.6, y(k / 8) + 0.2, p[3] } }, 0.1, 3, sh(silk, 0.9)) end
  end
  return v
end

-- ---- ROCK CLIMB: the face ----------------------------------------------------------------------------------------------------------
function M.climb(v, a)
  local w, h = a, 60
  if type(a) == "table" then w, h = a[1], a[2] end
  w = w or 48
  local P = HP()
  local rk, rkD = pal(P, "rock", { 178, 96, 62 }), pal(P, "rockDark", { 142, 74, 51 })
  local ledge, riser = pal(P, "ledge", { 217, 185, 138 }), pal(P, "riser", { 142, 74, 51 })
  K.begin(0, { seed = floor(w + h), grime = 0.12, aoH = h * 0.4, aoK = 0.22 })
  local bands = max(2, floor(h / 10 + 0.5))
  for i = 0, bands - 1 do
    local y0, y1 = i * h / bands, (i + 1) * h / bands
    local half = w / 2 + 6 - (i % 2) * 2
    local nb = max(3, floor(w / 14))
    local edges = { -half }
    for b = 1, nb - 1 do edges[#edges + 1] = -half + b * 2 * half / nb + (K.hash(i, b, 3) - 0.5) * 5 end
    edges[#edges + 1] = half
    local c = (i % 2 == 0) and rk or rkD
    for b = 1, #edges - 1 do
      local out = (K.hash(i, b, 7) - 0.5) * 1.4 + ((i % 2 == 0) and 0.4 or -0.2)
      local top = y1 - 0.1 + (K.hash(b, i, 5) - 0.5) * 1.2
      bbox(v, edges[b] + 0.2, y0, -12, edges[b + 1] - 0.2, min(h, max(y0 + 2, top)), out, sh(c, 0.88 + 0.18 * K.hash(i, b, 11)), 1.1)
    end
    if i % 2 == 1 then bbox(v, -half + 1, y1 - 1.2, -1, half - 1, y1 + 0.2, 0.9, sh(rkD, 0.8), 0.4) end -- an overhang lip
  end
  -- the carved route: worn ledges zig-zagging up the middle, risers behind them, hand holds between
  local steps = max(2, floor(h / 6))
  for i = 0, steps - 1 do
    local y = i * h / steps
    local x = (i % 2 == 0) and -4 or 4
    bbox(v, x - 6.5, y + 1.8 - 0.1, -0.7, x + 6.5, y + h / steps, 1.6, sh(riser, 0.95), 0.6)
    bbox(v, x - 7, y, -0.7, x + 7, y + 1.8, 3.7, sh(ledge, 0.94 + 0.1 * K.hash(i, 2, 4)), 0.7)
    rock(v, x + ((i % 2 == 0) and 7.5 or -7.5), 2, y + 0.4, 0.9, 1.3, sh(rkD, 1.05), i)
  end
  -- cracks (dark seams) and grass tufts on a few band tops
  local dark = c8({ 70, 36, 26 })
  for k = 1, 3 do
    local x = (k - 2) * w * 0.32
    tube(v, { { x, 2, 0.6 }, { x + 2, h * 0.3, 0.9 }, { x - 1, h * 0.55, 0.7 } }, 0.25, 3, dark)
  end
  local grass = c8({ 120, 140, 70 })
  for k = 1, 4 do
    local x, y = (k - 2.5) * w * 0.28, floor(k * bands / 5) * h / bands
    for m = 0, 3 do
      local an = m / 4 * 2 * pi
      cane(v, { { x, y, 0.4 }, { x + cos(an) * 1.4, y + 2.6 + (m % 2), 0.4 + sin(an) * 0.8 + 0.8 } }, 0.2, 0.05, 3, grass)
    end
  end
  return v
end

-- ---- the LIFT deck ---------------------------------------------------------------------------------------------------------------
function M.lift(v, a)
  local w, d = 30, 30
  if type(a) == "table" then w, d = a[1] or 30, a[2] or 30 end
  local steel, plate, post = c8({ 104, 110, 120 }), c8({ 140, 146, 154 }), c8({ 80, 86, 96 })
  local yel, blk, red = c8({ 230, 190, 40 }), c8({ 30, 30, 34 }), c8({ 200, 70, 50 })
  K.begin(-3, { seed = floor(w * 3 + d), grime = 0.1, aoH = 12, aoK = 0.15 })
  bbox(v, -w / 2, -3, -d / 2, w / 2, 0, d / 2, steel, 0.6)
  bbox(v, -w / 2 + 2, 0, -d / 2 + 2, w / 2 - 2, 0.12, d / 2 - 2, plate, 0)
  -- tread plate: short raised bars in a herringbone
  local nx, nz = max(2, floor((w - 4) / 4)), max(2, floor((d - 4) / 4))
  if not K.LOW then
    for i = 0, nx - 1 do
      for j = 0, nz - 1 do
        local x, z = -w / 2 + 2 + (i + 0.5) * (w - 4) / nx, -d / 2 + 2 + (j + 0.5) * (d - 4) / nz
        local b = {}
        bbox(b, -1.1, 0.12, -0.25, 1.1, 0.28, 0.25, sh(plate, 1.08), 0.08, { noBottom = true })
        K.place(b, ((i + j) % 2 == 0) and 0.7 or -0.7, x, 0, z)
        for q = 1, #b do v[#v + 1] = b[q] end
      end
    end
  end
  -- hazard edges (front / back, on the top) as slanted stripes
  for _, e in ipairs({ -1, 1 }) do
    local z0, z1 = e * (d / 2 - 2), e * (d / 2)
    local x = -w / 2
    local k = 0
    while x < w / 2 - 0.01 do
      local x1 = min(w / 2, x + 2.4)
      K.face(v, { { x, 0.14, z0 }, { x1, 0.14, z0 }, { min(w / 2, x1 + 1.2), 0.14, z1 }, { min(w / 2, x + 1.2), 0.14, z1 } }, { 0, 1, 0 }, k % 2 == 0 and yel or blk)
      x = x1; k = k + 1
    end
  end
  -- under-deck beams
  for _, z in ipairs({ -d / 4, d / 4 }) do bbox(v, -w / 2 + 1, -5, z - 1, w / 2 - 1, -3, z + 1, sh(steel, 0.7), 0.3) end
  -- corner posts on flanges, lamp caps; rails on the back and the sides (the front stays open)
  for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
    local x, z = c[1] * (w / 2 - 1), c[2] * (d / 2 - 1)
    lathe(v, x, z, { { 1.4, 0 }, { 1.4, 0.4 }, { 0.6, 0.7 } }, 8, post, { cap1 = post })
    tube(v, { { x, 0.4, z }, { x, 10, z } }, 0.6, 8, post)
    lathe(v, x, z, { { 0.9, 10 }, { 0.9, 10.6 }, { 0.5, 11.4 }, { 0.01, 11.6 } }, 8, c[2] < 0 and red or yel, {})
  end
  tube(v, { { -w / 2 + 1, 9.5, -d / 2 + 1 }, { w / 2 - 1, 9.5, -d / 2 + 1 } }, 0.5, 6, red)
  tube(v, { { -w / 2 + 1, 5, -d / 2 + 1 }, { w / 2 - 1, 5, -d / 2 + 1 } }, 0.35, 6, post)
  for _, s in ipairs({ -1, 1 }) do
    tube(v, { { s * (w / 2 - 1), 9.5, -d / 2 + 1 }, { s * (w / 2 - 1), 9.5, -d / 2 + d * 0.45 } }, 0.45, 6, red)
  end
  -- the control pedestal (back right): a column, a sloped box, a green button
  bbox(v, w / 2 - 6, 0, -d / 2 + 2.5, w / 2 - 3, 6.5, -d / 2 + 5, post, 0.3)
  bbox(v, w / 2 - 6.6, 6.5, -d / 2 + 2, w / 2 - 2.4, 8.2, -d / 2 + 5.6, sh(steel, 1.1), 0.4)
  ball(v, w / 2 - 4.5, 8.6, -d / 2 + 4.2, 0.6, c8({ 70, 220, 90 }))
  ball(v, w / 2 - 3.3, 8.6, -d / 2 + 4.2, 0.6, red)
  return v
end

-- ---- the conveyor BELT ------------------------------------------------------------------------------------------------------------
function M.belt(v, a)
  local len, w = (type(a) == "table" and a[1]) or 100, (type(a) == "table" and a[2]) or 30
  local P = GP()
  local belt, edge = pal(P, "belt", { 44, 44, 48 }), pal(P, "beltEdge", { 200, 160, 40 })
  local iron = c8({ 70, 74, 82 })
  K.begin(0, { seed = floor(len + w), grime = 0.1, aoH = 4, aoK = 0.15 })
  -- the belt: a rubber band with a worn track, cleats across it
  bbox(v, -w / 2, 0.6, 0, w / 2, 1.6, len, belt, 0.3)
  bbox(v, -w / 6, 1.6, 0.5, w / 6, 1.64, len - 0.5, sh(belt, 1.35), 0)
  local nC = min(40, max(3, floor((len - 4) / 6)))
  for k = 0, nC - 1 do
    local z = 2 + (k + 0.5) * (len - 4) / nC
    bbox(v, -w / 2 + 0.6, 1.6, z - 0.35, w / 2 - 0.6, 1.95, z + 0.35, sh(belt, 0.7), 0.1, { noBottom = true })
  end
  -- end rollers (half sunk), axle caps
  for _, z in ipairs({ 1.2, len - 1.2 }) do
    tube(v, { { -w / 2 - 0.4, 0.4, z }, { w / 2 + 0.4, 0.4, z } }, 1.25, 10, iron, { caps = true })
  end
  -- side frames: C-channels in the gym's yellow with a dark lip, bolts, a foot rail
  for _, s in ipairs({ -1, 1 }) do
    local x0, x1 = s * (w / 2), s * (w / 2 + 2.4)
    bbox(v, min(x0, x1), 0, -0.6, max(x0, x1), 3.2, len + 0.6, edge, 0.4)
    bbox(v, min(x0, x1) - 0.1, 2.9, -0.6, max(x0, x1) + 0.1, 3.4, len + 0.6, sh(edge, 0.82), 0.25)
    bbox(v, s > 0 and (w / 2 - 0.05) or (-w / 2 - 0.35), 2.2, -0.4, s > 0 and (w / 2 + 0.35) or (-w / 2 + 0.05), 3.0, len + 0.4, sh(iron, 0.9), 0.1)
    local nb = min(16, max(2, floor(len / 12)))
    for k = 0, nb - 1 do
      local z = (k + 0.5) * len / nb
      K.bolt(v, s * (w / 2 + 2.45), 1.6, z, s > 0 and "x" or "-x", 0.45, sh(iron, 1.3))
    end
    for _, z in ipairs({ 0, len }) do bbox(v, min(x0, x1) - 0.3, 0, z - 1.2, max(x0, x1) + 0.3, 3.6, z + 1.2, sh(edge, 0.85), 0.3) end
  end
  return v
end

-- ---- FIRE GYM: the vent -----------------------------------------------------------------------------------------------------------
function M.vent(v)
  local grate, ember = c8({ 60, 58, 62 }), c8({ 255, 120, 40 })
  local stone = c8({ 120, 104, 94 })
  K.begin(0, { seed = 111, grime = 0.15, aoH = 3, aoK = 0.2 })
  -- the stone collar (sooty inside)
  lathe(v, 0, 0, { { 10.2, 0 }, { 10.2, 0.9 }, { 9.6, 1.8 }, { 7.8, 1.9 }, { 7.2, 1.2 } }, 16, stone, { cols = { stone, sh(stone, 0.9), sh(stone, 0.55), sh(stone, 0.4) } })
  -- the ember bed (hot centre, darker clinker spots)
  lathe(v, 0, 0, { { 7.3, 0.6 }, { 4.5, 0.8 }, { 0.01, 0.9 } }, 12, ember, { cols = { sh(ember, 0.7), ember } })
  for k = 0, 5 do local an = k * 1.1; ball(v, cos(an) * 4.2, 0.9, sin(an) * 4.2, 0.7, c8({ 70, 40, 34 })) end
  -- radial grate bars and a hub
  for k = 0, 7 do
    local b = {}
    bbox(b, -0.45, 1.1, 1.2, 0.45, 1.9, 7.6, grate, 0.15)
    K.place(b, k / 8 * 2 * pi, 0, 0, 0)
    for q = 1, #b do v[#v + 1] = b[q] end
  end
  torus(v, 0, 1.5, 0, 4.4, 0.35, "y", 14, 4, grate)
  lathe(v, 0, 0, { { 1.4, 1.1 }, { 1.4, 2.0 }, { 0.6, 2.4 }, { 0.01, 2.5 } }, 8, sh(grate, 1.2), {})
  return v
end

-- ---- the kinds table --------------------------------------------------------------------------------------------------------------
M.KINDS = {
  tp_snow_pile = function(v, a) return M.snow_pile(v, a, false) end, tp_snow_pile_done = function(v, a) return M.snow_pile(v, a, true) end,
  tp_sand_mound = function(v, a) return M.sand_mound(v, a, false) end, tp_sand_mound_done = function(v, a) return M.sand_mound(v, a, true) end,
  tp_sand_drift = function(v, a) return M.sand_drift(v, a, false) end, tp_sand_drift_done = function(v, a) return M.sand_drift(v, a, true) end,
  tp_brambles = function(v, a) return M.brambles(v, a, false) end, tp_brambles_done = function(v, a) return M.brambles(v, a, true) end,
  tp_float_block = function(v, a) return M.float_block(v, a, false) end, tp_float_block_done = function(v, a) return M.float_block(v, a, true) end,
  tp_vine_bridge = function(v, a) return M.vine_bridge(v, a, false) end, tp_vine_bridge_done = function(v, a) return M.vine_bridge(v, a, true) end,
  tp_vine_ladder = function(v, a) return M.vine_ladder(v, a, false) end, tp_vine_ladder_done = function(v, a) return M.vine_ladder(v, a, true) end,
  tp_rock_step = function(v, a) return M.rock_step(v, a, false) end, tp_rock_step_done = function(v, a) return M.rock_step(v, a, true) end,
  tp_silk_bridge = function(v, a) return M.silk_bridge(v, a, false) end, tp_silk_bridge_done = function(v, a) return M.silk_bridge(v, a, true) end,
  climb = function(v, a) return M.climb(v, a) end,
  lift = function(v, a) return M.lift(v, a) end,
  g14_belt = function(v, a) return M.belt(v, a) end,
  vent = function(v) return M.vent(v) end,
}
M.BUDGET_OF = { climb = "hm_climb", lift = "hm_lift", g14_belt = "g14_belt", vent = "gym_vent" }
for k in pairs(M.KINDS) do if not M.BUDGET_OF[k] then M.BUDGET_OF[k] = k:gsub("_done$", "") end end
local B4 = { tp_snow_pile = 2600, tp_sand_mound = 2400, tp_sand_drift = 1800, tp_brambles = 3000, tp_float_block = 2000, tp_vine_bridge = 3000,
  tp_vine_ladder = 1800, tp_rock_step = 1400, tp_silk_bridge = 2200, hm_climb = 3600, hm_lift = 2600, g14_belt = 2600, gym_vent = 1200 }
for k, n in pairs(B4) do K.BUDGET[k] = n end
M.B4 = B4

-- join MpGym2's table (its patch swaps HmModels.KINDS lazily; GymMech14 / TypePuzzle / HmGym11 register theirs when they load)
function M.install()
  local ok, G2 = pcall(require, "src.colosseum.plus.modelsplus.MpGym2")
  if not ok or not G2.KINDS then return false end
  for k, fn in pairs(M.KINDS) do G2.KINDS[k] = fn; G2.BUDGET_OF[k] = M.BUDGET_OF[k] end
  local okM, Models = pcall(require, "src.colosseum.plus.hm.HmModels")
  if okM and Models._mp2 then G2.patch(Models) end
  return true
end
return M
