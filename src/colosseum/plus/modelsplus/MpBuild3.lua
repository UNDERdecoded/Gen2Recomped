-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 3: three small, much-placed pieces rebuilt (COLOSSEUM_PLUS.md 30.2):
--   FENCE  BuildKit's fence run (153 placements: bk_pyrite / bk_snagem / bk_under / bk_agate): two flat rails on square
--          posts -> posts on a plinth with a cap and a finial, a top rail with a nosing, a mid rail, a kick rail and
--          balusters between the posts; the same surfaces (trim / accent / band: the town's own disc textures through
--          HmDress, nothing copied), the same run length / height (bounds within +-1.2 u of the old ones)
--   BIRD   LegendLife's flock bird (two triangles) -> a spindle body with a head and beak, two-part wings that bend at
--          the elbow with the beat, a forked tail, a darker back and a paler belly (~14 triangles)
--   FLAG   LegendLife's banner (a 6 x 3 cloth hung from nothing) -> a spar along the top with a ball finial and a wall
--          bracket, a 10 x 4 cloth shaded by its wave, a sleeve along the spar and a darker hem at the fly end
-- MpInstall3 installs the fence (BuildKit.SH, exported by a "-- modelsplus3" line); LegendLife asks MpBuild3 for its
-- birds / flags by "-- modelsplus3" lines (LEGENDS' file; owner idle). MpKit.OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { fences = 0, birds = 0, flags = 0 }
local sin, cos, floor, min, max, abs, pi = math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi

-- ---- the fence (BuildKit's builder G: G:box(surface, x0, y0, z0, x1, y1, z1, top, opts)) -------------------------------------
function M.fence(G, p)
  local w, h = p.w or 40, p.h or 9
  local n = max(1, floor(w / 10))
  for i = 0, n do
    local x = -w / 2 + w * i / n
    G:box("band", x - 1.15, 0, -1.15, x + 1.15, 1.1, 1.15, "trim")          -- plinth
    G:box("trim", x - 0.8, 1.1, -0.8, x + 0.8, h - 0.7, 0.8)                -- post
    G:box("accent", x - 1.1, h - 0.7, -1.1, x + 1.1, h - 0.1, 1.1, "trim")   -- cap
    G:box("trim", x - 0.45, h - 0.1, -0.45, x + 0.45, h + 0.7, 0.45)        -- finial
  end
  G:box("accent", -w / 2, h - 2.6, -0.65, w / 2, h - 1.3, 0.65, "trim")     -- top rail
  G:box("trim", -w / 2, h - 1.3, -0.85, w / 2, h - 1.0, 0.85, "accent")     -- its nosing
  G:box("accent", -w / 2, h * 0.5 - 0.5, -0.45, w / 2, h * 0.5 + 0.4, 0.45, "trim") -- mid rail
  G:box("accent", -w / 2, 1.4, -0.55, w / 2, 2.6, 0.55, "trim")             -- kick rail
  for i = 0, n - 1 do                                                         -- balusters per bay
    local a, b = -w / 2 + w * i / n + 0.8, -w / 2 + w * (i + 1) / n - 0.8
    local nb = max(1, floor((b - a) / 2.6))
    for k = 1, nb do
      local x = a + (b - a) * k / (nb + 1)
      G:box("trim", x - 0.28, 2.6, -0.28, x + 0.28, h - 2.6, 0.28, nil, { noTop = true })
    end
  end
  M.stats.fences = M.stats.fences + 1
end

-- ---- the bird (LegendLife's 9-number vertices) -----------------------------------------------------------------------------
-- x, y, z, head (radians), flap (-1..1), s = size, col = { r, g, b } 0..255
function M.bird(v, x, y, z, head, flap, s, col)
  if K.OFF then return false end
  local fx, fz = cos(head), sin(head)
  local sx, sz = -fz, fx
  local c1 = { col[1] / 255, col[2] / 255, col[3] / 255 }
  local c0 = { c1[1] * 0.7, c1[2] * 0.7, c1[3] * 0.72 }
  local c2 = { min(1, c1[1] * 1.6 + 0.08), min(1, c1[2] * 1.55 + 0.08), min(1, c1[3] * 1.5 + 0.08) }
  local function P(f, sd, up, c) return { x + fx * f * s + sx * sd * s, y + up * s, z + fz * f * s + sz * sd * s, 0.5, 0.5, c[1], c[2], c[3], 1 } end
  local function T(a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
  local lift = flap * 0.62
  -- body: a spindle (nose, tail root; left / right / top / belly ridges)
  local nose, tail = P(0.95, 0, 0.02, c0), P(-0.55, 0, 0.04, c0)
  local L, R, U, D = P(0.15, 0.2, 0, c1), P(0.15, -0.2, 0, c1), P(0.2, 0, 0.17, c0), P(0.1, 0, -0.15, c2)
  T(nose, L, U); T(nose, U, R); T(nose, D, L); T(nose, R, D)
  T(tail, U, L); T(tail, R, U); T(tail, L, D); T(tail, D, R)
  -- beak
  T(P(1.18, 0, 0.0, { 0.55, 0.45, 0.25 }), P(0.92, 0.06, 0.04, c0), P(0.92, -0.06, 0.04, c0))
  -- wings: inner (body to elbow), outer (elbow to tip, more lift, swept back)
  for _, sg in ipairs({ 1, -1 }) do
    local root0, root1 = P(0.35, 0.16 * sg, 0.08, c1), P(-0.15, 0.16 * sg, 0.08, c1)
    local elb0, elb1 = P(0.18, 0.8 * sg, 0.08 + lift * 0.5, c1), P(-0.22, 0.78 * sg, 0.08 + lift * 0.45, c0)
    local tip = P(-0.42, 1.45 * sg, 0.08 + lift * 1.15, c0)
    T(root0, elb0, root1); T(root1, elb0, elb1)
    T(elb0, tip, elb1)
  end
  -- the forked tail
  T(P(-0.45, 0, 0.04, c0), P(-0.95, 0.24, 0.02, c0), P(-0.82, 0, 0.03, c0))
  T(P(-0.45, 0, 0.04, c0), P(-0.82, 0, 0.03, c0), P(-0.95, -0.24, 0.02, c0))
  M.stats.birds = M.stats.birds + 1
  return true
end

-- ---- the flag ----------------------------------------------------------------------------------------------------------------
-- fl = LegendLife's flag row, t = time, flagPoint = LegendLife.flagPoint
function M.flag(v, fl, t, flagPoint)
  if K.OFF then return false end
  local fx, fy, fz = fl[1], fl[2] or 30, fl[3]
  local fa = math.rad(fl.f or fl[6] or 0)
  local ca, sa = cos(fa), sin(fa)
  local W = fl.w or fl[4] or 20
  local c, c2 = fl.c or { 180, 40, 40 }, fl.c2
  local function world(lu, ly, lw) return fx + lu * ca + lw * sa, fy + ly, fz - lu * sa + lw * ca end
  -- the hardware (baked by MpKit, then turned to the flag's facing)
  local hw = {}
  K.begin(fy - 4, { seed = floor(fx + fz), grime = 0.06, aoK = 0 })
  local IRON = { 0.22, 0.2, 0.2, 1 }
  K.tube(hw, { { -0.8, 0.5, 0 }, { W + 0.6, 0.5, 0 } }, 0.35, 5, IRON)
  K.lathe(hw, W + 1.2, 0, { { 0.01, -0.2 }, { 0.55, 0.15 }, { 0.6, 0.5 }, { 0.55, 0.85 }, { 0.01, 1.2 } }, 6, { 0.78, 0.62, 0.3, 1 }) -- the ball finial
  K.bbox(hw, -1.4, -0.6, -0.6, -0.2, 1.6, 0.6, IRON, 0.2)  -- the wall bracket
  local seen2 = {}
  for i = 1, #hw do
    local q = hw[i]
    if not seen2[q] then
      seen2[q] = true
      local lu, ly, lw = q[1], q[2], q[3]
      q[1], q[2], q[3] = world(lu, ly, lw)
    end
    v[#v + 1] = q
  end
  -- the cloth: 10 x 4, shaded by the wave's slope along u; a sleeve (top row, darker) and a hem at the fly end
  local COLS, ROWS = 10, 4
  local P = {}
  local tw = t + fx * 0.01
  for j = 0, ROWS do
    P[j] = {}
    for i = 0, COLS do
      local u, w = i / COLS, j / ROWS
      local lu, ly, lw = flagPoint(fl, u, w, tw)
      local _, _, lw2 = flagPoint(fl, min(1, u + 0.05), w, tw)
      local slope = (lw2 - lw) / (0.05 * W)
      local k = max(0.55, min(1.12, 0.92 - slope * 0.9))
      local cc = c
      if c2 and j >= ROWS / 2 - 0.5 and j < ROWS / 2 + 0.5 then cc = c2 end
      if j == 0 or i == COLS then k = k * 0.8 end
      local x, y, z = world(lu, ly, lw)
      P[j][i] = { x, y, z, 0.5, 0.5, min(1, cc[1] * k / 255), min(1, cc[2] * k / 255), min(1, cc[3] * k / 255), 1 }
    end
  end
  for j = 0, ROWS - 1 do for i = 0, COLS - 1 do
    local a, b, cq, d = P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]
    v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = cq; v[#v + 1] = a; v[#v + 1] = cq; v[#v + 1] = d
  end end
  M.stats.flags = M.stats.flags + 1
  return true
end

-- ---- install --------------------------------------------------------------------------------------------------------------------
M.orig = {}
function M.install()
  local ok, BK = pcall(require, "src.colosseum.plus.assets.BuildKit")
  if not ok or not BK.SH or BK._mp3 then return false end
  BK._mp3 = true
  local orig = BK.SH.fence
  M.orig.fence = orig
  BK.SH.fence = function(G, p)
    if K.OFF then return orig(G, p) end
    local okF, err = pcall(M.fence, G, p)
    if not okF then M.lastError = "fence: " .. tostring(err); return orig(G, p) end
  end
  return true
end
return M
