-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH A round 2 (coordinator: "the ~34 generated interiors: give Buildings' interior generator
-- non-rectangular touches (alcoves, a bay, a back room or a stair landing, beams), so they stop reading as plain boxes,
-- without breaking doors or NPC spots"; shape standard, COLOSSEUM_PLUS.md 23).
--
-- assets/Buildings.interiors calls M.apply(r, it, w, d) on every generated interior (one "-- polishA" line). It adds wall
-- pieces to the room's ground.walls (full height, the room's own dress - hm/HmGround / HmDress draw and collide them):
--   * ALCOVES: a short pier out of the back wall either side, a third of the way in - the back corners become alcoves;
--   * a BAY: the side wall's middle stands in on one side (a pier pair with a recess between, the room's waist), the
--     other side keeps its full depth;
--   * PILASTERS: shallow piers along the back / side walls where furniture leaves room (a rhythm, not a flat box wall);
--   * a BACK-ROOM screen: a low partition across one back corner when the room is deep enough (a store / back room).
-- Each piece is kept only where it clears every prop / person / obstacle / zone of the room by M.CLEAR u, the walk-in lane
-- (|x| < M.LANE by the south doorway) and the exit; the choice of side is a hash of the room id (stable).
-- `it.shape == false` opts an interior out. Pure (tests run it under plain Lua).

local M = {}
M.OFF = false
M.CLEAR = 9
M.LANE = 30
M.PROP_CLEAR = 15
M.stats = { rooms = 0, pieces = 0, dropped = 0 }

local function hash(s)
  local h = 7
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end
  return h
end

-- pure: does box b (x0, z0, x1, z1) clear the room's entities and the walk-in lane?
function M.clears(b, r, d)
  local m = M.CLEAR
  local function hit(x, z, rad)
    rad = (rad or 0) + m
    return x > b[1] - rad and x < b[3] + rad and z > b[2] - rad and z < b[4] + rad
  end
  for li, list in ipairs({ r.props or {}, r.npcs or {}, r.obstacles or {} }) do
    -- (a prop's centre only: its body reaches further - furniture keeps M.PROP_CLEAR u)
    for _, e in ipairs(list) do if type(e.x) == "number" and type(e.z) == "number" and hit(e.x, e.z, (li == 1 and M.PROP_CLEAR - m or 0) + (e.across and 6 or 0)) then return false end end
  end
  for _, zz in ipairs(r.zones or {}) do if type(zz.x) == "number" and hit(zz.x, zz.z, math.max(zz.w or 0, zz.d or 0) * 0.5) then return false end end
  for _, e in ipairs(r.entries or {}) do if hit(e[1] or 0, e[3] or 0, 10) then return false end end
  -- the lane from the doorway up the room's middle
  if b[1] < M.LANE and b[3] > -M.LANE and b[4] > d / 2 - 40 then return false end
  return true
end

-- pure: the candidate pieces of a w x d room (back wall at z = -d/2, the south doorway at z = +d/2)
function M.pieces(id, w, d)
  local h = hash(tostring(id))
  local side = (h % 2 == 0) and 1 or -1
  local x0, x1, z0, z1 = -w / 2, w / 2, -d / 2, d / 2
  local out = {}
  -- alcoves: piers out of the back wall a third of the way in from each side
  local px = w / 2 - math.max(28, w * 0.22)
  local pd = math.min(26, d * 0.24)
  out[#out + 1] = { -px - 4, z0, -px + 4, z0 + pd, tag = "alcove" }
  out[#out + 1] = { px - 4, z0, px + 4, z0 + pd, tag = "alcove" }
  -- the bay: one side wall stands in at the waist (two piers and the wall between them pushed in 10 u)
  local bz = (h % 3 - 1) * d * 0.08
  local sx = side > 0 and x1 or x0
  local inner = sx - side * 12
  out[#out + 1] = { math.min(sx, inner), bz - 18, math.max(sx, inner), bz + 18, tag = "bay" }
  -- the back room: a partition across the other back corner (deep rooms only)
  if d >= 96 and w >= 120 then
    local cx = -side * (w / 2 - 22)
    out[#out + 1] = { cx - 22, z0 + 34, cx + 22, z0 + 40, tag = "backroom" }
  end
  return out
end

function M.apply(r, it, w, d)
  if M.OFF or type(r) ~= "table" or (type(it) == "table" and it.shape == false) then return 0 end
  local g = r.ground
  if type(g) ~= "table" then return 0 end
  g.walls = g.walls or {}
  local n = 0
  local placed = {}
  local function try(b, tag)
    if M.clears(b, r, d) then g.walls[#g.walls + 1] = { b[1], b[2], b[3], b[4], interiorA = tag }; n = n + 1; placed[tag] = (placed[tag] or 0) + 1; return true end
    return false
  end
  -- first the planned pieces, then (for each kind still missing) the first free spot along its wall
  for _, b in ipairs(M.pieces(r.id, w, d)) do if not try(b, b.tag) then M.stats.dropped = M.stats.dropped + 1 end end
  local x0, x1, z0, z1 = -w / 2, w / 2, -d / 2, d / 2
  local pd = math.min(20, d * 0.2)
  for _, sgn in ipairs({ -1, 1 }) do -- alcove piers out of the back wall, one each side
    if (placed.alcove or 0) < 2 then
      for off = math.floor(w * 0.18), math.floor(w / 2 - 14), 6 do
        if try({ sgn * off - 3, z0, sgn * off + 3, z0 + pd }, "alcove") then break end
      end
    end
  end
  if not placed.bay then -- a pier out of either side wall (the room's waist)
    for _, sx in ipairs({ x1, x0 }) do
      local done = false
      for zz = 0, math.floor(d / 2 - 22), 6 do
        for _, zc in ipairs({ -zz, zz }) do
          local inner = sx > 0 and sx - 10 or sx + 10
          if try({ math.min(sx, inner), zc - 4, math.max(sx, inner), zc + 4 }, "bay") then done = true; break end
        end
        if done then break end
      end
      if done then break end
    end
  end
  -- PILASTERS: shallow piers (5 x 4 u) along the back and side walls every ~30 u where they clear - the walls get a rhythm
  for xx = -w / 2 + 22, w / 2 - 22, 30 do try({ xx - 2.5, z0, xx + 2.5, z0 + 4 }, "pilaster") end
  for _, sx in ipairs({ x0, x1 }) do
    for zz = z0 + 24, z1 - 30, 28 do try({ sx > 0 and sx - 4 or sx, zz - 2.5, sx > 0 and sx or sx + 4, zz + 2.5 }, "pilaster") end
  end
  M.stats.rooms = M.stats.rooms + 1
  M.stats.pieces = M.stats.pieces + n
  return n
end

return M
