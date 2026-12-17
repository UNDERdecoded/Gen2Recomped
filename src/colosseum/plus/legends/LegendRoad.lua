-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 3: TRAIL MARKERS and CHAPTER GATES at the road doors of the legendary quests.
--
-- ROAD r5 opened the legendary quests' turn-offs as invisible, always-open door circles on its segments (R3
-- `to_lq02_mesa`, R4 `to_lq03_depot`). A quest file's `roadMark` record turns one into a real trail entrance, without
-- editing the road's own file (the plus12 TownLink way: the loaded room record is changed after the content loads):
--
--   roadMark = {
--     room = "plus:road_r3", door = "to_lq02_mesa",  -- the road room and its door (road units)
--     open = <cond>,                                  -- the quest's gate: the door works only while it holds
--     decor = { { piece, x, z, facing, scale }, ... },-- disc pieces BY REFERENCE in road units, stood on the land
--                                                     -- (RoadDecor, merged with the road's static decor)
--     gate = { id, piece, x, y, z, f, w, d, scale },  -- a hm `gate` obstacle wearing a disc piece: it blocks the trail
--                                                     -- mouth and drops away (HmObstacles' open gate) once `open` holds
--     trigger = { id, x, z, w, d, script },           -- walking into the trail mouth runs the quest's line (closed:
--                                                     -- why, open: nothing)
--     stop = { id, title },                           -- the road's stop name (the HUD's place line) - optional
--     signs = { { id, piece, scale?, f? } },          -- legends r4: the road's own sign obstacles at the turn-off wear a
--                                                     -- library board instead of the plain box board (lit + stood on the
--                                                     -- land by legends/LegendField.roadPieces, as the gate)
--   }
--
-- PlusContent.load calls M.apply(c) once the rooms are loaded ("-- legends r3" line beside TownLink's). Pure on the
-- content tables (tested in tests/colosseum_legends3_test.lua).

local M = {}
M.stats = { applied = 0, skipped = 0 }

local function find(list, id)
  for i, e in ipairs(list or {}) do if e.id == id then return i, e end end
end

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

-- one quest's mark onto its road room -> true | false, why
function M.applyOne(c, q)
  local mk = q.roadMark
  if type(mk) ~= "table" then return false, "no mark" end
  local road = c.rooms and c.rooms[mk.room]
  if not road then return false, "road room " .. tostring(mk.room) .. " not loaded" end
  local _, door = find(road.doors, mk.door)
  if not door then return false, "no door " .. tostring(mk.door) end
  if door._legendMark then return true, "already" end
  door._legendMark = q.id
  door.when = copy(mk.open)
  local seg = road.segment
  if type(seg) == "table" and type(mk.decor) == "table" then
    seg.decor = seg.decor or {}
    seg.decor.place = seg.decor.place or {}
    for _, p in ipairs(mk.decor) do seg.decor.place[#seg.decor.place + 1] = copy(p) end
  end
  if type(mk.gate) == "table" then
    local g = copy(mk.gate)
    g.kind = "gate"
    g.when = copy(mk.open)
    g._legendMark = q.id
    road.obstacles = road.obstacles or {}
    if not find(road.obstacles, g.id) then road.obstacles[#road.obstacles + 1] = g end
  end
  if type(mk.trigger) == "table" then
    local t = copy(mk.trigger)
    t.y = t.y or 0
    t.h = t.h or 4000
    road.triggers = road.triggers or {}
    if not find(road.triggers, t.id) then road.triggers[#road.triggers + 1] = t end
  end
  for _, sg in ipairs(type(mk.signs) == "table" and mk.signs or {}) do -- legends r4
    local _, o = find(road.obstacles, sg.id)
    if o and o.kind == "sign" then
      o.piece = sg.piece
      if sg.scale then o.scale = sg.scale end
      if sg.f then o.f = sg.f end
      o._legendSign = q.id
    end
  end
  if type(seg) == "table" and type(mk.stop) == "table" then
    for _, s in ipairs(seg.stops or {}) do if s.id == mk.stop.id and mk.stop.title then s.title = mk.stop.title end end
  end
  return true
end

function M.apply(c)
  M.stats = { applied = 0, skipped = 0, why = {} }
  do local okK, LK = pcall(require, "src.colosseum.plus.legends.LegendKeys"); if okK then local okA, eA = pcall(LK.apply, c); if not okA then M.stats.why.keys = tostring(eA) end end end -- legends r5: the area KEYS (legends/LegendKeys) before the marks
  local ids = {}
  for id in pairs(c and c.quests or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local q = c.quests[id]
    if type(q.roadMark) == "table" then
      local ok, why = M.applyOne(c, q)
      if ok then M.stats.applied = M.stats.applied + 1 else M.stats.skipped = M.stats.skipped + 1; M.stats.why[id] = why end
    end
  end
  return M.stats
end

return M
