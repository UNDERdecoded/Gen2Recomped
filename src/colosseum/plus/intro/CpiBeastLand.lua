-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC: THE BEASTS' PLACES, richer (cpintro7; coordinator after the intro6 sheets: "the beast
-- terrains still look low-poly (cone trees, flat plains): richer terrain, grass, rocks, distance layers").
-- Each place (CpiShots4.LAND: storm / caldera / lake) is built in parts, one part per prebuild step (no hitch):
--   ground  a radial grid dense under the beast and the camera, smooth normals from the height function, colours per
--           vertex from height / slope / two noise fields (patches, streaks, wet ground, shore sand, snow);
--   props   noise-displaced boulders with moss / ash tops, grass clumps of tapered blades (dark root -> light tip),
--           wind-bent broadleaf trees and tiered pines (storm / lake), basalt column clusters, obsidian shards and lava
--           pools (caldera), reeds and lily pads (lake); emissive pieces go to glow;
--   far     two rings of distance silhouettes (rolling hills + mesas / volcano cones with lava streaks / forested
--           hills + snow peaks) that close the horizon and give the fog layers to read.
-- Phone (low): a third of the grid, a quarter of the clumps, no lily pads / flowers, one far ring.
-- Original code. -- cpintro7

local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local M = {}
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor

local function hash(x, z) local s = sin(x * 127.1 + z * 311.7) * 43758.5453; return s - floor(s) end
local function vnoise(x, z)
  local xi, zi = floor(x), floor(z)
  local fx, fz = x - xi, z - zi
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b, c, d = hash(xi, zi), hash(xi + 1, zi), hash(xi, zi + 1), hash(xi + 1, zi + 1)
  return a + (b - a) * fx + (c - a) * fz + (a - b - c + d) * fx * fz
end
local function fbm(x, z, n) local s, a = 0, 0.5; for _ = 1, n do s = s + a * vnoise(x, z); x, z = x * 2.03 + 7.1, z * 2.03 + 3.3; a = a * 0.5 end; return s end
local function mix3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function sat(x) return min(1, max(0, x)) end
local function sstep(e0, e1, x) local t = sat((x - e0) / (e1 - e0)); return t * t * (3 - 2 * t) end
M.hash, M.fbm = hash, fbm

-- ---- palettes ---------------------------------------------------------------------------------------------------------------
M.PAL = {
  storm = { lush = { 0.13, 0.22, 0.09 }, dry = { 0.34, 0.33, 0.17 }, dirt = { 0.25, 0.2, 0.14 }, rock = { 0.3, 0.29, 0.27 }, wet = { 0.09, 0.14, 0.08 } },
  caldera = { ash = { 0.13, 0.1, 0.1 }, ash2 = { 0.22, 0.18, 0.16 }, rust = { 0.3, 0.12, 0.06 }, obs = { 0.05, 0.045, 0.06 }, sulf = { 0.42, 0.36, 0.12 } },
  lake = { sand = { 0.44, 0.41, 0.33 }, pebble = { 0.33, 0.33, 0.31 }, meadow = { 0.18, 0.29, 0.14 }, forest = { 0.09, 0.15, 0.08 }, rock = { 0.34, 0.33, 0.28 }, -- cpintro8: rock was .34,.35,.36 (lavender at range)
 snow = { 0.86, 0.9, 0.95 }, bed = { 0.12, 0.16, 0.15 } },
}

