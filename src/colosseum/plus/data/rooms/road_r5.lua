-- COLOSSEUM+ OPEN ROAD, ROAD round 1: road segment R5 "The Valley Road", Agate Village <-> Mt. Battle
-- (COLOSSEUM_PLUS.md 15.3). ORIGINAL data only: the terrain is generated from these numbers at run time
-- (road/Terrain), the two places are disc rooms named by reference, the bike / music / battle stage /
-- people / water / props are the player's own disc data by reference. Positions are ROAD units (z along
-- the road from Agate, x across: + = the rider's left riding toward Mt. Battle); the segment is turned
-- the way the world map shows (Mt. Battle lies east of Agate there: ~105 deg).
-- The TOBIN RIVER (road/RoadRiver) comes down from the hills, crosses the road on a BRIDGE (z ~7,000),
-- runs a long calm reach west of the road (a SURF section beside RIVERBEND CAMP), turns back through
-- RAPIDS and crosses the road again at a FORD (z ~16,000).
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r5",
  base = "M3_out",
  title = "R5 The Valley Road",
  road = "R5",
  entries = {
    { 0, 0, 1150, 0 },         -- from Agate Village
    { 0, 0, 25474, 180 },      -- from Mt. Battle
    { -2200, 0, 11064, 270 },  -- FLY to Riverbend Camp, beside the ferryman
    { -980, 0, 21500, 270 },   -- FLY to the foothill spring
  },
  segment = {
    id = "R5",
    title = "R5 The Valley Road",
    seed = 41,
    grade = 300,
    dir = 105,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 12 },  -- 8,192 x 26,624 u, 52 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 4000, -500 }, { 7000, -300 }, { 10000, 400 }, { 13000, 900 }, { 16000, 300 },
      { 19000, -400 }, { 22000, -200 }, { 25524, 0 }, { 26624, 0 } },
    a = { place = "M3_out", entry = 1, title = "AGATE VILLAGE", impostor = { style = "village" } },
    b = { place = "D2_out", entry = 1, title = "MT. BATTLE", impostor = { style = "mountain" } },
    stage = "M3_out_bf",
    -- scrub foothills: greener sand, more relief, few mesas
    terrain = { relief = 1.25, dunes = 0.6, outcrop = 0.7, outcropH = 140,
      tint = { [1] = { 196, 184, 132 }, [2] = { 178, 164, 118 }, [8] = { 104, 138, 78 } } },
    decor = { style = "green", every = 480,
      place = { { "desert.rock_ledge", 1100, 23600, 20, 3 }, { "signage.signpost", 260, 23400, 90, 1.4 } } },
    rivers = {
      { id = "tobin", water = "river", width = 100, bank = 60, valley = 280, depth = 24, level = { 40, -40 },
        pts = { { 3800, 2500 }, { 2200, 5000 }, { -300, 7000 }, { -1700, 8600 }, { -2600, 10500 }, { -2300, 13000 },
          { -900, 15000 }, { 300, 16000 }, { 1800, 17500 }, { 3200, 19500 }, { 3800, 21500 } },
        fords = { { 16550, 17450 } },          -- the second crossing (s ~16,994): shallow, ridable
        rapids = { { 15100, 16450 } },         -- the bend above the ford
        surf = { { 9600, 12800, wild = "roads.r5_river", rate = 0.036 } } }, -- the calm reach by Riverbend Camp
    },
    pools = {
      { id = "r5_spring", x = -1144, z = 21500, r = 115, depth = 14, flat = 200, wild = "roads.r5_spring", rate = 0.036 },
    },
    biomes = {
      sand = { table = "roads.r5_scrub", night = "roads.r5_night", rate = 0.05 },
      hardpan = { table = "roads.r5_flats", night = "roads.r5_night", rate = 0.05 },
      rock = { table = "roads.r5_rocks", rate = 0.06 },
      shore = { table = "roads.r5_shore", night = "roads.r5_night", rate = 0.08 },
      green = { table = "roads.r5_scrub", night = "roads.r5_night", rate = 0.06 },
    },
    stops = {
      { id = "riverbend", title = "RIVERBEND CAMP", kind = "camp", x = -2330, z = 11064, r = 330, fly = 3,
        decor = { { "original.camp_tent", 90, -70, 250, 1 }, { "original.campfire", 40, 20, 0, 1 }, { "outskirt.crate_weathered_b", 110, 60, 30, 1 },
          { "mt_battle.bush_a", 160, -150, 0, 1.2 }, { "mt_battle.fern_cluster_a", -40, 140, 0, 1.2 }, { "original.palm_short", 170, 140, 0, 1.3 } } },
      { id = "r5_spring", title = "FOOTHILL SPRING", kind = "oasis", x = -1144, z = 21500, r = 380, fly = 4,
        decor = { { "original.palm_short", 150, 40, 0, 1.4 }, { "original.palm_short", -120, 110, 40, 1.2 }, { "phenac.palm", 60, -160, 0, 1.2 },
          { "original.reeds", 120, -80, 0, 1 }, { "original.reeds", -130, -60, 60, 1 }, { "original.lily_pads", 40, 30, 0, 1, solid = false },
          { "mt_battle.fern_cluster_b", -170, 40, 0, 1.2 }, { "desert.boulder_e", 190, -40, 0, 1 } } },
      { id = "rapids", title = "TOBIN RAPIDS", kind = "overlook", x = -500, z = 15200, r = 260,
        decor = { { "desert.boulder_b", -30, 20, 0, 1.1, solid = false }, { "desert.boulder_c", 40, -40, 40, 0.9, solid = false },
          { "desert.boulder_d", -60, -70, 80, 1, solid = false } } },
    },
  },
  npcs = {
    { id = "r5_keeper", char = 14, x = -2260, y = 18, z = 11064, f = 270, talk = "roads.talk_r5_keeper", name = "roads.r5_keeper_name" },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 4,
  entries = { { -1440, 0, 11064, 91 }, { -1500, 0, 11064, 91 }, { -1500, 0, 11064, 91 }, { -1500, 0, 11064, 91 }, { -950, 0, 3230, 0 } },
  npcs = {
    {
      id = "riverbend_folk1",
      char = 53,
      x = -1530,
      y = 20,
      z = 11124,
      f = 90,
      talk = "roads2.line_riverbend_folk1",
      name = "roads2.riverbend_folk1_name",
    },
    {
      id = "riverbend_folk2",
      char = 49,
      x = -1480,
      y = 20,
      z = 10974,
      f = 90,
      talk = "roads2.line_riverbend_folk2",
      name = "roads2.riverbend_folk2_name",
    },
    {
      id = "riverbend_folk3",
      char = 12,
      x = -1620,
      y = 20,
      z = 11094,
      f = 90,
      talk = "roads2.line_riverbend_folk3",
      name = "roads2.riverbend_folk3_name",
    },
    {
      id = "riverbend_tr1",
      char = 49,
      x = -1540,
      y = 20,
      z = 11284,
      f = 180,
      trainer = "roads2.river_oda",
      sight = 60,
      name = "roads2.riverbend_tr1_name",
    },
    { id = "r5_rt1", char = 16, x = 985, y = 18, z = 14000, f = 270, trainer = "roads2.r5_rt1", sight = 70, name = "roads2.r5_rt1_name" },
    { id = "r5_rt2", char = 11, x = -243, y = 18, z = 24500, f = 90, trainer = "roads2.r5_rt2", sight = 70, name = "roads2.r5_rt2_name" },
    {
      id = "r5_patrol_npc",
      char = 30,
      x = -64,
      y = 18,
      z = 23500,
      f = 180,
      talk = "roads2.ev_r5_patrol",
      when = { flag = "roads2.r5_patrol_cleared", is = false },
      name = "roads2.r5_ev_name",
    },
  },
  doors = { { id = "to_r5_bankcave", x = -950, y = 0, z = 3200, r = 14, h = 4000, to = { room = "plus:r5_bankcave", entry = 1 } } },
  props = {
    { id = "riverbend_lamp1", piece = "lights.street_lamp", x = -1460, y = 20, z = 10944, f = 1 },
    { id = "riverbend_lamp2", piece = "lights.street_lamp", x = -1460, y = 20, z = 11184, f = 1 },
    { id = "riverbend_lamp3", piece = "lights.street_lamp", x = -1620, y = 20, z = 10944, f = 1 },
    { id = "riverbend_lamp4", piece = "lights.street_lamp", x = -1620, y = 20, z = 11184, f = 1 },
    { id = "riverbend_prop1", piece = "mt_battle.bush_a", x = -1650, y = 20, z = 11184, f = 1 },
    { id = "riverbend_prop2", piece = "mt_battle.fern_cluster_a", x = -1460, y = 20, z = 11214, f = 1 },
    { id = "riverbend_prop3", piece = "original.palm_short", x = -1660, y = 20, z = 10944, f = 1 },
    { id = "riverbend_prop4", piece = "original.campfire", x = -1520, y = 20, z = 11064, f = 1 },
    { id = "riverbend_sign", piece = "signage.signpost", x = 527, y = 20, z = 10894, f = 91 },
  },
  zones = { { id = "riverbend_wild", x = -1500, y = 20, z = 11064, w = 330, d = 330, h = 400, table = "roads2.r5_riverbend", rate = 0.03 } },
  finds = {
    { id = "riverbend_f1", x = -1680, z = 11314, item = 22, n = 2 },
    { id = "riverbend_f2", x = -1440, z = 10804, item = 65, n = 1, hidden = true },
    { id = "r5_box1", x = -134, z = 4200, item = 21, n = 1 },
    { id = "r5_charm", x = -944, z = 21700, item = 67, n = 1, hidden = true },
  },
  buildings = {
    {
      id = "riverbend_rest",
      style = "agate",
      kit = "shell_shop",
      x = -1650,
      y = 20,
      z = 10894,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:riverbend_rest", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:riverbend_rest",
        title = "RIVERBEND INN",
        w = 140,
        d = 100,
        dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "riverbend_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_riverbend", name = "roads2.riverbend_nurse_name" } },
      },
    },
    {
      id = "riverbend_mart",
      style = "agate",
      kit = "shell_shop",
      x = -1500,
      y = 20,
      z = 10894,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:riverbend_mart", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:riverbend_mart",
        title = "RIVER TRADER",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "riverbend_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_riverbend", name = "roads2.riverbend_clerk_name" } },
      },
    },
    {
      id = "riverbend_house",
      style = "agate",
      kit = "shell_house",
      x = -1350,
      y = 20,
      z = 10894,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:riverbend_house", entry = 1 }, back = 8, r = 22 },
      interior = {
        room = "plus:riverbend_house",
        title = "FERRY FAMILY HOUSE",
        w = 140,
        d = 100,
        dress = "home_wood",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "riverbend_asker", char = 48, x = 20, y = 0, z = -26, f = 180, talk = "roads2.quest_riverbend", name = "roads2.riverbend_asker_name" } },
      },
    },
    { id = "riverbend_side1", style = "agate", kit = "shell_tower", x = -1800, y = 20, z = 11044, f = 1, door = false },
    { id = "riverbend_side2", style = "agate", kit = "shell_house2", x = -1530, y = 20, z = 11314, f = 181, door = false },
    { id = "riverbend_side3", style = "agate", kit = "shell_hut", x = -1200, y = 20, z = 11044, f = 1, door = false },
    { id = "riverbend_side4", style = "agate", kit = "shell_hut", x = -1380, y = 20, z = 11334, f = 181, door = false },
  },
  stops = {
    { id = "riverbend", title = "RIVERBEND", kind = "outpost", x = -1500, z = 11064, r = 440, fly = 5 },
    { id = "r5_bankcave", title = "TOBIN BANK CAVE", kind = "cave", x = -950, z = 3200, r = 160 },
  },
  events = {
    {
      id = "r5_patrol",
      kind = "roadblock",
      title = "CIPHER RIVER PATROL",
      z = 23500,
      r = 240,
      trainer = "roads2.r5_ev",
      cleared = "roads2.r5_patrol_cleared",
      script = "roads2.ev_r5_patrol",
      npc = "r5_patrol_npc",
    },
  },
  flats = { { id = "riverbend", x = -1500, z = 11064, r = 330, ramp = 420, y = 20, road = false } },
  decor = {
    { "desert.rock_ledge", -1020, 3180, 0, 1.6 },
    { "desert.rock_ledge", -880, 3180, 180, 1.6 },
    { "desert.hoodoo_pair", -950, 3110, 0, 1.4 },
    { "desert.boulder_b", -1060, 3230, 40, 1.2 },
  },
}
do
  local function add(t, k, list) t[k] = t[k] or {}; for _, e in ipairs(list or {}) do t[k][#t[k] + 1] = e end end
  local n0 = #room.entries
  if n0 ~= R2.base then error(("road2: %s has %d entries, expected %d"):format(room.id, n0, R2.base)) end
  for _, e in ipairs(R2.entries) do room.entries[#room.entries + 1] = e end
  for _, k in ipairs({ "npcs", "doors", "props", "zones", "finds", "buildings" }) do add(room, k, R2[k]) end
  local seg = room.segment
  for _, k in ipairs({ "stops", "events", "flats" }) do add(seg, k, R2[k]) end
  seg.decor = seg.decor or {}
  add(seg.decor, "place", R2.decor)

end
-- ROAD round 3 (COLOSSEUM_PLUS.md 15.17): BIOMES from the world map (road/RoadBiome). The world map paints Agate in
-- green FOREST, then brown FOOTHILLS cut by blue streams (the Tobin) climbing toward Mt. Battle, which sits on the
-- map's dark, highest peak: so the Valley Road leaves the forest for foothills, and its last stretch crosses black
-- VOLCANIC ground (ash, basalt, cinder vents, LAVA pools and flows that block the way) under THE VOLCANO - a big cone
-- behind Mt. Battle seen ahead for the whole drive (smoke plume, glowing crater: road/RoadBiomeFx).
do
  local seg = room.segment
  seg.regions = {
    { id = "r5_forest", kind = "forest", z0 = -2000, z1 = 7200, blend = 1800,
      biomes = { forest = { table = "roads3.r5_forest", night = "roads3.r5_forest_night", rate = 0.07 }, green = { table = "roads3.r5_forest", night = "roads3.r5_forest_night", rate = 0.06 } } },
    { id = "r5_foothills", kind = "foothill", z0 = 9000, z1 = 19800, blend = 2000,
      biomes = { sand = { table = "roads3.r5_foothill", night = "roads3.r5_foothill_night", rate = 0.05 }, green = { table = "roads3.r5_foothill", night = "roads3.r5_foothill_night", rate = 0.05 },
        rock = { table = "roads3.r5_foothill", rate = 0.06 } } },
    { id = "r5_volcanic", kind = "volcanic", z0 = 22600, z1 = 28000, blend = 1900,
      biomes = { ash = { table = "roads3.r5_volcanic", night = "roads3.r5_volcanic_night", rate = 0.07 }, rock = { table = "roads3.r5_volcanic_rock", night = "roads3.r5_volcanic_night", rate = 0.07 } } },
  }
  seg.volcano = { x = 6200, z = 34600, r = 5200, h = 4300, crater = 820 } -- (left of Mt. Battle, so the cone is seen beside the place, not behind it)
  seg.lava = {
    pools = { { id = "r5_lava_a", x = -880, z = 23900, r = 150 }, { id = "r5_lava_b", x = 900, z = 24700, r = 120 } },
    flows = { { id = "r5_flow_a", w = 60, pts = { { -2600, 22600 }, { -2000, 23100 }, { -1400, 23600 }, { -1000, 23820 } } },
      { id = "r5_flow_b", w = 50, pts = { { 3000, 23500 }, { 2200, 24100 }, { 1500, 24500 }, { 1000, 24660 } } } },
  }
  seg.decor = seg.decor or {}
  seg.decor.flavour = "desert"
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: riverbend (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "riverbend" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { -1440, 0, 11064, 270 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "riverbend_rest", -1670, 10914, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1612, 0, 10914, 270 } end end
  do local b = put(room.buildings, "riverbend_mart", -1670, 11064, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1612, 0, 11064, 270 } end end
  do local b = put(room.buildings, "riverbend_house", -1670, 11214, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1612, 0, 11214, 270 } end end
  do local b = put(room.buildings, "riverbend_side1", -1800, 10989, 90); if b then b.kit = "shell_lhouse" end end
  do local b = put(room.buildings, "riverbend_side2", -1800, 11144, 90); if b then b.kit = "shell_tower" end end
  do local b = put(room.buildings, "riverbend_side3", -1540, 10799, 90); if b then b.kit = "shell_hut"; b.roof = "gable" end end
  do local b = put(room.buildings, "riverbend_side4", -1540, 11329, 90); if b then b.kit = "shell_house" end end
  put(room.props, "riverbend_lamp1", -1625, 10839, 90)
  put(room.props, "riverbend_lamp2", -1625, 11289, 90)
  put(room.props, "riverbend_lamp3", -1430, 10864, 90)
  put(room.props, "riverbend_lamp4", -1430, 11264, 90)
  room.props[#room.props + 1] = { id = "riverbend_r6_sign", piece = "original3.village_sign", x = -1385, y = 20, z = 10914, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_bench", piece = "original2.stone_bench", x = -1628, y = 20, z = 10989, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_laundry", piece = "original3.laundry_line", x = -1550, y = 20, z = 10859, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_workbench", piece = "original3.workbench", x = -1560, y = 20, z = 11269, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_stall", piece = "original2.market_stall", x = -1615, y = 20, z = 11139, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_produce", piece = "original2.produce_crates", x = -1608, y = 20, z = 11168, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_x0", piece = "original2.fish_crates", x = -1495, y = 20, z = 10828, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_x1", piece = "original2.net_rack", x = -1466, y = 20, z = 10842, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_x2", piece = "original2.rowboat", x = -1400, y = 20, z = 11224, f = 90 }
  room.props[#room.props + 1] = { id = "riverbend_r6_x3", piece = "original2.rope_coil", x = -1404, y = 20, z = 11264, f = 90 }
  put(room.props, "riverbend_prop1", -1572, 11214, 91)
  put(room.props, "riverbend_prop2", -1590, 11024, 91)
  put(room.props, "riverbend_prop3", -1605.23, 11226.35, 91)
  put(room.props, "riverbend_prop4", -1500, 11084, 91)
  put(room.npcs, "riverbend_folk1", -1437, 11106, 180)
  put(room.npcs, "riverbend_folk2", -1587, 11056, 180)
  put(room.npcs, "riverbend_folk3", -1470, 11184, 180)
  put(room.npcs, "riverbend_tr1", -1620.29, 11100.98, 270)
  do local e = byId(room.npcs, "riverbend_folk1"); if e then e.routine = { kind = "walk", pts = { { -1580, 10954 }, { -1580, 11174 }, { -1455, 11184 }, { -1455, 10954 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "riverbend_folk2"); if e then e.routine = { kind = "work", clips = { { 0, 3 }, { 4, 2 } } } end end
  do local e = byId(room.npcs, "riverbend_folk3"); if e then e.routine = { kind = "look", faces = { 90, 140, 40 }, every = 4 } end end
  room.npcs[#room.npcs + 1] = { id = "riverbend_r6_walker", char = 53, x = -1480, y = 20, z = 10874, f = 270, routine = { kind = "walk", pts = { { -1480, 10874 }, { -1480, 11234 }, { -1560, 11234 }, { -1560, 10874 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "riverbend_r6_pacer", char = 49, x = -1595, y = 20, z = 10934, f = 90, routine = { kind = "walk", pts = { { -1595, 10934 }, { -1595, 11094 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "riverbend_r6_worker", char = 12, x = -1578, y = 20, z = 11269, f = 90, routine = { kind = "work", clips = { { 0, 2.5 }, { 4, 2.5 } } } }
  room.npcs[#room.npcs + 1] = { id = "riverbend_r6_child", char = 48, x = -1530, y = 20, z = 11034, f = 90, routine = { kind = "walk", pts = { { -1530, 11034 }, { -1470, 11034 }, { -1470, 11114 }, { -1530, 11114 } }, pause = { 0.4, 1.2 }, speed = 34 } }
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): MORE WATER on the Valley Road's forest and foothill legs (user 2026-12-16): two forest
-- ponds and a foothill tarn beside the road (road/RoadRiver pools: the disc's animated pool water, carved banks, water
-- blocks unless surfing; the road keeps clear).
do
  local seg = room.segment
  seg.pools = seg.pools or {}
  seg.pools[#seg.pools + 1] = { id = "r5_pond_a", x = -1400, z = 3700, r = 95, depth = 12, flat = 150, wild = "roads.r5_spring", rate = 0.036 }
  seg.pools[#seg.pools + 1] = { id = "r5_pond_b", x = 1500, z = 6300, r = 75, depth = 12, flat = 130, wild = "roads.r5_spring", rate = 0.036 }
  seg.pools[#seg.pools + 1] = { id = "r5_tarn", x = 1800, z = 13900, r = 85, depth = 14, flat = 140, wild = "roads.r5_spring", rate = 0.036 }
end
-- ROAD round 7 BEGIN (COLOSSEUM_PLUS.md 15.21): WATERFALLS, streams, sink ponds, the lake (user 2026-12-16: "add more WATER
-- and WATERFALLS to the roads - less in the desert areas but more in the GRASSY areas: LAKES, RIVERS, WATERFALLS").
-- road/RoadFalls: each fall raises its own escarpment, drops a sheet of the disc's stream water into a plunge pool and
-- feeds a stream (road/RoadRiver, per-point levels read off the land) that the road crosses on a bridge; a stream may end
-- in a reedy pond (sink). Generated by scratch_claude/colosseum/road7/lua7/gen7.lua + py/write7.py (plain data).
do
  local seg = room.segment
  seg.pools = seg.pools or {}
  seg.falls = seg.falls or {}
  seg.falls[#seg.falls + 1] = { f = -115, h = 150, id = "r5_glen_falls", level = -62, out = { levels = { -67.6, -71.6 }, pts = { { 1700, 2950 }, { 2000, 3400 } }, sink = { r = 85, rate = 0.036, wild = "roads7.r5_falls" } }, pool = { r = 90, rate = 0.036, wild = "roads7.r5_falls" }, title = "GLEN FALLS", w = 90, x = 1300, z = 2500 }
  seg.falls[#seg.falls + 1] = { f = 95, h = 174, id = "r5_fern_falls", level = 126, out = { foot = { { 300 } }, levels = { 69.7, 45.9, 32.4, 18.3 }, pts = { { -800, 5480 }, { -300, 5350 }, { 150, 5360 }, { 500, 5420 } }, sink = { r = 90 } }, pool = { r = 95, rate = 0.036, wild = "roads7.r5_falls" }, title = "FERN FALLS", w = 110, x = -1250, z = 5600 }
  seg.falls[#seg.falls + 1] = { f = -115, h = 180, id = "r5_tobin_falls", level = 145, out = { levels = { 90.6, 86.6, 50.3 }, pts = { { 1950, 12700 }, { 2150, 13300 }, { 1850, 13820 } } }, pool = { r = 105, rate = 0.036, wild = "roads7.r5_falls" }, title = "UPPER TOBIN FALLS", w = 120, x = 2300, z = 12300 }
  seg.falls[#seg.falls + 1] = { f = 100, h = 170, id = "r5_ridge_falls", level = 41, out = { levels = { 35, 20.1, -31.6, -35.6 }, pts = { { -1300, 18450 }, { -700, 18300 }, { 200, 18000 }, { 650, 17700 } }, sink = { r = 100, rate = 0.036, wild = "roads.r5_river" } }, pool = { r = 95, rate = 0.036, wild = "roads7.r5_falls" }, title = "RIDGE FALLS", w = 100, x = -1900, z = 18700 }
end
-- ROAD round 7 END
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["riverbend_rest"] = 16, ["riverbend_house"] = -16, ["riverbend_barracks"] = 16, ["riverbend_store"] = -16, ["riverbend_side1"] = 28, ["riverbend_side2"] = -22, ["riverbend_side3"] = 34, ["riverbend_side4"] = -18 }
  for _, b in ipairs(room.buildings or {}) do local t = turn[b.id]; if t then b.f = ((b.f or 0) + t) % 360 end end
end
-- ROAD round 7 ANGLES END
-- ROAD round 8 BEGIN (COLOSSEUM_PLUS.md 15.23): ROADSIDE FALLS seen from the bike - a fall ~820-1,000 u across from the road,
-- its sheet turned toward the road and back toward the riders (35 deg) so the chase camera frames it while riding up
-- (round 7's falls stood 1,300-2,300 u off and showed only briefly). Generated by scratch_claude/colosseum/road8/lua8/gen8.lua
-- + py/write8.py (plain data; the pool level read off the land).
do
  local seg = room.segment
  seg.falls = seg.falls or {}
  seg.falls[#seg.falls + 1] = { f = 55, h = 200, id = "r5_wayside_falls", level = -6, pool = { r = 109, rate = 0.036, wild = "roads7.r5_falls" }, r8 = true, title = "WAYSIDE FALLS", w = 100, x = -1163, z = 6700 }
  seg.falls[#seg.falls + 1] = { f = 125, h = 160, id = "r5_cascade_falls", level = 66, pool = { r = 116.5, rate = 0.036, wild = "roads7.r5_falls" }, r8 = true, title = "TOBIN CASCADE", w = 110, x = -1226, z = 19900 }
end
-- ROAD round 8 END
return room
