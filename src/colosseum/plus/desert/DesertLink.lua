-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEEP DESERT, round 1: the deep desert zones joined to their road rooms at content load
-- (COLOSSEUM_PLUS.md 15.22). The road files are ROAD's: like plus12's TownLink and legends r3's LegendRoad, the LOADED
-- room records are changed after the content loads (PlusContent.load's "-- desert" line), never the files.
--
-- A quest's `deserts` list (data/quests/desert.lua) - per zone, in the road's ROAD units:
--   { id, title, road = "plus:road_rN", area, x, z, rx, rz (the storm wall ellipse), haze, push, face (the decor's front:
--     toward the way in), seed, dunes = n (stacked dunes regions: n x the dunes relief), mesa = { x0, x1, z0, z1 },
--     biomes = { <zone name> = { table, night, rate } } (the zone's own wild tables), set = { { piece, x, z, f, scale,
--     solid? } }, scatter = { n, pieces, scale = { a, b }, keep }, finds = { RoadFinds rows }, doors = { door rows +
--     back = { x, z, f } (the entry made on the road for the way back) + backFor = { room, door } (that + room's door
--     whose to.entry is pointed at it) } }
-- and its `adds` list: { road, doors, decor, npcs, triggers, flats } outside the storms (the giver's door, the rider's camp).
-- Pure on the content tables (tests/colosseum_desert1_test.lua).

local M = {}
M.stats = { zones = 0, adds = 0, regions = 0, decor = 0, finds = 0, doors = 0, npcs = 0, skipped = 0 }

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end
local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end end

-- the ellipse metric of a road point (1 = the storm wall)
function M.metric(z, x, zz)
  local dx, dz = (x - z.x) / z.rx, (zz - z.z) / z.rz
  return math.sqrt(dx * dx + dz * dz)
end

-- a small deterministic hash (0..1)
local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663 + 83492791) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash

