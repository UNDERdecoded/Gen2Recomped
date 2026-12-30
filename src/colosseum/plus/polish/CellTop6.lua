-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap6 (CPLUS-MAPS-6, 2026-12-29; user: "double check each map looks well fitting its theme ... polish add detail"): THE
-- NEIGHBOURING ROOMS. The halls' inner walls are blocks (ground.walls), some 70 - 170 u wide; the camera cut (PolishEdge) draws
-- such a block 12 u high, and seen from above that was one big flat dark slab either side of the way in. The disc's cut rooms show
-- wall THICKNESS there and the unlit room behind it. So a wide cut block is drawn as what it stands for: 5 u of wall round its edge
-- and, inside, a dark floor with a few stored cases on it (one piece each, batched with the room's own: render/Batch1).
--   * Only the drawing: ground.walls, the collision, the ways, the doors and the layout checks are what they were.
--   * No side is drawn where the block touches the room's own wall, the cut south wall or another opened block.
--   * M.ROOMS = the rooms and what is stored there; everything else (gyms' plinths, rock) keeps its solid top. M.ON = false: as before.

local M = {}
M.ON = true
M.WALL = 5          -- the thickness of a cut wall
M.MIN_W, M.MIN_D = 44, 30
M.stats = { rooms = 0, cells = 0, cases = 0 }

-- (one size and one facing each: render/Batch1 draws them all at once; the sizes are RoomLook5.JOIN6's)
-- (surf = the dark floor's picture; nil = the coping's own, which costs no draw)
local STEEL = { floor = { 62, 66, 76 }, store = { { "labkit.lab_crate", 1.05 } } }
local BARE = { floor = { 84, 74, 64 }, store = {} } -- (these three hold cases of their own in there already)
local CELLS = { surf = "floor", floor = { 84, 74, 64 }, store = { { "labkit.lab_crate", 1.05 } } }
-- (the Launch Base's halls were tried too: under its near-black shade nobody could see it, for 3 - 8 draws a hall)
M.ROOMS = {
  ["plus:i6_vault"] = STEEL, ["plus:i6_hall"] = STEEL, ["plus:i6_tower"] = STEEL, ["plus:i3_lab"] = STEEL,
  ["plus:i7_box"] = BARE, ["plus:i7_shed"] = BARE, ["plus:i8_vault"] = BARE, ["plus:i3_cells"] = CELLS, ["plus:bw_hall"] = STEEL,
}

local floor, min, max = math.floor, math.min, math.max

local function inside(c, x, z) return x > c[1] and x < c[3] and z > c[2] and z < c[4] end

-- the blocks of a cut wall list that are opened: { [wall] = true }, and the ones that vanish inside another opened block
function M.pick(def, list)
  local open, gone, n = {}, {}, 0
  if not M.ON or not (def and M.ROOMS[def._cell6 or ""]) then return open, gone, 0 end
  for _, w in ipairs(list) do
    if w.cut8 and w[3] - w[1] >= M.MIN_W and w[4] - w[2] >= M.MIN_D then
      local tall = false -- (the low front of a block whose back stands tall: that is a shelf along a wall, not a room)
      for _, t in ipairs(list) do if t ~= w and (t[5] or 99) > (w[5] or 12) + 2 and t[1] < w[3] and t[3] > w[1] and math.abs(t[2] - w[4]) < 0.1 then tall = true end end
      if not tall then open[w] = true; n = n + 1 end
    end
  end
  if n == 0 then return open, gone, 0 end
  for _, w in ipairs(list) do if w.cut8 then
    local all = true
    for i = 0, 2 do for j = 0, 2 do
      local x, z = w[1] + 0.5 + (w[3] - w[1] - 1) * i / 2, w[2] + 0.5 + (w[4] - w[2] - 1) * j / 2
      local hit = false
      for o in pairs(open) do if o ~= w and not gone[o] and inside(o, x, z) then hit = true; break end end
      if not hit then all = false end
    end end
    if all then gone[w] = true; if open[w] then open[w] = nil; n = n - 1 end end
  end end
  return open, gone, n
end

-- the four sides of an opened block that are drawn
local function sides(def, w, open)
  local T, h = M.WALL, w[5] or 12
  local x0, z0, x1, z1 = w[1], w[2], w[3], w[4]
  local function shared(ax, az, bx, bz) -- another opened block all along this side
    for k = 0, 4 do
      local x, z = ax + (bx - ax) * (0.05 + 0.225 * k), az + (bz - az) * (0.05 + 0.225 * k)
      local hit = false
      for o in pairs(open) do if o ~= w and inside(o, x, z) then hit = true; break end end
      if not hit then return false end
    end
    return true
  end
  local out = {}
  local W = x0 > def.x0 + 0.5 and not shared(x0 - 1, z0, x0 - 1, z1)
  local E = x1 < def.x1 - 0.5 and not shared(x1 + 1, z0, x1 + 1, z1)
  local N = z0 > def.z0 + 0.5 and not shared(x0, z0 - 1, x1, z0 - 1)
  local S = z1 < def.z1 - 0.5 and not shared(x0, z1 + 1, x1, z1 + 1)
  local function put(a, b, c, d) out[#out + 1] = { a, b, c, d, h, cut8 = true, cell6 = true } end
  if N then put(x0, z0, x1, z0 + T) end
  if S then put(x0, z1 - T, x1, z1) end
  local za, zb = N and z0 + T or z0, S and z1 - T or z1
  if W then put(x0, za, x0 + T, zb) end
  if E then put(x1 - T, za, x1, zb) end
  return out
end

-- PolishEdge.drawWalls(def, true) / the copings: the cut list with its wide blocks opened
function M.expand(def, list)
  local open, gone, n = M.pick(def, list)
  if n == 0 then return list, 0 end
  local out = {}
  for _, w in ipairs(list) do
    if open[w] then for _, s in ipairs(sides(def, w, open)) do out[#out + 1] = s end
    elseif not gone[w] then out[#out + 1] = w end
  end
  return out, n
end

-- the dark floors (PolishHall boxes) and what is stored there; `h2` = the hall record, `s` = a surface the room's coping uses already
function M.furnish(rec, h2, low, s)
  local g = rec.ground
  local K = M.ROOMS[rec.id]
  if not K then return 0 end
  local open, _, n = M.pick(g, low)
  if n == 0 then return 0 end
  h2.boxes = h2.boxes or {}
  local C = require("src.colosseum.plus.assets.Catalog")
  rec.props = rec.props or {}
  local i, k = 0, 0
  for _, w in ipairs(low) do if open[w] then
    i = i + 1
    h2.boxes[#h2.boxes + 1] = { w[1], 0, w[2], w[3], 0.5, w[4], K.surf or s, tint = K.floor, cell6 = true }
    local cx, cz, hw, hd = (w[1] + w[3]) / 2, (w[2] + w[4]) / 2, (w[3] - w[1]) / 2 - 15, (w[4] - w[2]) / 2 - 14
    -- a pair along the far wall and one apart: the same places every time
    local at = { { -0.72, -0.8, 1 }, { -0.72 + min(0.6, 14 / max(1, hw)), -0.85, 2 }, { 0.62, hd > 14 and 0.35 or -0.5, 3 } }
    if w[3] - w[1] < 70 then at[3] = nil end
    for _, a in ipairs(at) do
      local p = K.store[(a[3] + i) % #K.store + 1]
      if p and C.get(p[1]) then
        k = k + 1
        rec.props[#rec.props + 1] = { id = "cell6_" .. k, piece = p[1], x = floor(cx + hw * a[1] + 0.5), y = 0, z = floor(cz + max(0, hd) * a[2] + 0.5), f = 0, scale = p[2] }
      end
    end
  end end
  M.stats.rooms, M.stats.cells, M.stats.cases = M.stats.rooms + 1, M.stats.cells + n, M.stats.cases + k
  return n
end

return M
