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
--     newDoor = { x, y, z, r, to }?, newEntry = { at = { x, y, z, f }, backDoor = { room, door } }?, -- legends r8: a mouth the road has no
--                                                     -- door for: the quest adds the door and its way-back entry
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

-- legends13 (ROSTER r1: "the R5 mouth walk was blocked by road dressing at the door", E2 cell 3): the WALK LANE of a trail
-- mouth - from the way-back entry (newEntry.at; else LANE.front u in front of the door, on the road side) to the door
-- circle - is kept free of colliders: a mark's decor piece standing within LANE.half u of that line is drawn but not solid
-- (its road collision circle is not added; road/RoadDecor's `p.solid ~= false`). Pure; road units.
M.LANE = { half = 22, front = 64 }
function M.inLane(mk, door, x, z)
  if not (door and door.x and door.z and x and z) then return false end
  local ex, ez
  local at = type(mk.newEntry) == "table" and mk.newEntry.at
  if type(at) == "table" and at[1] and at[3] then ex, ez = at[1], at[3]
  else ex, ez = door.x + ((door.x >= 0) and -M.LANE.front or M.LANE.front), door.z end
  local vx, vz = door.x - ex, door.z - ez
  local len2 = vx * vx + vz * vz
  local t = len2 > 0 and math.max(0, math.min(1, ((x - ex) * vx + (z - ez) * vz) / len2)) or 0
  local px, pz = ex + vx * t, ez + vz * t
  local half = M.LANE.half + (t >= 1 and (door.r or 10) or 0)
  return (x - px) ^ 2 + (z - pz) ^ 2 < half * half
end

-- one quest's mark onto its road room -> true | false, why
function M.applyOne(c, q)
  local mk = q.roadMark
  if type(mk) ~= "table" then return false, "no mark" end
  local road = c.rooms and c.rooms[mk.room]
  if not road then return false, "road room " .. tostring(mk.room) .. " not loaded" end
  local _, door = find(road.doors, mk.door)
  if not door and type(mk.newDoor) == "table" then -- legends r8: a trail mouth the road has no door for (I1 on R1): the quest brings it, and its way back (an appended entry, set on the far room's door)
    door = copy(mk.newDoor); door.id = mk.door
    road.doors = road.doors or {}; road.doors[#road.doors + 1] = door
    if type(mk.newEntry) == "table" and type(mk.newEntry.at) == "table" then -- appended (as DesertLink / TownLink); the far room's way-back door gets its number
      local ix = require("src.colosseum.plus.legends.LegendEntries").add(road, mk.room, q.id .. ":" .. tostring(mk.door), mk.newEntry.at) -- legends r9: a fixed number per key, not the load order (r8 appended it before DesertLink's two)
      local bd = mk.newEntry.backDoor
      local far = bd and c.rooms[bd.room]
      local _, d2 = find(far and far.doors, bd and bd.door)
      if d2 and d2.to then d2.to.entry = ix end
    end
  end
  if not door then return false, "no door " .. tostring(mk.door) end
  if door._legendMark then return true, "already" end
  door._legendMark = q.id
  door.when = copy(mk.open)
  local seg = road.segment
  if type(seg) == "table" and type(mk.decor) == "table" then
    seg.decor = seg.decor or {}
    seg.decor.place = seg.decor.place or {}
    for _, p in ipairs(mk.decor) do
      local cp = copy(p)
      if M.inLane(mk, door, cp[2], cp[3]) then cp.solid = false; M.stats.laneFree = (M.stats.laneFree or 0) + 1 end -- legends13: never a collider in the mouth's walk lane
      seg.decor.place[#seg.decor.place + 1] = cp
    end
  end
  if type(seg) == "table" and type(mk.sand) == "table" then -- legends r9: the mouth's ground is the dunes' sand, no crust patch (road/Terrain kindL)
    seg.legendSands = seg.legendSands or {}
    for _, sp in ipairs(mk.sand) do seg.legendSands[#seg.legendSands + 1] = copy(sp) end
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

-- legends r9 (coordinator, l8_a01b_r1_mouth_facing.png: "bike / vehicle parts stick into the foreground"): on foot, the
-- PARKED BIKE is not drawn while the camera's eye stands within NEAR_BIKE u of it (Wes walked away from it toward a trail
-- mouth and the camera came to rest over it) - the near-plane rule of the disc's own field camera, which never draws a
-- model the eye is inside. Riding, or anywhere else, it draws as before. Called from road/RoadPatch's update ("-- legends r9").
M.NEAR_BIKE = 46
M.statsNear = { hidden = 0 }
function M.nearBike(st, f)
  local a = st and st.rider
  if not (a and f) then return end
  if not a._legendNearDraw then
    a._legendNearDraw = a.draw
    a.draw = function(self, ...) if self._nearHide then return 0 end return self._legendNearDraw(self, ...) end
  end
  local hide = false
  if st.mode == "foot" and f.camTarget and a.x and a.z then
    local c = f.camTarget
    local pitch, yaw = f.camPitch or 0.3, f.camYaw or 0
    local d = f.camDistEff or f.camDist or 95
    local ex = c[1] + math.sin(yaw) * math.cos(pitch) * d
    local ez = c[3] + math.cos(yaw) * math.cos(pitch) * d
    local dx, dz = a.x - ex, a.z - ez
    hide = dx * dx + dz * dz < M.NEAR_BIKE * M.NEAR_BIKE
    -- or standing in the near half of the view between the eye and Wes (the foreground)
    local p = f.player
    if not hide and p and p.x then
      local vx, vz = p.x - ex, p.z - ez
      local len = math.sqrt(vx * vx + vz * vz)
      if len > 1 then
        local along = (dx * vx + dz * vz) / len
        local perp = math.abs(dx * vz - dz * vx) / len
        hide = along > -8 and along < len * 0.7 and perp < 38
      end
    end
  end
  if hide and not a._nearHide then M.statsNear.hidden = M.statsNear.hidden + 1 end
  a._nearHide = hide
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
