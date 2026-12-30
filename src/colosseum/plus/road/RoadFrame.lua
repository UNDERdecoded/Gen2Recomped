-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, round 6: a segment's ROAD FRAME (COLOSSEUM_PLUS.md
-- 15.3 "shape, not copied coordinates").
--
-- A segment is AUTHORED in its own road coordinates: z = the distance along
-- the road from end a (0) to end b (its length), x = across it (+x = the
-- LEFT-hand side riding from a to b, as the field draws it). Its curve, stops, road events and its
-- room's people / zones / triggers / doors all use these numbers.
--
-- In the world the segment is turned so it HEADS THE WAY THE WORLD MAP SHOWS:
-- the heading from end a to end b is read at run time from the two places'
-- marker positions on the player's own world-map screen (the window 0xBD
-- layout elements the world map round reads), so the road always agrees with
-- the map picture. Map convention (one rule everywhere in the open road):
-- map x -> world +x (EAST), map y (down) -> world +z (SOUTH), so north = -z;
-- the clock's sun rises in +x (east) and sets in -x (west), as RoadPatch's
-- light set already had it. The field's heading 0 = +z (south) and
-- heading = atan2(dx, dz).
--
-- The heading is snapped to STEP_DEG and falls back to the data's
-- `segment.dir` (degrees) when the map cannot be read (tests, a cache without
-- the world map round). World = origin + z * forward + x * right, with
-- forward = (sin d, cos d) and right = (cos d, -sin d): d = 0 is the round-5
-- layout (road along +z), so a segment without a frame is unchanged.

local M = {}
M.STEP_DEG = 5
M.stats = { fromMap = 0, fromData = 0 }
M._cache = {}

local sin, cos, atan2, floor = math.sin, math.cos, math.atan2, math.floor

-- a frame object from a heading (radians) and an origin
function M.new(dir, ox, oz)
  local fr = { dir = dir or 0, ox = ox or 0, oz = oz or 0 }
  fr.fx, fr.fz = sin(fr.dir), cos(fr.dir)
  fr.rx, fr.rz = cos(fr.dir), -sin(fr.dir)
  return setmetatable(fr, { __index = M })
end

-- road (x across, z along) -> world (x, z)
function M:toWorld(x, z)
  return self.ox + z * self.fx + x * self.rx, self.oz + z * self.fz + x * self.rz
end

-- world -> road (x across, z along)
function M:toLocal(x, z)
  local dx, dz = x - self.ox, z - self.oz
  return dx * self.rx + dz * self.rz, dx * self.fx + dz * self.fz
end

-- a heading (radians, field convention) in road terms <-> world
function M:headingToWorld(h) return h + self.dir end
function M:headingToLocal(h) return h - self.dir end
-- the field's facing (degrees)
function M:facingToWorld(f) return ((f or 0) + math.deg(self.dir)) % 360 end

function M.snap(rad, step)
  step = math.rad(step or M.STEP_DEG)
  return floor(rad / step + 0.5) * step
end

-- the heading from map point a to map point b (map y grows downward = south = +z)
function M.mapHeading(ax, ay, bx, by)
  local dx, dz = bx - ax, by - ay
  if dx == 0 and dz == 0 then return nil end
  return atan2(dx, dz)
end

-- the two ends' marker positions on the world map screen (nil when not readable)
function M.markers(f, aPlace, bPlace)
  if not (f and f.rooms) then return nil end
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  if not okS or type(S) ~= "table" or not S.data then return nil end
  local okD, d = pcall(S.data, f)
  if not (okD and type(d) == "table" and d.model and d.layout) then return nil end
  local Net = require("src.colosseum.plus.road.RoadNet")
  local pos = {}
  for _, p in ipairs(d.model.places or {}) do
    local nm = Net.floorName(f, p.floor)
    local e = d.layout.elements and d.layout.elements[p.part]
    if nm and e and e.x and e.y then pos[nm] = { e.x + math.abs(e.w or 0) / 2, e.y + math.abs(e.h or 0) / 2 } end
  end
  return pos[aPlace], pos[bPlace]
end

-- the frame of a segment room definition (cached per room id + source)
function M.of(def, f)
  local seg = def and def.segment
  if type(seg) ~= "table" then return M.new(0) end
  local id = def.id or tostring(def)
  local c = M._cache[id]
  if c and c.seg == seg and (c.src == "map" or not f) then return c.frame end
  local dir, src
  local a, b = nil, nil
  if f and seg.a and seg.b then a, b = M.markers(f, seg.a.place, seg.b.place) end
  if a and b then
    local h = M.mapHeading(a[1], a[2], b[1], b[2])
    if h then dir, src = M.snap(h), "map" end
  end
  if not dir then dir, src = math.rad(tonumber(seg.dir) or 0), "data" end
  local fr = M.new(dir, tonumber(seg.ox) or 0, tonumber(seg.oz) or 0)
  fr.src = src
  M.stats[src == "map" and "fromMap" or "fromData"] = M.stats[src == "map" and "fromMap" or "fromData"] + 1
  M._cache[id] = { seg = seg, frame = fr, src = src }
  return fr