function M.groundCol(kind, x, y, z, slope)
  local P = M.PAL[kind]
  local n1 = fbm(x * 0.012 + 3, z * 0.012 - 5, 3)
  local n2 = vnoise(x * 0.09, z * 0.09)
  if kind == "storm" then
    local c = mix3(P.lush, P.dry, sstep(0.42, 0.62, n1))
    c = mix3(c, P.wet, sstep(-2, -8, y) * 0.8)
    c = mix3(c, P.dirt, sstep(0.72, 0.85, n2) * 0.7)
    c = mix3(c, P.rock, sstep(0.35, 0.6, slope))
    local k = 0.88 + 0.24 * n2
    return { c[1] * k, c[2] * k, c[3] * k }
  elseif kind == "caldera" then
    local c = mix3(P.ash, P.ash2, sstep(0.4, 0.7, n1))
    c = mix3(c, P.rust, sstep(0.55, 0.8, vnoise(x * 0.025 + 9, z * 0.006)) * 0.8) -- oxidised streaks down the slopes
    c = mix3(c, P.obs, sstep(0.3, 0.6, slope))
    c = mix3(c, P.sulf, sstep(0.86, 0.95, n2) * 0.5)
    local k = 0.85 + 0.3 * n2
    return { c[1] * k, c[2] * k, c[3] * k }
  else
    local c
    if y < -0.5 then c = mix3(P.bed, P.sand, sstep(-6, -0.5, y))
    elseif y < 2.5 then c = mix3(P.sand, P.pebble, sstep(0.5, 0.75, n2))
    else c = mix3(P.meadow, P.forest, sstep(0.45, 0.65, n1)); c = mix3(mix3(P.sand, P.pebble, 0.5), c, sstep(2.5, 6, y)) end
    c = mix3(c, P.rock, sstep(0.45, 0.7, slope))
    c = mix3(c, P.snow, sstep(48, 62, y + n2 * 6))
    local k = 0.88 + 0.24 * n2
    return { c[1] * k, c[2] * k, c[3] * k }
  end
end

-- ---- ground -----------------------------------------------------------------------------------------------------------------
function M.ground(kind, L, low)
  local g = Gfx.geo()
  local N = low and 34 or 88
  local S = L.size
  local function coord(i) local u = i / N * 2 - 1; return S * (u < 0 and -1 or 1) * abs(u) ^ 1.55 end -- dense in the middle
  local P, Nm, Cl = {}, {}, {}
  local e = 1.5
  for i = 0, N do
    P[i], Nm[i], Cl[i] = {}, {}, {}
    for j = 0, N do
      local x, z = coord(i), coord(j)
      local y = L.h(x, z)
      local dx = (L.h(x + e, z) - L.h(x - e, z)) / (2 * e)
      local dz = (L.h(x, z + e) - L.h(x, z - e)) / (2 * e)
      local n = { -dx, 1, -dz }
      local l = sqrt(n[1] * n[1] + 1 + n[3] * n[3])
      n = { n[1] / l, n[2] / l, n[3] / l }
      P[i][j], Nm[i][j] = { x, y, z }, n
      Cl[i][j] = M.groundCol(kind, x, y, z, 1 - n[2])
    end
  end
  for i = 0, N - 1 do for j = 0, N - 1 do
    local a, b, c, d = { i, j }, { i + 1, j }, { i + 1, j + 1 }, { i, j + 1 }
    local function V(q) g:vert(P[q[1]][q[2]], Nm[q[1]][q[2]], Cl[q[1]][q[2]], 0) end
    V(a); V(d); V(c); V(a); V(c); V(b)
  end end
  return g:mesh()
end

-- ---- prop pieces ------------------------------------------------------------------------------------------------------------
-- a boulder: a lat-long sphere with its radius pushed by noise, flattened, sunk into the ground; top tinted (moss / ash)
function M.rock(g, x, y, z, s, seed, col, top, low)
  local seg, rings = low and 7 or 10, low and 4 or 6
  local sy = 0.55 + hash(seed, 2) * 0.35
  local rot = hash(seed, 5) * 2 * pi
  local function P(lo, la)
    local d = { cos(la) * cos(lo + rot), sin(la), cos(la) * sin(lo + rot) }
    local k = 0.78 + 0.44 * vnoise(d[1] * 2.2 + seed, d[3] * 2.2 + d[2] * 1.7 - seed)
    return { x + d[1] * s * k, y + d[2] * s * sy * k - s * 0.18, z + d[3] * s * k }, d
  end
  for i = 0, seg - 1 do
    local lo0, lo1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    for j = 0, rings - 1 do
      local la0, la1 = -pi / 2 + pi * j / rings, -pi / 2 + pi * (j + 1) / rings
      local p1, d1 = P(lo0, la0); local p2 = P(lo1, la0); local p3, d3 = P(lo1, la1); local p4 = P(lo0, la1)
      local up = (d1[2] + d3[2]) * 0.5
      local c = top and mix3(col, top, sstep(0.25, 0.75, up)) or col
      local k = 0.85 + 0.3 * hash(seed + i, j)
      c = { c[1] * k, c[2] * k, c[3] * k }
      g:tri(p1, p4, p3, c); g:tri(p1, p3, p2, c) -- faceted on purpose: rock planes catch the light
    end
  end
