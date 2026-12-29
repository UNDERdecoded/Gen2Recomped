-- COLOSSEUM+ OPEN ROAD, ROAD round 1: road segment R6 "The Lab Track", Phenac City <-> the Laboratory
-- (COLOSSEUM_PLUS.md 15.3: "(nearest open town) -> Laboratory"). ORIGINAL data only; places, bike,
-- music, stages, people and props are the player's own disc data by reference. ROAD units from Phenac.
-- A SALT PAN behind broken wire fences, the abandoned RESEARCH OUTPOST (rest + save), and CIPHER
-- CHECKPOINT #2 (a story road event, OR2: the bike is stopped, a + trainer battle clears it).
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r6",
  base = "M1_out",
  title = "R6 The Lab Track",
  road = "R6",
  entries = {
    { 0, 0, 1150, 0 },       -- from Phenac City
    { 0, 0, 13186, 180 },    -- from the Laboratory
    { 320, 0, 5500, 270 },   -- FLY to the research outpost
  },
  segment = {
    id = "R6",
    title = "R6 The Lab Track",
    seed = 53,
    grade = 120,
    dir = -140,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 6 },  -- 8,192 x 14,336 u, 28 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 4000, 400 }, { 5500, 50 }, { 7000, -300 }, { 10000, 200 }, { 13236, 0 }, { 14336, 0 } },
    a = { place = "M1_out", entry = 1, title = "PHENAC CITY", impostor = { style = "city" } },
    b = { place = "D1_out", entry = 1, title = "THE LABORATORY", impostor = { style = "lab" } },
    stage = "M1_out_bf",
    -- a salt pan: flat, mostly pale crust
    terrain = { hardpan = 0.18, relief = 0.45, dunes = 0.25, outcrop = 0.72,
      tint = { [1] = { 216, 202, 172 }, [2] = { 228, 220, 200 } }, road = { 140, 126, 108 } },
    decor = { style = "salt", every = 640, place = {
      { "outskirt.fence_run_a", 170, 2600, 0, 1.2 }, { "outskirt.fence_run_b", -170, 3400, 180, 1.2 }, { "outskirt.fence_run_a", 170, 4200, 0, 1.2 },
      { "outskirt.fence_run_b", -170, 6800, 180, 1.2 }, { "outskirt.fence_run_a", 170, 7600, 0, 1.2 }, { "outskirt.fence_run_b", -170, 9800, 180, 1.2 },
      { "outskirt.fence_run_a", 170, 11000, 0, 1.2 }, { "outskirt.fence_door", -170, 11800, 180, 1.2 } } },
    biomes = {
      sand = { table = "roads.r6_salt", night = "roads.r6_night", rate = 0.05 },
      hardpan = { table = "roads.r6_salt", night = "roads.r6_night", rate = 0.05 },
      rock = { table = "roads.r6_rocks", rate = 0.06 },
    },
    stops = {
      { id = "outpost", title = "ABANDONED RESEARCH OUTPOST", kind = "camp", x = 400, z = 5500, r = 320, fly = 3,
        decor = { { "cipher_lab.generator", 120, 60, 90, 1 }, { "cipher_lab.steel_cylinders", 150, -80, 0, 1 }, { "cipher_lab.metal_crates", -40, 130, 20, 1 },
          { "cipher_lab.duct_block", 210, 150, 0, 1.2 }, { "cipher_lab.pipe_post_a", -90, -100, 0, 1 }, { "lights.street_lamp", -60, 40, 0, 1 } } },
    },
    events = {
      { id = "checkpoint2", kind = "roadblock", title = "CIPHER CHECKPOINT", z = 9200, r = 240,
        trainer = "roads.r6_grunt", cleared = "roads.r6_block_cleared", script = "roads.r6_roadblock", npc = "r6_grunt" },
    },
  },
  npcs = {
    { id = "r6_keeper", char = 20, x = 340, y = 18, z = 5500, f = 270, talk = "roads.talk_r6_keeper", name = "roads.r6_keeper_name" },
    { id = "r6_grunt", char = 30, x = 157, y = 18, z = 9200, f = 180, talk = "roads.r6_roadblock",
      when = { flag = "roads.r6_block_cleared", is = false } },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 3,
  entries = { { 1190, 0, 5500, 271 }, { 1250, 0, 5500, 271 }, { 1250, 0, 5500, 271 }, { 1250, 0, 5500, 271 }, { -430, 0, 11530, 0 } },
  npcs = {
    { id = "research_folk1", char = 20, x = 1280, y = -5, z = 5560, f = 270, talk = "roads2.line_research_folk1", name = "roads2.research_folk1_name" },
    { id = "research_folk2", char = 23, x = 1220, y = -5, z = 5410, f = 270, talk = "roads2.line_research_folk2", name = "roads2.research_folk2_name" },
    { id = "research_folk3", char = 42, x = 1370, y = -5, z = 5540, f = 270, talk = "roads2.line_research_folk3", name = "roads2.research_folk3_name" },
    { id = "research_tr1", char = 20, x = 1310, y = -5, z = 5730, f = 180, trainer = "roads2.res_orr", sight = 60, name = "roads2.research_tr1_name" },
    { id = "r6_rt1", char = 40, x = 475, y = 18, z = 3000, f = 270, trainer = "roads2.r6_rt1", sight = 70, name = "roads2.r6_rt1_name" },
    { id = "r6_rt2", char = 42, x = -154, y = 18, z = 12500, f = 90, trainer = "roads2.r6_rt2", sight = 70, name = "roads2.r6_rt2_name" },
  },
  doors = { { id = "to_r6_shaft", x = -430, y = 0, z = 11500, r = 14, h = 4000, to = { room = "plus:r6_shaft", entry = 1 } } },
  props = {
    { id = "research_lamp1", piece = "lights.street_lamp", x = 1210, y = -5, z = 5380, f = 1 },
    { id = "research_lamp2", piece = "lights.street_lamp", x = 1210, y = -5, z = 5620, f = 1 },
    { id = "research_lamp3", piece = "lights.street_lamp", x = 1370, y = -5, z = 5380, f = 1 },
    { id = "research_lamp4", piece = "lights.street_lamp", x = 1370, y = -5, z = 5620, f = 1 },
    { id = "research_prop1", piece = "cipher_lab.generator", x = 1310, y = -5, z = 5440, f = 91 },
    { id = "research_prop2", piece = "cipher_lab.steel_cylinders", x = 1400, y = -5, z = 5590, f = 1 },
    { id = "research_prop3", piece = "realgam.planter_box", x = 1220, y = -5, z = 5650, f = 1 },
    { id = "research_prop4", piece = "cipher_lab.metal_crates", x = 1400, y = -5, z = 5350, f = 1 },
    { id = "research_sign", piece = "signage.signpost", x = 160, y = -5, z = 5330, f = 271 },
  },
  zones = { { id = "research_wild", x = 1250, y = -5, z = 5500, w = 330, d = 330, h = 400, table = "roads2.r6_research", rate = 0.03 } },
  finds = {
    { id = "research_f1", x = 1220, z = 5780, item = 23, n = 2 },
    { id = "research_f2", x = 1430, z = 5230, item = 63, n = 1, hidden = true },
    { id = "r6_box1", x = -478, z = 7500, item = 22, n = 2 },
    { id = "r6_disk", x = 417, z = 9400, item = 28, n = 1, hidden = true },
  },
  buildings = {
    {
      id = "research_rest",
      style = "realgam",
      kit = "shell_shop",
      x = 1100,
      y = -5,
      z = 5330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:research_rest", entry = 1 }, back = 5, r = 22 },
      interior = {
        room = "plus:research_rest",
        title = "FIELD STATION",
        w = 140,
        d = 100,
        dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "research_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_research", name = "roads2.research_nurse_name" } },
      },
    },
    {
      id = "research_mart",
      style = "realgam",
      kit = "shell_shop",
      x = 1250,
      y = -5,
      z = 5330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:research_mart", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:research_mart",
        title = "STATION SUPPLY",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "research_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_research", name = "roads2.research_clerk_name" } },
      },
    },
    {
      id = "research_house",
      style = "realgam",
      kit = "shell_house",
      x = 1400,
      y = -5,
      z = 5330,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:research_house", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:research_house",
        title = "RESEARCHER'S QUARTERS",
        w = 140,
        d = 100,
        dress = "home_phenac",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "research_asker", char = 20, x = 20, y = 0, z = -26, f = 180, talk = "roads2.quest_research", name = "roads2.research_asker_name" } },
      },
    },
    { id = "research_side1", style = "realgam", kit = "shell_tower", x = 950, y = -5, z = 5480, f = 1, door = false },
    { id = "research_side2", style = "realgam", kit = "shell_house2", x = 1280, y = -5, z = 5750, f = 181, door = false },
    { id = "research_side3", style = "realgam", kit = "shell_hut", x = 1550, y = -5, z = 5480, f = 1, door = false },
    { id = "research_side4", style = "realgam", kit = "shell_hut", x = 1130, y = -5, z = 5770, f = 181, door = false },
  },
  stops = {
    { id = "research", title = "RESEARCH OUTPOST", kind = "outpost", x = 1250, z = 5500, r = 440, fly = 4 },
    { id = "r6_shaft", title = "SALT MINE SHAFT", kind = "cave", x = -430, z = 11500, r = 160 },
  },
  events = {  },
  flats = { { id = "research", x = 1250, z = 5500, r = 330, ramp = 420, y = -5, road = false } },
  decor = {
    { "desert.rock_ledge", -500, 11480, 0, 1.6 },
    { "desert.rock_ledge", -360, 11480, 180, 1.6 },
    { "desert.hoodoo_pair", -430, 11410, 0, 1.4 },
    { "desert.boulder_b", -540, 11530, 40, 1.2 },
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
-- the pale flat toward the Laboratory: a SALT PAN (flat stones, cracks, bones).
do
  local seg = room.segment
  seg.decor = seg.decor or {}
  seg.decor.flavour = "salt"
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: research (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "research" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { 1190, 0, 5500, 90 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "research_rest", 1420, 5350, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 1362, 0, 5350, 90 } end end
  do local b = put(room.buildings, "research_mart", 1420, 5500, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 1362, 0, 5500, 90 } end end
  do local b = put(room.buildings, "research_house", 1420, 5650, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 1362, 0, 5650, 90 } end end
  do local b = put(room.buildings, "research_side1", 1550, 5425, 270); if b then b.kit = "shell_terrace" end end
  do local b = put(room.buildings, "research_side2", 1550, 5580, 270); if b then b.kit = "shell_tower" end end
  do local b = put(room.buildings, "research_side3", 1290, 5235, 270); if b then b.kit = "shell_hut" end end
  do local b = put(room.buildings, "research_side4", 1290, 5765, 270); if b then b.kit = "shell_warehouse" end end
  put(room.props, "research_lamp1", 1375, 5275, 270)
  put(room.props, "research_lamp2", 1375, 5725, 270)
  put(room.props, "research_lamp3", 1180, 5300, 270)
  put(room.props, "research_lamp4", 1180, 5700, 270)
  room.props[#room.props + 1] = { id = "research_r6_sign", piece = "original3.village_sign", x = 1135, y = -5, z = 5350, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_bench", piece = "original2.stone_bench", x = 1378, y = -5, z = 5425, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_laundry", piece = "original3.laundry_line", x = 1300, y = -5, z = 5295, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_workbench", piece = "original3.workbench", x = 1310, y = -5, z = 5705, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_stall", piece = "original2.market_stall", x = 1365, y = -5, z = 5575, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_produce", piece = "original2.produce_crates", x = 1358, y = -5, z = 5604, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_x0", piece = "cipher_lab.metal_crate", x = 1245, y = -5, z = 5264, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_x1", piece = "cipher_lab.floor_vent", x = 1216, y = -5, z = 5278, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_x2", piece = "realgam.planter_box", x = 1310, y = -5, z = 5710, f = 270 }
  room.props[#room.props + 1] = { id = "research_r6_vehicle", piece = "cipher_lab.cipher_truck", x = 1155, y = -5, z = 5690, f = 180 }
  put(room.props, "research_prop1", 1310, 5440, 179)
  put(room.props, "research_prop2", 1169, 5350, 269)
  put(room.props, "research_prop3", 1340, 5530, 269)
  put(room.props, "research_prop4", 1400, 5425, 269) -- townfit4: was 1359,5350, right before the rest house's door; now between the two fronts
  put(room.npcs, "research_folk1", 1187, 5458, 0)
  put(room.npcs, "research_folk2", 1307, 5530, 0)
  put(room.npcs, "research_folk3", 1210, 5380, 0)
  put(room.npcs, "research_tr1", 1365.85, 5465.9, 90)
  do local e = byId(room.npcs, "research_folk1"); if e then e.routine = { kind = "walk", pts = { { 1330, 5390 }, { 1330, 5610 }, { 1205, 5620 }, { 1205, 5390 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "research_folk2"); if e then e.routine = { kind = "look", faces = { 270, 320, 220 }, every = 4 } end end
  do local e = byId(room.npcs, "research_folk3"); if e then e.routine = { kind = "look", faces = { 270, 320, 220 }, every = 4 } end end
  room.npcs[#room.npcs + 1] = { id = "research_r6_walker", char = 29, x = 1230, y = -5, z = 5310, f = 90, routine = { kind = "walk", pts = { { 1230, 5310 }, { 1230, 5670 }, { 1310, 5670 }, { 1310, 5310 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "research_r6_pacer", char = 20, x = 1345, y = -5, z = 5370, f = 270, routine = { kind = "walk", pts = { { 1345, 5370 }, { 1345, 5530 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "research_r6_worker", char = 43, x = 1328, y = -5, z = 5705, f = 270, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } }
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
  seg.falls[#seg.falls + 1] = { f = 95, h = 140, id = "r6_meadow_falls", level = 5, out = { foot = { { 380 } }, levels = { -26, -30.6, -34.6, -38.6 }, pts = { { -1000, 3150 }, { -300, 3000 }, { 600, 2850 }, { 1200, 2700 } }, sink = { r = 120, rate = 0.036, wild = "roads7.r6_water" } }, pool = { r = 90, rate = 0.036, wild = "roads7.r6_water" }, title = "MEADOW FALLS", w = 100, x = -1600, z = 3300 }
  seg.falls[#seg.falls + 1] = { f = -100, h = 175, id = "r6_spring_falls", level = -28, pool = { r = 80, rate = 0.036, wild = "roads7.r6_water" }, title = "SPRING FALLS", w = 80, x = 1950, z = 4100 }
  seg.regions = seg.regions or {}
  seg.regions[#seg.regions + 1] = { biomes = { green = { night = "roads.r6_night", rate = 0.05, table = "roads7.r6_meadow" }, hardpan = { night = "roads.r6_night", rate = 0.05, table = "roads7.r6_meadow" }, sand = { night = "roads.r6_night", rate = 0.05, table = "roads7.r6_meadow" } }, blend = 1000, id = "r6_meadow", kind = "grass", z0 = 1800, z1 = 4800 }
end
-- ROAD round 7 END
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["research_rest"] = 16, ["research_house"] = -16, ["research_barracks"] = 16, ["research_store"] = -16, ["research_side1"] = 28, ["research_side2"] = -22, ["research_side3"] = 34, ["research_side4"] = -18 }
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
  seg.falls[#seg.falls + 1] = { f = -55, h = 209, id = "r6_roadside_falls", level = -27, pool = { r = 101.5, rate = 0.036, wild = "roads7.r6_water" }, r8 = true, title = "BRIDLE FALLS", w = 90, x = 1151, z = 3300 }
end
-- ROAD round 8 END
return room