end

-- a compass word for a world heading (N = -z)
M.COMPASS = { "S", "SE", "E", "NE", "N", "NW", "W", "SW" }
function M.compass(h)
  local i = floor(((h % (2 * math.pi)) / (2 * math.pi)) * 8 + 0.5) % 8
  return M.COMPASS[i + 1]
end

-- ---- the room's entities in the world (PlusField's roomSet for a segment room) -------------
local function copy(t)
  local o = {}
  for k, v in pairs(t) do o[k] = v end
  return o
end

-- a list of entities ({ x, z, f?, w?, d? }) -> world copies (boxes: the axis-aligned hull)
function M:entities(list)
  local out = {}
  for i, e in ipairs(list or {}) do
    local c = copy(e)
    if type(e.x) == "number" and type(e.z) == "number" then
      c.x, c.z = self:toWorld(e.x, e.z)
      if e.f then c.f = self:facingToWorld(e.f) end
      if type(e.look) == "table" and type(e.look.x) == "number" and type(e.look.z) == "number" then -- cpdoor1: a road building's door PANEL went to its road numbers as world numbers (thousands of u away: every road building's door had no leaf)
        local lk = copy(e.look)
        lk.x, lk.z = self:toWorld(e.look.x, e.look.z)
        lk.f = self:facingToWorld(e.look.f or 0)
        c.look = lk
      end
      if e.w and e.d then
        local ca, sa = math.abs(self.fx), math.abs(self.fz)
        c.w, c.d = e.w * sa + e.d * ca, e.w * ca + e.d * sa
      end
      c._local = e
    end
    out[i] = c
  end
  return out
end

-- the def with its entity lists in world units (cached per def + frame)
M.LISTS = { "npcs", "props", "zones", "triggers", "doors", "obstacles", "finds" } -- ROAD round 1: + obstacles (SURF circles); round 2: + finds (road/RoadFinds)
function M.worldSet(def, fr)
  local key = def._plusWorld
  if key and key.frame == fr and key.src == def then return key.set end
  local set = setmetatable({}, { __index = def })
  for _, l in ipairs(M.LISTS) do if def[l] then set[l] = fr:entities(def[l]) end end
  -- ROAD round 1: the segment's rivers / pools add hm/HmSurf `water` circles (SURF sections), generated
  -- from the road data (never written back); a door to a + room that is not in the content yet (a town
  -- another round is still building) is left out, so its stop is a signpost until the room exists
  if type(def.segment) == "table" and (def.segment.rivers or def.segment.pools or def.segment.sea) then
    local okR, RR = pcall(require, "src.colosseum.plus.road.RoadRiver")
    if okR then
      local list = {}
      for _, o in ipairs(def.obstacles or {}) do list[#list + 1] = o end
      local okW, W = pcall(RR.prep, def.segment, function() return 1e9 end, function() return 0 end)
      if okW then for _, c in ipairs(RR.surfCircles(W)) do list[#list + 1] = c end end
      -- ROAD round 2: the SEA ROUTE's one water obstacle (road/RoadSea answers "in the water" for all deep sea; its
      -- own small circle sits on the sea's `mark`, where the doors bring Wes in surfing)
      local sea = def.segment.sea
      if type(sea) == "table" then
        -- (`marks`: every spot a door / light shaft brings Wes in surfing - hm/HmSurf's resume test is its circles)
        for i, mk in ipairs(sea.marks or { sea.mark or { 0, 600 } }) do
          list[#list + 1] = { id = i == 1 and "sea" or ("sea_" .. i), kind = "water", x = mk[1], z = mk[2], r = sea.markR or 40, wild = sea.wild,
            rate = sea.rate or 0.08, stage = sea.stage, road = true, sea = true }
        end
      end
      set.obstacles = fr:entities(list)
    end
  end
  -- a stop with `town = { room, entry, x, z }` (a + town another round builds) gets its door only once that
  -- room is in the content
  if type(def.segment) == "table" and def.segment.stops then
    local Net = package.loaded["src.colosseum.plus.road.RoadNet"]
    local s = Net and Net.session and Net.session()
    local rooms = s and s.watcher and s.watcher.content and s.watcher.content.rooms
    local extra = {}
    for _, st in ipairs(def.segment.stops) do
      local t = st.town
      if type(t) == "table" and type(t.room) == "string" and rooms and rooms[t.room] then
        extra[#extra + 1] = { id = "town_" .. st.id, x = st.x + (t.x or 0), y = 0, z = st.z + (t.z or 0), r = t.r or 16, h = 4000,
          to = { room = t.room, entry = t.entry or 1 } }
      end
    end
    if #extra > 0 then
      local list = {}
      for _, d in ipairs(def.doors or {}) do list[#list + 1] = d end
      for _, d in ipairs(extra) do list[#list + 1] = d end
      set.doors = fr:entities(list)
    end
  end
  set._frame = fr
  rawset(def, "_plusWorld", { frame = fr, src = def, set = set })
  return set
end

return M