-- the scatter: n pieces inside the wall (e < 0.95), never on a set piece, a find or a door (`keep` u clear)
function M.scatter(zone)
  local s = zone.scatter
  if type(s) ~= "table" or type(s.pieces) ~= "table" or #s.pieces == 0 then return {} end
  local out, seed, keep = {}, tonumber(zone.seed) or 7, tonumber(s.keep) or 80
  local avoid = {}
  for _, p in ipairs(zone.set or {}) do avoid[#avoid + 1] = { p[2], p[3] } end
  for _, p in ipairs(zone.finds or {}) do avoid[#avoid + 1] = { p.x, p.z } end
  for _, p in ipairs(zone.doors or {}) do avoid[#avoid + 1] = { p.x, p.z } end
  for _, p in ipairs(zone.avoid or {}) do avoid[#avoid + 1] = p end -- da1: ground kept clear for a great piece: { x, z, r }
  local sc = s.scale or { 1, 1 }
  local tries = 0
  local i = 0
  while #out < (s.n or 0) and tries < (s.n or 0) * 8 do
    tries = tries + 1
    i = i + 1
    local a, r = hash(i * 3, seed) * 2 * math.pi, math.sqrt(hash(i * 3 + 1, seed)) * 0.95
    local x, z = zone.x + math.cos(a) * r * zone.rx, zone.z + math.sin(a) * r * zone.rz
    local ok = true
    for _, q in ipairs(avoid) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (q[3] or keep) ^ 2 then ok = false; break end end
    if ok then
      local piece = s.pieces[1 + math.floor(hash(i * 3 + 2, seed) * #s.pieces) % #s.pieces]
      local scale = sc[1] + (sc[2] - sc[1]) * hash(i * 7 + 5, seed)
      -- fronts toward the way in, a little play (the CAMERA RULE: no random yaw)
      local f = (zone.face or 0) + math.floor((hash(i * 11 + 3, seed) - 0.5) * 40)
      local e = { piece, math.floor(x + 0.5), math.floor(z + 0.5), f, math.floor(scale * 100 + 0.5) / 100 }
      if piece:match("dry_grass") or piece:match("stone_[abc]$") or piece:match("rock_shards") then e.solid = false end
      out[#out + 1] = e
      avoid[#avoid + 1] = { x, z }
    end
  end
  return out
end

-- the regions of a zone: `dunes` stacked dunes regions (RoadBiome sums their relief) + a mesa field; the first carries
-- the zone's wild tables (RoadZones takes the strongest region's biomes; the stack is equal so the first wins)
function M.regions(zone)
  local out = {}
  local n = math.max(1, math.floor(tonumber(zone.dunes) or 1))
  local x0, x1 = zone.x - zone.rx * 0.82, zone.x + zone.rx * 0.82
  local z0, z1 = zone.z - zone.rz * 0.82, zone.z + zone.rz * 0.82
  for i = 1, n do
    out[#out + 1] = { id = zone.id .. "_dunes" .. i, kind = "dunes", x0 = x0, x1 = x1, z0 = z0, z1 = z1, blend = 520,
      biomes = copy(zone.biomes), desert = zone.id }
  end
  if type(zone.mesa) == "table" then
    local m = zone.mesa
    out[#out + 1] = { id = zone.id .. "_mesa", kind = "mesa", x0 = m.x0, x1 = m.x1, z0 = m.z0, z1 = m.z1, blend = 360,
      biomes = copy(zone.biomes), desert = zone.id }
  end
  return out
end

local function entryFor(road, back, key)
  do local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries"); if okE and key and road.id then return LE.add(road, road.id, key, { back[1], 0, back[2], back[3] or 0 }) end end -- legends r9: a fixed number per key (legends/LegendEntries), not the load order
  road.entries = road.entries or {}
  road.entries[#road.entries + 1] = { back[1], 0, back[2], back[3] or 0 }
  return #road.entries
end

local function addDoors(c, road, doors, tag)
  for _, d0 in ipairs(doors or {}) do
    if not find(road.doors, d0.id) then
      local d = copy(d0)
      local back, backFor = d.back, d.backFor
      d.back, d.backFor = nil, nil
      d.y = d.y or 0
      d.h = d.h or 4000
      d._desert = tag
      road.doors = road.doors or {}
      road.doors[#road.doors + 1] = d
      M.stats.doors = M.stats.doors + 1
      if type(back) == "table" then
        local ix = entryFor(road, back, "desert:" .. tostring(d.id)) -- legends r9: keyed
        d._backEntry = ix
        local target = backFor and c.rooms[backFor.room]
        local _, od = find(target and target.doors, backFor and backFor.door)
        if od and type(od.to) == "table" then od.to.entry = ix; od.to.room = road.id end
      end
    end
  end
end

-- one zone onto its road room -> true | false, why
function M.applyZone(c, q, zone)
  local road = c.rooms and c.rooms[zone.road]
  if not road then return false, "road room " .. tostring(zone.road) .. " not loaded" end
  local seg = road.segment
  if type(seg) ~= "table" then return false, "not a road segment" end
  road._deserts = road._deserts or {}
  if road._deserts[zone.id] then return true, "already" end
  road._deserts[zone.id] = q.id
  seg.regions = seg.regions or {}
  for _, rg in ipairs(M.regions(zone)) do seg.regions[#seg.regions + 1] = rg; M.stats.regions = M.stats.regions + 1 end
  seg.decor = seg.decor or {}
  seg.decor.place = seg.decor.place or {}
  for _, p in ipairs(zone.set or {}) do seg.decor.place[#seg.decor.place + 1] = copy(p); M.stats.decor = M.stats.decor + 1 end
  for _, p in ipairs(M.scatter(zone)) do seg.decor.place[#seg.decor.place + 1] = p; M.stats.decor = M.stats.decor + 1 end
  road.finds = road.finds or {}
  for _, fd in ipairs(zone.finds or {}) do
    if not find(road.finds, fd.id) then road.finds[#road.finds + 1] = copy(fd); M.stats.finds = M.stats.finds + 1 end
  end
  addDoors(c, road, zone.doors, zone.id)
  -- the zone's record for the runtime (plus/desert/DesertStorm reads it from the loaded road room)
  seg.deserts = seg.deserts or {}
  local rec = { id = zone.id, title = zone.title, area = zone.area, x = zone.x, z = zone.z, rx = zone.rx, rz = zone.rz,
    haze = zone.haze or 1.4, push = zone.push or 1.15, quest = q.id }
  seg.deserts[#seg.deserts + 1] = rec
  M.stats.zones = M.stats.zones + 1
  return true
end

function M.applyAdd(c, q, add)
  local road = c.rooms and c.rooms[add.road]
  if not road then return false, "road room " .. tostring(add.road) .. " not loaded" end
  road._desertAdds = road._desertAdds or {}
  local key = q.id .. ":" .. tostring(add.id or #road._desertAdds + 1)
  if road._desertAdds[key] then return true, "already" end
  road._desertAdds[key] = true
  addDoors(c, road, add.doors, q.id)
  local seg = road.segment
  if type(seg) == "table" and type(add.decor) == "table" then
    seg.decor = seg.decor or {}
    seg.decor.place = seg.decor.place or {}
    for _, p in ipairs(add.decor) do seg.decor.place[#seg.decor.place + 1] = copy(p); M.stats.decor = M.stats.decor + 1 end
  end
  -- level ground (Terrain's `flats`: an outpost's plaza) under a camp that would otherwise sit on an outcrop
  if type(seg) == "table" and type(add.flats) == "table" then
    seg.flats = seg.flats or {}
    for _, fl in ipairs(add.flats) do if not find(seg.flats, fl.id) then seg.flats[#seg.flats + 1] = copy(fl) end end
  end
  for _, l in ipairs({ "npcs", "triggers", "props", "zones" }) do
    for _, e in ipairs(add[l] or {}) do
      road[l] = road[l] or {}
      if not find(road[l], e.id) then road[l][#road[l] + 1] = copy(e); if l == "npcs" then M.stats.npcs = M.stats.npcs + 1 end end
    end
  end
  M.stats.adds = M.stats.adds + 1
  return true
end

-- PlusContent.load's "-- desert" line
function M.apply(c)
  M.stats = { zones = 0, adds = 0, regions = 0, decor = 0, finds = 0, doors = 0, npcs = 0, skipped = 0, why = {} }
  local ids = {}
  for id in pairs(c and c.quests or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local q = c.quests[id]
    for _, z in ipairs(type(q.deserts) == "table" and q.deserts or {}) do
      local ok, why = M.applyZone(c, q, z)
      if not ok then M.stats.skipped = M.stats.skipped + 1; M.stats.why[#M.stats.why + 1] = id .. "/" .. tostring(z.id) .. ": " .. tostring(why) end
    end
    for _, a in ipairs(type(q.adds) == "table" and q.adds or {}) do
      local ok, why = M.applyAdd(c, q, a)
      if not ok then M.stats.skipped = M.stats.skipped + 1; M.stats.why[#M.stats.why + 1] = id .. "/adds: " .. tostring(why) end
    end
  end
  return M.stats
end

return M
