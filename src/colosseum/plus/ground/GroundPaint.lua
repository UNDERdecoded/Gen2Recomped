-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ PAINTED GROUND (user 2026-12-31: "Make the ground textures and paths in hollowmere look better please").
--
-- A room with an `ocean.shape` (its walk is a raster of tiers, ocean/OceanShape) may carry `ground.paint`. Its floor, tiers
-- and stairs are then ONE part with ONE picture, painted by the GPU when the room loads: every spot of the ground has its
-- own place in the picture, so nothing repeats and nothing has an edge that is not meant:
--   * the PATHS (`paths`): flagstones of uneven size, whole stones left out or lying loose along the sides, sand and moss
--     in the joints, darker where it is wet;
--   * the ground between them: packed earth, gravel, bare rock, grass (`grass`), all running into each other;
--   * moss, damp and shadow at the foot of the rock and of every step up; mud and puddles at the falls; sand at the water;
--   * the lake's bed: sand and rock that get darker with depth.
-- The tiers' tops are cut along the smoothed outline the ledges' rock is drawn along (they were the raster's squares).
-- Only the drawing changes: the collision (`blocks`, `levels`, `ramps`) is never touched. Per frame: one texture read.
--   ground.paint = { paths = { { w = u, kind = "trail"?, main = true? (large worn stones), pts = { { x, z }, ... } } },
--                    areas = { { kind?, pts } }, grass = { { x, z, r } } (with the polish's grass patches), steps = { line of
--                    footprints }, planks = { { x, z, angle, w, l } } (8 at most), shoreH = the sand's height, lip = the
--                    highest step that is a slope, kerb = false?, simplify = u?, merge = false?, look = { colours }, seed }
-- `dropped`: the dress's own floor, tiers and stairs and the ledges' rock (hm/HmDress, ocean/OceanRock) are not drawn.

local M = {}
M.ON = true
M.PX, M.PX_LOW = 4, 2.5         -- pixels a unit
M.B, M.PAD = 32, 8            -- a block of the picture (u), its rim (pixels)
M.G = 2                       -- the fields' grid (u)
M.stats = { bakes = 0, ms = 0, blocks = 0, tris = 0, fails = 0 }
local floor, ceil, min, max, abs, sqrt, sin, cos = math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos
local function OS() return require("src.colosseum.plus.ocean.OceanShape") end

-- ---- the tiers (pure) -------------------------------------------------------------------------------------------
-- every cell's drawn height: a walk cell its tier, a ramp cell its foot, rock the nearest tier (the floor runs on under it)
M.UNDER = 5
function M.heights(grid, ramps)
  local nx, nz, H, R = grid.nx, grid.nz, grid.H, grid.R
  local T, D, q = {}, {}, {}
  for i = 1, nx do T[i], D[i] = {}, {} end
  for i = 1, nx do for j = 1, nz do
    local h = H[i][j]
    if h ~= nil then
      if R[i][j] then
        local x, z = grid.x0 + (i - 0.5) * grid.c, grid.z0 + (j - 0.5) * grid.c
        for _, r in ipairs(ramps or {}) do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then h = min(r[5] or 0, r[6] or 0) end end
      end
      T[i][j], D[i][j] = h, 0; q[#q + 1] = i * 4096 + j
    end
  end end
  local k = 1
  while k <= #q do
    local i, j = floor(q[k] / 4096), q[k] % 4096; k = k + 1
    local d = D[i][j]
    if d < M.UNDER then
      for n = 1, 4 do
        local a, b = i + (n == 1 and 1 or n == 2 and -1 or 0), j + (n == 3 and 1 or n == 4 and -1 or 0)
        -- (on the camera's side the rock is only a low lip: not as far there, it would show beyond it)
        if a >= 1 and a <= nx and b >= 1 and b <= nz and T[a][b] == nil then T[a][b], D[a][b] = T[i][j], d + (n == 3 and 2.5 or 1); q[#q + 1] = a * 4096 + b end
      end
    end
  end
  for i = 1, nx do for j = 1, nz do if T[i][j] == nil then T[i][j], D[i][j] = 0, M.UNDER + 1 end end end
  return T, D -- D = cells into the rock
end

-- the outlines of "this height or more", smoothed: { { h, loops }, ... } from low to high
function M.tiers(grid, sh, T, tol)
  local seen, hs = {}, {}
  for i = 1, grid.nx do for j = 1, grid.nz do local h = T[i][j]; if h > 0 and not seen[h] then seen[h] = true; hs[#hs + 1] = h end end end
  table.sort(hs)
  local out, S = {}, OS()
  for _, h in ipairs(hs) do
    local L = {}
    for _, lp in ipairs(S.loops(grid, function(i, j) local v = T[i] and T[i][j]; return v ~= nil and v >= h end)) do L[#L + 1] = S.smooth(S.simplify(lp, tol or 5), 2) end
    out[#out + 1] = { h = h, loops = L }
  end
  return out
end

-- where a row z crosses the outlines, sorted; e = a hair to the side the strip lies on
local function crossings(loops, z, side)
  local xs = {}
  for _, P in ipairs(loops) do
    for k = 1, #P - 1 do
      local a, b = P[k], P[k + 1]
      if a[2] ~= b[2] then
        local lo, hi = min(a[2], b[2]), max(a[2], b[2])
        if (side > 0 and lo <= z and hi > z) or (side < 0 and lo < z and hi >= z) then
          xs[#xs + 1] = a[1] + (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2])
        end
      end
    end
  end
  table.sort(xs)
  return xs
end
M.crossings = crossings

-- the area inside the outlines (holes stay holes) as level strips: fn(xa0, xb0, z0, xa1, xb1, z1)
function M.strips(loops, step, fn)
  local z0, z1, set, zs = math.huge, -math.huge, {}, {}
  local function add(z) if not set[z] then set[z] = true; zs[#zs + 1] = z end end
  for _, P in ipairs(loops) do
    local n = #P - 1
    for k = 1, n do
      local a, b, c = P[(k - 2) % n + 1], P[k], P[k % n + 1]
      z0, z1 = min(z0, b[2]), max(z1, b[2])
      if (b[2] - a[2]) * (c[2] - b[2]) <= 0 then add(b[2]) end -- (a turning point: the number of crossings changes only here)
    end
  end
  if z0 > z1 then return end
  for k = ceil(z0 / step), floor(z1 / step) do add(k * step) end
  table.sort(zs)
  -- (a side that bends between a row's two lines is followed in thin slivers, 2 u at a time, beside a plain core: the
  --  ground meets the edges' stones and the row stays a few pieces)
  local function row(za, zb)
    if zb - za < 1e-4 then return end
    local A, B = crossings(loops, za + 5e-4, 1), crossings(loops, zb - 5e-4, 1) -- (a hair inside: no corner lies on the line)
    if #A ~= #B then return end
    local n = ceil((zb - za) / 2)
    local C, same = { [0] = A, [n] = B }, true
    for k = 1, n - 1 do C[k] = crossings(loops, za + (zb - za) * k / n, 1); if #C[k] ~= #A then same = false end end
    if not same then if zb - za > 1 then row(za, (za + zb) / 2); row((za + zb) / 2, zb) end return end
    for i = 1, #A - 1, 2 do
      local function bends(q) for k = 1, n - 1 do if abs(C[k][q] - (A[q] + (B[q] - A[q]) * k / n)) > M.BEND then return true end end end
      local bl, br = bends(i), bends(i + 1)
      local l, r = -math.huge, math.huge
      for k = 0, n do l, r = max(l, C[k][i]), min(r, C[k][i + 1]) end
      if (bl or br) and l >= r - 0.5 then
        for k = 0, n - 1 do fn(C[k][i], C[k][i + 1], za + (zb - za) * k / n, C[k + 1][i], C[k + 1][i + 1], za + (zb - za) * (k + 1) / n) end
      else
        for k = 0, n - 1 do
          local z0, z1 = za + (zb - za) * k / n, za + (zb - za) * (k + 1) / n
          if bl and (l - C[k][i] > 1e-3 or l - C[k + 1][i] > 1e-3) then fn(C[k][i], l, z0, C[k + 1][i], l, z1) end
          if br and (C[k][i + 1] - r > 1e-3 or C[k + 1][i + 1] - r > 1e-3) then fn(r, C[k][i + 1], z0, r, C[k + 1][i + 1], z1) end
        end
        local a0, b0, a1, b1 = bl and l or A[i], br and r or A[i + 1], bl and l or B[i], br and r or B[i + 1]
        if b0 - a0 > 1e-3 or b1 - a1 > 1e-3 then fn(a0, b0, za, a1, b1, zb) end
      end
    end
  end
  for k = 1, #zs - 1 do row(zs[k], zs[k + 1]) end
end
M.BEND = 0.35

-- ---- the fields on the G grid (pure) ------------------------------------------------------------------------------
local function segD(px, pz, a, b)
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local l = dx * dx + dz * dz
  local t = l > 0 and max(0, min(1, ((px - a[1]) * dx + (pz - a[2]) * dz) / l)) or 0
  local x, z = px - a[1] - dx * t, pz - a[2] - dz * t
  return sqrt(x * x + z * z)
end
M.R_EDGE, M.R_PATH = 14, 14
function M.fields(def, oc, grid, T, D, tiers, pt)
  local G = M.G
  local x0, z0 = def.x0, def.z0
  local nx, nz = ceil((def.x1 - x0) / G) + 1, ceil((def.z1 - z0) / G) + 1
  local n = nx * nz
  local F = { nx = nx, nz = nz, up = {}, main = {}, path = {}, trail = {}, grass = {}, wet = {}, rock = {}, h = {} }
  for i = 1, n do F.up[i], F.main[i], F.path[i], F.trail[i], F.grass[i], F.wet[i], F.h[i] = 14, 0, 14, 14, 0, 0, 0 end
  -- the tier at every grid point, along the same outlines
  for ti, t in ipairs(tiers) do
    for j = 0, nz - 1 do
      local xs = crossings(t.loops, z0 + j * G + 0.01, 1)
      for k = 1, #xs - 1, 2 do for i = max(0, ceil((xs[k] - x0) / G)), min(nx - 1, floor((xs[k + 1] - x0) / G)) do F.h[j * nx + i + 1] = t.h end end
    end
  end
  local function splat(a, b, r, fn)
    local i0, i1 = max(0, ceil((min(a[1], b[1]) - r - x0) / G)), min(nx - 1, floor((max(a[1], b[1]) + r - x0) / G))
    local j0, j1 = max(0, ceil((min(a[2], b[2]) - r - z0) / G)), min(nz - 1, floor((max(a[2], b[2]) + r - z0) / G))
    for j = j0, j1 do for i = i0, i1 do local d = segD(x0 + i * G, z0 + j * G, a, b); if d < r then fn(j * nx + i + 1, d) end end end
  end
  for _, t in ipairs(tiers) do
    for _, P in ipairs(t.loops) do for k = 1, #P - 1 do
      splat(P[k], P[k + 1], M.R_EDGE, function(q, d)
        if F.h[q] >= t.h then
          if d < 3 and t.h > (pt.lip or 3) then F.up[q] = 0 end -- (so that the picture's step from one side to the other lies past the edge)
        else
          if d < F.up[q] then F.up[q] = d end
        end
      end)
    end end
  end
  for _, p in ipairs(pt.paths or {}) do
    local to, w = p.kind == "trail" and F.trail or F.path, (p.w or 20) / 2
    for k = 1, #p.pts - 1 do splat(p.pts[k], p.pts[k + 1], w + 14, function(q, d) d = max(-14, d - w); if d < to[q] then to[q] = d; if to == F.path then F.main[q] = p.main and 1 or 0 end end end) end
  end
  for _, p in ipairs(pt.areas or {}) do
    local to, P = p.kind == "trail" and F.trail or F.path, {}
    for k, q in ipairs(p.pts) do P[k] = q end; P[#P + 1] = P[1]
    for j = 0, nz - 1 do
      local xs = crossings({ P }, z0 + j * G + 0.01, 1)
      for k = 1, #xs - 1, 2 do for i = max(0, ceil((xs[k] - x0) / G)), min(nx - 1, floor((xs[k + 1] - x0) / G)) do to[j * nx + i + 1] = -14; if to == F.path then F.main[j * nx + i + 1] = 1 end end end
    end
    for k = 1, #P - 1 do splat(P[k], P[k + 1], 14, function(q, d) if to[q] > -14 then to[q] = min(to[q], d) else to[q] = -d end; if to == F.path and to[q] < 4 then F.main[q] = 1 end end) end
  end
  local gl = {}
  for _, b in ipairs(pt.grass or {}) do gl[#gl + 1] = b end
  for _, b in ipairs((def.polish and def.polish.patches) or {}) do if b.s == "grass" then gl[#gl + 1] = { b.x, b.z, b.r } end end -- (the room's old soft patches)
  for _, b in ipairs(gl) do
    local c = { b[1], b[2] }
    splat(c, c, b[3] * 1.35, function(q, d) F.grass[q] = max(F.grass[q], min(1, (b[3] * 1.35 - d) / (b[3] * 0.7))) end)
  end
  for _, fl in ipairs((oc and oc.falls) or {}) do
    if not fl.lava then
      local z = fl.axis == "z"
      local a, b = { z and fl[3] or fl[1], z and fl[1] or fl[3] }, { z and fl[3] or fl[2], z and fl[2] or fl[3] }
      local r = (fl.reach or 8) + 46
      splat(a, b, r, function(q, d) if abs(F.h[q] - (fl[5] or 0)) < 8 then F.wet[q] = max(F.wet[q], min(1, (r - d) / 40)) end end)
    end
  end
  -- the rock's foot: cells to it (raster), blended
  local c = grid.c
  local RD, q = {}, {}
  for i = 1, grid.nx do RD[i] = {}; for j = 1, grid.nz do if D[i][j] > 0 then RD[i][j] = 0; q[#q + 1] = { i, j } end end end
  local k = 1
  while k <= #q do
    local i, j = q[k][1], q[k][2]; k = k + 1
    if RD[i][j] < 5 then for m = 1, 4 do
      local a, b = i + (m == 1 and 1 or m == 2 and -1 or 0), j + (m == 3 and 1 or m == 4 and -1 or 0)
      if a >= 1 and a <= grid.nx and b >= 1 and b <= grid.nz and RD[a][b] == nil then RD[a][b] = RD[i][j] + 1; q[#q + 1] = { a, b } end
    end end
  end
  local function rd(i, j) i, j = max(1, min(grid.nx, i)), max(1, min(grid.nz, j)); return RD[i][j] or 6 end
  for j = 0, nz - 1 do
    local v = j * G / c - 0.5; local jv = floor(v); local fv = v - jv
    for i = 0, nx - 1 do
      local u = i * G / c - 0.5; local iu = floor(u); local fu = u - iu
      local a = rd(iu + 1, jv + 1) * (1 - fu) + rd(iu + 2, jv + 1) * fu
      local b = rd(iu + 1, jv + 2) * (1 - fu) + rd(iu + 2, jv + 2) * fu
      F.rock[j * nx + i + 1] = (a * (1 - fv) + b * fv) / 6
    end
  end
  return F
end

-- ---- the picture's blocks and the mesh (pure) ----------------------------------------------------------------------
M.BED, M.WALL = 4, 2          -- blocks that repeat: 64 x 64 u of the lake's bed, 64 x 32 u of laid stone
-- returns { n, list = { { kind, x, z } }, uvs, cols, rows, side (px) } once every used block is known
function M.atlas(px)
  local A = { list = {}, at = {}, px = px, cell = M.B * px + 2 * M.PAD }
  for k = 0, 3 do A.list[#A.list + 1] = { "bed", (k % 2) * M.B, floor(k / 2) * M.B } end
  for k = 0, 1 do A.list[#A.list + 1] = { "wall", k * M.B, 0 } end
  function A.block(bx, bz)
    local k = bx .. "," .. bz
    local n = A.at[k]
    if not n then n = #A.list; A.list[n + 1] = { "ground", bx * M.B, bz * M.B }; A.at[k] = n end
    return n
  end
  function A.close(most)
    A.cols = ceil(sqrt(#A.list)); A.rows = ceil(#A.list / A.cols)
    if A.cols * A.cell > most then A.px = floor((most / A.cols - 2 * M.PAD) / M.B * 4) / 4; A.cell = floor(M.B * A.px + 2 * M.PAD) end
    A.w, A.h = A.cols * A.cell, A.rows * A.cell
  end
  function A.uv(n, x, z) -- x, z = units inside the block
    local cx, cz = n % A.cols, floor(n / A.cols)
    return (cx * A.cell + M.PAD + x * A.px) / A.w, (cz * A.cell + M.PAD + z * A.px) / A.h
  end
  return A
end

local function vert(v, q, nx, ny, nz)
  local n = #v
  v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = q[1], q[2], q[3], q.n, 0
  v[n + 6], v[n + 7], v[n + 8], v[n + 9], v[n + 10], v[n + 11], v[n + 12] = q.c or 255, q.c2 or q.c or 255, q.c3 or q.c or 255, 255, nx, ny, nz
  v.uv[#v.uv + 1] = q.u; v.uv[#v.uv + 1] = q.w
end
-- a level piece (convex, in x / z) at y cut to the picture's blocks
local function clipHalf(poly, ax, val, keepG)
  local out, n = {}, #poly
  for i = 1, n do
    local a, b = poly[i], poly[i % n + 1]
    local ina, inb = (keepG and a[ax] >= val) or (not keepG and a[ax] <= val), (keepG and b[ax] >= val) or (not keepG and b[ax] <= val)
    if ina then out[#out + 1] = a end
    if ina ~= inb then local t = (val - a[ax]) / (b[ax] - a[ax]); out[#out + 1] = ax == 1 and { val, a[2] + (b[2] - a[2]) * t } or { a[1] + (b[1] - a[1]) * t, val } end
  end
  return out
end
function M.level(v, A, poly, y, kind, shade, cell)
  local B = cell or M.B
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, q in ipairs(poly) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[2]), max(x1, q[1]), max(z1, q[2]) end
  for bx = floor(x0 / B + 1e-6), ceil(x1 / B - 1e-6) - 1 do
    local cx = clipHalf(clipHalf(poly, 1, bx * B, true), 1, (bx + 1) * B, false)
    if #cx >= 3 then for bz = floor(z0 / B + 1e-6), ceil(z1 / B - 1e-6) - 1 do
      local c = A.under and A.under(floor(bx * B / M.B + 1e-6), floor(bz * B / M.B + 1e-6)) and {} or clipHalf(clipHalf(cx, 2, bz * B, true), 2, (bz + 1) * B, false)
      if #c >= 3 then
        local gx, gz = floor(bx * B / M.B + 1e-6), floor(bz * B / M.B + 1e-6)
        local bedK = kind == "bed" or (A.hidden and A.hidden(gx, gz))
        local n = bedK and (gx % 2 + 2 * (gz % 2)) or A.block(gx, gz)
        local V = {}
        for k, q in ipairs(c) do
          local s, s2, s3 = 255, nil, nil
          if shade then s, s2, s3 = shade(q[1], q[2]) end
          V[k] = { q[1], type(y) == "number" and y or y(q[1], q[2]), q[2], n = n, u = q[1] - gx * M.B, w = q[2] - gz * M.B, c = s, c2 = s2, c3 = s3 }
        end
        for k = 2, #c - 1 do
          -- (counter-clockwise seen from above)
          local a, b, d = V[1], V[k], V[k + 1]
          local cr = (b[1] - a[1]) * (d[3] - a[3]) - (b[3] - a[3]) * (d[1] - a[1])
          if abs(cr) > 1e-5 then if cr > 0 then b, d = d, b end; vert(v, a, 0, 1, 0); vert(v, b, 0, 1, 0); vert(v, d, 0, 1, 0) end
        end
      end
    end end
  end
end
-- an upright face from a to b, y0 .. y1 in the laid stone; it looks to the left of a -> b
function M.wall(v, a, b, y0, y1, c0, c1)
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local l = sqrt(dx * dx + dz * dz)
  if l < 1e-4 or y1 - y0 < 1e-3 then return end
  local nx, nz = dz / l, -dx / l
  local along = abs(dx) > abs(dz) and 1 or 2
  local s = 0
  while s < l - 1e-4 do
    local p = a[along] + (b[along] - a[along]) * s / l
    local room = 16 -- (pieces of 16 u at most: they stay inside a block)
    local e = min(l, s + room)
    local u0 = (floor(abs(p) / 16) * 16) % 48
    local n = 4 + floor(u0 / M.B); u0 = u0 % M.B
    local function P(t, y, c) return { a[1] + dx * t / l, y, a[2] + dz * t / l, n = n, u = u0 + (t - s), w = min(M.B, max(0, (y1 - y))), c = c } end
    local q0, q1, q2, q3 = P(s, y0, c0), P(e, y0, c0), P(e, y1, c1), P(s, y1, c1)
    for _, q in ipairs({ q0, q1, q2, q0, q2, q3 }) do vert(v, q, nx, 0, nz) end
    s = e
  end
end

-- a strip of the laid stone between two lines (a0 -> b0 its upper side in the picture, a1 -> b1 its lower), u0 on = the way along
local function strip(v, a0, b0, a1, b1, u0, len, w0, w1, n, c0, c1)
  local u, left, t0 = u0, len, 0
  while left > 1e-4 do
    local e = min(left, (floor(u / M.B + 1e-6) + 1) * M.B - u)
    local t1 = t0 + e / len
    local bl = floor(u / M.B + 1e-6)
    local function P(a, b, t, uu, w, c) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, n = 4 + bl % 2, u = uu - bl * M.B, w = w, c = c[1], c2 = c[2], c3 = c[3] } end
    local p, q, r, o = P(a0, b0, t0, u, w0, c0), P(a0, b0, t1, u + e, w0, c0), P(a1, b1, t1, u + e, w1, c1), P(a1, b1, t0, u, w1, c1)
    for _, k in ipairs({ p, q, r, p, r, o }) do vert(v, k, n[1], n[2], n[3]) end
    u, left, t0 = u + e, left - e, t1
  end
end
-- the EDGES: under every brink a laid stone wall, a little wider at its foot, and a row of worn kerb stones along the top.
-- A low step (up to pt.lip u) and a small islet are a natural slope of the same painted ground instead.
M.KERB_W, M.KERB_H = 3.0, 0.55
function M.edges(v, A, grid, T, D, tiers, pt)
  local c = grid.c
  local function cell(x, z) return floor((x - grid.x0) / c) + 1, floor((z - grid.z0) / c) + 1 end
  local function at(x, z) local i, j = cell(x, z); return T[i] and T[i][j] or 0, D[i] and D[i][j] or 9, grid.R[i] and grid.R[i][j] end
  local n = 0
  for _, t in ipairs(tiers) do
    for _, P in ipairs(t.loops) do
      local m = #P - 1
      local N = {} -- the direction out of the tier at every corner
      for k = 1, m do
        local a, b = P[(k - 2) % m + 1], P[k % m + 1]
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local l = max(1e-6, sqrt(dx * dx + dz * dz))
        N[k] = { dz / l, -dx / l }
      end
      N[m + 1] = N[1]
      local s = 0
      local islet = abs(OS().loopArea(P)) < 2500
      for k = 1, m do
        local a, b = P[k], P[k + 1]
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local l = sqrt(dx * dx + dz * dz)
        if l > 1e-3 then
          local mx, mz, nx, nz = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, dz / l, -dx / l
          -- (the outlines run with the tier on their left: the way out is the normal. A rounded corner lies a little off
          --  the raster, so the lower ground is looked for a few steps out)
          local hi, dI, rI = at(mx - nx * c * 0.9, mz - nz * c * 0.9)
          local ho, dO, rO
          for e = 1, 4 do ho, dO, rO = at(mx + nx * c * 0.5 * e, mz + nz * c * 0.5 * e); if ho < t.h then break end end
          if hi <= t.h and ho < t.h and min(dI, dO) <= 3 then
            local h = t.h - ho
            local na, nb = N[k], N[k + 1]
            local sg = 1
            local bat = min(1.6, 0.4 + h * 0.05)
            local function L(p, q, off, y) return { p[1] + q[1] * off * sg, y, p[2] + q[2] * off * sg } end
            local u = s % 64
            if h <= (pt.lip or 3) or islet then
              local w = islet and 5 or 1.2 + h * 1.1
              local q = { a, b, { b[1] + nb[1] * w * sg, b[2] + nb[2] * w * sg }, { a[1] + na[1] * w * sg, a[2] + na[2] * w * sg } }
              local wet = ho < 1
              -- (the way from the land's edge as a whole, not from this piece of it: in a bend the pieces overlap and must agree)
              local function away(x, z)
                local d = 99
                for i = -7, 7 do local i0 = (k + i - 1) % m + 1; d = min(d, segD(x, z, P[i0], P[i0 + 1])) end
                return max(0, min(1, d / w))
              end
              M.level(v, A, q, function(x, z) local e = away(x, z); return t.h - (h + 0.25) * e * (0.6 + 0.4 * e) end, "ground",
                wet and function(x, z) local e = away(x, z); local d = 1 - 0.38 * e; return floor(255 * d), floor(252 * d), floor(244 * d) end or nil)
            else
            local wn = { nx * sg, 0.12, nz * sg }
            strip(v, L(a, na, 0.1, t.h), L(b, nb, 0.1, t.h), L(a, na, bat, ho - 0.2), L(b, nb, bat, ho - 0.2), u, l, 3.2, 3.2 + h, wn, { 236, 234, 226 }, ho < 1 and { 104, 118, 104 } or { 150, 152, 130 })
            if pt.kerb ~= false then
              local y = t.h + M.KERB_H
              strip(v, L(a, na, 0.55, y), L(b, nb, 0.55, y), L(a, na, 0.55, t.h - 1.0), L(b, nb, 0.55, t.h - 1.0), u, l, 0.4, 1.9, wn, { 240, 238, 232 }, { 150, 146, 138 })
              strip(v, L(a, na, 0.55 - M.KERB_W, y), L(b, nb, 0.55 - M.KERB_W, y), L(a, na, 0.55, y), L(b, nb, 0.55, y), u, l, 0.05, 3.15, { 0, 1, 0 }, { 246, 244, 238 }, { 255, 254, 250 })
              strip(v, L(a, na, 0.55 - M.KERB_W, y), L(b, nb, 0.55 - M.KERB_W, y), L(a, na, 0.35 - M.KERB_W, t.h), L(b, nb, 0.35 - M.KERB_W, t.h), u, l, 0.4, 1.2, { -nx * sg, 0.3, -nz * sg }, { 200, 196, 186 }, { 120, 114, 100 })
            end
            end
            n = n + 1
          end
          s = s + l
        end
      end
    end
  end
  return n
end

-- the whole ground: every tier's top, the bed, the stairs -> verts (their uv still the block number), the atlas
function M.mesh(def, oc, pt, px)
  local sh = oc.shape
  local grid = oc._grid
  local T, D = M.heights(grid, def.ramps)
  local tiers = M.tiers(grid, sh, T, pt.simplify)
  local F = M.fields(def, oc, grid, T, D, tiers, pt)
  local A = M.atlas(px)
  local v = { uv = {} }
  -- (a block wholly under the rock is never seen: it takes the repeating picture)
  function A.hidden(bx, bz)
    local k = bx .. ":" .. bz
    local r = A.at[k]
    if r == nil then
      r = true
      local i0, j0 = floor((bx * M.B - grid.x0) / grid.c), floor((bz * M.B - grid.z0) / grid.c)
      for i = i0, i0 + ceil(M.B / grid.c) + 1 do for j = j0, j0 + ceil(M.B / grid.c) + 1 do local d = D[i] and D[i][j]; if d and d < 1 and T[i][j] > 0 then r = false end end end
      A.at[k] = r
    end
    return r
  end
  M.edges(v, A, grid, T, D, tiers, pt)
  -- (a block that lies wholly under higher ground is left out)
  local function covered(h)
    local mem = {}
    return function(bx, bz)
      local k = bx * 4096 + bz
      if mem[k] == nil then
        local all = true
        local i0, j0 = floor((bx * M.B - grid.x0) / grid.c), floor((bz * M.B - grid.z0) / grid.c)
        for i = i0, i0 + ceil(M.B / grid.c) + 1 do for j = j0, j0 + ceil(M.B / grid.c) + 1 do local t = T[i] and T[i][j]; if not t or t <= h then all = false end end end
        mem[k] = all
      end
      return mem[k]
    end
  end
  -- (from the top down: a tier runs on under the higher ones - no slit where two outlines part - and the depth test drops it)
  for k = #tiers, 1, -1 do
    local t = tiers[k]
    A.under = covered(t.h)
    M.strips(t.loops, 16, function(a0, b0, za, a1, b1, zb) M.level(v, A, { { a0, za }, { b0, za }, { b1, zb }, { a1, zb } }, t.h, "ground") end)
  end
  A.under = nil
  -- the stairs
  for _, r in ipairs(def.ramps or {}) do
    if r.draw ~= false then
      local ax = r.axis or "z"
      local len = ax == "x" and r[3] - r[1] or r[4] - r[2]
      local h0, h1 = r[5] or 0, r[6] or 30
      local lo = min(h0, h1)
      local n = max(2, floor(len / 5 + 0.5))
      for k = 0, n - 1 do
        local a, b = len * k / n, len * (k + 1) / n
        local y = h0 + (h1 - h0) * (k + 0.5) / n
        local bx0, bz0, bx1, bz1 = r[1], r[2], r[3], r[4]
        if ax == "x" then bx0, bx1 = r[1] + a, r[1] + b else bz0, bz1 = r[2] + a, r[2] + b end
        M.level(v, A, { { bx0, bz0 }, { bx1, bz0 }, { bx1, bz1 }, { bx0, bz1 } }, y, "ground")
        local rise = abs(h1 - h0) / n
        local dn = y - rise
        -- the riser on its low side, the two cheeks
        if ax == "x" then
          if h1 > h0 then M.wall(v, { bx0, bz1 }, { bx0, bz0 }, dn, y, 130, 235) else M.wall(v, { bx1, bz0 }, { bx1, bz1 }, dn, y, 130, 235) end
          M.wall(v, { bx1, bz1 }, { bx0, bz1 }, lo, y, 160, 235); M.wall(v, { bx0, bz0 }, { bx1, bz0 }, lo, y, 160, 235)
        else
          if h1 > h0 then M.wall(v, { bx0, bz0 }, { bx1, bz0 }, dn, y, 130, 235) else M.wall(v, { bx1, bz1 }, { bx0, bz1 }, dn, y, 130, 235) end
          M.wall(v, { bx1, bz0 }, { bx1, bz1 }, lo, y, 160, 235); M.wall(v, { bx0, bz1 }, { bx0, bz0 }, lo, y, 160, 235)
        end
      end
    end
  end
  -- the bed (and the floor under the rock): one level at 0, darker away from the land
  local far, G = 40, M.G
  local mem = {}
  local lp = tiers[1] and tiers[1].loops or {}
  local function landD(x, z)
    local key = floor(x) * 4096 + floor(z)
    local d = mem[key]
    if not d then
      d = far
      for _, P in ipairs(lp) do for k = 1, #P - 1, 1 do local a = P[k]; if abs(a[1] - x) < far and abs(a[2] - z) < far then d = min(d, segD(x, z, a, P[k + 1])) end end end
      mem[key] = d
    end
    return d
  end
  local B0 = { { def.x0, def.z0 }, { def.x1, def.z0 }, { def.x1, def.z1 }, { def.x0, def.z1 }, { def.x0, def.z0 } }
  A.under = covered(0)
  M.strips({ B0 }, 32, function(a0, b0, za, a1, b1, zb)
    M.level(v, A, { { a0, za }, { b0, za }, { b1, zb }, { a1, zb } }, 0, "bed", function(x, z)
      local d = landD(x, z) / far
      local k = 1 - d; k = k * k
      return floor(70 + 160 * k), floor(92 + 142 * k), floor(104 + 128 * k)
    end, 16)
  end)
  return v, A, F, tiers
end
function M.setUv(v, A)
  local uv = v.uv
  for i = 0, #v / 12 - 1 do v[i * 12 + 4], v[i * 12 + 5] = A.uv(v[i * 12 + 4], uv[i * 2 + 1], uv[i * 2 + 2]) end
  v.uv = nil
  return v
end

-- ---- the painter (GPU) ----------------------------------------------------------------------------------------------
M.LOOK = { -- 0 .. 1
  earth = { 0.70, 0.58, 0.43 }, earth2 = { 0.60, 0.48, 0.35 }, rock = { 0.70, 0.64, 0.56 }, gravel = { 0.74, 0.67, 0.56 },
  sand = { 0.88, 0.80, 0.64 }, stone = { 0.82, 0.77, 0.68 }, stone2 = { 0.72, 0.65, 0.56 }, moss = { 0.42, 0.46, 0.22 },
  grass = { 0.44, 0.54, 0.24 }, grass2 = { 0.60, 0.62, 0.32 }, damp = { 0.40, 0.33, 0.27 }, wall = { 0.74, 0.69, 0.61 },
}
local VERT = [[
varying LOVE_HIGHP_OR_MEDIUMP vec2 wp;
vec4 position(mat4 tp, vec4 vp) { wp = VertexTexCoord.xy; return tp * vp; }
]]
local FRAG = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
varying HP vec2 wp;                 // the place in the world (u); for the repeating blocks inside their own 64 u
uniform HP Image rnd;               // 256 x 256 random texels
uniform Image fa;                   // up, main way, path, trail
uniform Image fb;                   // grass, wet, rock, height
uniform HP vec4 box;                // x0, z0, 1 / width, 1 / height of the fields
uniform vec3 cEarth, cEarth2, cRock, cGravel, cSand, cStone, cStone2, cMoss, cGrass, cGrass2, cDamp, cWall;
uniform HP vec4 planks[8];          // x, z, cos, sin
uniform vec4 plankS[8];             // half width, half length
uniform float shoreH;
const float TAU = 6.2831853;
vec4 R(HP vec2 c, float s) { c = mod(c + vec2(floor(mod(s * 37.0, 251.0)), floor(mod(s * 91.0, 241.0))), 256.0); return Texel(rnd, (c + 0.5) / 256.0); }
vec4 RP(HP vec2 c, vec2 per, float s) { return R(per.x > 0.0 ? mod(c, per) : c, s); }
float gn(HP vec2 q, vec2 per, float s) {
  HP vec2 i = floor(q); vec2 f = q - i;
  vec2 w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  float a = RP(i, per, s).x * TAU, b = RP(i + vec2(1.0, 0.0), per, s).x * TAU, c = RP(i + vec2(0.0, 1.0), per, s).x * TAU, d = RP(i + vec2(1.0), per, s).x * TAU;
  float x = mix(dot(vec2(cos(a), sin(a)), f), dot(vec2(cos(b), sin(b)), f - vec2(1.0, 0.0)), w.x);
  float y = mix(dot(vec2(cos(c), sin(c)), f - vec2(0.0, 1.0)), dot(vec2(cos(d), sin(d)), f - vec2(1.0)), w.x);
  return mix(x, y, w.y) * 1.5;
}
// noise with features of u units, turned off the axes so that no lattice shows
float N(HP vec2 p, float u, float s) { HP vec2 q = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) / u; return gn(q + 700.0, vec2(0.0), s); }
float NP(HP vec2 p, float u, float s) { return gn(p / u, vec2(64.0 / u), s); }
// cells: xy = towards the nearest border, z = the distance to it (cell units); c = the cell's middle (cell units), id
vec3 cells(HP vec2 q, float jit, float s, out HP vec2 c, out vec4 id) {
  HP vec2 i = floor(q); HP vec2 best = vec2(0.0); float d1 = 99.0;
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
    HP vec2 g = i + vec2(float(x), float(y)); HP vec2 o = g + 0.5 + jit * (R(g, s).xy - 0.5) - q; float d = dot(o, o);
    if (d < d1) { d1 = d; best = o; id = R(g, s + 7.0); c = g; }
  }
  float e = 99.0; vec2 dir = vec2(0.0);
  HP vec2 b = c;
  for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
    HP vec2 g = b + vec2(float(x), float(y));
    if (x != 0 || y != 0) { HP vec2 o = g + 0.5 + jit * (R(g, s).xy - 0.5) - q; vec2 n = normalize(o - best); float d = dot(0.5 * (o + best), n); if (d < e) { e = d; dir = n; } }
  }
  c = q + best;
  return vec3(dir, e);
}
// loose stones of about r units; x = covers, y = tone, z = shade beside it
vec3 stones(HP vec2 p, float u, float share, float r0, float r1, float s) {
  HP vec2 q = p / u; HP vec2 i = floor(q); vec3 o = vec3(0.0);
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
    HP vec2 g = i + vec2(float(x), float(y)); vec4 r = R(g, s), e = R(g, s + 5.0);
    if (r.z < share) {
      vec2 d = q - (g + 0.15 + 0.7 * r.xy); float a = e.x * TAU;
      vec2 t = vec2(d.x * cos(a) - d.y * sin(a), (d.x * sin(a) + d.y * cos(a)) * (1.0 + 0.7 * e.y));
      float rad = mix(r0, r1, e.z * e.z), l = length(t) * (1.0 + 0.12 * sin(atan(t.y, t.x) * 3.0 + e.w * TAU));
      float m = 1.0 - smoothstep(rad - 0.07, rad + 0.05, l);
      if (m > o.x) { o.x = m; o.y = r.w - 0.5 * dot(d, vec2(0.6, 0.8)) / rad; }
      vec2 d2 = d - vec2(0.35, 0.45) * rad; o.z = max(o.z, 1.0 - smoothstep(rad * 0.7, rad * 1.25, length(d2)));
    }
  }
  return o;
}
vec3 bed(HP vec2 p) {
  float a = NP(p, 16.0, 1.0), b = NP(p, 8.0, 2.0), c = NP(p, 4.0, 3.0), e = NP(p, 2.0, 4.0);
  float rk = smoothstep(0.02, 0.35, a + 0.5 * b);
  vec3 s = cSand * (0.95 + 0.06 * sin((p.y * 0.196349 * 4.0 + 1.6 * a + 0.8 * b) * 2.0) + 0.05 * c);
  vec3 r = cRock * (0.72 + 0.20 * b + 0.16 * c + 0.10 * e);
  return mix(s, r, rk * 0.8);
}
// laid stone: courses of uneven blocks, u along the wall, v down from its top (64 u round)
vec3 wall(HP vec2 p) {
  p.x += 0.5 * NP(p, 8.0, 31.0); p.y += 0.35 * NP(p, 8.0, 32.0);
  float row = floor(p.y / 3.2), y = p.y / 3.2 - row;
  float wd = 6.4 + 1.6 * floor(R(vec2(row, 3.0), 33.0).x * 2.99); // 6.4, 8, 9.6 -> whole numbers of them in 64 u only for the first two
  wd = wd > 9.0 ? 6.4 : wd;
  float q = p.x / wd + 0.5 * mod(row, 2.0) + R(vec2(row, 9.0), 34.0).x; float cl = floor(q), x = q - cl; cl = mod(cl, 64.0 / wd);
  vec4 id = R(vec2(cl, row), 35.0);
  float ex = min(x, 1.0 - x) * wd, ey = min(y, 1.0 - y) * 3.2, e = min(ex, ey);
  float n = NP(p, 2.0, 36.0), m = NP(p, 8.0, 37.0);
  float st = smoothstep(0.02, 0.34, e + 0.16 * n);
  vec3 c = cWall * (0.82 + 0.26 * id.x + 0.10 * n + 0.08 * m) * mix(vec3(1.0), vec3(1.05, 0.98, 0.90), id.y);
  c *= 1.0 + 0.12 * (1.0 - smoothstep(0.2, 1.0, y * 3.2)) - 0.16 * smoothstep(2.0, 3.0, y * 3.2);
  return mix(cDamp * 1.05, c, st);
}
vec3 ground(HP vec2 p) {
  HP vec2 uv = (p - box.xy) * box.zw;
  // the fields read a little beside the place: every border wanders
  HP vec2 w = p + vec2(N(p, 9.0, 1.0), N(p, 9.0, 2.0)) * 2.2 + vec2(N(p, 3.0, 3.0), N(p, 3.0, 4.0)) * 0.7;
  vec4 A = Texel(fa, uv), A2 = Texel(fa, (w - box.xy) * box.zw), B = Texel(fb, (w - box.xy) * box.zw);
  float up = A2.r * 14.0, trail = A2.b * 28.0 - 14.0;
  float grassy = B.r, wet = B.g, rk = B.b, h = Texel(fb, uv).a * 80.0;
  float big = N(p, 90.0, 5.0), mid = N(p, 34.0, 6.0), sm = N(p, 11.0, 7.0), fine = N(p, 3.6, 8.0), tiny = N(p, 1.3, 9.0);
  float shore = 1.0 - smoothstep(shoreH + 0.2, shoreH + 0.8, h);
  // EARTH, packed and swept by feet and weather
  vec3 c = mix(cEarth2, cEarth, smoothstep(-0.45, 0.35, mid + 0.5 * sm + 0.35 * big));
  c *= 1.0 + 0.07 * fine + 0.05 * tiny + 0.05 * sm;
  // bare ROCK coming through: broad smooth backs with a shaded side, no outline
  HP vec2 rw = p + vec2(sm, mid) * 5.0;
  float rb = N(rw, 26.0, 11.0) + 0.45 * N(rw, 12.0, 12.0) - 0.10 * big;
  float bare = smoothstep(0.16, 0.46, rb + 0.12 * fine) * (1.0 - 0.9 * grassy);
  float lit = N(rw - vec2(1.6, 2.0), 12.0, 12.0) - N(rw + vec2(1.6, 2.0), 12.0, 12.0);
  float cr = abs(N(rw, 15.0, 13.0) + 0.25 * N(p, 4.0, 14.0));
  vec3 rc = mix(cRock, cEarth, 0.25) * (0.95 + 0.16 * lit + 0.07 * fine + 0.05 * tiny) * (1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.05, cr)));
  c = mix(c, rc, bare * 0.85);
  // GRAVEL and grit in drifts
  float gr = smoothstep(0.05, 0.5, N(p, 21.0, 15.0) + 0.5 * N(p, 7.0, 16.0));
  vec3 s1 = stones(p, 1.5, 0.55, 0.16, 0.36, 17.0), s2 = stones(p, 5.2, 0.22, 0.10, 0.26, 18.0);
  float gk = gr * (1.0 - 0.8 * grassy);
  c = mix(c, cGravel * 0.93, gk * 0.35);
  c *= 1.0 - 0.20 * s1.z * gk; c = mix(c, cGravel * (0.80 + 0.32 * s1.y), s1.x * gk * 0.8);
  // SAND at the water
  float sandy = shore * smoothstep(0.35, -0.35, N(p, 24.0, 19.0) - 0.45);
  float rip = sin((p.y * 0.9 + p.x * 0.35 + 2.4 * sm + 1.2 * mid) * 1.5) * smoothstep(0.0, 0.4, N(p, 30.0, 45.0));
  c = mix(c, cSand * (0.95 + 0.05 * fine + 0.06 * sm + 0.06 * mid + 0.035 * rip), sandy * 0.92);
  float lakeD = B.a * 80.0; // (the height read with a wandering place: falls off just before the lip)
  c *= 1.0 - 0.20 * sandy * (1.0 - smoothstep(1.2, 2.0, lakeD));
  // a TRAIL: feet have worn it pale and smooth, stones pushed to its sides
  float tr = 1.0 - smoothstep(-4.0, 1.5, trail);
  c = mix(c, mix(cEarth, cGravel, 0.5) * (1.05 + 0.04 * fine + 0.05 * sm), tr * 0.8);
  // GRASS, short and in tufts, thin where it ends
  float gv = grassy * 1.25 - 0.32 + 0.42 * sm + 0.26 * mid + 0.16 * fine - 0.9 * tr;
  float ga = smoothstep(0.10, 0.42, gv);
  float bl = N(vec2(p.x * 1.0, p.y * 0.42), 0.8, 21.0);
  vec3 gc = mix(cGrass, cGrass2, smoothstep(-0.4, 0.5, 0.7 * mid + 0.6 * sm)) * (0.96 + 0.16 * bl + 0.10 * fine);
  c = mix(c * (1.0 - 0.18 * smoothstep(0.0, 0.12, gv) * (1.0 - ga)), gc, ga);
  c *= 1.0 - 0.25 * s2.z * (1.0 - ga); c = mix(c, cRock * (0.86 + 0.34 * s2.y), s2.x * (1.0 - 0.8 * tr) * 0.9);
  // PATHS: flagstones, small broken ones on the side ways (k = 0), large worn ones on the main way (k = 1).
  // Each stone asks for ITSELF whether it is still there
  float inn = A2.a * 28.0 - 14.0, isMain = A2.g;
  float under = 1.0 - smoothstep(-2.5, 3.5, inn); // the bedding: swept sand and dust
  vec3 joint = mix(mix(cEarth, cSand, 0.45) * 0.80, cMoss * 0.95, clamp(smoothstep(-0.1, 0.5, sm + 0.6 * fine) * (0.35 + 0.65 * smoothstep(0.7, 0.2, rk)) * (1.0 - 0.5 * isMain) + wet * 0.5, 0.0, 0.85));
  c = mix(c, joint * (1.0 + 0.10 * tiny), under * 0.85);
  float stAll = 0.0;
  for (int k = 0; k < 2; k++) {
    float mn = float(k);
    vec2 sz = mn > 0.5 ? vec2(10.6, 8.4) : vec2(6.4, 5.2);
    HP vec2 cw; vec4 id;
    HP vec2 q = (p + vec2(N(p, 14.0, 22.0), N(p, 14.0, 23.0)) * 1.6);
    q = vec2(q.x * 0.924 + q.y * 0.383, q.y * 0.924 - q.x * 0.383) / sz;
    vec3 bd = cells(q, 0.80, 24.0 + 20.0 * mn, cw, id);
    HP vec2 cp = cw * sz; cp = vec2(cp.x * 0.924 - cp.y * 0.383, cp.y * 0.924 + cp.x * 0.383);
    vec4 at = Texel(fa, (cp - box.xy) * box.zw);
    float pd = at.a * 28.0 - 14.0;
    float here = pd + (id.x - 0.5) * 5.0 < 0.5 ? 1.0 : (pd < 9.0 && id.y < 0.20 ? 1.0 : 0.0);
    if (id.z > (mn > 0.5 ? 0.96 : 0.90) && pd > -11.0) here = 0.0;                 // (some are gone)
    if ((mn > 0.5) != (at.g > 0.5)) here = 0.0;
    float un = min(sz.x, sz.y);
    float e = bd.z * un + 0.22 * fine + 0.16 * tiny;                              // (units from the joint)
    float jw = (0.28 + 0.32 * id.w * id.w + 0.25 * smoothstep(-6.0, 2.0, pd)) * (0.8 + 0.3 * mn);
    float st = smoothstep(jw, jw + 0.42, e) * here;
    float tilt = dot(bd.xy, vec2(-0.55, -0.83));
    float mid0 = smoothstep(-3.0, -9.0, pd);                                      // (the middle, where all feet go)
    vec3 sc = mix(cStone, cStone2, smoothstep(0.35, 0.95, id.y)) * (0.86 + 0.20 * id.w);
    sc *= mix(vec3(1.02, 1.0, 0.95), vec3(0.93, 0.97, 1.0), smoothstep(0.55, 0.85, id.x + 0.5 * mid));  // (another quarry)
    sc = mix(sc, cStone * vec3(1.13, 1.12, 1.08), mn * mid0 * (0.45 + 0.25 * sm));
    sc *= mn > 0.5 ? 1.0 : 0.93;
    sc *= 1.0 + 0.07 * sm + 0.055 * fine + 0.035 * tiny + 0.035 * N(p, 6.0, 25.0 + floor(id.w * 5.0));
    sc *= 1.0 + 0.15 * tilt * (1.0 - smoothstep(jw + 0.2, jw + 1.5, e)) - 0.05 * (1.0 - smoothstep(jw, jw + 2.2, e));
    float ck = abs(dot(p - cp, vec2(cos(id.x * TAU), sin(id.x * TAU))) + 0.9 * N(p, 3.0, 26.0));
    sc *= 1.0 - 0.30 * (1.0 - smoothstep(0.08, 0.30, ck)) * step(mn > 0.5 ? 0.80 : 0.68, id.z);
    float shady = 1.0 - smoothstep(0.2, 0.75, rk);
    float mo = smoothstep(0.25, 0.65, N(p, 8.0, 27.0) + 0.5 * fine + 0.55 * shady + 0.25 * smoothstep(-5.0, 1.0, pd) - 0.35 * mn * mid0);
    sc = mix(sc, cMoss * 1.05, mo * (0.40 + 0.25 * shady) * (1.0 - smoothstep(1.0, 3.6, e)));
    sc = mix(sc, mix(cEarth, cSand, 0.4), (0.30 * smoothstep(0.05, 0.6, N(p, 17.0, 28.0) + 0.3 * fine) + 0.25 * smoothstep(-5.0, 2.0, pd)) * (1.0 - 0.6 * mn * mid0));
    c *= 1.0 - 0.30 * here * (1.0 - smoothstep(0.0, 0.8, abs(e - jw)));
    c = mix(c, sc, st);
    stAll = max(stAll, st);
  }
  float st = stAll;
  // a few boards where the stone gave way
  for (int i = 0; i < 8; i++) if (plankS[i].x > 0.0) {
    vec2 d = p - planks[i].xy; d = vec2(d.x * planks[i].z + d.y * planks[i].w, d.y * planks[i].z - d.x * planks[i].w);
    float b = d.x / 3.1, bi = floor(b), bx = (b - bi) * 3.1; vec4 r = R(vec2(bi, float(i)), 41.0);
    float hl = plankS[i].y * (0.86 + 0.14 * r.x) + (r.y - 0.5) * 1.6;
    float inside = step(abs(d.x), plankS[i].x) * smoothstep(0.0, 0.25, hl - abs(d.y));
    c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 1.2, max(abs(d.x) - plankS[i].x, abs(d.y) - hl)));
    vec3 wd = vec3(0.50, 0.39, 0.27) * (0.85 + 0.30 * r.z + 0.10 * gn(vec2(d.x * 2.2, d.y * 0.22) + 90.0 + r.x * 50.0, vec2(0.0), 42.0));
    wd *= 1.0 - 0.6 * (1.0 - smoothstep(0.05, 0.35, min(bx, 3.1 - bx)));
    wd *= 1.0 - 0.7 * (1.0 - smoothstep(0.18, 0.34, length(vec2(bx - 1.55, abs(d.y) - hl + 1.2))));
    c = mix(c, wd, inside);
  }
  // the FOOT of the rock and of a step: shadow, damp, moss
  float ft = 1.0 - smoothstep(0.0, 0.62, rk + 0.05 * sm), fu = 1.0 - smoothstep(0.0, 6.0, up);
  float dry = smoothstep(0.5, 1.6, h); // (the slope into the lake: wet sand, nothing grows)
  fu *= dry;
  float ms = smoothstep(0.30, 0.75, max(ft, 0.85 * fu) + 0.40 * sm + 0.22 * fine + 0.3 * wet) * (1.0 - 0.75 * st);
  c = mix(c, cMoss * (0.92 + 0.22 * bl + 0.12 * tiny), ms * 0.72);
  c *= 1.0 - 0.20 * ft * ft;
  float sh = 1.0 - smoothstep(0.0, 4.5, Texel(fa, uv).r * 14.0); c *= 1.0 - 0.42 * sh * sh * dry;
  // WET: dark earth, puddles that hold the sky
  float wt = smoothstep(0.15, 0.75, wet + 0.25 * sm + 0.15 * mid);
  c = mix(c, c * mix(cDamp * 1.35, vec3(0.70), st), wt * 0.75);
  float pu = smoothstep(0.42, 0.52, wet * 0.62 + 0.40 * N(p, 13.0, 29.0) + 0.10 * sm - 0.28 * st);
  float pr = smoothstep(0.32, 0.45, wet * 0.62 + 0.40 * N(p, 13.0, 29.0) + 0.10 * sm - 0.28 * st);
  c *= 1.0 - 0.22 * pr * (1.0 - pu);
  c = mix(c, mix(vec3(0.30, 0.38, 0.42), vec3(0.62, 0.74, 0.80), smoothstep(-0.5, 0.6, N(p + vec2(3.0, 40.0), 12.0, 30.0))), pu * 0.82);
  c *= 1.0 + 0.09 * big + 0.05 * N(p, 160.0, 31.0);
  return c;
}
vec4 effect(vec4 col, Image t, vec2 u, vec2 s) {
  vec3 c = col.r < 0.25 ? ground(wp) : (col.r < 0.75 ? bed(wp) : wall(wp));
  vec4 g = R(floor(wp * 4.0), 50.0);
  c *= 1.0 + 0.035 * (g.x - 0.5);
  return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]
M.VERT, M.FRAG = VERT, FRAG

local function lowPreset() local ok, l = pcall(function() return require("src.colosseum.plus.road.RoadVista").low() end); return ok and l or false end

-- FOOTPRINTS in the sand along `steps` (lines): pressed-in pairs, faint at both ends of a way
function M.printList(pt)
  local out = {}
  for n, P in ipairs(pt.steps or {}) do
    local total, s = 0, 0
    for k = 1, #P - 1 do total = total + sqrt((P[k + 1][1] - P[k][1]) ^ 2 + (P[k + 1][2] - P[k][2]) ^ 2) end
    local nextAt, side = 2, 1
    for k = 1, #P - 1 do
      local a, b = P[k], P[k + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = max(1e-6, sqrt(dx * dx + dz * dz))
      while nextAt <= s + l do
        local t = (nextAt - s) / l
        local j = sin(nextAt * 1.7 + n) * 0.35
        out[#out + 1] = { a[1] + dx * t - dz / l * (1.25 * side + j), a[2] + dz * t + dx / l * (1.25 * side + j), math.atan2(dz, dx) + 0.12 * side, min(1, min(nextAt, total - nextAt) / 14 + 0.15) }
        side = -side; nextAt = nextAt + 4.6 + j
      end
      s = s + l
    end
  end
  return out
end
function M.prints(A, pt)
  local g = love.graphics
  local e = M.PAD / A.px
  local at = {}
  for n, bl in ipairs(A.list) do if bl[1] == "ground" then at[bl[2] / M.B .. "," .. bl[3] / M.B] = n - 1 end end
  for _, p in ipairs(M.printList(pt)) do
    local bx, bz = floor(p[1] / M.B), floor(p[2] / M.B)
    for i = -1, 1 do for j = -1, 1 do
      local n = at[(bx + i) .. "," .. (bz + j)]
      local x, z = p[1] - (bx + i) * M.B, p[2] - (bz + j) * M.B
      if n and x > -e - 2 and z > -e - 2 and x < M.B + e + 2 and z < M.B + e + 2 then
        local cx, cz = n % A.cols * A.cell, floor(n / A.cols) * A.cell
        g.setScissor(cx, cz, A.cell, A.cell)
        g.push(); g.translate(cx + M.PAD + x * A.px, cz + M.PAD + z * A.px); g.rotate(p[3]); g.scale(A.px, A.px)
        g.setColor(1, 0.95, 0.80, 0.20 * p[4]); g.ellipse("fill", 0.18, 0.18, 1.45, 0.78, 14)
        g.setColor(0.36, 0.27, 0.17, 0.34 * p[4]); g.ellipse("fill", 0.35, 0, 0.92, 0.58, 14); g.ellipse("fill", -0.95, 0, 0.45, 0.42, 10)
        g.pop()
      end
    end end
  end
  g.setScissor(); g.setColor(1, 1, 1, 1)
end

function M.bake(A, F, def, pt)
  local g = love.graphics
  local trash = {}
  local function own(o) trash[#trash + 1] = o; return o end
  g.push("all"); g.reset()
  local ok, res = pcall(function()
    if not M.shader then M.shader = g.newShader(VERT .. "\n", FRAG) end
    local sh = M.shader
    local function b(x) return max(0, min(1, x)) end
    local da, db = own(love.image.newImageData(F.nx, F.nz)), own(love.image.newImageData(F.nx, F.nz))
    for j = 0, F.nz - 1 do for i = 0, F.nx - 1 do
      local k = j * F.nx + i + 1
      da:setPixel(i, j, b(F.up[k] / 14), b(F.main[k]), b((F.trail[k] + 14) / 28), b((F.path[k] + 14) / 28))
      db:setPixel(i, j, b(F.grass[k]), b(F.wet[k]), b(F.rock[k]), b(F.h[k] / 80))
    end end
    local rd = own(love.image.newImageData(256, 256))
    local rng = love.math.newRandomGenerator(4711 + (pt.seed or 0))
    rd:mapPixel(function() return rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255 end)
    local ia, ib, ir = own(g.newImage(da)), own(g.newImage(db)), own(g.newImage(rd))
    ia:setFilter("linear", "linear"); ib:setFilter("linear", "linear"); ir:setFilter("nearest", "nearest"); ir:setWrap("repeat", "repeat")
    local function send(k, ...) if sh:hasUniform(k) then sh:send(k, ...) end end
    send("rnd", ir); send("fa", ia); send("fb", ib)
    -- (a texel's middle is the grid point)
    send("box", { def.x0 - M.G / 2, def.z0 - M.G / 2, 1 / (F.nx * M.G), 1 / (F.nz * M.G) })
    send("shoreH", pt.shoreH or -9)
    for k, v in pairs(M.LOOK) do local c = (pt.look and pt.look[k]) or v; send("c" .. k:sub(1, 1):upper() .. k:sub(2), c) end
    local P, S = {}, {}
    for i = 1, 8 do local p = pt.planks and pt.planks[i]; P[i] = p and { p[1], p[2], cos(math.rad(p[3])), sin(math.rad(p[3])) } or { 0, 0, 1, 0 }; S[i] = p and { p[4] / 2, p[5] / 2, 0, 0 } or { 0, 0, 0, 0 } end
    send("planks", unpack(P)); send("plankS", unpack(S))
    local out = own(g.newCanvas(A.w, A.h, { dpiscale = 1 }))
    local q = {}
    local e = M.PAD / A.px
    for n, bl in ipairs(A.list) do
      local cx, cz = (n - 1) % A.cols * A.cell, floor((n - 1) / A.cols) * A.cell
      local m = bl[1] == "ground" and 0 or bl[1] == "bed" and 0.5 or 1
      local x0, z0, x1, z1 = bl[2] - e, bl[3] - e, bl[2] - e + A.cell / A.px, bl[3] - e + A.cell / A.px
      if m > 0 then x0, x1 = x0 + 64, x1 + 64; if m == 0.5 then z0, z1 = z0 + 64, z1 + 64 end end
      local a, bq, c, d = { cx, cz, x0, z0, m, 0, 0, 1 }, { cx + A.cell, cz, x1, z0, m, 0, 0, 1 }, { cx + A.cell, cz + A.cell, x1, z1, m, 0, 0, 1 }, { cx, cz + A.cell, x0, z1, m, 0, 0, 1 }
      for _, w in ipairs({ a, bq, c, a, c, d }) do q[#q + 1] = w end
    end
    local mesh = own(g.newMesh(q, "triangles", "static"))
    g.setCanvas(out); g.clear(0.5, 0.45, 0.4, 1); g.setShader(sh); g.setColor(1, 1, 1, 1); g.draw(mesh); g.setShader(); M.prints(A, pt); g.setCanvas()
    local im, n = require("src.colosseum.plus.ground.TexPack").pack(out) -- (an image, not the canvas: it outlives a phone's lost context; islesground: packed, an eighth of the memory)
    M.stats.bytes = n
    return im
  end)
  g.pop()
  for i = #trash, 1, -1 do pcall(trash[i].release, trash[i]) end
  if not ok then error(res, 0) end
  return res
end

-- the room's rock came as one part a stretch of cliff, each a draw of its own: the same kind in the same picture is one part
-- (they stand beside each other, none lies on another). The caps lie over one another in places: they keep their order
M.JOIN = { ocean_rock = true, ocean_rock_top = true, ocean_lip = true, ocean_boulders = true }
function M.merge(parts)
  local out, at = {}, {}
  for _, p in ipairs(parts) do
    local s = tostring(p.surface or "")
    local q
    if M.JOIN[s] and p.verts and not p.translucent and not p.zRank then
      local k = s .. "|" .. tostring(p.tex) .. "|" .. tostring(p.wrap) .. "|" .. tostring(p.cull) .. "|" .. tostring(p.twoSided)
      q = at[k]
      if not q then q = {}; for a, b in pairs(p) do q[a] = b end; q.verts = {}; at[k] = q; out[#out + 1] = q end
      local v, n, w = q.verts, #q.verts, p.verts
      for i = 1, #w do v[n + i] = w[i] end
    elseif not (M.JOIN[s] and p.verts and #p.verts == 0) then out[#out + 1] = p end
  end
  return out
end

-- ---- into the room ----------------------------------------------------------------------------------------------------
-- HmGround.dressParts: around the dress. before() keeps the old floor from being built; extend() lays the painted one
function M.wants(def, room)
  local pt = M.ON and def and def.paint
  local oc = room and room.ocean
  if type(pt) ~= "table" or not (oc and oc.shape) or not def.dress then return nil end
  return pt, oc
end
function M.extend(f, def, parts)
  if M.ON and def and type(def.paint) == "table" and def.paint.kind == "shore" then return require("src.colosseum.plus.ground.ShorePaint").extend(f, def, parts) end -- islesground: sandy places (a relief, or an island's tiers)
  local pr = f and f.rec and f.rec.plusRoom
  local pt, oc = M.wants(def, pr)
  local tc = f and f.texCache
  if not pt or not (tc and tc.images) then return parts end
  local t0 = love.timer.getTime()
  local ok, err = pcall(function()
    if not oc._grid then OS().build(pr) end
    local low = lowPreset()
    local v, A, F, tiers = M.mesh(def, oc, pt, low and M.PX_LOW or M.PX)
    local t1 = love.timer.getTime()
    A.close(min(4096, love.graphics.getSystemLimits().texturesize))
    M.setUv(v, A)
    local key = tostring(f.rec.name) .. "|" .. A.w .. "x" .. A.h
    local name = love.data.encode("string", "hex", love.data.hash("md5", "groundpaint|" .. key))
    local im = tc.images[name]
    if not im or M.fresh then
      im = M.bake(A, F, def, pt)
      im:setFilter("linear", "linear"); pcall(im.setMipmapFilter, im, "linear"); im:setWrap("clamp", "clamp")
      pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
      tc.images[name] = im
      tc.bytes = (tc.bytes or 0) + (M.stats.bytes or A.w * A.h * 4 * 4 / 3)
      M.stats.bakes = M.stats.bakes + 1
    end
    -- the old ground goes: every level face of the dress
    local out = {}
    local sh = oc.shape
    local LS = sh.ledge and sh.ledge.tex and require("src.colosseum.plus.hm.HmDress").resolve(f, sh.ledge.tex)
    for _, p in ipairs(parts) do
      local s = tostring(p.surface or "")
      if s == "ocean_rock" and LS and p.tex == LS.tex then s = "floor" end -- (the ledges' old rock: M.edges)
      if s == "floor" or s == "plate" or (def.wallH and def.wallH < 0 and (s == "wall" or s == "trim" or s == "band")) or (s:find("^polish_") and s ~= "polish_rock") then
        M.stats.dropped = (M.stats.dropped or 0) + 1
      else out[#out + 1] = p end
    end
    if pt.merge ~= false then out = M.merge(out) end
    table.insert(out, 1, { verts = v, tex = name, surface = "floor", painted = true })
    M.last = { w = A.w, h = A.h, blocks = #A.list, tris = #v / 36, px = A.px, cpu = (t1 - t0) * 1000, ms = (love.timer.getTime() - t0) * 1000 }
    parts = out
  end)
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  if not ok then M.stats.fails = M.stats.fails + 1; M.lastError = tostring(err) end
  pcall(function() local l = M.last or {}; require("src.core.Logger").info("mereground: %s %s %dx%d %d blocks %d tris %.2f px/u cpu %.0f ms all %.0f ms parts %d", tostring(f.rec.name), ok and "ok" or ("FAILED " .. tostring(err)), l.w or 0, l.h or 0, l.blocks or 0, l.tris or 0, l.px or 0, l.cpu or 0, l.ms or 0, #parts) end)
  return parts
end

return M
