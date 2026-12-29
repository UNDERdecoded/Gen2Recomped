-- COLOSSEUM+ OPEN ROAD, ROAD round 1: road segment R4 "The Mine Road", Pyrite Town <-> Agate Village
-- (COLOSSEUM_PLUS.md 15.3). ORIGINAL data only (terrain generated from these numbers; places, bike, music,
-- stages, people, water and props are the player's own disc data by reference). ROAD units: z along the
-- road from Pyrite, x across (+ = the rider's left riding toward Agate). Agate lies NNW of Pyrite on the
-- world map (~-165 deg; the frame reads the markers).
-- A CANYON out of Pyrite (walls beside the road), MESAS, a DRY WASH the road dips through, the OLD WELL
-- OASIS off the road (a pool: SURF, shore wild POKeMON, the well keeper's rest + save), a rock arch.
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r4",
  base = "M2_out",
  title = "R4 The Mine Road",
  road = "R4",
  entries = {
    { 0, 0, 1150, 0 },        -- from Pyrite Town
    { 0, 0, 21378, 180 },     -- from Agate Village
    { -700, 0, 10500, 90 },   -- FLY to Rustgate Mine Camp
    { 780, 0, 15500, 270 },   -- FLY to the Old Well oasis
  },
  segment = {
    id = "R4",
    title = "R4 The Mine Road",
    seed = 31,
    grade = 280,
    dir = -165,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 10 },  -- 8,192 x 22,528 u, 44 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 4000, 300 }, { 6000, 600 }, { 9000, -200 }, { 10500, -400 }, { 12000, -700 },
      { 14000, -500 }, { 15500, -350 }, { 17000, 200 }, { 20000, 100 }, { 21428, 0 }, { 22528, 0 } },
    a = { place = "M2_out", entry = 1, title = "PYRITE TOWN", impostor = { style = "mine" } },
    b = { place = "M3_out", entry = 1, title = "AGATE VILLAGE", impostor = { style = "village" } },
    stage = "M2_out_bf",
    terrain = { outcrop = 0.6, outcropH = 175, relief = 1.1, tint = { [4] = { 184, 104, 74 } } },
    canyons = { { 2400, 9200, wall = 220, half = 250 } },
    decor = { style = "desert", every = 500, place = { { "desert.rock_arch", 1000, 18600, 30, 2.4 }, { "desert.hoodoo_pair", -1200, 19400, 0, 2 } } },
    rivers = {
      { id = "r4_wash", dry = true, width = 140, bank = 50, valley = 220, depth = 12, level = { 4, -8 },
        pts = { { -3600, 11600 }, { -1800, 12100 }, { 0, 12500 }, { 1800, 13000 }, { 3600, 13600 } } },
    },
    pools = {
      { id = "old_well", x = 600, z = 15500, r = 150, depth = 16, flat = 230, wild = "roads.r4_well", rate = 0.036 },
    },
    biomes = {
      sand = { table = "roads.r4_dunes", night = "roads.r4_night", rate = 0.05 },
      hardpan = { table = "roads.r4_flats", night = "roads.r4_night", rate = 0.05 },
      rock = { table = "roads.r4_rocks", rate = 0.06 },
      green = { table = "roads.r4_oasis", night = "roads.r4_night", rate = 0.08 },
      shore = { table = "roads.r4_oasis", night = "roads.r4_night", rate = 0.08 },
    },
    stops = {
      { id = "rustgate_camp", title = "RUSTGATE MINE CAMP", kind = "camp", x = -760, z = 10500, r = 300, fly = 3,
        decor = { { "original.camp_tent", -80, 60, 90, 1 }, { "original.campfire", 10, 10, 0, 1 }, { "pyrite.crate_stack_a", -110, -80, 20, 1 },
          { "pyrite.barrel_group", 60, -110, 0, 1 }, { "pyrite.pipe_l", -150, 150, 60, 1 }, { "lights.barrel_lantern", 50, 60, 0, 1 } } },
      { id = "old_well", title = "OLD WELL OASIS", kind = "oasis", x = 600, z = 15500, r = 430, fly = 4,
        decor = { { "phenac.palm", 190, 40, 0, 1.3 }, { "phenac.palm", -150, 150, 30, 1.2 }, { "phenac.palm", 40, -200, 70, 1.4 },
          { "original.palm_short", -190, -90, 0, 1.3 }, { "original.palm_short", 120, 170, 0, 1.2 }, { "original.reeds", 160, -60, 0, 1 },
          { "original.reeds", -170, 40, 90, 1 }, { "original.lily_pads", -40, 20, 0, 1, solid = false }, { "original.lily_pads", 60, -50, 50, 1, solid = false },
          { "phenac.wall_block", 230, -150, 20, 5 }, { "desert.boulder_a", -230, 140, 0, 1.3 } } },
    },
  },
  npcs = {
    { id = "r4_keeper", char = 25, x = -700, y = 18, z = 10500, f = 90, talk = "roads.talk_r4_keeper", name = "roads.r4_keeper_name" },
    { id = "r4_well", char = 18, x = 820, y = 18, z = 15500, f = 270, talk = "roads.talk_r4_well", name = "roads.r4_well_name" },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 4,
  entries = { { -1240, 0, 10500, 91 }, { -1300, 0, 10500, 91 }, { -1300, 0, 10500, 91 }, { -1300, 0, 10500, 91 }, { 1100, -46, 16330, 0 } }, -- offroad2 (the last entry: out of the well cave, on the mouth apron)
  npcs = {
    { id = "rustgate_folk1", char = 43, x = -1330, y = 9, z = 10570, f = 90, talk = "roads2.line_rustgate_folk1", name = "roads2.rustgate_folk1_name" },
    { id = "rustgate_folk2", char = 27, x = -1270, y = 9, z = 10430, f = 90, talk = "roads2.line_rustgate_folk2", name = "roads2.rustgate_folk2_name" },
    { id = "rustgate_folk3", char = 16, x = -1420, y = 9, z = 10540, f = 90, talk = "roads2.line_rustgate_folk3", name = "roads2.rustgate_folk3_name" },
    { id = "rustgate_tr1", char = 43, x = -1360, y = 9, z = 10300, f = 0, trainer = "roads2.rust_gus", sight = 60, name = "roads2.rustgate_tr1_name" },
    { id = "r4_rt1", char = 43, x = -484, y = 18, z = 12500, f = 270, trainer = "roads2.r4_rt1", sight = 70, name = "roads2.r4_rt1_name" },
    { id = "r4_rt2", char = 26, x = -100, y = 18, z = 20000, f = 90, trainer = "roads2.r4_rt2", sight = 70, name = "roads2.r4_rt2_name" },
    {
      id = "r4_ambush_npc",
      char = 41,
      x = 231,
      y = 18,
      z = 18500,
      f = 180,
      talk = "roads2.ev_r4_ambush",
      when = { flag = "roads2.r4_ambush_cleared", is = false },
      name = "roads2.r4_ev_name",
    },
  },
  doors = { { id = "to_r4_wellcave", x = 1100, y = -46, z = 16300, r = 14, h = 4000, to = { room = "plus:r4_wellcave", entry = 1 } } }, -- offroad2: y = the mouth apron's floor (was 0: the scan found no floor near the door's own height)
  props = {
    { id = "rustgate_lamp1", piece = "lights.street_lamp", x = -1260, y = 9, z = 10380, f = 1 },
    { id = "rustgate_lamp2", piece = "lights.street_lamp", x = -1260, y = 9, z = 10620, f = 1 },
    { id = "rustgate_lamp3", piece = "lights.street_lamp", x = -1420, y = 9, z = 10380, f = 1 },
    { id = "rustgate_lamp4", piece = "lights.street_lamp", x = -1420, y = 9, z = 10620, f = 1 },
    { id = "rustgate_prop1", piece = "pyrite.crate_stack_a", x = -1360, y = 9, z = 10440, f = 1 },
    { id = "rustgate_prop2", piece = "pyrite.barrel_group", x = -1440, y = 9, z = 10590, f = 1 },
    { id = "rustgate_prop3", piece = "pyrite.crate_pair", x = -1270, y = 9, z = 10660, f = 31 },
    { id = "rustgate_prop4", piece = "outskirt.generator_slab", x = -1450, y = 9, z = 10410, f = 1 },
    { id = "rustgate_sign", piece = "signage.signpost", x = -510, y = 9, z = 10330, f = 91 },
  },
  zones = { { id = "rustgate_wild", x = -1300, y = 9, z = 10500, w = 330, d = 330, h = 400, table = "roads2.r4_rustgate", rate = 0.03 } },
  finds = {
    { id = "rustgate_f1", x = -1460, z = 10760, item = 21, n = 1 },
    { id = "rustgate_f2", x = -1260, z = 10240, item = 23, n = 1, hidden = true },
    { id = "r4_box1", x = -904, z = 13200, item = 22, n = 2 },
    { id = "r4_lamp", x = 900, z = 15000, item = 27, n = 1, hidden = true },
  },
  buildings = {
    {
      id = "rustgate_rest",
      style = "pyrite",
      kit = "shell_shop",
      x = -1450,
      y = 9,
      z = 10330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:rustgate_rest", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:rustgate_rest",
        title = "MINERS' REST",
        w = 140,
        d = 100,
        dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "rustgate_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_rustgate", name = "roads2.rustgate_nurse_name" } },
      },
    },
    {
      id = "rustgate_mart",
      style = "pyrite",
      kit = "shell_shop",
      x = -1300,
      y = 9,
      z = 10330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:rustgate_mart", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:rustgate_mart",
        title = "RUSTGATE STORES",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "rustgate_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_rustgate", name = "roads2.rustgate_clerk_name" } },
      },
    },
    {
      id = "rustgate_house",
      style = "pyrite",
      kit = "shell_house",
      x = -1150,
      y = 9,
      z = 10330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:rustgate_house", entry = 1 }, back = 8, r = 22 },
      interior = {
        room = "plus:rustgate_house",
        title = "FOREMAN'S HOUSE",
        w = 140,
        d = 100,
        dress = "home_pyrite",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "rustgate_asker", char = 14, x = 20, y = 0, z = -26, f = 180, talk = "roads2.quest_rustgate", name = "roads2.rustgate_asker_name" } },
      },
    },
    { id = "rustgate_side1", style = "pyrite", kit = "shell_tower", x = -1600, y = 9, z = 10480, f = 1, door = false },
    { id = "rustgate_side2", style = "pyrite", kit = "shell_house2", x = -1330, y = 9, z = 10750, f = 181, door = false },
    { id = "rustgate_side3", style = "pyrite", kit = "shell_hut", x = -1000, y = 9, z = 10480, f = 1, door = false },
    { id = "rustgate_side4", style = "pyrite", kit = "shell_hut", x = -1180, y = 9, z = 10770, f = 181, door = false },
  },
  stops = {
    { id = "rustgate", title = "RUSTGATE", kind = "outpost", x = -1300, z = 10500, r = 440, fly = 5 },
    { id = "r4_wellcave", title = "OLD WELL CAVE", kind = "cave", x = 1100, z = 16300, r = 160 },
  },
  events = {
    {
      id = "r4_ambush",
      kind = "roadblock",
      title = "CANYON AMBUSH",
      z = 18500,
      r = 240,
      trainer = "roads2.r4_ev",
      cleared = "roads2.r4_ambush_cleared",
      script = "roads2.ev_r4_ambush",
      npc = "r4_ambush_npc",
    },
  },
  flats = { { id = "rustgate", x = -1300, z = 10500, r = 330, ramp = 420, y = 9, road = false },
    { id = "r4_wellcave_apron", x = 1085, z = 16305, r = 62, ramp = 110, y = -46, road = false } }, -- offroad2 (POLISH-WRAP: the door stood on the outcrop's cliff face, no floor within 160 u): a level apron cut into the rock at the mouth
  decor = {
    { "desert.rock_ledge", 1030, 16280, 0, 1.6, solid = false }, -- road3: the cave mouth stays open (its colliders closed the door)
    { "desert.rock_ledge", 1170, 16280, 180, 1.6, solid = false },
    { "desert.hoodoo_pair", 1100, 16210, 0, 1.4 },
    { "desert.boulder_b", 990, 16330, 40, 1.2 },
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
-- ROAD round 3 (COLOSSEUM_PLUS.md 15.17): BIOMES from the world map (road/RoadBiome). The disc's world map paints
-- this way pale lowland hills out of Pyrite, brown foothills with blue streams and a small lake in the middle of
-- the island, and Agate wrapped in green FOREST: so the Mine Road leaves the mesas for foothills, a grassy reach
-- by the Old Well, then a forest the last 5,000 u into Agate, crossed by AGATE BROOK (a bridge) out of MIRROR MERE.
do
  local seg = room.segment
  seg.regions = {
    { id = "r4_foothills", kind = "foothill", z0 = 10200, z1 = 14200, blend = 1600,
      biomes = { sand = { table = "roads3.r4_hills", night = "roads.r4_night", rate = 0.05 }, green = { table = "roads3.r4_hills", night = "roads.r4_night", rate = 0.05 } } },
    { id = "r4_meadow", kind = "grass", z0 = 14800, z1 = 16600, blend = 1200,
      biomes = { green = { table = "roads3.r4_hills", night = "roads.r4_night", rate = 0.05 } } },
    { id = "r4_forest", kind = "forest", z0 = 17400, z1 = 23000, blend = 1800,
      biomes = { forest = { table = "roads3.r4_forest", night = "roads3.r4_forest_night", rate = 0.07 }, green = { table = "roads3.r4_forest", night = "roads3.r4_forest_night", rate = 0.06 } } },
  }
  seg.rivers = seg.rivers or {}
  seg.rivers[#seg.rivers + 1] = { id = "agate_brook", water = "river", width = 90, bank = 50, valley = 240, depth = 20, level = { 36, -24 },
    pts = { { 2150, 20380 }, { 1300, 19800 }, { 400, 19300 }, { -700, 18850 }, { -1900, 18100 }, { -3300, 17200 } },
    surf = { { 2800, 4800, wild = "roads3.r4_brook", rate = 0.036 } } } -- (downstream of the bridge: the SURF reach keeps off the road)
  seg.pools = seg.pools or {}
  seg.pools[#seg.pools + 1] = { id = "mirror_mere", x = 2450, z = 20700, r = 230, depth = 18, flat = 240, wild = "roads3.r4_mere", rate = 0.036 }
  seg.decor = seg.decor or {}
  seg.decor.flavour = "mesa"
end

-- ROAD round 5: the IRONHOLLOW TURN-OFF (LEGENDS' plus:lq03_depot, Moltres - R7 "The Rail Line" is not built: this
-- spur off the Mine Road, just out of Pyrite before the canyon, stands for it): a signpost, a stop, a door at the end of
-- the spur, and the entry that brings Wes back out in front of it (LEGENDS' `depot_out` door should point to
-- { room = "plus:road_r4", entry = room.ironhollowEntry } - 10 with round 2's five outpost entries).
do
  local seg = room.segment
  room.entries[#room.entries + 1] = { 420, 0, 1930, 0 }
  room.ironhollowEntry = #room.entries
  room.doors[#room.doors + 1] = { id = "to_lq03_depot", x = 420, y = 0, z = 1900, r = 16, h = 4000, to = { room = "plus:lq03_depot", entry = 1 } }
  room.obstacles = room.obstacles or {}
  room.obstacles[#room.obstacles + 1] = { id = "r4_sign_ironhollow", kind = "sign", x = 330, y = 0, z = 1850, look = "roads4.sign_ironhollow" }
  seg.stops[#seg.stops + 1] = { id = "ironhollow_turnoff", title = "IRONHOLLOW TURN-OFF", kind = "sign", x = 400, z = 1900, r = 160 }
  seg.decor.place = seg.decor.place or {}
  local pl = seg.decor.place
  pl[#pl + 1] = { "signage.signpost", 300, 1850, 0, 1.4 }
  pl[#pl + 1] = { "outskirt.rust_block", 520, 1980, 0, 1.2 }
  pl[#pl + 1] = { "outskirt.crate_wheel", 470, 1800, 0, 1.1 }
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: rustgate (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "rustgate" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { -1240, 0, 10500, 270 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "rustgate_rest", -1470, 10350, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 10350, 270 } end end
  do local b = put(room.buildings, "rustgate_mart", -1470, 10500, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 10500, 270 } end end
  do local b = put(room.buildings, "rustgate_house", -1470, 10650, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1412, 0, 10650, 270 } end end
  do local b = put(room.buildings, "rustgate_side1", -1600, 10425, 90); if b then b.kit = "shell_terrace" end end
  do local b = put(room.buildings, "rustgate_side2", -1600, 10580, 90); if b then b.kit = "shell_warehouse" end end
  do local b = put(room.buildings, "rustgate_side3", -1340, 10235, 90); if b then b.kit = "shell_hut" end end
  do local b = put(room.buildings, "rustgate_side4", -1340, 10765, 90); if b then b.kit = "shell_lhouse" end end
  put(room.props, "rustgate_lamp1", -1425, 10275, 90)
  put(room.props, "rustgate_lamp2", -1425, 10725, 90)
  put(room.props, "rustgate_lamp3", -1230, 10300, 90)
  put(room.props, "rustgate_lamp4", -1230, 10700, 90)
  room.props[#room.props + 1] = { id = "rustgate_r6_sign", piece = "original3.village_sign", x = -1185, y = 9, z = 10350, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_bench", piece = "original2.stone_bench", x = -1428, y = 9, z = 10425, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_laundry", piece = "original3.laundry_line", x = -1350, y = 9, z = 10295, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_workbench", piece = "original3.workbench", x = -1360, y = 9, z = 10705, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_stall", piece = "original2.market_stall", x = -1415, y = 9, z = 10575, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_produce", piece = "original2.produce_crates", x = -1408, y = 9, z = 10604, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_x0", piece = "pyrite.crates_red_teal", x = -1295, y = 9, z = 10264, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_x1", piece = "pyrite.barrel_lying", x = -1266, y = 9, z = 10278, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_x2", piece = "pyrite.crate_stack_b", x = -1200, y = 9, z = 10650, f = 90 }
  room.props[#room.props + 1] = { id = "rustgate_r6_x3", piece = "original2.roof_tank", x = -1204, y = 9, z = 10700, f = 90 }
  put(room.props, "rustgate_prop1", -1360, 10560, 91)
  put(room.props, "rustgate_prop2", -1220.19, 10622.32, 91)
  put(room.props, "rustgate_prop3", -1430, 10425, 121) -- townfit4: was -1396,10470, in the mart's front strip; now between the two fronts
  put(room.props, "rustgate_prop4", -1390, 10650, 91)
  put(room.npcs, "rustgate_folk1", -1223.21, 10541.38, 180)
  put(room.npcs, "rustgate_folk2", -1355, 10470, 180)
  put(room.npcs, "rustgate_folk3", -1260, 10620, 180)
  put(room.npcs, "rustgate_tr1", -1500, 10560, 90)
  do local e = byId(room.npcs, "rustgate_folk1"); if e then e.routine = { kind = "walk", pts = { { -1380, 10390 }, { -1380, 10610 }, { -1255, 10620 }, { -1255, 10390 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "rustgate_folk2"); if e then e.routine = { kind = "look", faces = { 90, 140, 40 }, every = 4 } end end
  do local e = byId(room.npcs, "rustgate_folk3"); if e then e.routine = { kind = "look", faces = { 90, 140, 40 }, every = 4 } end end
  room.npcs[#room.npcs + 1] = { id = "rustgate_r6_walker", char = 12, x = -1280, y = 9, z = 10310, f = 270, routine = { kind = "walk", pts = { { -1280, 10310 }, { -1280, 10670 }, { -1360, 10670 }, { -1360, 10310 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "rustgate_r6_pacer", char = 24, x = -1395, y = 9, z = 10370, f = 90, routine = { kind = "walk", pts = { { -1395, 10370 }, { -1395, 10530 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "rustgate_r6_worker", char = 43, x = -1378, y = 9, z = 10705, f = 90, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } }
  room.npcs[#room.npcs + 1] = { id = "rustgate_r6_child", char = 23, x = -1330, y = 9, z = 10470, f = 90, routine = { kind = "walk", pts = { { -1330, 10470 }, { -1270, 10470 }, { -1270, 10550 }, { -1330, 10550 } }, pause = { 0.4, 1.2 }, speed = 34 } }
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): MORE WATER in Agate's forest stretch (user 2026-12-16: "lakes, ponds, springs - many
-- in the green legs"): a woodland pond and a spring pool beside the road (road/RoadRiver pools: the disc's animated pool
-- water, banks carved, water blocks unless surfing; the road keeps clear of them).
do
  local seg = room.segment
  seg.pools = seg.pools or {}
  seg.pools[#seg.pools + 1] = { id = "r4_woodpond", x = -1500, z = 21800, r = 110, depth = 14, flat = 170, wild = "roads3.r4_mere", rate = 0.036 }
  seg.pools[#seg.pools + 1] = { id = "r4_spring", x = 1600, z = 17800, r = 80, depth = 12, flat = 140, wild = "roads3.r4_brook", rate = 0.036 }
end
-- ROAD round 7 BEGIN (COLOSSEUM_PLUS.md 15.21): WATERFALLS, streams, sink ponds, the lake (user 2026-12-16: "add more WATER
-- and WATERFALLS to the roads - less in the desert areas but more in the GRASSY areas: LAKES, RIVERS, WATERFALLS").
-- road/RoadFalls: each fall raises its own escarpment, drops a sheet of the disc's stream water into a plunge pool and
-- feeds a stream (road/RoadRiver, per-point levels read off the land) that the road crosses on a bridge; a stream may end
-- in a reedy pond (sink). Generated by scratch_claude/colosseum/road7/lua7/gen7.lua + py/write7.py (plain data).
do
  local seg = room.segment
  seg.pools = seg.pools or {}
  seg.pools[#seg.pools + 1] = { depth = 22, flat = 220, id = "r4_stillwater", islands = { { -1970, 15620, 95, 26 }, { -1560, 15430, 42, 12 } }, level = -91, lobes = { { 2, 0.18, -1.5708 }, { 3, 0.08, 0.7 }, { 5, 0.05, 2.1 } }, r = 470, r7 = true, rate = 0.036, title = "STILLWATER LAKE", wild = "roads7.r4_lake", x = -1850, z = 15550 }
  seg.falls = seg.falls or {}
  seg.falls[#seg.falls + 1] = { f = 165, h = 190, id = "r4_mesa_falls", level = -73, out = { levels = { -90.5, -90.5 }, pts = { { -1880, 16050 }, { -1800, 15890 } } }, pool = { r = 90, rate = 0.036, wild = "roads7.r4_falls" }, title = "MESA FALLS", w = 110, x = -2000, z = 16330 }
  seg.falls[#seg.falls + 1] = { f = 95, h = 200, id = "r4_ridge_falls", level = 153, pool = { r = 105, rate = 0.036, wild = "roads7.r4_falls" }, title = "AGATE RIDGE FALLS", w = 130, x = -760, z = 20880 }
end
-- ROAD round 7 END
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["rustgate_rest"] = 16, ["rustgate_house"] = -16, ["rustgate_barracks"] = 16, ["rustgate_store"] = -16, ["rustgate_side1"] = 28, ["rustgate_side2"] = -22, ["rustgate_side3"] = 34, ["rustgate_side4"] = -18 }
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
  seg.falls[#seg.falls + 1] = { f = -125, h = 160, id = "r4_fernwall_falls", level = 3, pool = { r = 109, rate = 0.036, wild = "roads7.r4_falls" }, r8 = true, title = "FERNWALL FALLS", w = 100, x = 1031, z = 18100 }
  seg.falls[#seg.falls + 1] = { f = 125, h = 130, id = "r4_meadow_falls", level = 115, pool = { r = 94, rate = 0.036, wild = "roads7.r4_falls" }, r8 = true, title = "MEADOW SPOUT", w = 80, x = -1406, z = 13300 }
end
-- ROAD round 8 END
return room
