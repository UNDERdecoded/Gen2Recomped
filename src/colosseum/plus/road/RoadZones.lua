-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 5: ENCOUNTERS OFF THE BIKE and STOPS
-- (COLOSSEUM_PLUS.md 15.4, decisions OR2 / OR3 / OR6).
--
--   * ON THE BIKE: never a wild battle (OR2). Not even a roll.
--   * ON FOOT anywhere: the chunk's BIOME ZONE grid (Terrain: 16 x 16 cells
--     of 128 u; 0 = the road and its shoulder = none) names a surface kind;
--     the segment's `biomes` map that kind to a + encounter table (and a
--     `night` table for the real clock's night phase) with a rate; the roll
--     is PlusBattle.roll (one roll per PlusBattle.STEP units walked, the
--     same rule as + zones); 8 steps (7 u each, the field's step) of GRACE
--     after getting off (15.4).
--   * A STOP's own zones are ordinary + room zones (boxes, PlusField rolls
--     them); inside a stop's circle the biome roll is skipped (the stop's
--     own zones override it; the camp ground itself is calm).
--   * STOPS: a marker circle by the road (`segment.stops`); riding or walking
--     into it shows its name and "GET OFF" (once per visit); the + store keeps
--     which stops were seen (road record).

local B = require("src.colosseum.plus.PlusBattle")

local M = {}
M.GRACE_STEPS = 40     -- road3 (user: wild POKeMON far too often): ~280 u on foot after getting off before any roll (was 8)
M.RATE_SCALE = 0.15    -- road3: every road / biome / region rate x this (0.05-0.08 per 8 u became one battle every ~3 s of walking;
                       -- now ~one per 15-25 s - the GBA games' grass pace on open ground)
M.FIELD_STEP = 7.0
M.KIND_NAMES = { [1] = "sand", [2] = "hardpan", [3] = "road", [4] = "rock",
  [5] = "water", [6] = "shore", [7] = "wash", [8] = "green" } -- ROAD round 1: rivers / washes / oases (Terrain kinds 5-8)
M.KIND_NAMES[9], M.KIND_NAMES[10], M.KIND_NAMES[11] = "forest", "ash", "lava" -- road3: forest floor / volcanic ash / lava (road/RoadBiome)
M.stats = { rolls = 0, starts = 0, skippedStop = 0, skippedGrace = 0, stopsEntered = 0 }

M.FALLBACK = { shore = "sand", green = "sand", wash = "hardpan" }
M.FALLBACK.forest, M.FALLBACK.ash = "green", "rock" -- road3

-- the biome entry for a zone value + clock phase (pure)
function M.biome(segDef, zone, phase, region)
  if not zone or zone == 0 then return nil end
  local name = M.KIND_NAMES[zone] or ""
  local bs = segDef and segDef.biomes
  local rb = region and type(region.biomes) == "table" and region.biomes -- road3: a region's own tables (road/RoadBiome, the seabed's regions); else the segment's
  if rb then local e = rb[name] or rb[M.FALLBACK[name] or ""] or rb.all; if e then return M.entry(e, phase, name, region) end end
  local b = bs and bs[name]
  -- ROAD round 1: a segment without its own shore / wash / green table walks them as its sand / hardpan
  if not b and bs and M.FALLBACK[name] then b = bs[M.FALLBACK[name]] end
  if not b then return nil end
  local tbl = (phase == "night" and b.night) or b.table
  return { table = tbl, rate = (b.rate or 0.1) * M.RATE_SCALE, stage = b.stage, kind = name }
end

