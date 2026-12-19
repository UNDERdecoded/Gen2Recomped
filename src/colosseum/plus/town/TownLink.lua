-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 12: the way into CINDERSTEP from the open road (COLOSSEUM_PLUS.md 16.17).
--
-- The road R5 "The Valley Road" (Agate -> Mt. Battle) is the ROAD agent's room file (data/rooms/road_r5.lua) and its
-- modules (plus/road/*); nothing there is edited. Instead, once the content has loaded (PlusContent.load, one
-- "-- plus12" line), this adds to the LOADED road record:
--   * a TURN-OFF on the road's volcanic stretch, on the volcano's side (road units x 260, z 23,050 - ~400 u off the
--     road's centre line, 2,500 u before Mt. Battle): a door `to_cinderstep` (r 16, tall: the land there is uneven) into
--     the town's entry 1 (the bridge), open once Mt. Battle is reached (disc flag 1071) or visited in this + run;
--   * an ENTRY beside it (the way back out of town, facing the road) - its number is written into the town's
--     `to_road` door, so the two always match whatever entries the road file gains later;
--   * the road-side look: a weathered signpost, the gate posts, two lamps (road decor `place` rows: the road's own
--     decor pass sets them on its terrain), and a road STOP (the HUD names it, as the camps).
-- Pure over the content tables (tests call it directly); idempotent.

local M = {}
M.ROAD = "plus:road_r5"
M.TOWN = "plus:cinderstep"
M.DOOR_ID = "to_cinderstep"
M.SPOT = { x = 260, z = 23050 }       -- the turn-off (road units: z along the road from Agate, + x = the rider's left)
M.OUT = { x = 196, z = 23050, f = 270 } -- where Wes comes back out (toward the road)
-- the town opens when Mt. Battle is reached (the disc's flag 1071, set by the story on the first arrival there) or
-- Mt. Battle has been visited in this + run (the road record) - the same moment R5 leads anywhere new
M.OPEN = { any = { { discFlag = 1071 }, { visited = "D2_out" } } }
M.stats = { applied = 0 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end

function M.apply(c)
  local road = c and c.rooms and c.rooms[M.ROAD]
  local town = c and c.rooms and c.rooms[M.TOWN]
  if not (road and town) then return false, "no road or town" end
  road.entries = road.entries or {}
  local entry
  local _, door = find(road.doors, M.DOOR_ID)
  if door then
    entry = door._townEntry
  else
    road.entries[#road.entries + 1] = { M.OUT.x, 0, M.OUT.z, M.OUT.f }
    entry = #road.entries
    do local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries"); if okE then road.entries[#road.entries] = nil; entry = LE.add(road, M.ROAD, "plus12:" .. M.DOOR_ID, { M.OUT.x, 0, M.OUT.z, M.OUT.f }) end end -- legends r9: a fixed number per key (legends/LegendEntries)
    road.doors = road.doors or {}
    road.doors[#road.doors + 1] = { id = M.DOOR_ID, x = M.SPOT.x, y = 0, z = M.SPOT.z, r = 16, h = 4000,
      to = { room = M.TOWN, entry = 1 }, when = M.OPEN, _townEntry = entry, _plus12 = true }
    local seg = road.segment
    if type(seg) == "table" then
      seg.decor = seg.decor or {}
      seg.decor.place = seg.decor.place or {}
      local pl = seg.decor.place
      -- { piece, x, z, facing, scale } (road units; RoadDecor stands them on the land)
      pl[#pl + 1] = { "original3.signpost_old", M.SPOT.x - 60, M.SPOT.z - 46, 270, 1.3 }
      pl[#pl + 1] = { "original.road_gate_post", M.SPOT.x + 4, M.SPOT.z - 24, 270, 1 }
      pl[#pl + 1] = { "original.road_gate_post", M.SPOT.x + 4, M.SPOT.z + 24, 270, 1 }
      pl[#pl + 1] = { "lights.street_lamp", M.SPOT.x - 30, M.SPOT.z - 40, 270, 1 }
      pl[#pl + 1] = { "lights.street_lamp", M.SPOT.x - 30, M.SPOT.z + 40, 270, 1 }
      seg.stops = seg.stops or {}
      if not find(seg.stops, "cinderstep_turn") then
        seg.stops[#seg.stops + 1] = { id = "cinderstep_turn", title = "CINDERSTEP TURN-OFF", kind = "overlook", x = M.SPOT.x, z = M.SPOT.z, r = 220 }
      end
    end
    M.stats.applied = M.stats.applied + 1
  end
  -- the town's way out lands on that entry
  local _, out = find(town.doors, "to_road")
  if out and out.to then out.to.room = M.ROAD; out.to.entry = entry end
  return true, entry
end

return M