end
-- a clump of tapered grass blades (dark root -> light tip), bent by the wind (+x)
function M.clump(g, x, y, z, n, hgt, root, tip, seed)
  for b = 1, n do
    local a = hash(seed, b) * 2 * pi
    local h = hgt * (0.6 + 0.6 * hash(b, seed))
    local w = 0.22 + 0.12 * hash(seed + b, 3)
    local ox, oz = cos(a) * 0.5, sin(a) * 0.5
    local px, pz = -sin(a) * w, cos(a) * w
    local lean = 0.25 + 0.35 * hash(b, seed + 7)
    local p0, p1 = { x + ox - px, y - 0.2, z + oz - pz }, { x + ox + px, y - 0.2, z + oz + pz }
    local mid = { x + ox + h * lean * 0.45, y + h * 0.55, z + oz + h * 0.1 * (hash(b, 9) - 0.5) }
    local tp = { x + ox + h * lean, y + h, z + oz + h * 0.25 * (hash(b, 11) - 0.5) }
    local nrm = { 0.15, 0.97, 0.15 } -- (lit like the ground under it)
    local cm = mix3(root, tip, 0.55)
    g:vert(p0, nrm, root, 0); g:vert(p1, nrm, root, 0); g:vert(mid, nrm, cm, 0)
    g:vert(mid, nrm, cm, 0); g:vert(p1, nrm, root, 0); g:vert(tp, nrm, tip, 0)
  end
