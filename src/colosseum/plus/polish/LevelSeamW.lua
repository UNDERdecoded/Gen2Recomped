-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH-WRAP round 1 (polishwrap1, 2026-12-22): SEAM-FREE raised levels (POLISH B's leftover: "thin dark seam
-- lines across choir_heart's / choir_cave's tier floors"). An ocean room's tiers (plus/ocean/OceanShape) are many level
-- boxes { x0, z0, x1, z1, h } on an 8 u grid; hm/HmDress drew each as its own box: four sides + a top whose floor tiles
-- start at the BOX's corner. Where two boxes of one tier meet, the tiles jumped (a line across the floor), the shared
-- sides stood under the tops (zfight1 lifts an overlapping top 0.1 u, so a side showed as a dark sliver at its edge).
-- A ground with `seamFree = true` draws its levels here instead (one tagged line in HmDress.build):
--   * tops: the floor picture tiled from WORLD tile lines (x / tile, z / tile) - one continuous floor over a tier;
--     a top under a higher level's top is not drawn;
--   * sides: only the parts of each box's side no other level as high or higher covers (the tier's outline).
-- Collision is untouched (ground.levels stays the data). Pure Lua over HmDress's buffers (tests call M.plan).

local M = {}
M.stats = { builds = 0, tops = 0, sides = 0 }

local min, max, floor = math.min, math.max, math.floor

local function norm(l)
  local x0, z0, x1, z1, h = l[1], l[2], l[3], l[4], l[5] or 30
  if x0 > x1 then x0, x1 = x1, x0 end
  if z0 > z1 then z0, z1 = z1, z0 end
  return { x0, z0, x1, z1, h }
end