-- road3: one biome entry -> the roll record (a region's `all` table)
function M.entry(b, phase, name, region)
  local tbl = (phase == "night" and b.night) or b.table
  return { table = tbl, rate = (b.rate or 0.1) * M.RATE_SCALE, stage = b.stage, kind = name, region = region and region.id }
end

-- is (x, z) inside one of the room's own (stop) zones?
function M.inStopZone(set, p)
  for _, z in ipairs(set and set.zones or {}) do
    if math.abs(p.x - z.x) <= z.w and math.abs(p.z - z.z) <= z.d then return z end
  end
  return nil
end

-- the stop whose circle holds (x, z)
function M.stopAt(segDef, x, z)
  for _, s in ipairs(segDef and segDef.stops or {}) do
    local r = s.r or 200
    if (x - s.x) ^ 2 + (z - s.z) ^ 2 <= r * r then return s end
  end
  return nil
end

-- per frame (road/RoadPatch): st = the road state, pf = PlusField
function M.update(st, session, f, dt)
  local p = f.player
  local segDef = st.segDef
  -- stops: a banner on entering one
  -- round 6: stops are in road units (road/RoadFrame)
  local function roadPt(x, z) if st.frame then return st.frame:toLocal(x, z) end return x, z end
  local stop = M.stopAt(segDef, roadPt(st.mode == "ride" and st.x or p.x, st.mode == "ride" and st.z or p.z))
  if stop and st.stopId ~= stop.id then
    st.stopId = stop.id
    st.banner = { stop = stop, t = 4 }
    M.stats.stopsEntered = M.stats.stopsEntered + 1
    local rec = require("src.colosseum.plus.road.RoadNet").record(session.store)
    rec.stops = rec.stops or {}
    if not rec.stops[stop.id] then rec.stops[stop.id] = true; session.store.dirty = true end
  elseif not stop then st.stopId = nil end
  if st.banner then st.banner.t = st.banner.t - dt; if st.banner.t <= 0 then st.banner = nil end end
  -- encounters: on foot only
  local last = st.lastFoot
  if st.mode ~= "foot" or f.battle or (f.events and f.events.phase) then st.lastFoot = nil; return end
  -- ROAD round 1: surfing rolls the water's own table (hm/HmSurf), never the land's
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  if HS and HS.state then st.lastFoot = nil; M.stats.skippedSurf = (M.stats.skippedSurf or 0) + 1; return end
  do local GL = package.loaded["src.colosseum.plus.glide.Glide1"]; if GL and GL.gliding() then st.lastFoot = nil; return end end -- glide1: nothing jumps out of the grass at a man in the air
  st.lastFoot = { x = p.x, z = p.z }
  if not last then return end
  local d = math.sqrt((p.x - last.x) ^ 2 + (p.z - last.z) ^ 2)
  if d <= 0 or d > 20 then return end
  st.footDist = (st.footDist or 0) + d
  if st.footDist < M.GRACE_STEPS * M.FIELD_STEP then M.stats.skippedGrace = M.stats.skippedGrace + 1; return end
  local pf = session.field
  if (pf.zoneCool or 0) > 0 then return end
  local set = pf:roomSet(f)
  -- inside a stop's circle only its own zones roll (the camp ground itself is calm)
  if M.inStopZone(set, p) or M.stopAt(segDef, roadPt(p.x, p.z)) then M.stats.skippedStop = M.stats.skippedStop + 1; return end
  local zone = st.coll.zoneAt and st.coll:zoneAt(p.x, p.z) or 0
  st.zone = zone
  local region = st.seg and st.seg.regionAt and st.seg.regionAt(roadPt(p.x, p.z)) or nil -- road3
  local b = M.biome(segDef, zone, st.light and st.light.phase, region)
  st.biome = b
  if not b then return end
  st.zoneState = st.zoneState or {}
  local zs = st.zoneState[b.table] or {}
  st.zoneState[b.table] = zs
  M.stats.rolls = M.stats.rolls + 1
  if B.roll(zs, d, b.rate, pf.random or math.random) then
    M.stats.starts = M.stats.starts + 1
    st.lastWild = { table = b.table, kind = b.kind, x = p.x, z = p.z }
    pf:startWild(b.table, "biome_" .. b.kind, b.stage or segDef.stage)
  end
end

return M