end
-- a wind-bent broadleaf tree: a tapered trunk in three bends, a canopy of squashed blobs in two tones
function M.tree(g, x, y, z, s, seed, leafA, leafB, low)
  local lean = 0.15 + 0.2 * hash(seed, 1)
  local pts = { { x, y - 0.5, z } }
  for k = 1, 3 do local u = k / 3; pts[#pts + 1] = { x + s * lean * u * u * 3, y + s * 1.4 * u, z + s * 0.2 * (hash(seed, k) - 0.5) } end
  local bark = { 0.2, 0.15, 0.11 }
  for k = 1, 3 do
    local a, b = pts[k], pts[k + 1]
    local r0, r1 = s * 0.12 * (1.15 - (k - 1) * 0.3), s * 0.12 * (1.15 - k * 0.3)
    for i = 0, (low and 4 or 6) - 1 do
      local n = low and 4 or 6
      local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
      local q00 = { a[1] + cos(a0) * r0, a[2], a[3] + sin(a0) * r0 }; local q10 = { a[1] + cos(a1) * r0, a[2], a[3] + sin(a1) * r0 }
      local q01 = { b[1] + cos(a0) * r1, b[2], b[3] + sin(a0) * r1 }; local q11 = { b[1] + cos(a1) * r1, b[2], b[3] + sin(a1) * r1 }
      g:tri(q00, q01, q11, bark); g:tri(q00, q11, q10, bark)
    end
  end
  local top = pts[4]
  for k = 1, (low and 4 or 7) do
    local a, r = hash(seed, k + 20) * 2 * pi, s * (0.2 + 0.45 * hash(k, seed))
    local cx, cz = top[1] + cos(a) * r + s * 0.25, top[3] + sin(a) * r
    local cy = top[2] + s * (0.05 + 0.35 * hash(seed + k, 4))
    local c = mix3(leafA, leafB, hash(k, seed + 3))
    g:sphere(cx, cy, cz, s * (0.38 + 0.2 * hash(seed, k + 40)), low and 6 or 8, low and 3 or 4, c, 0, -pi / 2, pi / 2, 0.62)
  end
end
-- a pine: a trunk and five drooping, jagged tiers (each tier's skirt dips at alternate points), darker inside
function M.pine(g, x, y, z, s, seed, dark, light, low)
  local bark = { 0.18, 0.13, 0.1 }
  g:cyl(x, z, s * 0.07, s * 0.04, y - 0.5, y + s * 0.5, low and 4 or 5, bark, 0, false)
  local tiers = low and 4 or 5
  local seg = low and 7 or 9
  for t = 1, tiers do
    local u0 = (t - 1) / tiers
    local yb = y + s * (0.35 + u0 * 1.55)
    local yt = yb + s * 0.62
    local r = s * 0.5 * (1.1 - u0 * 0.8)
    local c = mix3(dark, light, 0.25 + 0.6 * u0 + 0.15 * hash(seed, t))
    local rot = hash(seed, t + 9) * pi
    for i = 0, seg - 1 do
      local a0, a1 = rot + i / seg * 2 * pi, rot + (i + 1) / seg * 2 * pi
      local d0 = (i % 2 == 0) and 0.12 * s or 0
      local d1 = ((i + 1) % 2 == 0) and 0.12 * s or 0
      local r0 = r * (0.85 + 0.3 * hash(seed + t, i))
      local p0 = { x + cos(a0) * r0, yb - d0, z + sin(a0) * r0 }
      local p1 = { x + cos(a1) * r, yb - d1, z + sin(a1) * r }
      local tp = { x, yt, z }
      g:tri(p0, tp, p1, c)
      g:tri(p0, p1, { x, yb + s * 0.1, z }, mix3(c, { 0, 0, 0 }, 0.45)) -- the shaded underside
    end
  end
end
-- a hexagonal basalt column
function M.column(g, x, y, z, r, h, col)
  local top = { col[1] * 1.25, col[2] * 1.2, col[3] * 1.2 }
  for i = 0, 5 do
    local a0, a1 = i / 6 * 2 * pi, (i + 1) / 6 * 2 * pi
    local p00, p10 = { x + cos(a0) * r, y - 2, z + sin(a0) * r }, { x + cos(a1) * r, y - 2, z + sin(a1) * r }
    local p01, p11 = { x + cos(a0) * r, y + h, z + sin(a0) * r }, { x + cos(a1) * r, y + h, z + sin(a1) * r }
    local k = 0.8 + 0.4 * ((i % 3) / 2)
    g:quad(p00, p01, p11, p10, { col[1] * k, col[2] * k, col[3] * k })
    g:tri({ x, y + h, z }, p11, p01, top)
  end
end
-- an obsidian shard: a thin leaning pyramid
function M.shard(g, x, y, z, h, seed)
  local a = hash(seed, 1) * 2 * pi
  local w = h * 0.16
  local tipp = { x + cos(a) * h * 0.3, y + h, z + sin(a) * h * 0.3 }
  local c = { 0.06, 0.055, 0.08 }
  local b = {}
  for i = 0, 3 do local q = a + i / 4 * 2 * pi; b[i] = { x + cos(q) * w, y - 1, z + sin(q) * w } end
  for i = 0, 3 do g:tri(b[i], b[(i + 1) % 4], tipp, i % 2 == 0 and c or { 0.11, 0.1, 0.14 }) end
end

-- keep-clear tests (the beast's mark, the camera's path)
local function clear(kind, x, z, s)
  local r = sqrt(x * x + z * z)
  if r < 34 + s then return false end
  if kind == "storm" then return not (r > 40 and r < 108 and s > 1.5) end -- the circling low camera (r 52-92)
  if kind == "caldera" then local a = math.atan2(z, x); return not (r < 130 and a > -2.9 and a < -1.5) end -- the crane down from (-30, -70)
  if kind == "lake" then local a = math.atan2(z, x); return not (r < 120 and a > -1.25 and a < -0.35) end -- the skim from the south-east
  return true
end
M.clear = clear

-- cpworld8 (USER 2026-12-27: "Some landscapes still loook low poly"): M.TREES8 = true -> props() builds the trees (storm
-- broadleaves + far tree lines, lake pines + shore broadleaves) into their OWN code mesh and also returns their spots, so
-- CpiShots4 can draw CpcFoliage's leaf-card trees there (the code trees stay as the fallback and the lake mirror's cheap
-- reflection); it also lists shore bushes / ferns (foliage only, no code fallback). Third return: { mesh, list = {
-- { x, y, z, s, sp = "pine" | "oak" | "bush" | "fern", far = bool, rot } } } (nil when TREES8 is off).
M.TREES8 = true
function M.props(kind, L, low)
  local g, glow = Gfx.geo(), Gfx.geo()
  local tg = M.TREES8 and Gfx.geo() or g -- cpworld8: the trees' own mesh
  local trees8 = {} -- cpworld8
  local function addT(x, y, z, s, sp, far) trees8[#trees8 + 1] = { x, y, z, s, sp = sp, far = far, rot = hash(x, z) * 2 * pi } end -- cpworld8
  local P = M.PAL[kind]
  local q = low and 0.3 or 1
  local seed = 0
  local function place(rMin, rMax, s, tries)
    for _ = 1, tries or 8 do
      seed = seed + 1
      local a, r = hash(seed, 1.7) * 2 * pi, rMin + (rMax - rMin) * sqrt(hash(seed, 4.1))
      local x, z = cos(a) * r, sin(a) * r
      if clear(kind, x, z, s) then return x, L.h(x, z), z end
    end
  end
  if kind == "storm" then
    for k = 1, floor(26 * (low and 0.5 or 1)) do -- boulders, mossy tops
      local s = 2.5 + hash(k, 3) * 7
      local x, y, z = place(110, 380, s); if x then M.rock(g, x, y, z, s, k, P.rock, { 0.2, 0.27, 0.12 }, low) end
    end
    for k = 1, floor(30 * q) do -- pebbles near the beast
      local s = 0.5 + hash(k, 8) * 1.2
      local x, y, z = place(35, 48, s); if x then M.rock(g, x, y, z, s, k + 100, P.rock, nil, true) end
    end
    for k = 1, floor(1700 * q) do -- grass clumps, denser near the beast (cpintro8: 1000 -> 1700, taller in tussock patches)
      local x, y, z = place(30, k % 3 == 0 and 320 or 150, 0.5, 3)
      if x then -- the root takes the ground's own colour (no dark spikes on a lighter field), the tip lighter / straw
        local gc = M.groundCol(kind, x, y, z, 0)
        local root = { gc[1] * 0.95, gc[2] * 0.95, gc[3] * 0.95 }
        local tip = mix3({ gc[1] * 1.7, gc[2] * 1.7, gc[3] * 1.5 }, { 0.6, 0.58, 0.32 }, 0.35 * hash(k, 6))
        local tall = sstep(0.5, 0.7, fbm(x * 0.02 + 11, z * 0.02 - 6, 2)) -- cpintro8: tall tussock patches vs short turf
        M.clump(g, x, y, z, low and 3 or 5, (1.4 + 2.0 * hash(k, 5)) * (0.8 + 1.1 * tall), root, tip, k)
      end
    end
    if not low then for k = 1, 160 do -- wildflowers (small pale and yellow heads)
      local x, y, z = place(36, 140, 0.3, 3)
      if x then local c = hash(k, 3) < 0.5 and { 0.9, 0.85, 0.4 } or { 0.85, 0.85, 0.9 }; local h = 1.4 + hash(k, 1) * 1.6
        g:tri({ x - 0.35, y + h, z }, { x + 0.35, y + h, z }, { x, y + h + 0.5, z + 0.2 }, c)
        g:tri({ x, y, z }, { x + 0.08, y, z }, { x + 0.04, y + h, z }, { 0.2, 0.3, 0.12 }) end
    end end
    for k = 1, (low and 7 or 16) do -- lone wind-bent trees
      local s = 7 + hash(k, 2) * 6
      local x, y, z = place(130, 330, s); if x then M.tree(tg, x, y, z, s, k, { 0.12, 0.2, 0.08 }, { 0.22, 0.3, 0.12 }, low); addT(x, y, z, s, "oak", false) end -- cpworld8: tg + spot
    end
    for k = 1, (low and 14 or 40) do -- tree lines on the far plain
      local s = 9 + hash(k, 2) * 7
      local x, y, z = place(340, 500, s); if x then M.tree(tg, x, y, z, s, k + 60, { 0.08, 0.13, 0.07 }, { 0.13, 0.19, 0.09 }, true); addT(x, y, z, s, "oak", true) end -- cpworld8: tg + spot
    end
    if M.TREES8 then for k = 1, (low and 5 or 14) do -- cpworld8: hedgerow bushes round the plain (foliage only)
      local s = 3 + hash(k, 12) * 3
      local x, y, z = place(95, 260, s); if x then addT(x, y, z, s, "bush", false) end
    end end
  elseif kind == "caldera" then
    for k = 1, floor(22 * (low and 0.5 or 1)) do -- basalt boulders
      local s = 3 + hash(k, 3) * 9
      local x, y, z = place(60, 380, s); if x then M.rock(g, x, y, z, s, k, P.obs, { 0.2, 0.17, 0.15 }, low) end
    end
    for k = 1, (low and 6 or 14) do -- basalt column clusters
      local x, y, z = place(70, 300, 14)
      if x then for c = 1, (low and 4 or 8) do
        local a, r = hash(k, c) * 2 * pi, hash(c, k) * 8
        local h = 6 + hash(k + c, 3) * 22
        M.column(g, x + cos(a) * r, L.h(x + cos(a) * r, z + sin(a) * r), z + sin(a) * r, 2 + hash(c, 2) * 1.6, h, { 0.1, 0.085, 0.09 })
      end end
    end
    for k = 1, floor(40 * q) do -- obsidian shards
      local x, y, z = place(40, 260, 2); if x then M.shard(g, x, y, z, 2.5 + hash(k, 4) * 6, k) end
    end
    for k = 1, (low and 3 or 6) do -- lava pools: a glowing disc in a dark crusted rim
      local r = 6 + hash(k, 5) * 10
      local x, y, z = place(70, 300, r)
      if x then
        glow:cyl(x, z, r, r * 0.92, y + 0.1, y + 0.35, low and 10 or 18, { 1.0, 0.42, 0.08 }, 1, true)
        g:torus(x, y + 0.3, z, r, 1.4, low and 10 or 18, 4, { 0.07, 0.05, 0.05 }, 0)
      end
    end
    for k = 1, floor(800 * q * 0.25) do -- dry, burnt tufts
      local x, y, z = place(36, 200, 0.5, 3)
      if x then local gc = M.groundCol(kind, x, y, z, 0); M.clump(g, x, y, z, 3, 1.2 + hash(k, 5), gc, { 0.36, 0.24, 0.12 }, k) end
    end
  else -- lake
    for k = 1, floor(26 * (low and 0.5 or 1)) do -- shore boulders, mossy tops
      local s = 2 + hash(k, 3) * 7
      local x, y, z = place(150, 330, s); if x then M.rock(g, x, max(y, -0.5), z, s, k, P.rock, { 0.18, 0.26, 0.14 }, low) end
    end
    for k = 1, (low and 22 or 70) do -- pines on the slopes round the lake
      local s = 12 + hash(k, 2) * 10
      local x, y, z = place(185, 420, s); if x and y > 2 then M.pine(tg, x, y, z, s, k, { 0.04, 0.09, 0.06 }, { 0.12, 0.22, 0.12 }, low); addT(x, y, z, s, "pine", sqrt(x * x + z * z) > 290) end -- cpworld8: tg + spot
    end
    for k = 1, (low and 5 or 16) do -- broadleaf trees on the shore
      local s = 7 + hash(k, 4) * 5
      local x, y, z = place(178, 260, s); if x and y > 1.5 then M.tree(tg, x, y, z, s, k + 30, { 0.14, 0.24, 0.1 }, { 0.26, 0.36, 0.16 }, low); addT(x, y, z, s, "oak", false) end -- cpworld8: tg + spot
    end
    if M.TREES8 then for k = 1, (low and 6 or 18) do -- cpworld8: bushes and fern rosettes on the banks (foliage only)
      local s = 2.5 + hash(k, 14) * 2.5
      local x, y, z = place(170, 235, s); if x and y > 0.8 then addT(x, y, z, s, k % 3 == 0 and "fern" or "bush", false) end
    end end
    for k = 1, floor(260 * q) do -- reed clumps at the waterline
      local x, y, z = place(150, 176, 0.5, 3)
      if x then M.clump(g, x, max(y, -0.3), z, low and 3 or 5, 4 + 4 * hash(k, 6), { 0.12, 0.16, 0.1 }, { 0.42, 0.44, 0.24 }, k) end
    end
    if not low then for k = 1, 40 do -- lily pads near the shore
      local a, r = hash(k, 1) * 2 * pi, 118 + hash(k, 2) * 34
      local x, z = cos(a) * r, sin(a) * r
      if clear(kind, x, z, 2) and L.h(x, z) < -0.6 then g:cyl(x, z, 1.4 + hash(k, 3), 1.4 + hash(k, 3), 0.04, 0.08, 8, { 0.16, 0.3, 0.12 }, 0, true) end
    end end
  end
  if M.TREES8 then return g:mesh(), glow:mesh(), { mesh = tg:mesh(), list = trees8 } end -- cpworld8
  return g:mesh(), glow:mesh()
end

-- ---- distance layers --------------------------------------------------------------------------------------------------------
function M.far(kind, low)
  local g, glow = Gfx.geo(), Gfx.geo()
  local rings = low and { { 610, 1 } } or { { 610, 1 }, { 1050, 2 } }
  for _, rg in ipairs(rings) do
    local R, layer = rg[1], rg[2]
    local seg = low and 64 or 128
    local function H(a)
      local u = a / (2 * pi) * 24 + layer * 13
      if kind == "storm" then
        local hills = (fbm(u * 0.5, layer * 3.1, 3) - 0.3) * (layer == 1 and 70 or 140)
        local mesa = layer == 2 and sstep(0.62, 0.66, vnoise(u * 0.35, 5)) * 90 or 0
        return max(8, hills + mesa)
      elseif kind == "caldera" then
        local base = (fbm(u * 0.6, layer * 2.3, 3) - 0.25) * (layer == 1 and 90 or 160)
        local cone = 0
        for c = 1, 3 do local ca = c * 2.1 + layer; local d = abs(((a - ca + pi) % (2 * pi)) - pi); cone = max(cone, (layer == 1 and 140 or 300) * max(0, 1 - d * (layer == 1 and 5 or 3.2))) end
        return max(10, base + cone)
      else
        local hills = (fbm(u * 0.55, layer * 1.7, 4) - 0.2) * (layer == 1 and 80 or 200)
        local peaks = layer == 2 and max(0, vnoise(u * 0.9, 3) - 0.45) * 380 or 0
        return max(10, hills + peaks)
      end
    end
    local colB, colT
    if kind == "storm" then colB, colT = { 0.08, 0.1, 0.08 }, layer == 1 and { 0.14, 0.17, 0.13 } or { 0.2, 0.21, 0.24 }
    elseif kind == "caldera" then colB, colT = { 0.05, 0.035, 0.04 }, layer == 1 and { 0.12, 0.08, 0.08 } or { 0.16, 0.1, 0.1 }
    else colB, colT = { 0.05, 0.1, 0.06 }, layer == 1 and { 0.1, 0.19, 0.09 } or { 0.2, 0.27, 0.19 } end -- cpintro8: layer 2 was .3,.34,.4 (lavender under the dawn fog)
    for i = 0, seg - 1 do
      local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
      local h0, h1 = H(a0), H(a1)
      local b0, b1 = { cos(a0) * R, -30, sin(a0) * R }, { cos(a1) * R, -30, sin(a1) * R }
      local t0 = { cos(a0) * (R + 40), h0, sin(a0) * (R + 40) }
      local t1 = { cos(a1) * (R + 40), h1, sin(a1) * (R + 40) }
      local m0 = { cos(a0) * (R + 15), h0 * 0.45, sin(a0) * (R + 15) }
      local m1 = { cos(a1) * (R + 15), h1 * 0.45, sin(a1) * (R + 15) }
      local cm = mix3(colB, colT, 0.5)
      local ct0, ct1 = colT, colT
      if kind == "lake" and layer == 2 then -- snow caps
        ct0 = h0 > 170 and M.PAL.lake.snow or colT; ct1 = h1 > 170 and M.PAL.lake.snow or colT
      end
      local nIn = { -cos(a0), 0.35, -sin(a0) }
      g:vert(b0, nIn, colB, 0); g:vert(m0, nIn, cm, 0); g:vert(m1, nIn, cm, 0)
      g:vert(b0, nIn, colB, 0); g:vert(m1, nIn, cm, 0); g:vert(b1, nIn, colB, 0)
      g:vert(m0, nIn, cm, 0); g:vert(t0, nIn, ct0, 0); g:vert(t1, nIn, ct1, 0)
      g:vert(m0, nIn, cm, 0); g:vert(t1, nIn, ct1, 0); g:vert(m1, nIn, cm, 0)
      if kind == "caldera" and h0 > (layer == 1 and 90 or 200) and i % 3 == 0 then -- lava streaks down the cones
        local w = 3 + layer * 2
        glow:quad({ t0[1], t0[2] - 2, t0[3] }, { m0[1], m0[2] + 10, m0[3] },
          { m0[1] - sin(a0) * w, m0[2] + 10, m0[3] + cos(a0) * w }, { t0[1] - sin(a0) * w, t0[2] - 2, t0[3] + cos(a0) * w }, { 1.0, 0.35, 0.06 }, 1)
      end
    end
  end
  return g:mesh(), glow:mesh()
end

return M