-- subtract intervals: [a0, a1] minus the list -> the parts left
local function minus(a0, a1, cuts)
  local parts = { { a0, a1 } }
  for _, c in ipairs(cuts) do
    local nx = {}
    for _, p in ipairs(parts) do
      if c[2] <= p[1] + 1e-6 or c[1] >= p[2] - 1e-6 then nx[#nx + 1] = p
      else
        if c[1] > p[1] + 1e-6 then nx[#nx + 1] = { p[1], c[1] } end
        if c[2] < p[2] - 1e-6 then nx[#nx + 1] = { c[2], p[2] } end
      end
    end
    parts = nx
  end
  return parts
end

-- the plan (pure): { tops = { { x0, z0, x1, z1, h } }, sides = { { kind = "x"|"z", at, a0, a1, h, out } } }
-- a side { kind = "z", at = z, a0..a1 along x, out = -1 (faces -z) | 1 } / { kind = "x", at = x, a0..a1 along z }
function M.plan(levels)
  local L = {}
  for _, l in ipairs(levels or {}) do L[#L + 1] = norm(l) end
  local tops, sides = {}, {}
  for i, a in ipairs(L) do
    -- the top: skipped when one higher level covers it whole
    local hidden = false
    for j, b in ipairs(L) do
      if j ~= i and b[5] > a[5] + 1e-6 and b[1] <= a[1] + 1e-6 and b[3] >= a[3] - 1e-6 and b[2] <= a[2] + 1e-6 and b[4] >= a[4] - 1e-6 then hidden = true; break end
    end
    if not hidden then tops[#tops + 1] = a end
    -- the four sides: the part no level as high (or higher) lies against / over
    local defs = {
      { "z", a[2], a[1], a[3], -1 }, { "z", a[4], a[1], a[3], 1 },
      { "x", a[1], a[2], a[4], -1 }, { "x", a[3], a[2], a[4], 1 },
    }
    for _, d in ipairs(defs) do
      local cuts = {}
      for j, b in ipairs(L) do
        if j ~= i and b[5] >= a[5] - 1e-6 then
          if d[1] == "z" then
            -- b covers the line z = at just outside the side (or straddles it)
            local zin = d[5] < 0 and (b[2] < d[2] - 1e-6 and b[4] >= d[2] - 1e-6) or (d[5] > 0 and b[4] > d[2] + 1e-6 and b[2] <= d[2] + 1e-6)
            if zin then cuts[#cuts + 1] = { max(d[3], b[1]), min(d[4], b[3]) } end
          else
            local xin = d[5] < 0 and (b[1] < d[2] - 1e-6 and b[3] >= d[2] - 1e-6) or (d[5] > 0 and b[3] > d[2] + 1e-6 and b[1] <= d[2] + 1e-6)
            if xin then cuts[#cuts + 1] = { max(d[3], b[2]), min(d[4], b[4]) } end
          end
        end
      end
      for _, p in ipairs(minus(d[3], d[4], cuts)) do
        if p[2] - p[1] > 0.05 then sides[#sides + 1] = { kind = d[1], at = d[2], a0 = p[1], a1 = p[2], h = a[5], out = d[5] } end
      end
    end
  end
  return { tops = tops, sides = sides }
end

-- a top in world-aligned tiles: cut at every world tile line, each piece's uv from its world position
local function top(B, x0, z0, x1, z1, y, st, c)
  local tu = st.tile
  local tv = st.tile / math.max(0.05, st.aspect or 1)
  local r = st.rect
  local v = B.v
  for i = floor(x0 / tu), floor((x1 - 1e-6) / tu) do
    local a0, a1 = max(x0, i * tu), min(x1, (i + 1) * tu)
    for j = floor(z0 / tv), floor((z1 - 1e-6) / tv) do
      local b0, b1 = max(z0, j * tv), min(z1, (j + 1) * tv)
      if a1 > a0 + 1e-6 and b1 > b0 + 1e-6 then
        local fa0, fa1 = (a0 - i * tu) / tu, (a1 - i * tu) / tu
        local fb0, fb1 = (b0 - j * tv) / tv, (b1 - j * tv) / tv
        local u0, u1 = r[1] + (r[2] - r[1]) * fa0, r[1] + (r[2] - r[1]) * fa1
        local v0, v1 = r[4] - (r[4] - r[3]) * fb0, r[4] - (r[4] - r[3]) * fb1
        local pts = { { a0, b0, u0, v0 }, { a1, b0, u1, v0 }, { a1, b1, u1, v1 }, { a0, b1, u0, v1 } }
        for _, k in ipairs({ 1, 2, 3, 1, 3, 4 }) do
          local p, nn = pts[k], B.n
          v[nn + 1], v[nn + 2], v[nn + 3] = p[1], y, p[2]
          v[nn + 4], v[nn + 5] = p[3], p[4]
          v[nn + 6], v[nn + 7], v[nn + 8], v[nn + 9] = c[1], c[2], c[3], 255
          v[nn + 10], v[nn + 11], v[nn + 12] = 0, 1, 0
          B.n = nn + 12
        end
      end
    end
  end
end

-- draw (HmDress.build): D = the HmDress module (its M.face), bufs / S as HmDress's level loop passes them
function M.draw(D, bufs, S, levels)
  local P = M.plan(levels)
  local st = S.floor
  local TOPC = { 200, 200, 200 }
  local WHITE = { 236, 236, 236 }
  for _, t in ipairs(P.tops) do top(bufs.floor, t[1], t[2], t[3], t[4], t[5], st, TOPC) end
  local sw, sb = S.wall, S.band
  local function tileH(s) return s.tile / math.max(0.05, s.aspect or 1) end
  for _, sd in ipairs(P.sides) do
    local o, U, n, len
    len = sd.a1 - sd.a0
    if sd.kind == "z" then
      if sd.out < 0 then o, U, n = { sd.a0, 0, sd.at }, { 1, 0, 0 }, { 0, 0, -1 } else o, U, n = { sd.a1, 0, sd.at }, { -1, 0, 0 }, { 0, 0, 1 } end
    else
      if sd.out < 0 then o, U, n = { sd.at, 0, sd.a1 }, { 0, 0, -1 }, { -1, 0, 0 } else o, U, n = { sd.at, 0, sd.a0 }, { 0, 0, 1 }, { 1, 0, 0 } end
    end
    local c = (sd.kind == "x") and { 220, 220, 220 } or WHITE
    local bh = (bufs.band and sb and sb.h) and min(sb.h, sd.h) or 0
    if bh > 0 then D.face(bufs.band, o, U, { 0, 1, 0 }, len, bh, sb.tile, tileH(sb), sb.rect, n, c) end
    if sd.h - bh > 0.01 then D.face(bufs.wall, { o[1], bh, o[3] }, U, { 0, 1, 0 }, len, sd.h - bh, sw.tile, tileH(sw), sw.rect, n, c) end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tops, M.stats.sides = #P.tops, #P.sides
  return true
end

return M
