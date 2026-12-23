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
return room
