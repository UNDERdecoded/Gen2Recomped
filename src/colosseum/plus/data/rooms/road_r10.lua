-- COLOSSEUM+ POSTGAME round 15: road segment R10 "THE CALDERA ROAD", MT. BATTLE -> SUNSCAR CALDERA (COLOSSEUM_PLUS.md 15.3: "(east)
-- -> Sunscar Caldera, opens with E4; lava rock, vents - a geologist's camp, a dry well"; Lv 52-58). ORIGINAL data only (the terrain is
-- generated from these numbers; the bike, music, battle stage, people and library / disc pieces by reference; the dry well is an
-- original model, library_pg15). ROAD units: z along the road from Mt. Battle, x across (+ = the rider's left).
-- The way: out of R5's CALDERA ROAD gate just before Mt. Battle (quests/r10.lua: it opens with E4 THE DRY SEASON) east across
-- black VOLCANIC country - ash flats, basalt, cinder cones, LAVA pools and a flow off the road that block the way, steam vents
-- (original3.lava_vent) - THE GEOLOGISTS' CAMP (rest + save, FLY), THE DRY WELL (a well the drought emptied; a hidden find in
-- it), three roadside trainers, under THE VOLCANO's cone ahead, to the SUNSCAR CALDERA's rim trailhead (the b end: the RIM
-- TRAIL's landing, plus:e4_rim). The a end is Mt. Battle itself (RoadPatch's own hand-off); the b end is joined by
-- umbral/R13Road (M.JOINS); RoadNet.between never picks this road. Wild: DEX's own R10 tables (dex_roads.r10_*).
-- BUILDABLE: two open, flattened lots (segment.buildable) left clear for the BUILD agent's outposts.
local LEN = 10240
local CURVE = { { 0, 0 }, { 1500, 0 }, { 3000, -240 }, { 5200, 220 }, { 7400, -180 }, { 9090, 0 }, { LEN, 0 } }
local room = {
  kind = "room",
  id = "plus:road_r10",
  base = "D2_out",
  title = "R10 The Caldera Road",
  road = "R10",
  entries = {
    { 0, 0, 1150, 0 },            -- 1 the a end (riding out of Mt. Battle)
    { 0, 0, 9090, 180 },          -- 2 the b end (riding out of the caldera's trailhead)
    { -260, 0, 3600, 270 },       -- 3 FLY: THE GEOLOGISTS' CAMP (on the road's edge, looking at it)
    { 60, 0, 1750, 0 },           -- 4 on foot in from R5's CALDERA ROAD gate (the bike waits beside)
    { 20, 0, 8500, 180 },         -- 5 on foot in from the RIM TRAIL's landing (the caldera's road gate)
  },
  segment = {
    id = "R10",
    title = "R10 THE CALDERA ROAD",
    seed = 103,
    grade = 120,
    dir = 80,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 4 },  -- 8,192 x 10,240 u, 20 chunks
    curve = CURVE,
    a = { place = "D2_out", entry = 1, title = "MT. BATTLE", impostor = { style = "mountain" } },
    b = { place = "D2_out", entry = 1, title = "SUNSCAR CALDERA", impostor = { pieces = false } },
    stage = "M2_out_bf",
    terrain = { outcrop = 0.55, outcropH = 150, relief = 1.15, dunes = 0.2, tint = { [1] = { 96, 88, 84 }, [2] = { 104, 96, 90 }, [4] = { 70, 62, 62 } } },
    decor = { style = "canyon", every = 560, flavour = "desert", place = {} },
    biomes = {
      sand = { table = "dex_roads.r10_sand", night = "dex_roads.r10_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r10_sand", night = "dex_roads.r10_night", rate = 0.05 },
      ash = { table = "dex_roads.r10_sand", night = "dex_roads.r10_night", rate = 0.06 },
      rock = { table = "dex_roads.r10_rock", night = "dex_roads.r10_night", rate = 0.06 },
    },
    regions = {
      { id = "r10_volcanic", kind = "volcanic", z0 = -1500, z1 = LEN + 1500, blend = 1400,
        biomes = { ash = { table = "dex_roads.r10_sand", night = "dex_roads.r10_night", rate = 0.06 }, rock = { table = "dex_roads.r10_rock", night = "dex_roads.r10_night", rate = 0.06 } } },
    },
    -- THE VOLCANO ahead (drawn only: road/RoadBiomeFx - a far cone, crater glow, smoke): the caldera the road climbs toward
    volcano = { x = 1800, z = 15400, r = 4600, h = 3600, crater = 900 },
    -- LAVA off the road (blocks walking and riding; road/RoadBiome): two pools and a flow down from the cone, never on the road
    lava = {
      pools = { { id = "r10_lava_a", x = 640, z = 2600, r = 120 }, { id = "r10_lava_b", x = -720, z = 6100, r = 140 } },
      flows = { { id = "r10_flow_a", w = 54, pts = { { 2400, 7600 }, { 1800, 7900 }, { 1200, 8050 }, { 760, 8120 } } } },
    },
    stops = {
      { id = "geo_camp", title = "THE GEOLOGISTS' CAMP", kind = "camp", x = -470, z = 3600, r = 280, fly = 3,
        decor = { { "original.camp_tent", -60, 70, 80, 1.0 }, { "original.camp_tent", -80, -60, 100, 0.95 }, { "original.campfire", 30, 10, 0, 1.0 },
          { "legends.scope_small", 50, -80, 70, 1.0 }, { "original3.workbench", -10, 110, 90, 0.8 }, { "original3.lantern_post", 60, 60, 90, 1.0 },
          { "outskirt.drums_green_pair", -120, 10, 20, 0.9 }, { "pyrite.crates_low", -110, -120, 30, 0.8 }, { "legends.sighting_stone", 90, 130, 90, 0.7 } } },
      { id = "dry_well", title = "THE DRY WELL", kind = "overlook", x = 200, z = 6900, r = 240,
        decor = { { "pg15.dry_well", 0, 0, 200, 1.1 }, { "desert.boulder_e", 70, 50, 0, 1.0 }, { "desert.rock_flat_b", -60, 70, 90, 1.0 },
          { "original3.dry_grass", 40, -60, 0, 1.0 }, { "original3.lava_vent", -120, -90, 0, 1.0, solid = false } } },
    },
    flats = {
      { id = "geo_camp", x = -470, z = 3600, r = 140, ramp = 220, y = 50, road = false },   -- (y: the road's own height there)
      { id = "dry_well", x = 200, z = 6900, r = 110, ramp = 200, y = -28, road = false },
      { id = "r10_lot1", x = 620, z = 4700, r = 160, ramp = 240, y = 6, road = false },    -- BUILDABLE (segment.buildable)
      { id = "r10_lot2", x = -560, z = 8000, r = 150, ramp = 240, y = -14, road = false },
    },
    -- postgame15: open flat ground left clear for the BUILD agent's outposts (no decor / scatter / people / finds on them)
    buildable = {
      { id = "r10_lot1", x = 620, z = 4700, r = 150, note = "ash flat on the rider's left past the first pool, half way to the well" },
      { id = "r10_lot2", x = -560, z = 8000, r = 140, note = "basalt shelf on the rider's right before the trailhead climb" },
    },
  },
  npcs = {
    { id = "r10_geologist", char = 52, x = -420, y = 18, z = 3560, f = 90, talk = "r10.talk_geologist", name = "r10.geologist_name" },
    { id = "r10_hess", char = 23, x = 120, y = 18, z = 2300, f = 270, trainer = "r10.hess", sight = 70, name = "r10.hess_name" },
    { id = "r10_dallow", char = 43, x = -150, y = 18, z = 5400, f = 90, trainer = "r10.dallow", sight = 70, name = "r10.dallow_name" },
    { id = "r10_kemp", char = 12, x = 150, y = 18, z = 7800, f = 270, trainer = "r10.kemp", sight = 70, name = "r10.kemp_name" },
  },
  obstacles = {
    { id = "r10_well_sign", kind = "sign", x = 110, y = 0, z = 6770, f = 60, look = "r10.well_sign", piece = "original3.signpost_old", _legendSign = "r10" },
    { id = "r10_camp_sign", kind = "sign", x = -300, y = 0, z = 3420, f = 270, look = "r10.camp_sign", piece = "original3.signpost_old", _legendSign = "r10" },
  },
  finds = {
    { id = "r10_box1", x = -120, z = 2900, item = 21, n = 1, f = 90 },              -- by the road: a HYPER POTION
    { id = "r10_box2", x = -520, z = 3480, item = 95, n = 1, f = 90 },              -- at the camp: a FIRE STONE
    { id = "r10_hid1", x = 200, z = 6874, item = 110, n = 1, hidden = true },       -- at the dry well's rim (A looks down it): a NUGGET
    { id = "r10_box3", x = 310, z = 5600, item = 23, n = 2, f = 270 },              -- on the ash flats: FULL HEAL x2
    { id = "r10_hid2", x = -200, z = 8800, item = 68, n = 1, hidden = true },        -- by the trailhead: a RARE CANDY
  },
}

