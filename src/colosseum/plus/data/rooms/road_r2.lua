-- COLOSSEUM+ OPEN ROAD, round 6: road segment R2 "The Wash Road", Phenac City <-> Pyrite Town
-- (the round-6 brief's R2; COLOSSEUM_PLUS.md 15.10.3). ORIGINAL data only: the terrain is
-- generated from these numbers at run time (road/Terrain), the two towns are disc rooms named
-- by reference, the bike / music / battle stages / people models are the player's own disc data
-- by reference. Positions are ROAD units (z along the road from Phenac, x across it); the
-- segment is turned in the world the way the world map shows (Pyrite lies WEST of Phenac).
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r2",
  base = "M1_out",
  title = "R2 The Wash Road",
  road = "R2",
  entries = {
    { 0, 0, 1150, 0 },       -- from Phenac City
    { 0, 0, 25470, 180 },    -- from Pyrite Town
    { -880, 0, 9800, 90 },   -- round 8: back from the wash-bend oasis (on foot)
    { -620, 0, 8000, 270 },  -- round 9: FLY to the camp (D-G5), beside the camper
    { 290, 0, 20000, 270 },  -- ROAD round 1: back from Saltwind Cove (ASSETS round 2's hamlet), at the cove track
  },
  segment = {
    id = "R2",
    title = "R2 The Wash Road",
    seed = 23,
    grade = 320,
    dir = -90,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 12 },  -- 8,192 x 26,624 u, 52 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 4000, -600 }, { 7000, -1100 }, { 9500, -300 }, { 12000, 700 },
      { 15000, 1000 }, { 18000, 200 }, { 21000, -500 }, { 24000, -100 }, { 25100, 0 }, { 26624, 0 } },
    a = { place = "M1_out", entry = 1, title = "PHENAC CITY", impostor = { style = "city" } },
    b = { place = "M2_out", entry = 1, title = "PYRITE TOWN", impostor = { style = "mine" } },
    stage = "M2_out_bf",
    biomes = {
      sand = { table = "road_r2.dunes", night = "road_r2.night", rate = 0.05 },
      hardpan = { table = "road_r2.wash", night = "road_r2.night", rate = 0.05 },
      rock = { table = "road_r2.rocks", rate = 0.06 },
    },
    stops = {
      { id = "wash_camp", title = "DRY WASH CAMP", kind = "camp", x = -700, z = 8000, r = 300, fly = 4 }, -- round 9: a FLY target (entry 4)
      -- round 8: the first OASIS (15.13: >= 600 u off the road - about 720 here -, in the wash bend past the camp, on foot)
      { id = "wash_oasis", title = "WASH-BEND OASIS", kind = "oasis", x = -900, z = 9800, r = 260 },
      -- ROAD round 1: the track down to SALTWIND COVE (ASSETS round 2's coast hamlet, plus:saltwind_cove entry 1 =
      -- its east road gate); road/RoadFrame makes the door only while that room is in the content
      { id = "cove_track", title = "SALTWIND COVE TRACK", kind = "town", x = 340, z = 20000, r = 240,
        town = { room = "plus:saltwind_cove", entry = 1, x = 90, z = 0 },
        decor = { { "signage.signpost", -40, -50, 90, 1.4 }, { "original.palm_short", 120, 70, 0, 1.2 }, { "outskirt.fence_run_b", 60, -90, 0, 1 } } },
    },
    -- ROAD round 1: the dry wash the road is named for crosses it (road/RoadRiver: a dip), library rocks
    rivers = {
      { id = "r2_wash", dry = true, width = 160, bank = 60, valley = 260, depth = 14, level = { 4, -10 },
        pts = { { -3500, 11600 }, { -1500, 12000 }, { 500, 12500 }, { 2500, 13300 }, { 3800, 13900 } } },
    },
    decor = { style = "desert", every = 540 },
    -- the first STORY ROAD EVENT (OR-R5 prototype): a Cipher roadblock across the road
    events = {
      { id = "cipher_block", kind = "roadblock", title = "CIPHER ROADBLOCK", z = 16500, r = 240,
        trainer = "road_r2.cipher_grunt", cleared = "road_r2.block_cleared", script = "road_r2.roadblock", npc = "block_grunt" },
    },
  },
  npcs = {
    { id = "wash_camper", char = 18, x = -660, y = 18, z = 8000, f = 270, talk = "road_r2.talk_camper", name = "road_r2.camper_name" },
    -- the roadblock's guard (a disc Cipher peon character, by reference); gone once the block is cleared
    { id = "block_grunt", char = 30, x = 662, y = 18, z = 16500, f = 180, talk = "road_r2.roadblock",
      when = { flag = "road_r2.block_cleared", is = false } },
  },
  -- round 8: the path down into the oasis basin (a + room on its own layout); h: the terrain is uneven
  doors = {
    { id = "to_oasis", x = -920, y = 0, z = 9800, r = 14, h = 4000, to = { room = "plus:oasis_r2", entry = 1 } },
  },
  zones = {
    { id = "wash_pool", x = -560, y = 18, z = 8080, w = 45, d = 45, h = 400, table = "road_r2.pool", rate = 0.036 },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 5,
  entries = { { -980, 0, 23000, 91 }, { -1040, 0, 23000, 91 }, { -1040, 0, 23000, 91 }, { -1040, 0, 23000, 91 }, { -262, 0, 5030, 0 } },
  npcs = {
    {
      id = "wash_depot_folk1",
      char = 26,
      x = -1080,
      y = -145,
      z = 23090,
      f = 90,
      talk = "roads2.line_wash_depot_folk1",
      name = "roads2.wash_depot_folk1_name",
      when = { flag = "roads2.wash_depot_cleared", is = true },
    },
    {
      id = "wash_depot_folk2",
      char = 12,
      x = -1000,
      y = -145,
      z = 22910,
      f = 90,
      talk = "roads2.line_wash_depot_folk2",
      name = "roads2.wash_depot_folk2_name",
      when = { flag = "roads2.wash_depot_cleared", is = true },
    },
    {
      id = "wash_depot_tr1",
      char = 30,
      x = -860,
      y = -145,
      z = 22960,
      f = 90,
      trainer = "roads2.depot_gate1",
      sight = 90,
      name = "roads2.wash_depot_tr1_name",
      when = { flag = "roads2.wash_depot_cleared", is = false },
    },
    {
      id = "wash_depot_tr2",
      char = 30,
      x = -860,
      y = -145,
      z = 23040,
      f = 90,
      trainer = "roads2.depot_gate2",
      sight = 90,
      name = "roads2.wash_depot_tr2_name",
      when = { flag = "roads2.wash_depot_cleared", is = false },
    },
    {
      id = "wash_depot_tr3",
      char = 30,
      x = -1140,
      y = -145,
      z = 22800,
      f = 90,
      trainer = "roads2.depot_yard",
      sight = 60,
      name = "roads2.wash_depot_tr3_name",
    },
    {
      id = "wash_depot_ranger",
      char = 20,
      x = -950,
      y = -145,
      z = 23060,
      f = 91,
      talk = "roads2.ranger_wash_depot",
      name = "roads2.wash_depot_ranger_name",
      when = { flag = "roads2.wash_depot_cleared", is = true },
    },
    { id = "r2_rt1", char = 27, x = -277, y = 18, z = 3500, f = 270, trainer = "roads2.r2_rt1", sight = 70, name = "roads2.r2_rt1_name" },
    { id = "r2_rt2", char = 42, x = -115, y = 18, z = 18500, f = 90, trainer = "roads2.r2_rt2", sight = 70, name = "roads2.r2_rt2_name" },
  },
  doors = { { id = "to_r2_grotto", x = -262, y = 0, z = 5000, r = 14, h = 4000, to = { room = "plus:r2_grotto", entry = 1 } } },
  props = {
    { id = "wash_depot_lamp1", piece = "lights.street_lamp", x = -1000, y = -145, z = 22880, f = 1 },
    { id = "wash_depot_lamp2", piece = "lights.street_lamp", x = -1000, y = -145, z = 23120, f = 1 },
    { id = "wash_depot_lamp3", piece = "lights.street_lamp", x = -1160, y = -145, z = 22880, f = 1 },
    { id = "wash_depot_lamp4", piece = "lights.street_lamp", x = -1160, y = -145, z = 23120, f = 1 },
    { id = "wash_depot_prop1", piece = "cipher_lab.metal_crates", x = -1160, y = -145, z = 23080, f = 1 },
    { id = "wash_depot_prop2", piece = "cipher_lab.steel_cylinders", x = -1000, y = -145, z = 23150, f = 1 },
    { id = "wash_depot_prop3", piece = "cipher_lab.cipher_truck", x = -1120, y = -145, z = 23000, f = 91 },
    { id = "wash_depot_sign", piece = "signage.signpost", x = -360, y = -145, z = 22830, f = 91 },
    { id = "wash_depot_fence_250_100", piece = "bk_under.fence", x = -890, y = -145, z = 22700, f = 91 },
    { id = "wash_depot_fence_730_100", piece = "bk_under.fence", x = -1370, y = -145, z = 22700, f = 91 },
    { id = "wash_depot_fence_250_140", piece = "bk_under.fence", x = -890, y = -145, z = 22740, f = 91 },
    { id = "wash_depot_fence_730_140", piece = "bk_under.fence", x = -1370, y = -145, z = 22740, f = 91 },
    { id = "wash_depot_fence_250_180", piece = "bk_under.fence", x = -890, y = -145, z = 22780, f = 91 },
    { id = "wash_depot_fence_730_180", piece = "bk_under.fence", x = -1370, y = -145, z = 22780, f = 91 },
    { id = "wash_depot_fence_250_220", piece = "bk_under.fence", x = -890, y = -145, z = 22820, f = 91 },
    { id = "wash_depot_fence_730_220", piece = "bk_under.fence", x = -1370, y = -145, z = 22820, f = 91 },
    { id = "wash_depot_fence_250_260", piece = "bk_under.fence", x = -890, y = -145, z = 22860, f = 91 },
    { id = "wash_depot_fence_730_260", piece = "bk_under.fence", x = -1370, y = -145, z = 22860, f = 91 },
    { id = "wash_depot_fence_250_300", piece = "bk_under.fence", x = -890, y = -145, z = 22900, f = 91 },
    { id = "wash_depot_fence_730_300", piece = "bk_under.fence", x = -1370, y = -145, z = 22900, f = 91 },
    { id = "wash_depot_fence_250_340", piece = "bk_under.fence", x = -890, y = -145, z = 22940, f = 91 },
    { id = "wash_depot_fence_730_340", piece = "bk_under.fence", x = -1370, y = -145, z = 22940, f = 91 },
    { id = "wash_depot_fence_730_380", piece = "bk_under.fence", x = -1370, y = -145, z = 22980, f = 91 },
    { id = "wash_depot_fence_730_420", piece = "bk_under.fence", x = -1370, y = -145, z = 23020, f = 91 },
    { id = "wash_depot_fence_250_460", piece = "bk_under.fence", x = -890, y = -145, z = 23060, f = 91 },
    { id = "wash_depot_fence_730_460", piece = "bk_under.fence", x = -1370, y = -145, z = 23060, f = 91 },
    { id = "wash_depot_fence_250_500", piece = "bk_under.fence", x = -890, y = -145, z = 23100, f = 91 },
    { id = "wash_depot_fence_730_500", piece = "bk_under.fence", x = -1370, y = -145, z = 23100, f = 91 },
    { id = "wash_depot_fence_250_540", piece = "bk_under.fence", x = -890, y = -145, z = 23140, f = 91 },
    { id = "wash_depot_fence_730_540", piece = "bk_under.fence", x = -1370, y = -145, z = 23140, f = 91 },
    { id = "wash_depot_fence_250_580", piece = "bk_under.fence", x = -890, y = -145, z = 23180, f = 91 },
    { id = "wash_depot_fence_730_580", piece = "bk_under.fence", x = -1370, y = -145, z = 23180, f = 91 },
    { id = "wash_depot_fence_250_620", piece = "bk_under.fence", x = -890, y = -145, z = 23220, f = 91 },
    { id = "wash_depot_fence_730_620", piece = "bk_under.fence", x = -1370, y = -145, z = 23220, f = 91 },
    { id = "wash_depot_fence_250_660", piece = "bk_under.fence", x = -890, y = -145, z = 23260, f = 91 },
    { id = "wash_depot_fence_730_660", piece = "bk_under.fence", x = -1370, y = -145, z = 23260, f = 91 },
    { id = "wash_depot_fence_250_700", piece = "bk_under.fence", x = -890, y = -145, z = 23300, f = 91 },
    { id = "wash_depot_fence_730_700", piece = "bk_under.fence", x = -1370, y = -145, z = 23300, f = 91 },
    { id = "wash_depot_fence_270_80", piece = "bk_under.fence", x = -910, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_270_720", piece = "bk_under.fence", x = -910, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_310_80", piece = "bk_under.fence", x = -950, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_310_720", piece = "bk_under.fence", x = -950, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_350_80", piece = "bk_under.fence", x = -990, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_350_720", piece = "bk_under.fence", x = -990, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_390_80", piece = "bk_under.fence", x = -1030, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_390_720", piece = "bk_under.fence", x = -1030, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_430_80", piece = "bk_under.fence", x = -1070, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_430_720", piece = "bk_under.fence", x = -1070, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_470_80", piece = "bk_under.fence", x = -1110, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_470_720", piece = "bk_under.fence", x = -1110, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_510_80", piece = "bk_under.fence", x = -1150, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_510_720", piece = "bk_under.fence", x = -1150, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_550_80", piece = "bk_under.fence", x = -1190, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_550_720", piece = "bk_under.fence", x = -1190, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_590_80", piece = "bk_under.fence", x = -1230, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_590_720", piece = "bk_under.fence", x = -1230, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_630_80", piece = "bk_under.fence", x = -1270, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_630_720", piece = "bk_under.fence", x = -1270, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_670_80", piece = "bk_under.fence", x = -1310, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_670_720", piece = "bk_under.fence", x = -1310, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_fence_710_80", piece = "bk_under.fence", x = -1350, y = -145, z = 22680, f = 1 },
    { id = "wash_depot_fence_710_720", piece = "bk_under.fence", x = -1350, y = -145, z = 23320, f = 1 },
    { id = "wash_depot_arch", piece = "bk_under.arch", x = -890, y = -145, z = 23000, f = 91 },
  },
  zones = { { id = "wash_depot_wild", x = -1040, y = -145, z = 23000, w = 330, d = 330, h = 400, table = "roads2.r2_depot", rate = 0.03 } },
  finds = {
    { id = "wash_depot_f1", x = -1280, z = 22700, item = 3, n = 3 },
    { id = "wash_depot_f2", x = -1280, z = 23300, item = 22, n = 2 },
    { id = "wash_depot_f3", x = -1040, z = 23280, item = 24, n = 1, hidden = true },
    { id = "r2_box1", x = -737, z = 3000, item = 22, n = 1 },
    { id = "r2_hid1", x = 1313, z = 14800, item = 28, n = 2, hidden = true },
  },
  buildings = {
    {
      id = "wash_depot_barracks",
      style = "under",
      kit = "shell_warehouse",
      x = -1190,
      y = -145,
      z = 22830,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:wash_depot_barracks", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:wash_depot_barracks",
        title = "DEPOT BARRACKS",
        w = 140,
        d = 100,
        dress = "home_pyrite",
        props = {
          { id = "bunk_a", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
          { id = "bunk_b", piece = "interiors.bed_teal", x = 46, y = 0, z = -30, f = 0 },
        },
        npcs = {
          {
            id = "wash_depot_bunkgrunt",
            char = 30,
            x = 0,
            y = 0,
            z = -20,
            f = 180,
            trainer = "roads2.depot_bunk",
            sight = 40,
            name = "roads2.wash_depot_bunk_name",
          },
        },
      },
    },
    {
      id = "wash_depot_hq",
      style = "under",
      kit = "shell_hall",
      x = -1040,
      y = -145,
      z = 22830,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:wash_depot_hq", entry = 1 }, back = 8, r = 22 },
      interior = {
        room = "plus:wash_depot_hq",
        title = "DEPOT OFFICE",
        w = 140,
        d = 100,
        dress = "home_pyrite",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = 0, y = 0, z = -30, f = 0 },
          { id = "screen", piece = "signage.screen_green", x = 40, y = 0, z = -46, f = 0 },
        },
        npcs = { { id = "wash_depot_boss", char = 30, x = 0, y = 0, z = -40, f = 0, talk = "roads2.boss_wash_depot", name = "roads2.wash_depot_boss_name" } },
      },
    },
    {
      id = "wash_depot_store",
      style = "under",
      kit = "shell_shop",
      x = -890,
      y = -145,
      z = 22830,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:wash_depot_store", entry = 1 }, back = 9, r = 22 },
      interior = {
        room = "plus:wash_depot_store",
        title = "DEPOT STORE",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = {
          {
            id = "wash_depot_clerk",
            char = 55,
            x = 0,
            y = 0,
            z = -28,
            f = 0,
            talk = "roads2.mart_wash_depot",
            name = "roads2.wash_depot_clerk_name",
            when = { flag = "roads2.wash_depot_cleared", is = true },
          },
        },
      },
    },
    { id = "wash_depot_side1", style = "under", kit = "shell_tower", x = -1340, y = -145, z = 22980, f = 1, door = false },
    { id = "wash_depot_side2", style = "under", kit = "shell_warehouse", x = -1080, y = -145, z = 23260, f = 181, door = false },
    { id = "wash_depot_side3", style = "under", kit = "shell_hut", x = -740, y = -145, z = 22980, f = 1, door = false },
  },
  stops = {
    { id = "wash_depot", title = "CIPHER WASH DEPOT", kind = "outpost", x = -1040, z = 23000, r = 440, fly = 6 },
    { id = "r2_grotto", title = "WASH GROTTO", kind = "cave", x = -262, z = 5000, r = 160 },
  },
  events = {  },
  flats = { { id = "wash_depot", x = -1040, z = 23000, r = 330, ramp = 420, y = -145, road = false } },
  decor = {
    { "desert.rock_ledge", -332, 4980, 0, 1.6 },
    { "desert.rock_ledge", -192, 4980, 180, 1.6 },
    { "desert.hoodoo_pair", -262, 4910, 0, 1.4 },
    { "desert.boulder_b", -372, 5030, 40, 1.2 },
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
-- the map's open yellow plain between Phenac and Pyrite: classic desert (cacti, shrubs, hoodoos, wrecks, ruins).
do
  local seg = room.segment
  seg.decor = seg.decor or {}
  seg.decor.flavour = "desert"
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: wash_depot (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "wash_depot" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { -1050, 0, 23000, 270 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "wash_depot_barracks", -1210, 22850, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1152, 0, 22850, 270 } end end
  do local b = put(room.buildings, "wash_depot_hq", -1210, 23000, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1152, 0, 23000, 270 } end end
  do local b = put(room.buildings, "wash_depot_store", -1210, 23150, 90); if b and b.door and b.door.back then room.entries[b.door.back] = { -1152, 0, 23150, 270 } end end
  do local b = put(room.buildings, "wash_depot_side1", -1335, 22925, 90); if b then b.kit = "shell_tower" end end
  do local b = put(room.buildings, "wash_depot_side2", -1335, 23080, 90); if b then b.kit = "shell_warehouse" end end
  do local b = put(room.buildings, "wash_depot_side3", -1080, 22735, 90); if b then b.kit = "shell_hut" end end
  put(room.props, "wash_depot_lamp1", -1165, 22775, 90)
  put(room.props, "wash_depot_lamp2", -1165, 23225, 90)
  put(room.props, "wash_depot_lamp3", -970, 22800, 90)
  put(room.props, "wash_depot_lamp4", -970, 23200, 90)
  room.props[#room.props + 1] = { id = "wash_depot_r6_sign", piece = "original3.village_sign", x = -925, y = -145, z = 22850, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_bench", piece = "original2.stone_bench", x = -1168, y = -145, z = 22925, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_workbench", piece = "original3.workbench", x = -1100, y = -145, z = 23205, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_x0", piece = "cipher_lab.metal_crates", x = -1035, y = -145, z = 22764, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_x1", piece = "outskirt.drums_green_pair", x = -1006, y = -145, z = 22778, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_x2", piece = "cipher_lab.steel_cylinders", x = -1100, y = -145, z = 23210, f = 90 }
  room.props[#room.props + 1] = { id = "wash_depot_r6_vehicle", piece = "cipher_lab.cipher_truck", x = -945, y = -145, z = 23190, f = 0 }
  put(room.props, "wash_depot_prop1", -960, 23120, 91)
  put(room.props, "wash_depot_prop2", -1130, 22960, 91)
  put(room.props, "wash_depot_prop3", -1040, 23080, 181)
  put(room.npcs, "wash_depot_folk1", -950, 23040, 180)
  put(room.npcs, "wash_depot_folk2", -1097, 22960, 180)
  put(room.npcs, "wash_depot_tr1", -1080, 22820, 180)
  put(room.npcs, "wash_depot_tr2", -1000, 22820, 180)
  put(room.npcs, "wash_depot_tr3", -1152, 23100, 180)
  put(room.npcs, "wash_depot_ranger", -980, 22910, 181)
  do local e = byId(room.npcs, "wash_depot_folk1"); if e then e.routine = { kind = "walk", pts = { { -1120, 22890 }, { -1120, 23110 }, { -995, 23120 }, { -995, 22890 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "wash_depot_folk2"); if e then e.routine = { kind = "work", clips = { { 0, 3 }, { 4, 2 } } } end end
  room.npcs[#room.npcs + 1] = { id = "wash_depot_r6_walker", char = 30, x = -1020, y = -145, z = 22810, f = 270, routine = { kind = "walk", pts = { { -1020, 22810 }, { -1020, 23170 }, { -1100, 23170 }, { -1100, 22810 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "wash_depot_r6_pacer", char = 30, x = -1135, y = -145, z = 22870, f = 90, routine = { kind = "walk", pts = { { -1135, 22870 }, { -1135, 23030 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "wash_depot_r6_worker", char = 43, x = -1118, y = -145, z = 23205, f = 90, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } }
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
  seg.falls[#seg.falls + 1] = { f = -95, h = 70, id = "r2_wash_trickle", level = 124, pool = { depth = 8, flat = 80, r = 46 }, title = "WASH TRICKLE", trickle = true, w = 24, x = 300, z = 7300 }
end
-- ROAD round 7 END
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["wash_depot_rest"] = 16, ["wash_depot_house"] = -16, ["wash_depot_barracks"] = 16, ["wash_depot_store"] = -16, ["wash_depot_side1"] = 28, ["wash_depot_side2"] = -22, ["wash_depot_side3"] = 34, ["wash_depot_side4"] = -18 }
  for _, b in ipairs(room.buildings or {}) do local t = turn[b.id]; if t then b.f = ((b.f or 0) + t) % 360 end end
end
-- ROAD round 7 ANGLES END
-- polishA BEGIN (POLISH A, 2026-12-21; user: "the doorways are proper doorways"): the WASH-BEND OASIS door stood on open sand -
-- now a wind-cut rock arch over the way in between two hoodoo shoulders, palms either side and a signpost (the stop's decor:
-- road units relative to the stop at -900, 9800, seated on the land; the opening toward the road at +x).
do
  for _, s in ipairs(room.segment.stops or {}) do
    if s.id == "wash_oasis" then
      s.decor = s.decor or {}
      local D = s.decor
      D[#D + 1] = { "desert.rock_arch", -34, 0, 90, 0.9, solid = false } -- polishA
      D[#D + 1] = { "desert.hoodoo_a", -62, -88, 90, 0.8 } -- polishA
      D[#D + 1] = { "desert.hoodoo_b", -62, 88, 270, 0.8 } -- polishA
      D[#D + 1] = { "phenac.palm", -4, -48, 0, 1.0 } -- polishA
      D[#D + 1] = { "original.palm_short", -4, 50, 40, 1.2 } -- polishA
      D[#D + 1] = { "original3.signpost_old", 10, -30, 90, 1.2, solid = false } -- polishA
    end
  end
end
-- polishA END
return room
