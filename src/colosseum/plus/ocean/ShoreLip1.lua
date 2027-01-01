-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- water2 (2026-12-31; user: "some of the lips of land where they meet the water have weird textures going up onto the land, polish that"):
-- THE SHORE of the lake rooms (plus/ocean's tiers). A low step of land (up to M.RISE u) that borders water was a rock face standing 2 u proud
-- of the land behind it: black lines from above, stacked dark layers from the front. It is a SAND SLOPE now: the land's own picture runs on
-- over the edge and down under the water, dark and wet up to the highest tide, dry over it. Pure: ocean/OceanRock hands in the run and the
-- picture and gets the vertices (12 floats each, as LightCave's).
local M = {}
M.OFF = false
M.RISE = 8
M.stats = { slopes = 0, verts = 0 }
local min, max, floor = math.min, math.max, math.floor

local function inPoly(P, x, z)
  local c, j = false, #P
  for i = 1, #P do
    local a, b = P[i], P[j]
    if (a[2] > z) ~= (b[2] > z) and x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1] then c = not c end
    j = i
  end
  return c
end
-- pure: is (x, z) over the room's lake (the water obstacles its `ocean.lake` draws, and its sheets)?
function M.wetFn(room)
  local lk = room and room.ocean and room.ocean.lake
  local L = {}
  if lk then
    local want = {}
    for _, id in ipairs(lk.water or {}) do want[id] = true end
    for _, o in ipairs(room.obstacles or {}) do if o.kind == "water" and want[o.id] then L[#L + 1] = o end end
    for _, s in ipairs(lk.sheets or {}) do L[#L + 1] = { poly = s.poly or s } end
  end
  return function(x, z)
    for _, o in ipairs(L) do
      if o.poly then
        if inPoly(o.poly, x, z) then
          local hole = false
          for _, h in ipairs(o.holes or {}) do if inPoly(h, x, z) then hole = true; break end end
          if not hole then return true end
        end
      elseif (x - (o.x or 0)) ^ 2 + (z - (o.z or 0)) ^ 2 < (o.r or 24) ^ 2 then return true end
    end
    return false
  end
end
-- pure: the lowest and the highest water of the room
function M.levels(oc)
  local lk = oc and oc.lake or {}
  local amp = oc and oc.tide and (oc.tide.amp or 2.5) or 0
  local y = lk.y or 0.5
  return max(lk.minY or 0.4, y - amp), max(lk.minY or 0.4, y + amp), max(lk.minY or 0.4, y)
end
-- pure: a run (OceanShape's ledge: points, its outside on the left) cut where the water begins and ends -> { { wet = bool, pts } }
function M.split(pts, wet, off)
  local out, cur = {}, nil
  local n = #pts
  local W = {}
  for i = 1, n - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = math.sqrt(dx * dx + dz * dz)
    W[i] = l <= 0 and W[i - 1] or false
    if l > 0 then for _, o in ipairs(type(off) == "table" and off or { off }) do if wet((a[1] + b[1]) / 2 + dz / l * o, (a[2] + b[2]) / 2 - dx / l * o) then W[i] = true; break end end end
  end
  for i = 1, n - 1 do -- (one short piece between two of the other kind goes with them)
    if W[i - 1] ~= nil and W[i + 1] ~= nil and W[i - 1] == W[i + 1] then W[i] = W[i - 1] end
    if not cur or cur.wet ~= W[i] then cur = { wet = W[i], pts = { pts[i] } }; out[#out + 1] = cur end
    cur.pts[#cur.pts + 1] = pts[i + 1]
  end
  return out
end
-- pure: how far out of the edge the slope of a step `rise` high runs, and the height at a share s of it (0 the edge .. 1 the foot)
function M.width(rise, stone) if stone then return 2 + rise * 0.8 end return 2.5 + rise * 1.9 end -- (stone: a paved shore's strip of wet sand, not a beach)
function M.fall(s) return s * s * (3 - 2 * s) end
-- pure: how far out the waterline lies for a step from h down to base with the water at wl (0: the water stands over the step)
function M.waterAt(h, base, wl, pad, stone)
  if wl >= h then return 0 end
  local rise = h - base
  if rise <= 0 or wl <= base then return M.width(max(0, rise), stone) + (pad or 0) end
  local lo, hi = 0, 1
  for _ = 1, 20 do local m = (lo + hi) / 2; if h - rise * M.fall(m) > wl then lo = m else hi = m end end
  return lo * M.width(rise, stone) + (pad or 0)
end

-- the true edge of the land (every cell higher than the water at its middle height, rock too) as the drawn tiers have it: smoothed loops ->
-- { { x0, z0, x1, z1 } ... }. The lake's own outline lies up to a cell or two off it: the water must know the shore that is drawn
function M.class(oc, y) -- how many of the room's heights the water at y covers (the shore is worked out anew when a tide takes one)
  local g = oc and oc._grid
  if not (g and g.H) then return 0 end
  local L = g._heights
  if not L then
    local seen = {}; L = {}
    for i = 1, g.nx do for j = 1, g.nz do local v = g.H[i] and g.H[i][j]; if v and not seen[v] then seen[v] = true; L[#L + 1] = v end end end
    g._heights = L
  end
  local n = 0
  for _, v in ipairs(L) do if v <= y then n = n + 1 end end
  return n
end
function M.landEdges(oc, y)
  local g = oc and oc._grid
  if not (g and g.H) then return nil end
  local Shape = require("src.colosseum.plus.ocean.OceanShape")
  local _, _, mid = M.levels(oc)
  mid = y or mid
  local H = g.H
  local E = {}
  for _, lp in ipairs(Shape.loops(g, function(i, j)
    if i < 1 or j < 1 or i > g.nx or j > g.nz then return false end
    local v = H[i] and H[i][j]
    return v == nil or v > mid
  end)) do
    local sm = Shape.simplify(Shape.smoothLoop(lp, oc.shape), 0.7) -- (a phone bakes this too: no more edges than show)
    for k = 1, #sm - 1 do E[#E + 1] = { sm[k][1], sm[k][2], sm[k + 1][1], sm[k + 1][2] } end
  end
  return #E > 0 and E or nil
end

local ROWS = { 0, 0.16, 0.34, 0.5, 0.66, 0.82, 1 }
-- o = { h, base, hi (highest water), rect, tile, pad (the edge lies this far out), inner (how far the strip runs in over the land), y (height of the land's top) }
function M.verts(pts, o)
  local LC = require("src.colosseum.plus.light.LightCave")
  local S = LC.sample(pts, 6)
  local v = {}
  if #S < 2 then return v end
  local rise = o.h - o.base
  local wd = M.width(rise, o.stone)
  local pad, inner, tile = o.pad or 0, o.inner or 4, o.tile or 48
  local top = (o.y or o.h) + 0.03
  local function shade(x, z, y, k)
    local c = 222 + LC.vnoise(x / 50, z / 50, 3) * 18
    local w = 1 - max(0, min(1, (y - (o.hi + 0.5) - LC.vnoise(x / 9, z / 9, 7) * 0.8) / 1.8)) -- (a ragged tide line)
    if k == 0 then w = 0 end
    return c * (1 - 0.27 * w), c * (1 - 0.29 * w), c * (1 - 0.32 * w)
  end
  local P = {}
  for i, sm in ipairs(S) do
    local row = {}
    local function at(out, y, k)
      local x, z = sm[1] + sm[3] * out, sm[2] + sm[4] * out
      local r, g, b = shade(x, z, y, k)
      row[#row + 1] = { x, y, z, r, g, b }
    end
    at(-inner, top, 0)
    local ragged = 0.85 + 0.3 * LC.vnoise(sm[1] / 17, sm[2] / 17, 11)
    for k, s in ipairs(ROWS) do at(pad + s * wd * ragged, k == 1 and top or o.h + 0.03 - (rise + 0.4) * M.fall(s), k == 1 and 0 or 1) end
    P[i] = row
  end
  -- the picture lies on the land by its place in the world, one tile per piece (an atlas picture cannot repeat)
  local function clip(poly, ax, val, up)
    local out, n = {}, #poly
    for i = 1, n do
      local a, b = poly[i], poly[i % n + 1]
      local ia, ib = (up and a[ax] >= val) or (not up and a[ax] <= val), (up and b[ax] >= val) or (not up and b[ax] <= val)
      if ia then out[#out + 1] = a end
      if ia ~= ib then local t = (val - a[ax]) / (b[ax] - a[ax]); local q = {}; for c = 1, 6 do q[c] = a[c] + (b[c] - a[c]) * t end; out[#out + 1] = q end
    end
    return out
  end
  local nx, ny, nz
  local function put(q)
    local u, w = LC.uvOf(o.rect, q[1] / tile, q[3] / tile)
    local n = #v
    v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = q[1], q[2], q[3], u, w
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = floor(q[4]), floor(q[5]), floor(q[6]), 255
    v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
  end
  local function tri(a, b, c)
    local ax, ay, az, bx, by, bz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
    nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local l = math.sqrt(nx * nx + ny * ny + nz * nz)
    if l < 1e-6 then return end
    if ny < 0 then l = -l end
    nx, ny, nz = nx / l * 0.5, ny / l, nz / l * 0.5 -- (softer than the true slope: lit like the land it belongs to)
    local T = { a, b, c }
    local x0, x1, z0, z1 = min(a[1], b[1], c[1]), max(a[1], b[1], c[1]), min(a[3], b[3], c[3]), max(a[3], b[3], c[3])
    for ci = floor(x0 / tile), floor(x1 / tile) do for cj = floor(z0 / tile), floor(z1 / tile) do
      local p = clip(clip(clip(clip(T, 1, ci * tile, true), 1, (ci + 1) * tile, false), 3, cj * tile, true), 3, (cj + 1) * tile, false)
      for k = 2, #p - 1 do put(p[1]); put(p[k]); put(p[k + 1]) end
    end end
  end
  for i = 1, #P - 1 do for k = 1, #P[i] - 1 do
    local a, b, c, d = P[i][k], P[i + 1][k], P[i + 1][k + 1], P[i][k + 1]
    tri(a, b, c); tri(a, c, d)
  end end
  M.stats.slopes, M.stats.verts = M.stats.slopes + 1, M.stats.verts + #v / 12
  return v
end

return M
