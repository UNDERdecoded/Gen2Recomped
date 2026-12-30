-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-ZFIGHT-2 (tag "-- cpzf2"): FLAT FACES IN ONE PLANE SET APART (pure Lua).
--
-- Depth ranks (plus/zfight/ZBias) put one LAYER over another; two faces inside one layer that lie in one plane still tie and
-- flash (a hall's bands crossing at a corner, plates in one wall, paving laid over paving, terraces with one top). Nearly all of
-- them (4,900 of 5,300 found) are the flat sides of boxes, so this looks only at faces square to an axis: in each plane the bigger
-- face stays, a smaller one that lies on it comes out M.STEP u (the next one over that a step more). Faces of DIFFERENT layers
-- too, the later layer on top: a rank is a pull in depth-buffer steps, next to nothing right in front of the camera, where faces
-- seen along their length still flashed (gym8_arena's plates on its bands, desert_ruin's meander). The floor itself never moves.
-- Runs once when a room's dressed parts are built (hm/HmGround.dressParts), 4 - 60 ms on the PC; drawing only, the collision never
-- sees it; run twice it finds nothing.

local M = {}
M.ON = true
M.STEP = 0.03     -- u: about 10 depth steps at 300 u from the eye, under a pixel from anywhere
M.EPS = 0.02      -- planes closer than this fight
M.MIN = 0.05      -- u of overlap both ways
M.CELL = 32
M.LEVELS = 6
M.SKIP = { ocean_tops = true } -- fine grids of one sheet: they never lie on themselves (135,000 triangles in Tidewrack's)
M.BASE = { floor = true } -- never moved, only lain on (Wes walks on it)
M.stats = { rooms = 0, faces = 0, moved = 0 }

local floor, min, max, abs = math.floor, math.min, math.max, math.abs

-- one part's faces: runs of up to two triangles in one plane (a quad as the builders write it)
local function faces(v, list, rank, base)
  local n = #v
  local i = 1
  while i + 35 <= n do
    local ax, s
    if abs(v[i + 9]) > 0.99999 then ax, s = 0, v[i + 9]
    elseif abs(v[i + 10]) > 0.99999 then ax, s = 1, v[i + 10]
    elseif abs(v[i + 11]) > 0.99999 then ax, s = 2, v[i + 11] end
    local step = 36
    if ax then
      local d = v[i + ax]
      if abs(v[i + 12 + ax] - d) < 1e-4 and abs(v[i + 24 + ax] - d) < 1e-4 then
        if i + 71 <= n and v[i + 45 + ax] == v[i + 9 + ax] and abs(v[i + 36 + ax] - d) < 1e-4 and abs(v[i + 48 + ax] - d) < 1e-4
          and abs(v[i + 60 + ax] - d) < 1e-4 then step = 72 end
        local a, b = (ax + 1) % 3, (ax + 2) % 3
        local a0, a1, b0, b1 = 1e30, -1e30, 1e30, -1e30
        for k = i, i + step - 12, 12 do
          local p, q = v[k + a], v[k + b]
          if p < a0 then a0 = p end; if p > a1 then a1 = p end; if q < b0 then b0 = q end; if q > b1 then b1 = q end
        end
        local fill = 0 -- (twice the triangles' area against the box)
        for k = i, i + step - 36, 36 do
          fill = fill + abs((v[k + 12 + a] - v[k + a]) * (v[k + 24 + b] - v[k + b]) - (v[k + 12 + b] - v[k + b]) * (v[k + 24 + a] - v[k + a]))
        end
        local rect = step == 72 and abs(fill - 2 * (a1 - a0) * (b1 - b0)) < 0.01 * fill
        if step == 72 and not rect then -- two triangles that are no box side: one at a time
          step = 36; a0, a1, b0, b1 = 1e30, -1e30, 1e30, -1e30
          for k = i, i + 24, 12 do
            local p, q = v[k + a], v[k + b]
            if p < a0 then a0 = p end; if p > a1 then a1 = p end; if q < b0 then b0 = q end; if q > b1 then b1 = q end
          end
        end
        if a1 - a0 > M.MIN and b1 - b0 > M.MIN then
          s = s > 0 and 1 or -1
          list[#list + 1] = { v = v, i = i, rect = rect, n = step, ax = ax, s = s, d = d * s, a0 = a0, a1 = a1, b0 = b0, b1 = b1,
            area = (a1 - a0) * (b1 - b0), key = ax * 2 + (s > 0 and 1 or 0), rank = rank, base = base, ix = #list }
        end
      end
    end
    i = i + step
  end
end

-- two faces share a piece of their plane? (boxes first; a face that does not fill its box: its true corners, separating lines)
local function hull(f)
  if f.pts then return f.pts end
  local v, a, b = f.v, (f.ax + 1) % 3, (f.ax + 2) % 3
  local p = {}
  for k = f.i, f.i + 24, 12 do p[#p + 1] = v[k + a]; p[#p + 1] = v[k + b] end
  if (p[3] - p[1]) * (p[6] - p[2]) - (p[4] - p[2]) * (p[5] - p[1]) < 0 then p[3], p[4], p[5], p[6] = p[5], p[6], p[3], p[4] end
  f.pts = p
  return p
end
local function apart(p, q) -- a side of p with all of q outside (or no more than a hair inside)
  local n = #p
  for i = 1, n, 2 do
    local j = i + 2 > n and 1 or i + 2
    local ex, ey = p[j] - p[i], p[j + 1] - p[i + 1]
    local l = (ex * ex + ey * ey) ^ 0.5
    if l > 1e-6 then
      local out = true
      for k = 1, #q, 2 do if (ex * (q[k + 1] - p[i + 1]) - ey * (q[k] - p[i])) / l > M.MIN then out = false; break end end
      if out then return true end
    end
  end
  return false
end
local function corners(x) if x.rect then return { x.a0, x.b0, x.a1, x.b0, x.a1, x.b1, x.a0, x.b1 } end return hull(x) end
local function meet(o, f)
  if o.rect and f.rect then return true end
  local p, q = corners(o), corners(f)
  return not apart(p, q) and not apart(q, p)
end

-- who lies below: the floor, then the lower rank, then the bigger face, then the one built first
local function below(x, y)
  if x.rank ~= y.rank then return x.rank < y.rank end
  if x.base ~= y.base then return x.base or false end
  if x.area ~= y.area then return x.area > y.area end
  return x.ix < y.ix
end

-- parts = the dressed parts in build order -> how many faces were moved
function M.apply(parts)
  if not M.ON or type(parts) ~= "table" then return 0 end
  local ranks = require("src.colosseum.plus.zfight.ZBias").ranks(parts)
  local list = {}
  for k, p in ipairs(parts) do
    if not M.SKIP[p.surface or ""] and not p.translucent and type(p.verts) == "table" then faces(p.verts, list, ranks[k], M.BASE[p.surface or ""]) end
  end
  table.sort(list, below)
  local grids, moved = {}, 0
  local C, EPS, MIN = M.CELL, M.EPS, M.MIN
  for _, f in ipairs(list) do
    local g = grids[f.key]
    if not g then g = {}; grids[f.key] = g end
    local c0, c1, e0, e1 = floor(f.a0 / C), floor(f.a1 / C), floor(f.b0 / C), floor(f.b1 / C)
    local d = f.d
    for _ = 1, f.base and 0 or M.LEVELS do
      local top
      for x = c0, c1 do for y = e0, e1 do
        local cell = g[x * 65536 + y]
        if cell then
          for k = 1, #cell do
            local o = cell[k]
            if abs(o.at - d) < EPS and min(o.a1, f.a1) - max(o.a0, f.a0) > MIN and min(o.b1, f.b1) - max(o.b0, f.b0) > MIN
              and (not top or o.at > top) and meet(o, f) then top = o.at end
          end
        end
      end end
      if not top then break end
      d = top + M.STEP
    end
    f.at = d
    if d ~= f.d then
      moved = moved + 1
      for k = f.i + f.ax, f.i + f.n - 12 + f.ax, 12 do f.v[k] = d * f.s end
    end
    for x = c0, c1 do for y = e0, e1 do
      local k = x * 65536 + y
      local cell = g[k]
      if not cell then cell = {}; g[k] = cell end
      cell[#cell + 1] = f
    end end
  end
  M.stats.rooms, M.stats.faces, M.stats.moved = M.stats.rooms + 1, M.stats.faces + #list, M.stats.moved + moved
  return moved
end

return M
