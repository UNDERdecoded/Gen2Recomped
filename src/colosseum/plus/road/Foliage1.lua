-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- foliage1 (CPLUS-FOLIAGE-1, 2026-12-24; user: "the bushes and grass in the road areas are very primitive and rough; please make
-- them more realistic and fitting to the game").
--
-- THE ROADS' GROUND COVER, REDRAWN. offroad3-5 (road/RoadOffroad1.coverInstall) baked crossed quads from a 2 x 2 atlas of
-- blocky one-colour shapes (a 9-blade fan, a lumpy dome, dots) on one jittered point per 32 u cell (a linear hash: rows of
-- tufts), every tuft the same two-plane card, lit as flat ground, frozen. Here:
--   * THE ATLAS (TerrainTex kind 7 "plusroadtex_cover", 512 x 512, 4 x 4 cells of 128 px; generated, original): blades
--     rasterised as tapered curved strokes with anti-aliased edges, a lit / shaded side, dark roots and pale tips; leaves
--     as veined ellipses; shrubs as branching woody stems under clumped leaf masses with a dark interior. 16 plants:
--     short / tall / seeding grass, dry desert bunchgrass, dry stalks, sagebrush, a leafy bush, flowering grass, reeds,
--     an agave rosette, a dead twig bush, a fern, a snow clump, frosted stalks, pebbles and litter (flat). The colour is
--     near-neutral with its own small hue drift (green bases / straw tips); the vertex tint gives the biome its hue
--     (the flowering cell and the litter carry their own colour under a pale tint). Transparent texels take the cell's
--     mean colour (no dark fringes when filtered).
--   * ITS MIPMAPS keep their COVERAGE (M.mipChain): each level's alpha is rescaled per cell so the share of texels past the
--     alpha cut (0.3) stays that of the full image - thin blades no longer thin out to nothing a few metres away.
--   * PLACEMENT (M.install, called by RoadOffroad1.coverInstall): CLUMPS - a slow non-linear noise field gathers the tufts
--     into patches and leaves bare ground between them (same mean count); within a patch the plants sit round sub-centres;
--     a slower field picks a patch's leading plant (stands of one kind, others mixed in); sizes vary 0.65-1.4x, larger in
--     a patch's heart; a non-linear hash (the old per-cell jitter came from a hash linear in the cell index: rows).
--     Every rule of the old cover holds: never on the road / its edge, water, flats, stop plazas, steep cells, near the
--     room's placements, an outpost claim's cleared plot (OutpostClear) or under a tunnel / cave roof (RoadBore11.coverOff).
--   * CARDS: grass and stalks two planes, shrubs / bushes three (60 degrees), each plane leaning a little; the base sinks
--     below the ground; base vertices darker (ground contact / occlusion), tops lighter; normals up (lit as the terrain).
--   * WIND + DISTANCE FADE in the vertex stage (render/CmdlMesh CM.VERTEX "-- foliage1"): the cover's vertices carry a sway
--     weight in the normal's unused 4th byte (CmdlFormat "-- foliage1": 0 for every other model = no change); a soft
--     two-wave sway grows with height, and past M.FADE0 the tops sink into the ground by M.FADE1 (no pop at the near
--     ring's edge). The weight's window (0.06 .. 0.94) keeps a missing attribute (w = 1) and every other mesh (w = 0) still.
--   * PHONES: the old cover had none on phones; this one runs at M.PHONE_SCALE there (measured, see COLOSSEUM_PLUS.md 43.56).
--   * OFF: FOLIAGE1OFF=1 in the environment (or Foliage1.ON = false before a road loads) - the offroad3-5 cover exactly.
-- Nothing from the disc: every texel is computed here.

local M = {}
local floor, sqrt, abs, min, max, sin, cos, pi = math.floor, math.sqrt, math.abs, math.min, math.max, math.sin, math.cos, math.pi

M.ON = os.getenv("FOLIAGE1OFF") ~= "1"
M.SIZE = 512
M.GRID = 4
M.CUT = 0.3 -- CmdlMesh's opaque alpha cut
M.FADE0, M.FADE1 = 1500, 2300 -- view depth where the cover starts / ends sinking (the near ring reaches ~2048 u past the focus)
M.WIND = true
M.PHONE_SCALE = 0.4
M.SNOW2 = os.getenv("FOLIAGE2OFF") ~= "1" -- foliage2: snow clumps read on snow, a floor between clumps (FOLIAGE2OFF=1 = round 1)
M.stats = { atlasMs = 0, mips = 0, mipPath = "-", inst = 0, verts = 0, sent = 0 }

-- ---- a non-linear hash (exact in doubles) --------------------------------------------------------------------------
local function hn(a, b, seed)
  local h = (a * 73856093 + b * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  local q = h % 46337
  h = (h + q * q * 7 + 1013) % 2147483647
  h = (h * 48271) % 2147483647
  q = h % 46337
  h = (h + q * q * 13) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hn = hn

-- ---- the atlas -------------------------------------------------------------------------------------------------------
-- cell ids
M.C = { short = 0, tall = 1, seed = 2, dry = 3, stalks = 4, sage = 5, bush = 6, flower = 7, reeds = 8, agave = 9, twig = 10,
  fern = 11, snow = 12, frost = 13, pebbles = 14, litter = 15 }
M.FLAT = { [14] = true, [15] = true }
M.SHRUB = { [5] = true, [6] = true, [9] = true, [10] = true, [11] = true, [12] = true }

local function newCanvas(N)
  local R, G, B, A = {}, {}, {}, {}
  for i = 1, N * N do R[i], G[i], B[i], A[i] = 0, 0, 0, 0 end
  return { N = N, R = R, G = G, B = B, A = A }
end

-- paint one pixel ("over"), cell-local clipping by the caller's box
local function put(cv, x, y, cov, r, g, b, box)
  if cov <= 0 then return end
  if x < box[1] or x > box[3] or y < box[2] or y > box[4] then return end
  local i = y * cv.N + x + 1
  if cov > 1 then cov = 1 end
  local a0 = cv.A[i]
  local na = cov + a0 * (1 - cov)
  if na <= 0 then return end
  local w = cov / na
  cv.R[i] = cv.R[i] + (r - cv.R[i]) * w
  cv.G[i] = cv.G[i] + (g - cv.G[i]) * w
  cv.B[i] = cv.B[i] + (b - cv.B[i]) * w
  cv.A[i] = na
end

-- a cell painter: s (0..1 across), t (0..1 up from the foot) -> pixels
local function cellCtx(cv, cell)
  local CELL = cv.N / M.GRID
  local ox, oy = (cell % M.GRID) * CELL, floor(cell / M.GRID) * CELL
  local box = { ox + 1, oy + 1, ox + CELL - 2, oy + CELL - 2 }
  local P = {}
  function P.px(s, t) return ox + s * CELL, oy + (1 - t) * CELL end
  -- a tapered stroke along a quadratic curve (base b0 -> ctrl c -> tip e), half-widths w0 -> w1 (cell units),
  -- colour fn(u along, side -1..1) -> r, g, b
  function P.stroke(b0s, b0t, cs, ct, es, et, w0, w1, colf)
    local x0, y0 = P.px(b0s, b0t); local x1, y1 = P.px(cs, ct); local x2, y2 = P.px(es, et)
    local len = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local n = max(4, floor(len * 1.5))
    local W0, W1 = w0 * CELL, w1 * CELL
    for k = 0, n do
      local u = k / n
      local a, b, c = (1 - u) * (1 - u), 2 * u * (1 - u), u * u
      local cx, cy = a * x0 + b * x1 + c * x2, a * y0 + b * y1 + c * y2
      local dx, dy = 2 * (1 - u) * (x1 - x0) + 2 * u * (x2 - x1), 2 * (1 - u) * (y1 - y0) + 2 * u * (y2 - y1)
      local dl = sqrt(dx * dx + dy * dy); if dl < 1e-6 then dl = 1 end
      local nx, ny = -dy / dl, dx / dl
      local w = W0 + (W1 - W0) * u
      local r = w + 1
      for py = floor(cy - r), floor(cy + r) do
        for px = floor(cx - r), floor(cx + r) do
          local ex, ey = px + 0.5 - cx, py + 0.5 - cy
          local d = sqrt(ex * ex + ey * ey)
          local cov = w + 0.5 - d
          if w < 0.5 then cov = cov * (w + 0.5) end -- hair-thin tips fade instead of vanishing
          if cov > 0 then
            local side = (ex * nx + ey * ny) / max(w, 0.5)
            local rr, gg, bb = colf(u, side)
            put(cv, px, py, cov, rr, gg, bb, box)
          end
        end
      end
    end
  end
  -- a filled ellipse (leaf / clump lobe / pebble) at (s, t), half-axes ra (along ang) / rb (cell units)
  function P.ellipse(s, t, ra, rb, ang, colf)
    local cx, cy = P.px(s, t)
    local A, B = ra * CELL, rb * CELL
    local ca, sa = cos(ang), -sin(ang) -- (image y runs down)
    local R = max(A, B) + 1
    for py = floor(cy - R), floor(cy + R) do
      for px = floor(cx - R), floor(cx + R) do
        local ex, ey = px + 0.5 - cx, py + 0.5 - cy
        local la, lb = (ex * ca + ey * sa) / A, (-ex * sa + ey * ca) / B
        local q = sqrt(la * la + lb * lb)
        local cov = (1 - q) * min(A, B) + 0.5
        if cov > 0 then
          local rr, gg, bb = colf(la, lb, q)
          put(cv, px, py, cov, rr, gg, bb, box)
        end
      end
    end
  end
  return P
end

-- colour helpers: lum + a hue drift (base greener / tip straw-warm); returns r, g, b in 0..1
local function bladeCol(lumBase, lumTip, warm, shade)
  return function(u, side)
    local l = lumBase + (lumTip - lumBase) * u ^ 0.7
    l = l * (1 + 0.16 * side * shade)
    local w = warm * u
    return l * (1 + 0.06 * w), l * (1 + 0.01 * w), l * (1 - 0.12 * w)
  end
end

local function rnd(cell, i, k) return hn(cell * 131 + i, k, 9091) end

-- a grass-like fan: n blades
local function fan(P, cell, n, hMin, hMax, spread, lean, w0, lumB, lumT, warm, curl)
  for i = 1, n do
    local r1, r2, r3, r4, r5 = rnd(cell, i, 1), rnd(cell, i, 2), rnd(cell, i, 3), rnd(cell, i, 4), rnd(cell, i, 5)
    local h = hMin + (hMax - hMin) * r1
    local bs = 0.5 + (r2 - 0.5) * spread
    local dir = (r3 - 0.5) * 2
    local es = bs + dir * lean * h * (0.6 + 0.8 * r4)
    local et = h * (1 - (curl or 0) * abs(dir) * 0.45)
    local cs, ct = bs + (es - bs) * 0.25, h * 0.62
    P.stroke(bs, 0.015, cs, ct, es, et, w0 * (0.75 + 0.5 * r5), 0.15 / 128, bladeCol(lumB * (0.85 + 0.25 * r4), lumT * (0.9 + 0.15 * r2), warm, 1))
  end
end

local function seedHead(P, s, t, len, ang, lum, n)
  for k = 0, (n or 5) do
    local u = k / (n or 5)
    local cs, ct = s + cos(ang) * len * u, t + sin(ang) * len * u
    P.ellipse(cs, ct, 0.022 * (1 - 0.5 * u), 0.009, ang + ((k % 2 == 0) and 0.5 or -0.5), function(la, lb) local l = lum * (1 - 0.25 * abs(lb)); return l * 1.06, l, l * 0.82 end)
  end
end

-- woody branching stems from the foot (sage / twig / bush skeleton)
local function branches(P, cell, n, h, spread, w0, lum, twigs)
  for i = 1, n do
    local r1, r2, r3 = rnd(cell, i, 21), rnd(cell, i, 22), rnd(cell, i, 23)
    local es = 0.5 + (r1 - 0.5) * spread
    local et = h * (0.55 + 0.45 * r2)
    local cs, ct = 0.5 + (es - 0.5) * 0.3, et * 0.5
    P.stroke(0.5 + (r3 - 0.5) * 0.08, 0.01, cs, ct, es, et, w0, w0 * 0.35, function(u, side) local l = lum * (0.8 + 0.3 * u) * (1 + 0.2 * side); return l * 1.08, l * 0.96, l * 0.85 end)
    for j = 1, (twigs or 0) do
      local u = 0.35 + 0.6 * rnd(cell, i * 7 + j, 24)
      local bs, bt = 0.5 + (es - 0.5) * u, et * u
      local d = (rnd(cell, i * 7 + j, 25) - 0.5) * 2
      local tl = 0.08 + 0.12 * rnd(cell, i * 7 + j, 26)
      P.stroke(bs, bt, bs + d * tl * 0.5, bt + tl * 0.6, bs + d * tl, bt + tl * (0.5 + 0.5 * rnd(cell, i * 7 + j, 27)), w0 * 0.45, w0 * 0.15, function(u2, side) local l = lum * (0.9 + 0.2 * u2); return l * 1.08, l * 0.96, l * 0.85 end)
    end
  end
end

-- a leaf mass: many small leaves in a dome (cx, cy centre, rx, ry radii), dark inside, light on the upper left
local function leafMass(P, cell, n, cx, cy, rx, ry, leafA, leafB, lumIn, lumOut, seed, broad)
  for i = 1, n do
    local a, r = rnd(cell, i + seed, 31) * 2 * pi, sqrt(rnd(cell, i + seed, 32))
    local s, t = cx + cos(a) * rx * r, cy + sin(a) * ry * r
    if t > 0.03 then
      local edge = r
      local up = (sin(a) * 0.6 - cos(a) * 0.4) * r
      local l = lumIn + (lumOut - lumIn) * edge * 0.8 + 0.15 * up
      local ang = rnd(cell, i + seed, 33) * pi
      local la, lb = leafA * (0.7 + 0.6 * rnd(cell, i + seed, 34)), leafB * (0.7 + 0.6 * rnd(cell, i + seed, 35))
      P.ellipse(s, t, la, lb, ang, function(x, y, q)
        local v = l * (1 - 0.18 * q) * (1 - (broad and 0.25 or 0.12) * max(0, 1 - abs(y) * 6)) -- a darker midrib
        return v * 0.98, v * 1.02, v * 0.9
      end)
    end
  end
end

local PAINT = {}
PAINT[0] = function(P, c) fan(P, c, 34, 0.32, 0.62, 0.5, 0.55, 2.0 / 128, 0.42, 1.0, 0.25, 0.3) end
PAINT[1] = function(P, c) fan(P, c, 20, 0.6, 0.95, 0.4, 0.45, 2.2 / 128, 0.40, 1.0, 0.35, 0.5) end
PAINT[2] = function(P, c)
  fan(P, c, 22, 0.35, 0.65, 0.45, 0.5, 2.0 / 128, 0.42, 0.98, 0.3, 0.3)
  for i = 1, 6 do
    local bs = 0.5 + (rnd(c, i, 41) - 0.5) * 0.3
    local es, et = bs + (rnd(c, i, 42) - 0.5) * 0.4, 0.72 + 0.22 * rnd(c, i, 43)
    P.stroke(bs, 0.01, bs, et * 0.6, es, et, 0.9 / 128, 0.5 / 128, bladeCol(0.5, 0.95, 0.8, 0.5))
    seedHead(P, es, et - 0.02, 0.14, pi / 2 + (es - bs) * 1.5, 0.95, 6)
  end
end
PAINT[3] = function(P, c) -- dry desert bunchgrass: many thin blades, splayed, some broken
  fan(P, c, 46, 0.22, 0.6, 0.35, 0.95, 1.3 / 128, 0.5, 1.0, 1.0, 0.8)
end
PAINT[4] = function(P, c) -- dry stalks with seed heads
  for i = 1, 9 do
    local bs = 0.5 + (rnd(c, i, 51) - 0.5) * 0.25
    local es, et = bs + (rnd(c, i, 52) - 0.5) * 0.45, 0.6 + 0.35 * rnd(c, i, 53)
    P.stroke(bs, 0.01, bs + (es - bs) * 0.2, et * 0.55, es, et, 1.2 / 128, 0.6 / 128, bladeCol(0.55, 0.95, 1.0, 0.6))
    seedHead(P, es, et - 0.01, 0.12, pi / 2 + (es - bs) * 1.2, 0.92, 4)
  end
  fan(P, c, 12, 0.1, 0.3, 0.4, 0.9, 1.4 / 128, 0.5, 0.95, 1.0, 0.6)
end
PAINT[5] = function(P, c) -- sagebrush: grey-green crown over woody stems
  branches(P, c, 9, 0.62, 0.7, 2.2 / 128, 0.5, 2)
  leafMass(P, c, 260, 0.5, 0.5, 0.36, 0.28, 0.03, 0.012, 0.42, 1.0, 0, false)
  leafMass(P, c, 90, 0.33, 0.36, 0.17, 0.15, 0.028, 0.011, 0.45, 1.0, 400, false)
  leafMass(P, c, 90, 0.68, 0.38, 0.17, 0.16, 0.028, 0.011, 0.45, 1.0, 800, false)
end
PAINT[6] = function(P, c) -- leafy bush: broad leaves, dense, dark heart
  branches(P, c, 6, 0.45, 0.5, 2.6 / 128, 0.4, 0)
  leafMass(P, c, 200, 0.5, 0.46, 0.4, 0.36, 0.05, 0.026, 0.3, 0.95, 0, true)
  leafMass(P, c, 70, 0.5, 0.62, 0.26, 0.2, 0.045, 0.024, 0.5, 1.05, 500, true)
end
PAINT[7] = function(P, c) -- flowering grass: carries its own colour (pale tint); green blades, yellow / white / violet heads
  for i = 1, 26 do
    local r1, r2, r3 = rnd(c, i, 61), rnd(c, i, 62), rnd(c, i, 63)
    local bs = 0.5 + (r2 - 0.5) * 0.5
    local h = 0.3 + 0.35 * r1
    local es = bs + (r3 - 0.5) * 0.5 * h
    P.stroke(bs, 0.015, bs, h * 0.6, es, h, 1.8 / 128, 0.2 / 128, function(u, side) local l = (0.32 + 0.55 * u) * (1 + 0.15 * side); return l * 0.7, l * 0.9, l * 0.5 end)
  end
  for i = 1, 9 do
    local s, t = 0.2 + 0.6 * rnd(c, i, 64), 0.42 + 0.4 * rnd(c, i, 65)
    P.stroke(0.5 + (s - 0.5) * 0.3, 0.01, s, t * 0.6, s, t, 0.8 / 128, 0.6 / 128, function(u) local l = 0.35 + 0.4 * u; return l * 0.6, l, l * 0.4 end)
    local kind = i % 3
    local cr, cg, cb = 1.0, 0.86, 0.3
    if kind == 1 then cr, cg, cb = 1.0, 1.0, 0.95 elseif kind == 2 then cr, cg, cb = 0.78, 0.6, 1.0 end
    for p = 0, 4 do
      local a = p / 5 * 2 * pi + rnd(c, i, 66)
      P.ellipse(s + cos(a) * 0.018, t + sin(a) * 0.018, 0.02, 0.011, a, function(la, lb, q) local l = 1 - 0.25 * q; return cr * l, cg * l, cb * l end)
    end
    P.ellipse(s, t, 0.009, 0.009, 0, function() return 0.95, 0.7, 0.2 end)
  end
end
PAINT[8] = function(P, c) -- reeds + a few cattails
  for i = 1, 16 do
    local bs = 0.5 + (rnd(c, i, 71) - 0.5) * 0.5
    local h = 0.62 + 0.36 * rnd(c, i, 72)
    local es = bs + (rnd(c, i, 73) - 0.5) * 0.18
    P.stroke(bs, 0.01, bs, h * 0.5, es, h, 1.7 / 128, 0.3 / 128, bladeCol(0.38, 0.95, 0.4, 1))
    if i % 5 == 0 then P.ellipse(es, h - 0.1, 0.07, 0.022, pi / 2, function(la, lb) local l = 0.5 * (1 + 0.3 * lb); return l * 1.2, l * 0.85, l * 0.55 end) end
  end
end
PAINT[9] = function(P, c) -- agave rosette: thick pointed leaves from the foot, pale bloom edge
  for i = 1, 15 do
    local a = (i - 1) / 15
    local ang = pi * (0.12 + 0.76 * ((a * 7.31) % 1))
    local len = 0.38 + 0.3 * rnd(c, i, 81) * (1 - abs(cos(ang)) * 0.5)
    local es, et = 0.5 + cos(ang) * len * 0.75, 0.03 + sin(ang) * len
    P.stroke(0.5, 0.03, 0.5 + cos(ang) * len * 0.35, 0.03 + sin(ang) * len * 0.55, es, et, 5.5 / 128, 0.25 / 128, function(u, side)
      local l = (0.38 + 0.55 * u) * (1 + 0.22 * side) * (abs(side) > 0.8 and 1.15 or 1)
      return l * 0.9, l * 1.02, l * 0.95 end)
  end
end
PAINT[10] = function(P, c) -- dead twig bush (tumbleweed-like tangle)
  branches(P, c, 14, 0.62, 0.9, 1.6 / 128, 0.55, 4)
  for i = 1, 40 do
    local a, r = rnd(c, i, 91) * 2 * pi, sqrt(rnd(c, i, 92))
    local s, t = 0.5 + cos(a) * 0.34 * r, 0.33 + sin(a) * 0.26 * r
    local d = rnd(c, i, 93) * pi
    local L = 0.05 + 0.06 * rnd(c, i, 94)
    if t > 0.04 then P.stroke(s, t, s + cos(d) * L * 0.5, t + sin(d) * L * 0.3, s + cos(d) * L, t + sin(d) * L * 0.6, 0.8 / 128, 0.4 / 128, function(u) local l = 0.6 + 0.3 * u; return l * 1.08, l * 0.95, l * 0.82 end) end
  end
end
PAINT[11] = function(P, c) -- fern: arching fronds with leaflets
  for i = 1, 7 do
    local ang = pi * (0.2 + 0.6 * (i - 1) / 6) + (rnd(c, i, 101) - 0.5) * 0.2
    local len = 0.5 + 0.35 * rnd(c, i, 102)
    local es, et = 0.5 + cos(ang) * len * 0.8, 0.02 + sin(ang) * len * 0.75
    local cs, ct = 0.5 + cos(ang) * len * 0.45, 0.02 + sin(ang) * len * 0.95
    P.stroke(0.5, 0.02, cs, ct, es, et, 1.2 / 128, 0.4 / 128, bladeCol(0.4, 0.8, 0.2, 0.5))
    for k = 1, 9 do
      local u = k / 10
      local a1, b1, c1 = (1 - u) ^ 2, 2 * u * (1 - u), u * u
      local s, t = a1 * 0.5 + b1 * cs + c1 * es, a1 * 0.02 + b1 * ct + c1 * et
      local ln = 0.07 * (1 - u * 0.7)
      for sd = -1, 1, 2 do
        local la = ang + sd * 1.1
        P.ellipse(s + cos(la) * ln * 0.5, t + sin(la) * ln * 0.5, ln * 0.5, 0.012, la, function(x, y, q) local l = (0.45 + 0.45 * u) * (1 - 0.2 * q); return l * 0.95, l * 1.02, l * 0.88 end)
      end
    end
  end
end
PAINT[12] = function(P, c) -- snow clump: a low shrub under snow, white top, grey-blue shade, twig tips through
  branches(P, c, 8, 0.5, 0.8, 1.8 / 128, 0.45, 1)
  leafMass(P, c, 120, 0.5, 0.26, 0.4, 0.22, 0.06, 0.04, M.SNOW2 and 0.30 or 0.55, M.SNOW2 and 0.62 or 1.0, 0, true) -- foliage2: dark evergreen under the snow (read on white ground)
  for i = 1, M.SNOW2 and 9 or 14 do -- soft overlapping drifts, lit from above (no outlined lumps)
    local a = rnd(c, i, 111) * pi
    local s, t = 0.5 + cos(a) * 0.3 * rnd(c, i, 112), 0.16 + sin(a) * 0.16 * (0.6 + 0.4 * rnd(c, i, 113))
    if M.SNOW2 then s, t = 0.5 + cos(a) * 0.26 * rnd(c, i, 112), 0.30 + sin(a) * 0.12 * (0.6 + 0.4 * rnd(c, i, 113)) end -- foliage2: caps on the top only
    P.ellipse(s, t + 0.03, (M.SNOW2 and 0.10 or 0.13) + 0.05 * rnd(c, i, 114), M.SNOW2 and 0.045 or 0.06, 0, function(la, lb, q) local l = 0.84 + 0.16 * min(1, max(0, -lb * 1.4)) - 0.06 * max(0, lb) ; return l * 0.97, l * 0.99, l end) -- foliage2: smaller caps
  end
end
PAINT[13] = function(P, c) -- frosted stalks: dry stems, pale frost on the tips
  for i = 1, 12 do
    local bs = 0.5 + (rnd(c, i, 121) - 0.5) * 0.35
    local es, et = bs + (rnd(c, i, 122) - 0.5) * 0.5, 0.45 + 0.45 * rnd(c, i, 123)
    P.stroke(bs, 0.01, bs + (es - bs) * 0.2, et * 0.55, es, et, 1.2 / 128, 0.5 / 128, function(u, side) local l = (0.45 + 0.5 * u) * (1 + 0.15 * side); local f = u > 0.7 and (u - 0.7) / 0.3 or 0; return l + (1 - l) * f * 0.8, l * 0.95 + (1 - l * 0.95) * f * 0.8, l * 0.85 + (1 - l * 0.85) * f end)
  end
end
PAINT[14] = function(P, c) -- pebbles (flat, seen from above)
  for i = 1, 18 do
    local s, t = 0.12 + 0.76 * rnd(c, i, 131), 0.12 + 0.76 * rnd(c, i, 132)
    local r = 0.025 + 0.06 * rnd(c, i, 133) ^ 1.6
    local tone = 0.7 + 0.3 * rnd(c, i, 134)
    P.ellipse(s, t, r, r * (0.6 + 0.35 * rnd(c, i, 135)), rnd(c, i, 136) * pi, function(la, lb, q)
      local l = tone * (0.62 + 0.38 * (1 - q) + 0.12 * (-la * 0.6 + lb * 0.8)); return l * 1.02, l, l * 0.96 end)
  end
end
PAINT[15] = function(P, c) -- litter: pebbles, twigs, dry leaves (own colour under a pale tint)
  for i = 1, 10 do
    local s, t = 0.15 + 0.7 * rnd(c, i, 141), 0.15 + 0.7 * rnd(c, i, 142)
    local r = 0.02 + 0.04 * rnd(c, i, 143)
    P.ellipse(s, t, r, r * 0.75, rnd(c, i, 144) * pi, function(la, lb, q) local l = 0.55 + 0.3 * (1 - q); return l, l * 0.97, l * 0.92 end)
  end
  for i = 1, 7 do
    local s, t, a = 0.15 + 0.7 * rnd(c, i, 145), 0.15 + 0.7 * rnd(c, i, 146), rnd(c, i, 147) * pi
    local L = 0.12 + 0.15 * rnd(c, i, 148)
    P.stroke(s, t, s + cos(a) * L * 0.5, t + sin(a) * L * 0.5 + 0.01, s + cos(a) * L, t + sin(a) * L, 1.3 / 128, 0.7 / 128, function(u, side) local l = 0.42 * (1 + 0.2 * side); return l * 1.15, l * 0.92, l * 0.7 end)
  end
  for i = 1, 12 do
    local s, t, a = 0.12 + 0.76 * rnd(c, i, 149), 0.12 + 0.76 * rnd(c, i, 150), rnd(c, i, 151) * pi
    local hue = rnd(c, i, 152)
    P.ellipse(s, t, 0.035, 0.018, a, function(la, lb, q) local l = (0.55 + 0.3 * (1 - q)) * (1 - 0.2 * max(0, 1 - abs(lb) * 5)); return l * (1.05 + 0.1 * hue), l * (0.85 - 0.1 * hue), l * 0.5 end)
  end
end

-- the whole atlas canvas (pure Lua; thread-safe)
function M.paint(N)
  N = N or M.SIZE
  local cv = newCanvas(N)
  for cell = 0, M.GRID * M.GRID - 1 do
    local P = cellCtx(cv, cell)
    local ok, err = pcall(PAINT[cell], P, cell)
    if not ok then M.stats.paintErr = tostring(err) end
  end
  -- transparent texels take their cell's mean opaque colour (no dark fringes when the sampler blends)
  local CELL = N / M.GRID
  for cell = 0, M.GRID * M.GRID - 1 do
    local ox, oy = (cell % M.GRID) * CELL, floor(cell / M.GRID) * CELL
    local sr, sg, sb, sw = 0, 0, 0, 0
    for y = oy, oy + CELL - 1 do for x = ox, ox + CELL - 1 do
      local i = y * N + x + 1
      local a = cv.A[i]
      if a > 0.3 then sr, sg, sb, sw = sr + cv.R[i] * a, sg + cv.G[i] * a, sb + cv.B[i] * a, sw + a end
    end end
    if sw > 0 then sr, sg, sb = sr / sw, sg / sw, sb / sw else sr, sg, sb = 0.6, 0.6, 0.6 end
    cv.mean = cv.mean or {}
    cv.mean[cell] = { sr, sg, sb }
    for y = oy, oy + CELL - 1 do for x = ox, ox + CELL - 1 do
      local i = y * N + x + 1
      local a = cv.A[i]
      if a < 1 then
        local k = a -- blend the edge colour toward the mean as it fades out
        cv.R[i], cv.G[i], cv.B[i] = sr + (cv.R[i] - sr) * k, sg + (cv.G[i] - sg) * k, sb + (cv.B[i] - sb) * k
      end
    end end
  end
  return cv
end

local function clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end

-- ImageData of a canvas (love.image only: thread-safe)
local function toData(cv)
  local N = cv.N
  local d = love.image.newImageData(N, N)
  local R, G, B, A = cv.R, cv.G, cv.B, cv.A
  d:mapPixel(function(x, y) local i = y * N + x + 1; return clamp01(R[i]), clamp01(G[i]), clamp01(B[i]), clamp01(A[i]) end)
  return d
end

M._cv = nil
function M.atlasData()
  local t0 = love.timer and love.timer.getTime and love.timer.getTime() or os.clock()
  local cv = M.paint(M.SIZE)
  M._cv = cv
  local d = toData(cv)
  M.stats.atlasMs = ((love.timer and love.timer.getTime and love.timer.getTime() or os.clock()) - t0) * 1000
  return d
end

-- coverage-preserving mip levels (2 .. 1x1) from an atlas ImageData: per cell, the share of texels at / past the cut
-- is kept by scaling that level's alpha (binary search on the scale)
function M.mipChain(base)
  local N = base:getWidth()
  local function readArr(d)
    local n = d:getWidth()
    local R, G, B, A = {}, {}, {}, {}
    d:mapPixel(function(x, y, r, g, b, a) local i = y * n + x + 1; R[i], G[i], B[i], A[i] = r, g, b, a; return r, g, b, a end)
    return { N = n, R = R, G = G, B = B, A = A }
  end
  local L0 = readArr(base)
  local target = {}
  local C0 = N / M.GRID
  for cell = 0, M.GRID * M.GRID - 1 do
    local ox, oy = (cell % M.GRID) * C0, floor(cell / M.GRID) * C0
    local n, k = 0, 0
    for y = oy, oy + C0 - 1 do for x = ox, ox + C0 - 1 do n = n + 1; if L0.A[y * N + x + 1] >= M.CUT then k = k + 1 end end end
    target[cell] = k / max(1, n)
  end
  local out = {}
  local prev = L0
  while prev.N > 1 do
    local n = prev.N / 2
    local R, G, B, A = {}, {}, {}, {}
    local pN = prev.N
    for y = 0, n - 1 do for x = 0, n - 1 do
      local i1, i2 = (2 * y) * pN + 2 * x + 1, (2 * y) * pN + 2 * x + 2
      local i3, i4 = (2 * y + 1) * pN + 2 * x + 1, (2 * y + 1) * pN + 2 * x + 2
      local a = (prev.A[i1] + prev.A[i2] + prev.A[i3] + prev.A[i4]) * 0.25
      local i = y * n + x + 1
      R[i] = (prev.R[i1] + prev.R[i2] + prev.R[i3] + prev.R[i4]) * 0.25
      G[i] = (prev.G[i1] + prev.G[i2] + prev.G[i3] + prev.G[i4]) * 0.25
      B[i] = (prev.B[i1] + prev.B[i2] + prev.B[i3] + prev.B[i4]) * 0.25
      A[i] = a
    end end
    local lvl = { N = n, R = R, G = G, B = B, A = A }
    -- keep the coverage per cell (cells >= 2 px)
    local Cn = n / M.GRID
    if Cn >= 2 then
      for cell = 0, M.GRID * M.GRID - 1 do
        local ox, oy = (cell % M.GRID) * Cn, floor(cell / M.GRID) * Cn
        local function share(sc)
          local c, t = 0, 0
          for y = oy, oy + Cn - 1 do for x = ox, ox + Cn - 1 do t = t + 1; if A[y * n + x + 1] * sc >= M.CUT then c = c + 1 end end end
          return c / max(1, t)
        end
        local lo, hi = 0.25, 6
        for _ = 1, 14 do local mid = (lo + hi) * 0.5; if share(mid) < target[cell] then lo = mid else hi = mid end end
        local sc = (lo + hi) * 0.5
        for y = oy, oy + Cn - 1 do for x = ox, ox + Cn - 1 do local i = y * n + x + 1; A[i] = min(1, A[i] * sc) end end
      end
    end
    local d = love.image.newImageData(n, n)
    d:mapPixel(function(x, y) local i = y * n + x + 1; return clamp01(R[i]), clamp01(G[i]), clamp01(B[i]), clamp01(A[i]) end)
    out[#out + 1] = d
    prev = lvl
  end
  M.stats.mips = #out
  return out
end

-- the Image (main thread): base + the coverage-kept mip levels (Image:replacePixels per level; LÖVE's own mips on failure)
function M.image(data)
  local img
  local okC, chain = pcall(M.mipChain, data)
  if okC and chain then
    -- LÖVE 11: a table of ImageData = the mip levels, base first
    local levels = { data }
    for _, d in ipairs(chain) do levels[#levels + 1] = d end
    local okI, made = pcall(love.graphics.newImage, levels, { mipmaps = true })
    if okI and made then img = made; M.stats.mipPath = "kept"
      pcall(function() require("src.colosseum.render.gfx.GfxHoles606").build(made, levels, M.CUT) end) -- droid606: where the plants' cards are empty (the scene shader gives those pixels up first)
    else M.stats.mipPath = "auto: " .. tostring(made) end
  else M.stats.mipPath = "auto: " .. tostring(chain) end
  img = img or love.graphics.newImage(data, { mipmaps = true })
  img:setFilter("linear", "linear")
  pcall(img.setMipmapFilter, img, "linear")
  img:setWrap("clamp", "clamp")
  return img
end

-- ---- placement -----------------------------------------------------------------------------------------------------
-- per ground kind: { cell, weight, tint {r,g,b}, height min, max } ; [5] snow-mapped land as "snow"
local C = M.C
M.KIT = {
  [1] = { { C.dry, 6, { 214, 188, 130 }, 11, 20 }, { C.stalks, 3, { 214, 192, 136 }, 11, 20 }, { C.twig, 1.2, { 170, 140, 104 }, 11, 18 },
    { C.agave, 0.6, { 150, 170, 140 }, 10, 16 }, { C.sage, 1.4, { 170, 160, 130 }, 10, 17 }, { C.pebbles, 1.4, { 180, 156, 122 }, 10, 18 }, { C.litter, 0.8, { 210, 196, 176 }, 9, 15 } },
  [2] = { { C.sage, 4, { 158, 152, 122 }, 9, 15 }, { C.dry, 3, { 200, 176, 120 }, 8, 14 }, { C.pebbles, 3, { 162, 136, 108 }, 10, 18 },
    { C.twig, 1.2, { 160, 132, 100 }, 9, 15 }, { C.agave, 0.8, { 140, 160, 132 }, 9, 14 }, { C.litter, 1, { 200, 186, 166 }, 9, 14 } },
  [4] = { { C.pebbles, 2, { 150, 122, 102 }, 9, 15 }, { C.dry, 1, { 190, 170, 120 }, 7, 11 } },
  [7] = { { C.pebbles, 3, { 186, 168, 140 }, 10, 16 }, { C.reeds, 1.2, { 150, 160, 110 }, 12, 20 }, { C.dry, 1.4, { 204, 184, 130 }, 7, 12 }, { C.litter, 1, { 210, 200, 180 }, 9, 14 } },
  [8] = { { C.short, 5, { 120, 160, 78 }, 7, 13 }, { C.tall, 3, { 110, 150, 70 }, 11, 18 }, { C.seed, 2, { 150, 162, 92 }, 10, 17 },
    { C.bush, 1.6, { 96, 132, 64 }, 9, 15 }, { C.flower, 1.2, { 236, 240, 230 }, 8, 13 }, { C.fern, 0.8, { 100, 142, 70 }, 9, 14 }, { C.stalks, 0.6, { 176, 170, 110 }, 9, 14 } },
  [9] = { { C.short, 4, { 92, 130, 62 }, 6, 11 }, { C.fern, 3, { 84, 124, 60 }, 9, 15 }, { C.bush, 2, { 78, 112, 56 }, 9, 15 },
    { C.tall, 1.5, { 96, 132, 64 }, 10, 16 }, { C.litter, 1, { 170, 160, 140 }, 9, 14 } },
  [10] = { { C.pebbles, 1, { 84, 80, 78 }, 9, 15 }, { C.twig, 0.4, { 110, 100, 92 }, 8, 13 } },
  snow = { { C.snow, 3, { 222, 228, 240 }, 8, 14 }, { C.frost, 4, { 196, 182, 150 }, 9, 16 }, { C.twig, 1, { 120, 108, 96 }, 8, 13 }, { C.pebbles, 1, { 140, 146, 158 }, 9, 14 } },
}
-- the density per kind (mean plants per 32 u cell before clumping; the old COVER_DENS levels, a little denser where the
-- clumps leave bare ground)
M.DENS = { [1] = 3.6, [2] = 2.8, [4] = 0.35, [7] = 2.0, [8] = 4.6, [9] = 3.8, [10] = 0.4, snow = 2.2 }

local function pick(kit, h)
  local tot = 0
  for _, it in ipairs(kit) do tot = tot + it[2] end
  local t = h * tot
  for _, it in ipairs(kit) do t = t - it[2]; if t <= 0 then return it end end
  return kit[#kit]
end
M.pick = pick

-- the sway weight byte window (CmdlFormat writes the normal's w byte; CM.VERTEX reads 0.06 .. 0.94 as 0 .. 1)
local function swayByte(k) return 15 + floor(k * 224 + 0.5) end
M.swayByte = swayByte

-- RoadOffroad1.coverInstall hands over here when M.ON: s.cover(ch, H) -> the chunk's vertex list (12 floats each), with
-- v.sway = the per-vertex sway bytes
function M.install(s, def, T, R1)
  local scale = tonumber(def.offroadCover) or 1
  if scale <= 0 then return end
  local fr = s.frame
  local seed = (s.seed or 11) + 1700
  local snowK = s.texk or {}
  local small = {}
  for _, e in ipairs(def.offroadKeep or {}) do if e[4] ~= "zone" then small[#small + 1] = { e[1], e[2], 40 } end end
  for _, st in ipairs(def.stops or {}) do if st.x then small[#small + 1] = { st.x, st.z, (st.r or 200) * 0.55 } end end
  local keepM = R1.keepMask(small, {}, R1.COVER_FADE)
  local vN = R1.vnoiseN
  local sstep = function(e0, e1, x) local t = (x - e0) / (e1 - e0); if t < 0 then t = 0 elseif t > 1 then t = 1 end; return t * t * (3 - 2 * t) end
  local Bore = s.bores11 and require("src.colosseum.plus.road.RoadBore11") or nil
  local roadHalf = s.roadHalf or 56
  s.cover = function(ch, H)
    local N, S = T.N, T.STEP
    local x0, z0 = ch.x0, ch.z0
    local kinds = ch.kind
    local v, sw = {}, {}
    local n, nv = 0, 0
    local function vert(x, y, z, u, w, r, g, b, k)
      v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = x, y, z, u, w
      v[n + 6], v[n + 7], v[n + 8], v[n + 9] = r, g, b, 255
      v[n + 10], v[n + 11], v[n + 12] = 0, 1, 0
      n = n + 12
      nv = nv + 1
      sw[nv] = swayByte(k)
    end
    local cxs, czs = floor(x0 / S), floor(z0 / S)
    local G = M.GRID
    for j = 0, N - 2 do
      for i = 0, N - 2 do
        local k = kinds[j * N + i + 1]
        if k ~= T.KIND.road and k ~= T.KIND.water and k ~= T.KIND.shallow and k ~= 11 then
          local ci, cj = cxs + i, czs + j
          local wx, wz = x0 + (i + 0.5) * S, z0 + (j + 0.5) * S
          local lx, lz = fr:toLocal(wx, wz)
          local d = abs(lx - s.roadX(lz))
          local f = sstep(R1.COVER_FAR, roadHalf + 140, d) * (d > roadHalf + 34 and 1 or 0)
          local isSnow = snowK[k] == 5
          local kitKey = isSnow and "snow" or k
          local kit = M.KIT[kitKey]
          local dens = M.DENS[kitKey] or 0
          -- CLUMPS: patches and bare ground (mean ~1)
          local cn = vN(wx, wz, 300, seed + 11)
          local cf = (M.SNOW2 and 0.24 or 0.12) + (M.SNOW2 and 1.85 or 2.1) * sstep(0.36, 0.74, cn) * (0.75 + 0.5 * vN(wx, wz, 110, seed + 12)) -- foliage2: a sparse floor between the clumps (same mean)
          local p = dens * f * scale * cf
          if s.dress1 then local dq = s.dress1.at(lx, lz); if dq then f = d > roadHalf + 34 and 1 or 0; p = dens * f * scale * cf; if dq.d.green and k ~= T.KIND.rock then kit = M.KIT[T.KIND.green] or kit; p = (M.DENS[T.KIND.green] or dens) * f * scale * cf end; p = p * (s.dress1.cover(lx, lz)) end end -- roaddress1: thicker in a filled place, none on its worn ways
          if kit and p > 0.02 and (not s.flatAt or #(s.flats or {}) == 0 or s.flatAt(lx, lz) < 0.3) and keepM(lx, lz) > 0.99 then
            local h00, h10, h01, h11 = H(i, j), H(i + 1, j), H(i, j + 1), H(i + 1, j + 1)
            if max(h00, h10, h01, h11) - min(h00, h10, h01, h11) < S * 0.9 then
              local cnt = floor(p) + ((hn(ci, cj, seed) < p - floor(p)) and 1 or 0)
              -- the cell's sub-centre (plants gather round it) and the patch's leading plant
              local scx, scz = 0.2 + 0.6 * hn(ci, cj, seed + 1), 0.2 + 0.6 * hn(ci, cj, seed + 2)
              local lead = pick(kit, vN(wx + 5000, wz - 3000, 520, seed + 13))
              for q = 1, cnt do
                local hq = ci * 977 + q
                local it = (hn(hq, cj, seed + 3) < 0.55) and lead or pick(kit, hn(hq, cj, seed + 4))
                local rr = hn(hq, cj, seed + 5) ^ 1.5 * 0.55
                local ra = hn(hq, cj, seed + 6) * 2 * pi
                local fx, fz = scx + cos(ra) * rr, scz + sin(ra) * rr
                if fx < 0 then fx = 0 elseif fx > 1 then fx = 1 end
                if fz < 0 then fz = 0 elseif fz > 1 then fz = 1 end
                local x, z = x0 + (i + fx) * S, z0 + (j + fz) * S
                local y = h00 + (h10 - h00) * fx + (h01 - h00) * fz + (h11 - h10 - h01 + h00) * fx * fz
                local heart = sstep(0.5, 0.85, cn)
                local size = (it[4] + (it[5] - it[4]) * hn(hq, cj, seed + 7)) * (0.65 + 0.45 * hn(hq, cj, seed + 8) + 0.3 * heart)
                local ilx, ilz = fr:toLocal(x, z)
                if abs(ilx - s.roadX(ilz)) < roadHalf + 26 + size or R1.coverCleared(s, def, ilx, ilz, size) or (s.dress1 and s.dress1.bare(ilx, ilz)) or (Bore and Bore.coverOff(s, ilx, ilz, size)) then
                  -- (off the road's edge, a claim's cleared plot, a tunnel / cave roof)
                else
                  local br = 0.84 + 0.28 * hn(hq, cj, seed + 9)
                  local hue = (hn(hq, cj, seed + 10) - 0.5) * 0.12
                  local tr, tg, tb = it[3][1] * br * (1 + hue) / 255, it[3][2] * br / 255, it[3][3] * br * (1 - hue) / 255
                  local cell = it[1]
                  local eps = 0.5 / M.SIZE
                  local u0, w0 = (cell % G) / G + eps, floor(cell / G) / G + eps
                  local u1, w1 = u0 + 1 / G - 2 * eps, w0 + 1 / G - 2 * eps
                  local a = hn(hq, cj, seed + 14) * pi
                  M.stats.inst = M.stats.inst + 1
                  local function c255(x) x = x * 255; if x > 255 then return 255 end; return x end
                  if M.FLAT[cell] then -- flat on the ground
                    local ca, sa = cos(a) * size * 0.5, sin(a) * size * 0.5
                    local yy = y + 0.35
                    local r, g, b = c255(tr), c255(tg), c255(tb)
                    local p1x, p1z, p2x, p2z = x - ca + sa, z - sa - ca, x + ca + sa, z + sa - ca
                    local p3x, p3z, p4x, p4z = x + ca - sa, z + sa + ca, x - ca - sa, z - sa + ca
                    vert(p1x, yy, p1z, u0, w0, r, g, b, 0); vert(p2x, yy, p2z, u1, w0, r, g, b, 0); vert(p3x, yy, p3z, u1, w1, r, g, b, 0)
                    vert(p1x, yy, p1z, u0, w0, r, g, b, 0); vert(p3x, yy, p3z, u1, w1, r, g, b, 0); vert(p4x, yy, p4z, u0, w1, r, g, b, 0)
                  else
                    local planes = M.SHRUB[cell] and 3 or 2
                    local hw = size * (M.SHRUB[cell] and 0.62 or 0.55)
                    local br0, bg0, bb0 = c255(tr * 0.58), c255(tg * 0.6), c255(tb * 0.62) -- the foot: ground contact / occlusion
                    local rt, gt, bt = c255(tr * 1.1), c255(tg * 1.1), c255(tb * 1.08)
                    local swayK = M.SHRUB[cell] and 0.45 or 1
                    for r = 0, planes - 1 do
                      local aa = a + r * pi / planes
                      local dx, dz = cos(aa) * hw, sin(aa) * hw
                      local lean = (hn(hq * 3 + r, cj, seed + 15) - 0.5) * 0.35 * size
                      local lnx, lnz = -sin(aa) * lean, cos(aa) * lean
                      local yb, yt = y - 0.8, y + size
                      vert(x - dx, yb, z - dz, u0, w1, br0, bg0, bb0, 0); vert(x + dx, yb, z + dz, u1, w1, br0, bg0, bb0, 0)
                      vert(x + dx + lnx, yt, z + dz + lnz, u1, w0, rt, gt, bt, swayK)
                      vert(x - dx, yb, z - dz, u0, w1, br0, bg0, bb0, 0); vert(x + dx + lnx, yt, z + dz + lnz, u1, w0, rt, gt, bt, swayK)
                      vert(x - dx + lnx, yt, z - dz + lnz, u0, w0, rt, gt, bt, swayK)
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
    M.stats.verts = M.stats.verts + nv
    R1.stats.coverVerts = (R1.stats.coverVerts or 0) + nv
    v.sway = sw
    return v
  end
end

-- ---- the wind / fade uniforms (CmdlMesh:draw's "-- foliage1" line, for meshes marked hasSway) ------------------------
M._fade = { M.FADE0, M.FADE1 }
M._wind = { 0, 0, 0 } -- foliage2
function M.windDir() -- foliage2: plus/weather Weather.state.wind (x, z blow direction, strength 0..1.5; FOLIAGE2OFF / no weather = 0 = round 1's sway)
  local w = M.SNOW2 and package.loaded["src.colosseum.plus.weather.Weather"]; w = w and w.state and w.state.wind
  if w and w.strength then local s = math.max(0, math.min(1.5, w.strength)); M._wind[1], M._wind[2], M._wind[3] = w.x or 0, w.z or 0, s else M._wind[1], M._wind[2], M._wind[3] = 0, 0, 0 end
  return M._wind
end
function M.send(sh)
  local ok = pcall(function()
    sh:send("windT", M.WIND and ((love.timer.getTime()) % 600) or 0)
    M._fade[1], M._fade[2] = M.FADE0, M.FADE1
    sh:send("windFade", M._fade)
  end)
  if ok and sh.hasUniform and sh:hasUniform("windDir") then pcall(sh.send, sh, "windDir", M.windDir()) end -- foliage2: the weather's wind
  if ok then M.stats.sent = M.stats.sent + 1 end
end

return M