-- the road's furniture: cinder cones and basalt by the road, steam vents in the ash, the trailhead's posts near the b end
do
  local place = room.segment.decor.place
  local more = {
    { "original3.lava_vent", 360, 2100, 0, 1.0, solid = false }, { "original3.lava_vent", -340, 4700, 0, 1.1, solid = false },
    { "original3.lava_vent", 300, 8300, 0, 1.0, solid = false }, { "original3.lava_vent", -260, 6900, 0, 0.9, solid = false },
    { "mt_battle.magma_rock", 520, 3000, 30, 1.4 }, { "mt_battle.magma_rock", -620, 5200, 200, 1.6 }, { "mt_battle.magma_rock", 700, 7600, 90, 1.3 },
    { "desert.rock_shards", -300, 2300, 0, 1.3 }, { "desert.rock_shards", 380, 5900, 60, 1.2 }, { "desert.boulder_f", -380, 7300, 30, 1.2 },
    { "desert.stone_peak_a", 2400, 5200, 0, 16 }, { "desert.stone_peak_b", -2600, 8000, 0, 15 },
    { "original.road_gate_post", -150, 8960, 0, 1.0 }, { "original.road_gate_post", 150, 8960, 0, 1.0 }, { "original3.lantern_post", -120, 8900, 0, 1.0 },
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
end

local PARK = { id = "r10_crawler", flag = "crawl16.at_r10", x = 650, z = 5900, y = -46 }   -- postgame16 (y: the road's height there)
-- postgame16: THE COLLECTOR'S CRAWLER PARKED here (COLOSSEUM_PLUS.md 15.3: "a moving stop: it drives a loop over R10 / R13 / R14 and
-- can be boarded where it parks"). After E13 the crawler's freed driver (quests/crawl16.lua, in its CARGO HOLD) drives it where Wes
-- asks; while `crawl16.at_<road>` holds it stands here: the hull (the crawler kit's pieces in the crawler's own frame, bow toward the
-- b end), the stern ramp's BOARDING DOOR into the hold, and entry 6 at the ramp's foot (the hold's way out comes back here).
do
  local CRAWLER = { -- { piece, ox, oy, oz, rot } (plus/spire/CrawlerField's frame: bow at -oy)
    { "crawler.track_band", 38, 0, 0, 0 }, { "crawler.track_wheels", 38, 0, 0, 0 }, { "crawler.track_band", -38, 0, 0, 180 }, { "crawler.track_wheels", -38, 0, 0, 180 },
    { "crawler.hull_bow", 0, 0, 0, 0 }, { "crawler.hull_section", 0, -22.5, 0, 0 }, { "crawler.hull_section", 0, 12.5, 0, 0 }, { "crawler.hull_section", 0, 47.5, 0, 0 },
    { "crawler.hull_section", 0, 82.5, 0, 0 }, { "crawler.hull_stern", 0, 0, 0, 0 }, { "crawler.racks", 0, 0, 0, 0 }, { "crawler.racks", 0, 0, 0, 180 },
    { "crawler.stack", 22, 80, 0, 0 }, { "crawler.stack", -22, 80, 0, 0 }, { "crawler.bridge", 0, -55, 72, 0 }, { "crawler.crane", 0, 30, 72, 0 },
  }
  local P = PARK
  local when = { flag = P.flag }
  room.props = room.props or {}
  for i, p in ipairs(CRAWLER) do
    room.props[#room.props + 1] = { id = P.id .. "_" .. i, piece = p[1], x = P.x + p[2], y = P.y + p[4], z = P.z - p[3], f = p[5], solid = false, noSeat = true, when = when, crawlerPark = true }
  end
  room.doors = room.doors or {}
  room.doors[#room.doors + 1] = { id = P.id .. "_board", x = P.x, y = P.y, z = P.z - 136, r = 14, h = 4000, to = { room = "plus:e13_hold", entry = 1 }, when = when }
  room.entries[6] = { P.x, P.y, P.z - 168, 0 }   -- 6: out of the crawler's hold, at the ramp's foot (turned back to it: the camera frames the crawler, never inside its hull)
  room.segment.stops[#room.segment.stops + 1] = { id = P.id, title = "THE COLLECTOR'S CRAWLER", kind = "overlook", x = P.x, z = P.z, r = 260 }
  room.segment.flats[#room.segment.flats + 1] = { id = P.id, x = P.x, z = P.z, r = 190, ramp = 220, y = P.y, road = false }
end
return room
