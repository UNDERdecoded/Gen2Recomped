-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 16 (FISHING): WHERE the bobber goes and WHICH table bites.
--
-- The items round's rule (PlusItems.waterArea) found only HmSurf pools whose `wild` table's AREA had a `fish` table
-- of its own, a road's water zone, or a room's `fishArea` - so the Phenac canal (where the OLD ROD is given: "try it
-- on the canal") answered "There's no water to fish in here.": its basins carry no `wild` table, its channels are
-- `tide` obstacles (not HmSurf water) and the room has no fish area. Same for every pool whose area has no fish
-- table (grottos, caves, the day-care pond ...). This module looks along Wes's facing for ANY water:
--   * the room's HmSurf pools (`water`), and its `tide` channels (rectangles, the canal);
--   * the open road's water zone (road/RoadPatch: terrain zone 5);
--   * the + room's extra SPOTS (fishing/FishTables.SPOTS: the Northreach ice hole);
-- and resolves the table: the water's own area -> its `fish` table; else the room's SPOTS area / table; else a
-- FALLBACK made from the area's own water levels (FishTables.fallback). Returns the landing point for the bobber.

local T = require("src.colosseum.plus.fishing.FishTables")
local M = {}
M.stats = { finds = 0, misses = 0, fallbacks = 0 }

local sqrt = math.sqrt

-- ---- pure tests ---------------------------------------------------------------------------------------------------
-- does water-shape w contain (x, z)? w = { kind = "circle", x, z, r } | { kind = "rect", x0, z0, x1, z1 }
function M.contains(w, x, z)
  if w.kind == "rect" then
    return x >= math.min(w.x0, w.x1) and x <= math.max(w.x0, w.x1) and z >= math.min(w.z0, w.z1) and z <= math.max(w.z0, w.z1)
  end
  local r = w.r or 24
  return (x - w.x) ^ 2 + (z - w.z) ^ 2 <= r * r
end

-- march from (x, z) along (dx, dz): the first water shape hit within `reach`, the edge distance and the landing
-- point (MIN_CAST past the edge, inside the water, at most `cast` from Wes; a hole: its middle). shapes: list of
-- water shapes (with .area / .ref / .y / .hole). dryFn(x, z, y) (optional): true where the ground stands above the
-- water there (a + room's shore relief: the pool's circle reaches up the beach). Pure.
function M.march(shapes, x, z, dx, dz, reach, cast, dryFn)
  local l = sqrt(dx * dx + dz * dz)
  if l < 1e-6 then return nil end
  dx, dz = dx / l, dz / l
  local function wet(w, px, pz) return M.contains(w, px, pz) and not (dryFn and not w.hole and dryFn(px, pz, w.y or 0)) end
  for d = 2, reach, 2 do
    local px, pz = x + dx * d, z + dz * d
    for _, w in ipairs(shapes) do
      if wet(w, px, pz) then
        if w.hole then return { shape = w, edge = d, x = w.x, z = w.z, y = w.y or 0, dist = sqrt((w.x - x) ^ 2 + (w.z - z) ^ 2) } end
        -- the landing: as far out as the cast allows (and still water), at least MIN_CAST past the edge
        local land = d
        for e = math.min(cast, d + 60), d, -2 do
          if wet(w, x + dx * e, z + dz * e) then land = e; break end
        end
        if land < d + T.MIN_CAST and wet(w, x + dx * (d + T.MIN_CAST), z + dz * (d + T.MIN_CAST)) then land = d + T.MIN_CAST end
        -- a channel (a rect): the middle of its width along the cast
        if w.kind == "rect" then land = math.floor(d + (land - d) / 2 + 0.5) end
        -- a small pool (a basin, a pond): short of its middle (a fountain / the far rim), past the near edge
        if w.kind == "circle" and (w.r or 24) < 120 then
          local r = w.r or 24
          local okE = d
          for e = d, land do
            local px2, pz2 = x + dx * e, z + dz * e
            if (px2 - w.x) ^ 2 + (pz2 - w.z) ^ 2 < (0.45 * r) ^ 2 then break end
            okE = e
          end
          land = math.max(d + math.min(4, r * 0.2), math.min(land, okE))
        end
        return { shape = w, edge = d, x = x + dx * land, z = z + dz * land, y = w.y or 0, dist = land }
      end
    end
  end
  return nil
end

-- ---- the room's water shapes ----------------------------------------------------------------------------------------
local function roomName(f) return f and f.rec and f.rec.name end

-- the area of a `wild` ref (DEX routes it to the area's table)
local function areaOf(c, ref)
  if not ref then return nil end
  local okR, DR = pcall(require, "src.colosseum.plus.dex.DexRoute")
  local to = okR and DR.route(ref, c) or ref
  local t = c and c.encounters and (c.encounters[to] or c.encounters[ref])
  return t and t.area or nil
end
M.areaOf = areaOf

-- a SPOTS hole in world units: an open road's data is in ROAD units (the segment's frame: x across, z along), so
-- it goes through the segment's frame (road/RoadPatch state.frame:toWorld); a + room's are world already
function M.holeWorld(f, h)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if rs and rs.f == f and rs.frame and rs.frame.toWorld then
    local ok, x, z = pcall(rs.frame.toWorld, rs.frame, h.x, h.z)
    if ok and x and z then return x, z end
  end
  return h.x, h.z
end

function M.shapes(s, f)
  local out = {}
  local c = s and s.watcher and s.watcher.content
  local spots = T.SPOTS[roomName(f) or ""] or {}
  -- the + room's obstacles: pools (HmSurf water) and channels (tide)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.f == f then
    for _, o in ipairs(st.list or {}) do
      local d = o.def or {}
      if spots.skip and d.id and spots.skip[d.id] then -- (a fountain's basin)
      elseif o.kind == "water" then
        -- the surface = the drawn water disc's top (hm/HmModels: a flat disc 0.3 .. 0.5 over the obstacle)
        local a = o.actor
        local top = a and a.m and a.m.rec and a.m.rec.bmax and a.m.rec.bmax[2]
        local y = (a and a.y or d.y or o.y or 0) + (d.surface or (type(top) == "number" and top < 3 and top) or 0.5)
        out[#out + 1] = { kind = "circle", x = o.x, z = o.z, r = d.r or 24, y = y, area = d.fishArea or areaOf(c, d.wild), id = d.id, src = "water" }
      elseif o.kind == "tide" and d.x0 and d.x1 then
        out[#out + 1] = { kind = "rect", x0 = d.x0, z0 = d.z0, x1 = d.x1, z1 = d.z1, y = (d.y or 0) + (d.surface or 0.5), area = d.fishArea, id = d.id, src = "tide" }
      end
    end
  end
  for _, h in ipairs(spots.holes or {}) do
    local hx, hz = M.holeWorld(f, h)
    out[#out + 1] = { kind = "circle", x = hx, z = hz, r = h.r or 6, y = h.y or 0, hole = true, table = h.table, id = h.id, src = "hole" }
  end
  return out, spots
end

-- the road's water zone in front of Wes (RoadPatch): a shape made for the probe point
local function roadWater(s, f, x, z, dx, dz, reach, cast)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if not (rs and rs.f == f and rs.seg and rs.seg.waterAt) then return nil end
  -- the road's rivers / pools / sea (road/RoadRiver.waterAt: "deep" | "shallow" are water, a level each)
  local function wet(px, pz)
    local ok, cls, lv = pcall(rs.seg.waterAt, px, pz)
    if ok and (cls == "deep" or cls == "shallow") and type(lv) == "number" then return lv end
    return nil
  end
  local edge
  for d = 4, reach, 4 do if wet(x + dx * d, z + dz * d) then edge = d; break end end
  if not edge then return nil end
  local land = edge
  for e = math.min(cast, edge + 60), edge, -4 do if wet(x + dx * e, z + dz * e) then land = e; break end end
  if land < edge + T.MIN_CAST and wet(x + dx * (edge + T.MIN_CAST), z + dz * (edge + T.MIN_CAST)) then land = edge + T.MIN_CAST end
  local lx, lz = x + dx * land, z + dz * land
  local y = wet(lx, lz) or f.player.y
  local c = s.watcher.content
  local area
  for _, b in pairs(rs.segDef and rs.segDef.biomes or {}) do
    local a = type(b) == "table" and areaOf(c, b.table)
    if a then area = a; break end
  end
  return { shape = { kind = "road", area = area, src = "road" }, edge = edge, x = lx, z = lz, y = y, dist = land }
end

-- the fish table for a found spot: { ref, tbl, area, why }
function M.table(s, f, hit, spots)
  local c = s.watcher.content
  local w = hit.shape
  if w.table and T.TABLES[w.table] then return "fish." .. w.table, T.TABLES[w.table], w.area or T.TABLES[w.table].area, "spot" end
  local area = w.area or spots.area
  if area then
    for ref, t in pairs(c.encounters or {}) do
      if type(t) == "table" and t.area == area and t.method == "fish" and not t.runtime and not tostring(ref):find("^items%.fish_") then return ref, t, area, "area" end
    end
  end
  if spots.table and T.TABLES[spots.table] then return "fish." .. spots.table, T.TABLES[spots.table], area, "room" end
  -- the fallback: the area's own levels (or the room's first water table's), the water's kind
  if not area then
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    for _, o in ipairs(HO and HO.state and HO.state.list or {}) do
      local a = o.def and areaOf(c, o.def.wild)
      if a then area = a; break end
    end
  end
  local kind = spots.kind or ((area and T.SEA[area]) and "sea" or "fresh")
  local fb = area and T.fallback(c.encounters, area, kind)
  if fb then M.stats.fallbacks = M.stats.fallbacks + 1; return "fish.fallback_" .. area, fb, area, "fallback" end
  -- nothing known about this water: the canal's early band
  return "fish.canal", T.TABLES.canal, area, "default"
end

-- the spot in front of Wes: { x, y, z, edge, dist, ref, tbl, area, why, src } or nil
function M.find(s, f, cast)
  local p = f and f.player
  if not p then return nil end
  local fr = math.rad(p.facing or 0)
  local dx, dz = math.sin(fr), math.cos(fr)
  cast = cast or T.RODS[1].cast
  local shapes, spots = M.shapes(s, f)
  -- the shore relief of a + room (hm/HmGround's floor: terrain relief + surfaces up to the water)
  local dry
  local co = f.coll
  if co and co.relief and co.floorAt then
    dry = function(x, z, y) local okF, h = pcall(co.floorAt, co, x, z, y, 0.5); return okF and type(h) == "number" and h > y + 0.05 end
  end
  local hit = M.march(shapes, p.x, p.z, dx, dz, T.REACH, cast, dry) or roadWater(s, f, p.x, p.z, dx, dz, T.REACH, cast)
  -- a + room whose water is the room itself (the items round's `fishArea`): straight ahead at the cast distance
  if not hit then
    local def = f.rec and f.rec.plusRoom
    if def and def.fishArea then hit = { shape = { kind = "room", area = def.fishArea, src = "room" }, edge = 10, x = p.x + dx * 30, z = p.z + dz * 30, y = p.y, dist = 30 } end
  end
  if not hit then M.stats.misses = M.stats.misses + 1; return nil end
  -- an open road's pool / river: the surface is the road water's own level there (the obstacle's y is its bed)
  do
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local rs = RP and RP.state
    if rs and rs.f == f and rs.seg and rs.seg.waterAt and not hit.hole then
      local okW, cls, lv = pcall(rs.seg.waterAt, hit.x, hit.z)
      if okW and (cls == "deep" or cls == "shallow") and type(lv) == "number" then hit.y = lv + 0.15 end
    end
  end
  local ref, tbl, area, why = M.table(s, f, hit, spots)
  hit.ref, hit.tbl, hit.area, hit.why, hit.src = ref, tbl, area, why, hit.shape.src
  hit.hole = hit.shape.hole
  M.stats.finds = M.stats.finds + 1
  return hit
end

return M
