-- COLOSSEUM+ OPEN ROAD, round 5 (OR-R1): road segment R1 "The Long Road",
-- Outskirt Stand <-> Phenac City (COLOSSEUM_PLUS.md 15.3). ORIGINAL data only:
-- the terrain is generated from these numbers at run time (road/Terrain),
-- the two places are disc rooms named by reference, the bike / music / battle
-- stage are the player's own disc data by reference.
--   end a (z = 0)      : OUTSKIRT STAND, the world map's arrival entry 1
--   end b (z = 20,480) : PHENAC CITY,    the world map's arrival entry 1
-- Its base room (S1_out, by reference) is only the field's setup; the road
-- swaps in its own terrain, collision, sky and light.
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r1",
  base = "S1_out",
  title = "R1 The Long Road",
  road = "R1",
  -- positions here and below are ROAD units (z along the road from Outskirt Stand, x across)
  entries = {
    { 0, 0, 1150, 0 },       -- from Outskirt Stand, riding toward Phenac
    { 0, 0, 19330, 180 },    -- from Phenac City, riding toward the Stand
    { 330, 0, 9000, 90 },    -- round 9: FLY to the relay hut (D-G5), beside its keeper
  },
  segment = {
    id = "R1",
    title = "R1 The Long Road",
    seed = 11,
    grade = 260,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 9 },  -- 8,192 x 20,480 u, 40 chunks of 2,048 u
    -- the road centre: { z, x } (Catmull-Rom); both ends at x = 0
    curve = { { 0, 0 }, { 1500, 0 }, { 3500, 480 }, { 6000, 900 }, { 8500, 320 }, { 11000, -700 },
      { 13500, -1000 }, { 16000, -420 }, { 18500, 80 }, { 19400, 0 }, { 20480, 0 } },
    -- round 6: the road heads the way the world map shows (road/RoadFrame reads the two markers;
    -- Phenac lies WEST of the Stand there); `dir` is only the fallback heading a -> b (degrees)
    dir = -90,
    a = { place = "S1_out", entry = 1, title = "OUTSKIRT STAND", impostor = { style = "stand" } },
    b = { place = "M1_out", entry = 1, title = "PHENAC CITY", impostor = { style = "city" } },
    stage = "S1_out_bf",   -- wild battles' stage (the disc's Outskirt Stand battle field, by reference)
    -- biome zones (15.4): a surface kind -> a + encounter table (+ a night table), rate per 8 u walked
    biomes = {
      sand = { table = "road_r1.dunes", night = "road_r1.dunes_night", rate = 0.05 },
      hardpan = { table = "road_r1.flats", night = "road_r1.dunes_night", rate = 0.05 },
      rock = { table = "road_r1.rocks", rate = 0.06 },
    },
    -- stops (15.3): a marker circle by the road; its people / zones are this room's entities below
    stops = {
      { id = "relay_hut", title = "SABLE FLATS RELAY HUT", kind = "camp", x = 372, z = 9000, r = 260, fly = 3, -- round 9: a FLY target (entry 3)
        decor = { { "outskirt.crate_weathered_a", 130, 128, 20, 0.7 }, --[[ smallbugs: was 80, -60 at full size: a 60 u crate between CORRA and the camera ]] { "outskirt.drum_green", 70, 70, 0, 1 }, { "original.campfire", -30, -40, 0, 1 } } }, -- ROAD round 1
      -- ROAD round 1 (15.13): the spring in Sable Flats' side valley, off the road (a pool: SURF + its table)
      { id = "sable_spring", title = "SABLE SPRING", kind = "oasis", x = -260, z = 13000, r = 340,
        decor = { { "phenac.palm", 130, 30, 0, 1.2 }, { "original.palm_short", -110, 80, 20, 1.3 }, { "original.reeds", 100, -70, 0, 1 },
          { "original.reeds", -100, -50, 70, 1 }, { "original.lily_pads", 20, 10, 0, 1, solid = false }, { "desert.boulder_g", -150, -110, 0, 1.2 } } },
      -- ROAD round 1: where the track to the new + town will branch off (ASSETS round 2's town): road/RoadFrame
      -- adds the door only once that + room exists in the content - until then the stop is a signpost
      { id = "ranch_track", title = "SABLE RANCH TRACK", kind = "town", x = 180, z = 15500, r = 220,
        town = { room = "plus:sable_ranch", entry = 1, x = 80, z = 0 }, -- the door (relative), made only once that room exists
        decor = { { "signage.signpost", 0, 0, 90, 1.4 }, { "outskirt.fence_run_b", 60, 80, 90, 1 }, { "outskirt.wagon_wheel", -50, 60, 0, 1 } } },
    },
    -- ROAD round 1: a dry wash the road dips through (road/RoadRiver), and the spring's pool
    rivers = {
      { id = "r1_wash", dry = true, width = 130, bank = 50, valley = 220, depth = 12, level = { 6, -6 },
        pts = { { -3000, 3600 }, { -1200, 4400 }, { 600, 5000 }, { 2400, 5700 }, { 3800, 6300 } } },
    },
    pools = {
      { id = "sable_spring", x = -260, z = 13000, r = 110, depth = 14, flat = 190, wild = "road_r1.spring", rate = 0.036 },
    },
    decor = { style = "desert", every = 540 },
  },
  -- the relay hut stop: its keeper (rest + save point) and the spring's own zone
  npcs = {
    { id = "relay_keeper", char = 25, x = 372, y = 18, z = 9000, f = 270, talk = "road_r1.talk_keeper", name = "road_r1.keeper_name" },
  },
  zones = {
    { id = "relay_spring", x = 430, y = 18, z = 9070, w = 45, d = 45, h = 400, table = "road_r1.spring", rate = 0.036 },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 3,
  entries = { { 395, 0, 15500, 271 }, { 455, 0, 15500, 271 }, { 455, 0, 15500, 271 }, { 455, 0, 15500, 271 }, { 282, 0, 5230, 0 } },
  npcs = {
    {
      id = "sable_ranch_folk1",
      char = 43,
      x = 495,
      y = -60,
      z = 15560,
      f = 270,
      talk = "roads2.line_sable_ranch_folk1",
      name = "roads2.sable_ranch_folk1_name",
    },
    {
      id = "sable_ranch_folk2",
      char = 25,
      x = 435,
      y = -60,
      z = 15420,
      f = 270,
      talk = "roads2.line_sable_ranch_folk2",
      name = "roads2.sable_ranch_folk2_name",
    },
    {
      id = "sable_ranch_folk3",
      char = 14,
      x = 565,
      y = -60,
      z = 15460,
      f = 270,
      talk = "roads2.line_sable_ranch_folk3",
      name = "roads2.sable_ranch_folk3_name",
    },
    {
      id = "sable_ranch_tr1",
      char = 16,
      x = 515,
      y = -60,
      z = 15700,
      f = 0,
      trainer = "roads2.ranch_cal",
      sight = 60,
      name = "roads2.sable_ranch_tr1_name",
    },
    { id = "r1_rt1", char = 23, x = 764, y = 18, z = 4000, f = 270, trainer = "roads2.r1_rt1", sight = 70, name = "roads2.r1_rt1_name" },
    { id = "r1_rt2", char = 40, x = -244, y = 18, z = 17500, f = 90, trainer = "roads2.r1_rt2", sight = 70, name = "roads2.r1_rt2_name" },
    {
      id = "r1_patrol_npc",
      char = 41,
      x = -660,
      y = 18,
      z = 11000,
      f = 180,
      talk = "roads2.ev_r1_patrol",
      when = { flag = "roads2.r1_patrol_cleared", is = false },
      name = "roads2.r1_ev_name",
    },
  },
  doors = { { id = "to_r1_hollow", x = 282, y = 0, z = 5200, r = 14, h = 4000, to = { room = "plus:r1_hollow", entry = 1 } } },
  props = {
    { id = "sable_ranch_lamp1", piece = "lights.street_lamp", x = 415, y = -60, z = 15380, f = 1 },
    { id = "sable_ranch_lamp2", piece = "lights.street_lamp", x = 415, y = -60, z = 15620, f = 1 },
    { id = "sable_ranch_lamp3", piece = "lights.street_lamp", x = 575, y = -60, z = 15380, f = 1 },
    { id = "sable_ranch_lamp4", piece = "lights.street_lamp", x = 575, y = -60, z = 15620, f = 1 },
    { id = "sable_ranch_prop1", piece = "outskirt.fence_run_a", x = 555, y = -60, z = 15140, f = 91 },
    { id = "sable_ranch_prop2", piece = "outskirt.fence_run_a", x = 555, y = -60, z = 15860, f = 91 },
    { id = "sable_ranch_prop3", piece = "outskirt.wagon_wheel", x = 515, y = -60, z = 15540, f = 21 },
    { id = "sable_ranch_prop4", piece = "outskirt.crate_wheel", x = 445, y = -60, z = 15440, f = 1 },
    { id = "sable_ranch_prop5", piece = "outskirt.drums_green_pair", x = 595, y = -60, z = 15590, f = 1 },
    { id = "sable_ranch_prop6", piece = "original.campfire", x = 475, y = -60, z = 15500, f = 1 },
    { id = "sable_ranch_sign", piece = "signage.signpost", x = -435, y = -60, z = 15330, f = 271 },
  },
  zones = { { id = "sable_ranch_wild", x = 455, y = -60, z = 15500, w = 330, d = 330, h = 400, table = "roads2.r1_ranch", rate = 0.03 } },
  finds = {
    { id = "sable_ranch_f1", x = 605, z = 15270, item = 22, n = 1 },
    { id = "sable_ranch_f2", x = 395, z = 15750, item = 26, n = 2, hidden = true },
    { id = "r1_box1", x = 384, z = 6400, item = 13, n = 3 },
    { id = "r1_spur", x = -860, z = 9900, item = 26, n = 1, hidden = true },
  },
  buildings = {
    {
      id = "sable_ranch_rest",
      style = "outskirt",
      kit = "shell_shop",
      x = 305,
      y = -60,
      z = 15330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:sable_ranch_rest", entry = 1 }, back = 5, r = 22 },
      interior = {
        room = "plus:sable_ranch_rest",
        title = "RANCH REST HOUSE",
        w = 140,
        d = 100,
        dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "sable_ranch_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_sable_ranch", name = "roads2.sable_ranch_nurse_name" } },
      },
    },
    {
      id = "sable_ranch_mart",
      style = "outskirt",
      kit = "shell_shop",
      x = 455,
      y = -60,
      z = 15330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:sable_ranch_mart", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:sable_ranch_mart",
        title = "RANCH SUPPLY",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "sable_ranch_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_sable_ranch", name = "roads2.sable_ranch_clerk_name" } },
      },
    },
    {
      id = "sable_ranch_house",
      style = "outskirt",
      kit = "shell_house",
      x = 605,
      y = -60,
      z = 15330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:sable_ranch_house", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:sable_ranch_house",
        title = "RANCHER'S HOUSE",
        w = 140,
        d = 100,
        dress = "home_wood",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = {
          { id = "sable_ranch_asker", char = 53, x = 20, y = 0, z = -26, f = 180, talk = "roads2.quest_sable_ranch", name = "roads2.sable_ranch_asker_name" },
        },
      },
    },
    { id = "sable_ranch_side1", style = "outskirt", kit = "shell_tower", x = 155, y = -60, z = 15480, f = 1, door = false },
    { id = "sable_ranch_side2", style = "outskirt", kit = "shell_house2", x = 485, y = -60, z = 15750, f = 181, door = false },
    { id = "sable_ranch_side3", style = "outskirt", kit = "shell_hut", x = 755, y = -60, z = 15480, f = 1, door = false },
    { id = "sable_ranch_side4", style = "outskirt", kit = "shell_hut", x = 335, y = -60, z = 15770, f = 181, door = false },
  },
  stops = {
    { id = "sable_ranch", title = "SABLE RANCH", kind = "outpost", x = 455, z = 15500, r = 440, fly = 4 },
    { id = "r1_hollow", title = "SABLE HOLLOW", kind = "cave", x = 282, z = 5200, r = 160 },
  },
  events = {
    {
      id = "r1_patrol",
      kind = "roadblock",
      title = "SNAGEM BIKER PATROL",
      z = 11000,
      r = 240,
      trainer = "roads2.r1_ev",
      cleared = "roads2.r1_patrol_cleared",
      script = "roads2.ev_r1_patrol",
      npc = "r1_patrol_npc",
    },
  },
  flats = { { id = "sable_ranch", x = 455, z = 15500, r = 330, ramp = 420, y = -60, road = false } },
  decor = {
    { "desert.rock_ledge", 212, 5180, 0, 1.6 },
    { "desert.rock_ledge", 352, 5180, 180, 1.6 },
    { "desert.hoodoo_pair", 282, 5110, 0, 1.4 },
    { "desert.boulder_b", 172, 5230, 40, 1.2 },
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
  for _, z in ipairs(room.zones or {}) do if z.id == "relay_spring" then z.table = "roads2.r1_spring_shore" end end -- (it rolled the spring's SURF table on foot)
  for i = #seg.stops, 1, -1 do if seg.stops[i].id == "ranch_track" then table.remove(seg.stops, i) end end -- (SABLE RANCH stands by the road now)
end
-- ROAD round 3 (COLOSSEUM_PLUS.md 15.17): the world map's look for this road (road/RoadBiome, road/RoadBiomeDecor):
-- the map shows a green patch by Outskirt Stand and open sand west of it: a grassy start, then DUNES (rippled sand,
-- dry grass, bones) - the decor flavour; desert decals (ripples, tyre tracks) all the way.
do
  local seg = room.segment
  seg.regions = { { id = "r1_stand_grass", kind = "grass", z0 = -2000, z1 = 1600, blend = 1100 } }
  seg.decor = seg.decor or {}
  seg.decor.flavour = "dunes"
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: sable_ranch (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "sable_ranch" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { 395, 0, 15500, 90 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "sable_ranch_rest", 625, 15350, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 567, 0, 15350, 90 } end end
  do local b = put(room.buildings, "sable_ranch_mart", 625, 15500, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 567, 0, 15500, 90 } end end
  do local b = put(room.buildings, "sable_ranch_house", 625, 15650, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 567, 0, 15650, 90 } end end
  do local b = put(room.buildings, "sable_ranch_side1", 755, 15425, 270); if b then b.kit = "shell_warehouse" end end
  do local b = put(room.buildings, "sable_ranch_side2", 755, 15580, 270); if b then b.kit = "shell_tower" end end
  do local b = put(room.buildings, "sable_ranch_side3", 495, 15235, 270); if b then b.kit = "shell_hut"; b.roof = "gable" end end
  do local b = put(room.buildings, "sable_ranch_side4", 495, 15765, 270); if b then b.kit = "shell_house2" end end
  put(room.props, "sable_ranch_lamp1", 580, 15275, 270)
  put(room.props, "sable_ranch_lamp2", 580, 15725, 270)
  put(room.props, "sable_ranch_lamp3", 385, 15300, 270)
  put(room.props, "sable_ranch_lamp4", 385, 15700, 270)
  room.props[#room.props + 1] = { id = "sable_ranch_r6_sign", piece = "original3.village_sign", x = 340, y = -60, z = 15350, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_bench", piece = "original2.stone_bench", x = 583, y = -60, z = 15425, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_laundry", piece = "original3.laundry_line", x = 505, y = -60, z = 15295, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_workbench", piece = "original3.workbench", x = 515, y = -60, z = 15705, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_stall", piece = "original2.market_stall", x = 570, y = -60, z = 15575, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_produce", piece = "original2.produce_crates", x = 563, y = -60, z = 15604, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_x0", piece = "outskirt.drums_green_trio", x = 450, y = -60, z = 15264, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_x1", piece = "outskirt.crate_weathered_a", x = 421, y = -60, z = 15278, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_x2", piece = "outskirt.wagon_wheel", x = 355, y = -60, z = 15650, f = 270 }
  room.props[#room.props + 1] = { id = "sable_ranch_r6_x3", piece = "outskirt.crate_weathered_b", x = 355, y = -60, z = 15678, f = 270 }
  put(room.props, "sable_ranch_prop1", 815, 15400, 179)
  put(room.props, "sable_ranch_prop2", 671, 15400, 179)
  put(room.props, "sable_ranch_prop3", 415, 15440, 249)
  put(room.props, "sable_ranch_prop4", 575, 15575, 269) -- townfit4: was 515,15510, straight before the mart's door; now between mart and house
  put(room.props, "sable_ranch_prop5", 373.14, 15364.46, 269)
  put(room.props, "sable_ranch_prop6", 455, 15480, 269)
  put(room.npcs, "sable_ranch_folk1", 376.41, 15457.21, 0)
  put(room.npcs, "sable_ranch_folk2", 542.73, 15525.37, 0)
  put(room.npcs, "sable_ranch_folk3", 495, 15390, 0)
  put(room.npcs, "sable_ranch_tr1", 556.81, 15460.65, 270)
  do local e = byId(room.npcs, "sable_ranch_folk1"); if e then e.routine = { kind = "walk", pts = { { 535, 15390 }, { 535, 15610 }, { 410, 15620 }, { 410, 15390 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "sable_ranch_folk2"); if e then e.routine = { kind = "work", clips = { { 0, 3 }, { 5, 2 } } } end end
  do local e = byId(room.npcs, "sable_ranch_folk3"); if e then e.routine = { kind = "look", faces = { 270, 320, 220 }, every = 4 } end end
  room.npcs[#room.npcs + 1] = { id = "sable_ranch_r6_walker", char = 52, x = 435, y = -60, z = 15310, f = 90, routine = { kind = "walk", pts = { { 435, 15310 }, { 435, 15670 }, { 515, 15670 }, { 515, 15310 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "sable_ranch_r6_pacer", char = 25, x = 550, y = -60, z = 15370, f = 270, routine = { kind = "walk", pts = { { 550, 15370 }, { 550, 15530 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "sable_ranch_r6_worker", char = 43, x = 533, y = -60, z = 15705, f = 270, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } }
  room.npcs[#room.npcs + 1] = { id = "sable_ranch_r6_child", char = 48, x = 485, y = -60, z = 15470, f = 270, routine = { kind = "walk", pts = { { 485, 15470 }, { 425, 15470 }, { 425, 15550 }, { 485, 15550 } }, pause = { 0.4, 1.2 }, speed = 34 } }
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
  seg.falls[#seg.falls + 1] = { f = 100, h = 140, id = "r1_stand_falls", level = 35, out = { foot = { { 420 } }, levels = { -21, -25, -29, -33 }, pts = { { -900, 2700 }, { -300, 2850 }, { 700, 3000 }, { 1300, 3250 } }, sink = { r = 110, rate = 0.036, wild = "roads7.r1_brook" } }, pool = { r = 85, rate = 0.036, wild = "roads7.r1_brook" }, title = "STAND FALLS", w = 90, x = -1500, z = 2500 }
  seg.falls[#seg.falls + 1] = { f = -110, h = 110, id = "r1_grass_falls", level = 18, pool = { r = 70 }, title = "GRASS FALLS", w = 60, x = 1900, z = 1500 }
  for _, rg in ipairs(seg.regions or {}) do if rg.id == "r1_stand_grass" then rg.z1 = 3900 end end
end
-- ROAD round 7 END
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["sable_ranch_rest"] = 16, ["sable_ranch_house"] = -16, ["sable_ranch_barracks"] = 16, ["sable_ranch_store"] = -16, ["sable_ranch_side1"] = 28, ["sable_ranch_side2"] = -22, ["sable_ranch_side3"] = 34, ["sable_ranch_side4"] = -18 }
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
  seg.falls[#seg.falls + 1] = { f = 125, h = 120, id = "r1_verge_falls", level = 83, pool = { r = 94, rate = 0.036, wild = "roads7.r1_brook" }, r8 = true, title = "VERGE FALLS", w = 80, x = -340, z = 3500 }
end
-- ROAD round 8 END
-- polishA (POLISH A, 2026-12-21; user: "the doorways are proper doorways"): R1's doors into ROSKA'S DUGOUT and the SUNKEN
-- SHRINE (added by quests/desert) stood on open sand: road/RoadEntrances.CAVE_IDS gives them the cave mouth (no stop: the
-- shrine lies inside the storm, where no stop may stand).
-- polishA round 2: the E13 flats' track (quests/e13 adds the door, shown with its offer) gets a wind-cut rock arch over the ruts,
-- in this road's own props (none of the quest's data touched); same `when` as the door, y read off the land (kit polish_A HEIGHTS)
do
  local E13 = { all = { { credits = true }, { flag = "e2.done" }, { flag = "e3.done" }, { flag = "e4.done" }, { flag = "e5.done" }, { flag = "e6.done" },
    { flag = "e7.done" }, { flag = "e8.done" }, { flag = "e17.done" } } }
  room.props = room.props or {}
  room.props[#room.props + 1] = { id = "pa_e13_arch", piece = "desert.rock_arch", x = -660, y = 79, z = 10520, f = 90, scale = 0.9, solid = false, when = E13 } -- polishA
end
return room
