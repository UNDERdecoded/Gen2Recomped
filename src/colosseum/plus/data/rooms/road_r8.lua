-- COLOSSEUM+ OPEN ROAD, ROAD round 1: road segment R8 "The Tower Road", Phenac City <-> Realgam Tower
-- (COLOSSEUM_PLUS.md 15.3). ORIGINAL data only; places, bike, music, stages, people and props are the
-- player's own disc data by reference. ROAD units from Phenac. A wide paved desert highway (a darker,
-- wider road) to the tower, the TOUR BUS STOP (rest + save). Realgam lies just west of Phenac on the map.
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r8",
  base = "M1_out",
  title = "R8 The Tower Road",
  road = "R8",
  entries = {
    { 0, 0, 1150, 0 },        -- from Phenac City
    { 0, 0, 11138, 180 },     -- from Realgam Tower
    { -440, 0, 6500, 90 },    -- FLY to the bus stop
  },
  segment = {
    id = "R8",
    title = "R8 The Tower Road",
    seed = 61,
    grade = 160,
    dir = -105,
    roadHalf = 80,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 5 },  -- 8,192 x 12,288 u, 24 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 4000, 250 }, { 6500, -150 }, { 9000, 200 }, { 11188, 0 }, { 12288, 0 } },
    a = { place = "M1_out", entry = 1, title = "PHENAC CITY", impostor = { style = "city" } },
    b = { place = "D4_out", entry = 1, title = "REALGAM TOWER", impostor = { style = "tower" },
          pre = { flag = 1117, title = "THE CONSTRUCTION SITE" } }, -- fix-plus 1: before Realgam opens (disc flag 1117) the far end is a building site (PlusStoryText.endTitle)
    stage = "M1_out_bf",
    terrain = { relief = 0.8, outcrop = 0.66, road = { 112, 106, 102 } },
    decor = { style = "desert", every = 560, place = {
      { "lights.street_lamp", 100, 2500, 0, 1.6 }, { "lights.street_lamp", -100, 3500, 180, 1.6 }, { "lights.street_lamp", 100, 4500, 0, 1.6 },
      { "lights.street_lamp", -100, 8000, 180, 1.6 }, { "lights.street_lamp", 100, 9000, 0, 1.6 }, { "lights.street_lamp", -100, 10000, 180, 1.6 } } },
    biomes = {
      sand = { table = "roads.r8_sand", night = "roads.r8_night", rate = 0.05 },
      hardpan = { table = "roads.r8_sand", night = "roads.r8_night", rate = 0.05 },
      rock = { table = "roads.r8_rocks", rate = 0.06 },
    },
    stops = {
      { id = "bus_stop", title = "TOWER ROAD BUS STOP", kind = "camp", x = -470, z = 6500, r = 300, fly = 3,
        decor = { { "realgam.planter_box", 60, -80, 0, 1 }, { "realgam.planter_box", 60, 80, 0, 1 }, { "realgam.planter_wall", 110, 0, 90, 1 },
          { "signage.signpost", 30, -140, 90, 1.4 }, { "lights.lamp_stand", -40, 120, 0, 1.2 } } },
    },
  },
  npcs = {
    { id = "r8_guide", char = 16, x = -420, y = 18, z = 6500, f = 90, talk = "roads.talk_r8_guide", name = "roads.r8_guide_name" },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 3,
  entries = { { -1240, 0, 6500, 91 }, { -1300, 0, 6500, 91 }, { -1300, 0, 6500, 91 }, { -1300, 0, 6500, 91 }, { 780, 0, 3230, 0 } },
  npcs = {
    { id = "busstop_folk1", char = 26, x = -1330, y = 30, z = 6570, f = 90, talk = "roads2.line_busstop_folk1", name = "roads2.busstop_folk1_name" },
    { id = "busstop_folk2", char = 12, x = -1270, y = 30, z = 6430, f = 90, talk = "roads2.line_busstop_folk2", name = "roads2.busstop_folk2_name" },
    { id = "busstop_folk3", char = 25, x = -1420, y = 30, z = 6540, f = 90, talk = "roads2.line_busstop_folk3", name = "roads2.busstop_folk3_name" },
    { id = "busstop_tr1", char = 27, x = -1360, y = 30, z = 6280, f = 0, trainer = "roads2.bus_beth", sight = 60, name = "roads2.busstop_tr1_name" },
    { id = "r8_rt1", char = 25, x = 270, y = 18, z = 2200, f = 270, trainer = "roads2.r8_rt1", sight = 70, name = "roads2.r8_rt1_name" },
    { id = "r8_rt2", char = 40, x = -133, y = 18, z = 10500, f = 90, trainer = "roads2.r8_rt2", sight = 70, name = "roads2.r8_rt2_name" },
    {
      id = "r8_convoy_npc",
      char = 30,
      x = 228,
      y = 18,
      z = 9500,
      f = 180,
      talk = "roads2.ev_r8_convoy",
      when = { flag = "roads2.r8_convoy_cleared", is = false },
      name = "roads2.r8_ev_name",
    },
  },
  doors = { { id = "to_r8_culvert", x = 780, y = 0, z = 3200, r = 14, h = 4000, to = { room = "plus:r8_culvert", entry = 1 } } },
  props = {
    { id = "busstop_lamp1", piece = "lights.street_lamp", x = -1260, y = 30, z = 6380, f = 1 },
    { id = "busstop_lamp2", piece = "lights.street_lamp", x = -1260, y = 30, z = 6620, f = 1 },
    { id = "busstop_lamp3", piece = "lights.street_lamp", x = -1420, y = 30, z = 6380, f = 1 },
    { id = "busstop_lamp4", piece = "lights.street_lamp", x = -1420, y = 30, z = 6620, f = 1 },
    { id = "busstop_prop1", piece = "realgam.planter_box", x = -1360, y = 30, z = 6440, f = 1 },
    { id = "busstop_prop2", piece = "phenac.palm", x = -1450, y = 30, z = 6620, f = 1 },
    { id = "busstop_prop3", piece = "phenac.palm", x = -1450, y = 30, z = 6380, f = 1 },
    { id = "busstop_prop4", piece = "original2.stone_bench", x = -1280, y = 30, z = 6560, f = 91 },
    { id = "busstop_prop5", piece = "original2.stone_bench", x = -1280, y = 30, z = 6440, f = 91 },
    { id = "busstop_sign", piece = "signage.signpost", x = -260, y = 30, z = 6330, f = 91 },
  },
  zones = { { id = "busstop_wild", x = -1300, y = 30, z = 6500, w = 330, d = 330, h = 400, table = "roads2.r8_busstop", rate = 0.03 } },
  finds = {
    { id = "busstop_f1", x = -1470, z = 6760, item = 21, n = 2 },
    { id = "busstop_f2", x = -1250, z = 6230, item = 63, n = 1, hidden = true },
    { id = "r8_box1", x = -31, z = 4200, item = 25, n = 1 },
    { id = "r8_ticket", x = 860, z = 3500, item = 27, n = 2, hidden = true },
  },
  buildings = {
    {
      id = "busstop_rest",
      style = "phenac",
      kit = "shell_shop",
      x = -1450,
      y = 30,
      z = 6330,
      f = 1,
      door = { at = 0, to = { room = "plus:busstop_rest", entry = 1 }, back = 5, r = 22 },
      interior = {
        room = "plus:busstop_rest",
        title = "TRAVELERS' LODGE",
        w = 140,
        d = 100,
        dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "busstop_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_busstop", name = "roads2.busstop_nurse_name" } },
      },
    },
    {
      id = "busstop_mart",
      style = "phenac",
      kit = "shell_shop",
      x = -1300,
      y = 30,
      z = 6330,
      f = 1,
      door = { at = 0, to = { room = "plus:busstop_mart", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:busstop_mart",
        title = "TOWER ROAD MART",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "busstop_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_busstop", name = "roads2.busstop_clerk_name" } },
      },
    },
    {
      id = "busstop_house",
      style = "phenac",
      kit = "shell_house",
      x = -1150,
      y = 30,
      z = 6330,
      f = 1,
      door = { at = 0, to = { room = "plus:busstop_house", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:busstop_house",
        title = "STATIONMASTER'S HOUSE",
        w = 140,
        d = 100,
        dress = "home_phenac",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "busstop_asker", char = 16, x = 20, y = 0, z = -26, f = 180, talk = "roads2.quest_busstop", name = "roads2.busstop_asker_name" } },
      },
    },
    { id = "busstop_side1", style = "phenac", kit = "shell_tower", x = -1600, y = 30, z = 6480, f = 1, door = false },
    { id = "busstop_side2", style = "phenac", kit = "shell_house2", x = -1330, y = 30, z = 6750, f = 181, door = false },
    { id = "busstop_side3", style = "phenac", kit = "shell_hut", x = -1000, y = 30, z = 6480, f = 1, door = false },
    { id = "busstop_side4", style = "phenac", kit = "shell_hut", x = -1180, y = 30, z = 6770, f = 181, door = false },
  },
  stops = {
    { id = "busstop", title = "TOWER ROAD STOP", kind = "outpost", x = -1300, z = 6500, r = 440, fly = 4 },
    { id = "r8_culvert", title = "HIGHWAY CULVERT", kind = "cave", x = 780, z = 3200, r = 160 },
  },
  events = {
    {
      id = "r8_convoy",
      kind = "roadblock",
      title = "CIPHER CONVOY",
      z = 9500,
      r = 240,
      trainer = "roads2.r8_ev",
      cleared = "roads2.r8_convoy_cleared",
      script = "roads2.ev_r8_convoy",
      npc = "r8_convoy_npc",
    },
  },
  flats = { { id = "busstop", x = -1300, z = 6500, r = 330, ramp = 420, y = 30, road = false } },
  decor = {
    { "desert.rock_ledge", 710, 3180, 0, 1.6 },
    { "desert.rock_ledge", 850, 3180, 180, 1.6 },
    { "desert.hoodoo_pair", 780, 3110, 0, 1.4 },
    { "desert.boulder_b", 670, 3230, 40, 1.2 },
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
-- ROAD round 3 (COLOSSEUM_PLUS.md 15.17): the world map's look for this road (road/RoadBiome, road/RoadBiomeDecor):
-- the paved highway through open desert.
do
  local seg = room.segment
  seg.decor = seg.decor or {}
  seg.decor.flavour = "desert"
  seg.decor.density = 0.8
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: busstop (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "busstop" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { -1240, 0, 6500, 270 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "busstop_rest", -1470, 6350, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 6350, 270 } end end
  do local b = put(room.buildings, "busstop_mart", -1470, 6500, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 6500, 270 } end end
  do local b = put(room.buildings, "busstop_house", -1470, 6650, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 6650, 270 } end end
  do local b = put(room.buildings, "busstop_side1", -1600, 6425, 90); if b then b.kit = "shell_terrace" end end
  do local b = put(room.buildings, "busstop_side2", -1600, 6580, 90); if b then b.kit = "shell_lhouse" end end
  do local b = put(room.buildings, "busstop_side3", -1340, 6235, 90); if b then b.kit = "shell_hut" end end
  do local b = put(room.buildings, "busstop_side4", -1340, 6765, 90); if b then b.kit = "shell_tower" end end
  put(room.props, "busstop_lamp1", -1425, 6275, 90)
  put(room.props, "busstop_lamp2", -1425, 6725, 90)
  put(room.props, "busstop_lamp3", -1230, 6300, 90)
  put(room.props, "busstop_lamp4", -1230, 6700, 90)
  room.props[#room.props + 1] = { id = "busstop_r6_sign", piece = "original3.village_sign", x = -1185, y = 30, z = 6350, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_bench", piece = "original2.stone_bench", x = -1428, y = 30, z = 6425, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_laundry", piece = "original3.laundry_line", x = -1350, y = 30, z = 6295, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_workbench", piece = "original3.workbench", x = -1360, y = 30, z = 6705, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_stall", piece = "original2.market_stall", x = -1415, y = 30, z = 6575, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_produce", piece = "original2.produce_crates", x = -1408, y = 30, z = 6604, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_x0", piece = "original2.produce_crates", x = -1295, y = 30, z = 6264, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_x1", piece = "phenac.planter_round", x = -1266, y = 30, z = 6278, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_x2", piece = "original2.mailbox_post", x = -1200, y = 30, z = 6650, f = 90 }
  room.props[#room.props + 1] = { id = "busstop_r6_x3", piece = "original2.stone_bench", x = -1204, y = 30, z = 6700, f = 90 }
  put(room.props, "busstop_prop1", -1360, 6560, 91)
  put(room.props, "busstop_prop2", -1372, 6650, 91)
  put(room.props, "busstop_prop3", -1405, 6650, 91)
  put(room.props, "busstop_prop4", -1232.88, 6456.05, 181)
  put(room.props, "busstop_prop5", -1360, 6480, 181)
  put(room.npcs, "busstop_folk1", -1223.21, 6541.38, 180)
  put(room.npcs, "busstop_folk2", -1380.19, 6452.32, 180)
  put(room.npcs, "busstop_folk3", -1260, 6620, 180)
  put(room.npcs, "busstop_tr1", -1520, 6560, 90)
  do local e = byId(room.npcs, "busstop_folk1"); if e then e.routine = { kind = "walk", pts = { { -1380, 6390 }, { -1380, 6610 }, { -1255, 6620 }, { -1255, 6390 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "busstop_folk2"); if e then e.routine = { kind = "work", clips = { { 0, 3 }, { 4, 2 } } } end end
  do local e = byId(room.npcs, "busstop_folk3"); if e then e.routine = { kind = "look", faces = { 90, 140, 40 }, every = 4 } end end
  room.npcs[#room.npcs + 1] = { id = "busstop_r6_walker", char = 25, x = -1280, y = 30, z = 6310, f = 270, routine = { kind = "walk", pts = { { -1280, 6310 }, { -1280, 6670 }, { -1360, 6670 }, { -1360, 6310 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "busstop_r6_pacer", char = 24, x = -1395, y = 30, z = 6370, f = 90, routine = { kind = "walk", pts = { { -1395, 6370 }, { -1395, 6530 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "busstop_r6_worker", char = 55, x = -1378, y = 30, z = 6705, f = 90, routine = { kind = "work", clips = { { 0, 2.5 }, { 4, 2.5 } } } }
  room.npcs[#room.npcs + 1] = { id = "busstop_r6_child", char = 49, x = -1330, y = 30, z = 6470, f = 90, routine = { kind = "walk", pts = { { -1330, 6470 }, { -1270, 6470 }, { -1270, 6550 }, { -1330, 6550 } }, pause = { 0.4, 1.2 }, speed = 34 } }
end
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["busstop_rest"] = 16, ["busstop_house"] = -16, ["busstop_barracks"] = 16, ["busstop_store"] = -16, ["busstop_side1"] = 28, ["busstop_side2"] = -22, ["busstop_side3"] = 34, ["busstop_side4"] = -18 }
  for _, b in ipairs(room.buildings or {}) do local t = turn[b.id]; if t then b.f = ((b.f or 0) + t) % 360 end end
end
-- ROAD round 7 ANGLES END
-- ROAD8B BEGIN (user 2026-12-30: "R8 is also very bare in a lot of areas could use some new stuff, water areas", "there's
-- large areas of empty desert"): seven places in the empty stretches (an oasis, a lake, a pump farm with its pond, a dead
-- convoy, a sunken shrine, the window rocks, a bone field), the power line to the Tower, thicker desert between them.
-- Library pieces by reference; the water is road/RoadRiver's pools (banks carved, surfable).
do
  local seg = room.segment
  seg.decor = seg.decor or {}
  seg.decor.every, seg.decor.density = 450, 1.05
  seg.decor.place = seg.decor.place or {}
  for _, e in ipairs({
    -- THE HIGHWAY OASIS
    { "phenac.palm", 647, 1740, 0, 1.15 },
    { "phenac.palm", 817, 1668, 71, 1.3 },
    { "phenac.palm", 833, 1477, 142, 1.45 },
    { "phenac.palm", 691, 1358, 213, 1.15 },
    { "phenac.palm", 517, 1402, 284, 1.3 },
    { "phenac.palm", 426, 1566, 355, 1.45 },
    { "phenac.palm", 484, 1688, 66, 1.15 },
    { "original2.palm_short_v2", 727, 1690, 0, 1.05 },
    { "original2.palm_short_v2", 794, 1442, 71, 1.2 },
    { "original2.palm_short_v2", 529, 1407, 142, 1.35 },
    { "original2.palm_short_v2", 509, 1664, 213, 1.05 },
    { "original.reeds", 633, 1688, 0, 0.95 },
    { "original.reeds", 754, 1664, 71, 1.1 },
    { "original.reeds", 794, 1542, 142, 1.25 },
    { "original.reeds", 733, 1436, 213, 0.95 },
    { "original.reeds", 618, 1412, 284, 1.1 },
    { "original.reeds", 503, 1461, 355, 1.25 },
    { "original.reeds", 484, 1545, 66, 0.95 },
    { "original.reeds", 536, 1657, 137, 1.1 },
    { "original3.dry_grass", 689, 1780, 0, 1.05 },
    { "original3.dry_grass", 876, 1653, 71, 1.2 },
    { "original3.dry_grass", 855, 1421, 142, 1.35 },
    { "original3.dry_grass", 660, 1307, 213, 1.05 },
    { "original3.dry_grass", 459, 1397, 284, 1.2 },
    { "original3.dry_grass", 388, 1614, 355, 1.35 },
    { "original3.dry_grass", 483, 1748, 66, 1.05 },
    { "original.camp_tent", 470, 1660, 120, 1.1 },
    { "original.camp_tent", 455, 1740, 80, 1 },
    { "original.campfire", 505, 1715, 0, 1 },
    { "original3.fallen_log", 530, 1745, 30, 1 },
    { "legends.trough", 500, 1500, 90, 1 },
    { "legends.wagon", 430, 1590, 200, 1 },
    { "original3.signpost_old", 300, 1480, 270, 1.3 },
    -- THE DEAD CONVOY
    { "radio1.hauler_wreck", -640, 2640, 25, 1 },
    { "radio1.hauler_wreck", -770, 2800, 200, 1.05 },
    { "salvage.hull_ribs", -900, 2600, 70, 1 },
    { "original2.scrap_pile", -560, 2760, 0, 1.2 },
    { "original2.scrap_pile", -820, 2860, 90, 1 },
    { "outskirt.drums_green_trio", -590, 2570, 0, 1 },
    { "outskirt.generator_slab", -700, 2560, 0, 1 },
    { "original3.bones", -520, 2860, 40, 1.4 },
    { "original3.bones", -940, 2790, 200, 1.2 },
    { "outskirt.wagon_wheel", -610, 2830, 20, 1 },
    { "legends.scaffold", -840, 2690, 10, 1 },
    { "original2.scrap_fence", -560, 2500, 0, 1.2 },
    { "original2.scrap_fence", -900, 2480, 10, 1.2 },
    { "offroad1.dead_tree", -480, 2650, 0, 1.3 },
    -- THE SUNKEN SHRINE
    { "original3.ruin_column", -997, 4369, 0, 1.05 },
    { "original3.ruin_column", -888, 4360, 71, 1.3 },
    { "original3.ruin_column", -844, 4255, 142, 1.55 },
    { "original3.ruin_column", -890, 4157, 213, 1.05 },
    { "original3.ruin_column", -989, 4128, 284, 1.3 },
    { "original3.ruin_column", -1094, 4161, 355, 1.55 },
    { "original3.ruin_column", -1117, 4233, 66, 1.05 },
    { "original3.ruin_column", -1079, 4336, 137, 1.3 },
    { "offroad1.ruin_arch", -840, 4250, 90, 1.6 },
    { "offroad1.ruin_arch", -1120, 4250, 270, 1.4 },
    { "legends.standing_stone", -980, 4250, 0, 1.5 },
    { "original3.ruin_column", -760, 4170, 0, 1 },
    { "original3.ruin_column", -760, 4330, 0, 0.8 },
    { "desert.boulder_b", -880, 4420, 40, 1.2 },
    { "desert.rock_ledge", -1200, 4380, 60, 1.5 },
    { "original3.cactus_barrel", -820, 4120, 0, 1.2 },
    { "original3.prickly_pear", -1050, 4080, 0, 1.3 },
    { "original3.signpost_old", -330, 4250, 90, 1.3 },
    -- THE LONG TANK (the lake)
    { "phenac.palm", 1355, 5685, 0, 1.2 },
    { "phenac.palm", 1647, 5669, 71, 1.35 },
    { "phenac.palm", 1876, 5482, 142, 1.5 },
    { "phenac.palm", 1976, 5207, 213, 1.2 },
    { "phenac.palm", 1922, 4923, 284, 1.35 },
    { "phenac.palm", 1750, 4685, 355, 1.5 },
    { "phenac.palm", 1629, 4629, 66, 1.2 },
    { "phenac.palm", 1336, 4607, 137, 1.35 },
    { "phenac.palm", 1076, 4737, 208, 1.5 },
    { "phenac.palm", 893, 4968, 279, 1.2 },
    { "phenac.palm", 882, 5266, 350, 1.35 },
    { "phenac.palm", 1023, 5524, 61, 1.5 },
    { "phenac.palm", 1127, 5604, 132, 1.2 },
    { "original.reeds", 1438, 5595, 0, 1.05 },
    { "original.reeds", 1620, 5578, 71, 1.2 },
    { "original.reeds", 1767, 5464, 142, 1.35 },
    { "original.reeds", 1857, 5305, 213, 1.05 },
    { "original.reeds", 1876, 5127, 284, 1.2 },
    { "original.reeds", 1852, 4944, 355, 1.35 },
    { "original.reeds", 1823, 4905, 66, 1.05 },
    { "original.reeds", 1692, 4776, 137, 1.2 },
    { "original.reeds", 1523, 4711, 208, 1.35 },
    { "original.reeds", 1340, 4687, 279, 1.05 },
    { "original.reeds", 1170, 4764, 350, 1.2 },
    { "original.reeds", 1046, 4901, 61, 1.35 },
    { "original.reeds", 1028, 4945, 132, 1.05 },
    { "original.reeds", 957, 5117, 203, 1.2 },
    { "original.reeds", 988, 5302, 274, 1.35 },
    { "original.reeds", 1088, 5458, 345, 1.05 },
    { "original.reeds", 1239, 5561, 56, 1.2 },
    { "original.reeds", 1285, 5572, 127, 1.35 },
    { "original3.dry_grass", 1492, 5737, 0, 1.15 },
    { "original3.dry_grass", 1816, 5626, 71, 1.3 },
    { "original3.dry_grass", 2006, 5337, 142, 1.45 },
    { "original3.dry_grass", 2009, 4995, 213, 1.15 },
    { "original3.dry_grass", 1826, 4710, 284, 1.3 },
    { "original3.dry_grass", 1526, 4543, 355, 1.45 },
    { "original3.dry_grass", 1356, 4547, 66, 1.15 },
    { "original3.dry_grass", 1044, 4690, 137, 1.3 },
    { "original3.dry_grass", 862, 4976, 208, 1.45 },
    { "original3.dry_grass", 837, 5320, 279, 1.15 },
    { "original3.dry_grass", 1030, 5610, 350, 1.3 },
    { "original3.dry_grass", 1346, 5747, 61, 1.45 },
    { "original2.palm_short_v2", 1576, 5628, 0, 1.05 },
    { "original2.palm_short_v2", 1904, 5371, 71, 1.2 },
    { "original2.palm_short_v2", 1905, 4948, 142, 1.35 },
    { "original2.palm_short_v2", 1596, 4669, 213, 1.05 },
    { "original2.palm_short_v2", 1187, 4711, 284, 1.2 },
    { "original2.palm_short_v2", 918, 5032, 355, 1.35 },
    { "original2.palm_short_v2", 937, 5310, 66, 1.05 },
    { "original2.palm_short_v2", 1222, 5617, 137, 1.2 },
    { "legends.wind_pump", 850, 5000, 60, 1.2 },
    { "legends.trough", 880, 5060, 0, 1 },
    { "original2.rowboat", 985, 5230, 70, 1 },
    { "original2.rowboat", 970, 5290, 100, 1 },
    { "original2.net_rack", 900, 5320, 90, 1 },
    { "original2.fish_crates", 880, 5270, 0, 1 },
    { "original.camp_tent", 830, 5180, 90, 1.1 },
    { "original.campfire", 870, 5215, 0, 1 },
    { "original3.signpost_old", 420, 5120, 270, 1.3 },
    { "original2.stone_bench", 905, 5120, 90, 1 },
    -- THE LAST PUMP FARM
    { "legends.wind_pump", -900, 8560, 30, 1.2 },
    { "legends.wind_pump", -1090, 8760, 200, 1.1 },
    { "legends.wind_pump", -820, 8850, 110, 1 },
    { "legends.adobe_wall", -960, 8640, 0, 1.2 },
    { "legends.adobe_wall", -1000, 8720, 90, 1.2 },
    { "legends.hay_bales", -860, 8690, 20, 1.1 },
    { "legends.hay_bales", -1060, 8620, 200, 1 },
    { "legends.trough", -900, 8770, 0, 1 },
    { "legends.wagon", -760, 8640, 140, 1 },
    { "pg15.dry_well", -940, 8850, 0, 1 },
    { "offroad1.dead_tree", -1160, 8640, 0, 1.4 },
    { "offroad1.dead_tree", -720, 8800, 120, 1.2 },
    { "offroad1.fence_posts", -700, 8560, 0, 1.2 },
    { "offroad1.fence_posts", -1160, 8860, 90, 1.2 },
    { "original3.signpost_old", -300, 8640, 90, 1.3 },
    { "original.reeds", -1021, 8979, 0, 0.85 },
    { "original.reeds", -935, 8971, 71, 1 },
    { "original.reeds", -916, 8882, 142, 1.15 },
    { "original.reeds", -973, 8819, 213, 0.85 },
    { "original.reeds", -1051, 8829, 284, 1 },
    { "original.reeds", -1114, 8889, 355, 1.15 },
    { "original.reeds", -1093, 8951, 66, 0.85 },
    { "original2.palm_short_v2", -971, 8997, 0, 0.95 },
    { "original2.palm_short_v2", -894, 8846, 71, 1.1 },
    { "original2.palm_short_v2", -1067, 8793, 142, 1.25 },
    { "original2.palm_short_v2", -1108, 8959, 213, 0.95 },
    -- THE WINDOW ROCKS
    { "desert.rock_arch", 820, 10450, 30, 2.2 },
    { "desert.rock_arch", 1080, 10620, 100, 1.8 },
    { "desert.hoodoo_a", 700, 10320, 0, 1.8 },
    { "desert.hoodoo_b", 930, 10280, 60, 1.7 },
    { "desert.hoodoo_pair", 640, 10590, 20, 1.8 },
    { "desert.mushroom_rock", 1010, 10400, 0, 1.8 },
    { "desert.rock_pair_tall", 900, 10700, 45, 1.8 },
    { "desert.stone_peak_a", 1240, 10480, 0, 1.8 },
    { "desert.stone_peak_b", 760, 10760, 80, 1.6 },
    { "desert.boulder_a", 620, 10440, 0, 1.4 },
    { "original3.cactus_saguaro", 560, 10350, 0, 1.4 },
    { "original3.cactus_saguaro", 980, 10560, 0, 1.5 },
    -- THE SAGUARO STAND / THE BONE FIELD
    { "original3.cactus_saguaro", -900, 1310, 0, 1.1 },
    { "original3.cactus_barrel", -842, 1187, 53, 1.22 },
    { "original3.prickly_pear", -1012, 1260, 106, 1.34 },
    { "original3.cactus_saguaro", -790, 1334, 159, 1.46 },
    { "original3.cactus_barrel", -929, 1089, 212, 1.1 },
    { "original3.prickly_pear", -1002, 1410, 265, 1.22 },
    { "original3.cactus_saguaro", -691, 1194, 318, 1.34 },
    { "original3.cactus_barrel", -1115, 1139, 11, 1.46 },
    { "original3.prickly_pear", -808, 1502, 64, 1.1 },
    { "original3.cactus_saguaro", -788, 978, 117, 1.22 },
    { "original3.cactus_barrel", -1190, 1386, 170, 1.34 },
    { "original3.prickly_pear", -570, 1353, 223, 1.46 },
    { "original3.cactus_saguaro", -1087, 928, 276, 1.1 },
    { "original3.cactus_barrel", -985, 1639, 329, 1.22 },
    { "original3.prickly_pear", -553, 1006, 22, 1.34 },
    { "original3.cactus_saguaro", -1346, 1192, 75, 1.46 },
    { "original3.bones", 880, 7060, 0, 2 },
    { "original3.bones", 960, 7180, 80, 1.6 },
    { "salvage.rib", 820, 7160, 30, 1.6 },
    { "salvage.rib", 870, 7210, 30, 1.4 },
    { "desert.rock_flat_a", 760, 7060, 0, 1.6 },
    { "desert.boulder_c", 1010, 7050, 0, 1.4 },
    { "offroad1.rock_scatter", 900, 6980, 0, 1.4 },
    { "offroad1.dead_tree", 740, 7230, 0, 1.4 },
    -- the power line to the Tower
    { "offroad1.pylon", 235, 700, 0, 1.3 },
    { "offroad1.pylon", 235, 1290, 0, 1.3 },
    { "offroad1.pylon", 251, 1880, 0, 1.3 },
    { "offroad1.pylon", 319, 2470, 0, 1.3 },
    { "offroad1.pylon", 406, 3060, 0, 1.3 },
    { "offroad1.pylon", 472, 3650, 0, 1.3 },
    { "offroad1.pylon", 475, 4240, 0, 1.3 },
    { "offroad1.pylon", 382, 4830, 0, 1.3 },
    { "offroad1.pylon", 244, 5420, 0, 1.3 },
    { "offroad1.pylon", 125, 6010, 0, 1.3 },
    { "offroad1.pylon", 87, 6600, 0, 1.3 },
    { "offroad1.pylon", 150, 7190, 0, 1.3 },
    { "offroad1.pylon", 266, 7780, 0, 1.3 },
    { "offroad1.pylon", 380, 8370, 0, 1.3 },
    { "offroad1.pylon", 435, 8960, 0, 1.3 },
    { "offroad1.pylon", 403, 9550, 0, 1.3 },
    { "offroad1.pylon", 329, 10140, 0, 1.3 },
    { "offroad1.pylon", 258, 10730, 0, 1.3 },
  }) do seg.decor.place[#seg.decor.place + 1] = e end
  seg.pools = seg.pools or {}
  for _, p in ipairs({
    { id = "r8_oasis", x = 640, z = 1550, r = 120, depth = 14, flat = 190, wild = "roads.r8_water", rate = 0.036 },
    { id = "r8_tank", x = 1430, z = 5150, r = 420, depth = 22, flat = 230, lobes = { { 2, 0.16, 0.4 }, { 3, 0.08, 1.9 }, { 5, 0.05, 0.6 } },
      islands = { { 1520, 5230, 80, 24 }, { 1250, 5010, 40, 12 } }, wild = "roads.r8_water", rate = 0.036 },
    { id = "r8_farm_pond", x = -1010, z = 8900, r = 62, depth = 10, flat = 110, wild = "roads.r8_water", rate = 0.036 },
  }) do seg.pools[#seg.pools + 1] = p end
  local function add(k, e) room[k] = room[k] or {}; room[k][#room[k] + 1] = e end
  add("npcs", { id = "r8b_camper", char = 27, x = 520, y = 18, z = 1690, f = 270, trainer = "roads2.r8b_camper", sight = 70, name = "roads2.r8b_camper_name" })
  add("npcs", { id = "r8b_trader", char = 16, x = 455, y = 18, z = 1545, f = 270, talk = "roads2.line_r8b_trader", name = "roads2.r8b_trader_name" })
  add("npcs", { id = "r8b_scav", char = 30, x = -585, y = 18, z = 2690, f = 90, trainer = "roads2.r8b_scav", sight = 80, name = "roads2.r8b_scav_name" })
  add("npcs", { id = "r8b_scholar", char = 12, x = -880, y = 18, z = 4205, f = 90, talk = "roads2.line_r8b_scholar", name = "roads2.r8b_scholar_name" })
  add("npcs", { id = "r8b_angler", char = 40, x = 905, y = 18, z = 5250, f = 270, trainer = "roads2.r8b_angler", sight = 80, name = "roads2.r8b_angler_name" })
  add("npcs", { id = "r8b_ferry", char = 25, x = 930, y = 18, z = 5170, f = 90, talk = "roads2.line_r8b_ferry", name = "roads2.r8b_ferry_name" })
  add("npcs", { id = "r8b_farmer", char = 55, x = -880, y = 18, z = 8740, f = 90, talk = "roads2.line_r8b_farmer", name = "roads2.r8b_farmer_name" })
  add("finds", { id = "r8b_convoy", x = -770, z = 2720, item = 110, n = 1 })
  add("finds", { id = "r8b_shrine", x = -1010, z = 4275, item = 109, n = 1, hidden = true })
  add("finds", { id = "r8b_isle", x = 1520, z = 5230, item = 68, n = 1 })
  add("finds", { id = "r8b_window", x = 830, z = 10470, item = 21, n = 3 })
  add("finds", { id = "r8b_farm", x = -945, z = 8815, item = 25, n = 1, hidden = true })
end
-- ROAD8B END
-- RT1 BEGIN (user 2026-12-30: "create the radio tower area", "newly modeled radio tower"): ORRE RADIO west of the road past the bus
-- stop: the tower (radio1.radio_tower, its porch toward the road) on a level pad, a lit drive with a fence, dishes, the crew's truck.
do
  local X, Z = -860, 7640
  local seg = room.segment
  seg.flats = seg.flats or {}
  seg.flats[#seg.flats + 1] = { id = "orre_radio", x = X, z = Z, r = 170, ramp = 260, y = 34, road = false }
  seg.stops[#seg.stops + 1] = { id = "orre_radio", title = "ORRE RADIO", kind = "landmark", x = X, z = Z, r = 260 }
  for _, e in ipairs({
    { "radio1.radio_tower", X, Z, 90, 1 },
    { "legends.relay_dish", X - 60, Z - 130, 60, 1.5 }, { "legends.relay_dish", X + 10, Z - 150, 120, 1.2 }, { "legends.relay_dish", X - 70, Z + 130, 40, 1.4 },
    { "original2.scrap_fence", X + 40, Z - 175, 0, 1.2 }, { "outskirt.generator_slab", X - 20, Z + 120, 0, 1 }, { "outskirt.drums_green_trio", X + 26, Z + 128, 30, 1 },
    { "lights.street_lamp", X + 120, Z - 44, 90, 1.3 }, { "lights.street_lamp", X + 120, Z + 44, 90, 1.3 }, { "lights.street_lamp", X + 330, Z - 44, 90, 1.3 }, { "lights.street_lamp", X + 330, Z + 44, 90, 1.3 },
    { "phenac.palm_planter", X + 96, Z - 30, 0, 1 }, { "phenac.palm_planter", X + 96, Z + 30, 0, 1 }, { "original2.stone_bench", X + 130, Z + 70, 270, 1 },
    { "original3.village_sign", X + 480, Z - 60, 90, 1.4 }, { "phenac.palm", X + 150, Z - 110, 0, 1.2 }, { "phenac.palm", X + 160, Z + 120, 40, 1.3 }, { "legends.wagon", X + 90, Z + 150, 70, 1 },
  }) do seg.decor.place[#seg.decor.place + 1] = e end
  room.doors[#room.doors + 1] = { id = "to_orre_radio", x = X + 88, y = 0, z = Z, r = 13, h = 4000, to = { room = "plus:rt_f1", entry = 1 } }
  room.entries[#room.entries + 1] = { X + 122, 0, Z, 90 } -- 9: out of the tower
  room.npcs[#room.npcs + 1] = { id = "rt_visitor", char = 24, x = X + 150, y = 34, z = Z + 40, f = 270, talk = "rt1.line_fan", name = "rt1.fan_name" }
end
-- RT1 END
return room
