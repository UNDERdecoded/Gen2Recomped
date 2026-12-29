-- COLOSSEUM+ OPEN ROAD, ROAD round 1: road segment R9 "The Canyon Road", Outskirt Stand <-> the Snagem
-- hideout (COLOSSEUM_PLUS.md 15.3; opens with the hideout's world-map marker). ORIGINAL data only; places,
-- bike, music, stages, people and props are the player's own disc data by reference. ROAD units from the
-- Stand. A DEEP CANYON (walls beside the road for most of its length), a side DRY WASH cutting across it,
-- the gang's old LOOKOUT (rest + save) and a crashed truck. The hideout's map edge can be any of its yards.
local room = { -- (ROAD round 2: named so the round-2 block below can add to it)
  kind = "room",
  id = "plus:road_r9",
  base = "S1_out",
  title = "R9 The Canyon Road",
  road = "R9",
  entries = {
    { 0, 0, 1150, 0 },        -- from Outskirt Stand
    { 0, 0, 13186, 180 },     -- from the Snagem hideout
    { -170, 0, 9000, 90 },    -- FLY to the lookout
  },
  segment = {
    id = "R9",
    title = "R9 The Canyon Road",
    seed = 71,
    grade = 200,
    dir = -170,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 6 },  -- 8,192 x 14,336 u, 28 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 3500, -200 }, { 6000, 250 }, { 9000, -250 }, { 12000, 100 }, { 13236, 0 }, { 14336, 0 } },
    a = { place = "S1_out", entry = 1, title = "OUTSKIRT STAND", impostor = { style = "stand" } },
    b = { place = "S2_out_2", also = { "S2_out_1", "S2_out_3" }, entry = 1, title = "SNAGEM HIDEOUT", impostor = { style = "hideout" } },
    stage = "S1_out_bf",
    terrain = { outcrop = 0.62, outcropH = 160, relief = 1.15, tint = { [4] = { 170, 98, 70 } } },
    canyons = { { 1900, 12400, wall = 270, half = 210 } },
    decor = { style = "canyon", every = 460, place = { { "cipher_lab.cipher_truck", 390, 6000, 160, 1.2 }, { "desert.rock_shards", 330, 6080, 0, 1.2 } } },
    rivers = {
      { id = "r9_wash", dry = true, width = 120, bank = 40, valley = 200, depth = 10, level = { 6, -6 },
        pts = { { -3800, 3900 }, { -1600, 4300 }, { 0, 4500 }, { 1800, 4800 }, { 3800, 5300 } } },
    },
    biomes = {
      sand = { table = "roads.r9_sand", night = "roads.r9_night", rate = 0.05 },
      hardpan = { table = "roads.r9_sand", night = "roads.r9_night", rate = 0.05 },
      rock = { table = "roads.r9_rocks", rate = 0.06 },
    },
    stops = {
      { id = "lookout", title = "THE GANG'S OLD LOOKOUT", kind = "camp", x = -110, z = 9000, r = 220, fly = 3,
        decor = { { "snagem.scrap_plate", -40, 80, 20, 1 }, { "snagem.scrap_bars", -60, -60, 0, 1 }, { "snagem.scrap_seat", 10, 40, 90, 1 },
          { "original.campfire", 20, -20, 0, 1 }, { "lights.barrel_lantern_b", -70, 10, 0, 1 } } },
    },
  },
  npcs = {
    { id = "r9_scout", char = 41, x = -150, y = 18, z = 9000, f = 90, talk = "roads.talk_r9_scout", name = "roads.r9_scout_name" },
  },
}

-- ROAD round 2 (COLOSSEUM_PLUS.md 15.15): roadside content merged into the record above - an outpost (kit buildings,
-- rest house, mart, side quest; or an ENEMY OUTPOST), a cave door, trainers, a road event, item finds
-- (road/RoadFinds), flats (the outpost's level ground). Generated from scratch_claude/colosseum/road2/py (plain data).
local R2 = {
  base = 3,
  entries = { { 700, 0, 1900, 271 }, { 760, 0, 1900, 271 }, { 760, 0, 1900, 271 }, { 760, 0, 1900, 271 }, { 35, 0, 6030, 0 } },
  npcs = {
    {
      id = "scrapyard_folk1",
      char = 42,
      x = 800,
      y = -77,
      z = 1990,
      f = 270,
      talk = "roads2.line_scrapyard_folk1",
      name = "roads2.scrapyard_folk1_name",
      when = { flag = "roads2.scrapyard_cleared", is = true },
    },
    {
      id = "scrapyard_folk2",
      char = 11,
      x = 720,
      y = -77,
      z = 1810,
      f = 270,
      talk = "roads2.line_scrapyard_folk2",
      name = "roads2.scrapyard_folk2_name",
      when = { flag = "roads2.scrapyard_cleared", is = true },
    },
    {
      id = "scrapyard_tr1",
      char = 41,
      x = 580,
      y = -77,
      z = 1860,
      f = 270,
      trainer = "roads2.scrap_gate1",
      sight = 90,
      name = "roads2.scrapyard_tr1_name",
      when = { flag = "roads2.scrapyard_cleared", is = false },
    },
    {
      id = "scrapyard_tr2",
      char = 41,
      x = 580,
      y = -77,
      z = 1940,
      f = 270,
      trainer = "roads2.scrap_gate2",
      sight = 90,
      name = "roads2.scrapyard_tr2_name",
      when = { flag = "roads2.scrapyard_cleared", is = false },
    },
    {
      id = "scrapyard_tr3",
      char = 41,
      x = 860,
      y = -77,
      z = 2100,
      f = 270,
      trainer = "roads2.scrap_yard",
      sight = 60,
      name = "roads2.scrapyard_tr3_name",
    },
    {
      id = "scrapyard_ranger",
      char = 20,
      x = 670,
      y = -77,
      z = 1960,
      f = 271,
      talk = "roads2.ranger_scrapyard",
      name = "roads2.scrapyard_ranger_name",
      when = { flag = "roads2.scrapyard_cleared", is = true },
    },
    { id = "r9_rt1", char = 23, x = 129, y = 18, z = 4500, f = 270, trainer = "roads2.r9_rt1", sight = 70, name = "roads2.r9_rt1_name" },
    { id = "r9_rt2", char = 41, x = -261, y = 18, z = 8000, f = 90, trainer = "roads2.r9_rt2", sight = 70, name = "roads2.r9_rt2_name" },
    {
      id = "r9_chase_npc",
      char = 41,
      x = 25,
      y = 18,
      z = 11000,
      f = 180,
      talk = "roads2.ev_r9_chase",
      when = { flag = "roads2.r9_chase_cleared", is = false },
      name = "roads2.r9_ev_name",
    },
  },
  doors = { { id = "to_r9_slot", x = 35, y = 0, z = 6000, r = 14, h = 4000, to = { room = "plus:r9_slot", entry = 1 } } },
  props = {
    { id = "scrapyard_lamp1", piece = "lights.street_lamp", x = 720, y = -77, z = 1780, f = 1 },
    { id = "scrapyard_lamp2", piece = "lights.street_lamp", x = 720, y = -77, z = 2020, f = 1 },
    { id = "scrapyard_lamp3", piece = "lights.street_lamp", x = 880, y = -77, z = 1780, f = 1 },
    { id = "scrapyard_lamp4", piece = "lights.street_lamp", x = 880, y = -77, z = 2020, f = 1 },
    { id = "scrapyard_prop1", piece = "original2.scrap_pile", x = 820, y = -77, z = 1840, f = 1 },
    { id = "scrapyard_prop2", piece = "snagem.wreck_hull", x = 900, y = -77, z = 2000, f = 31 },
    { id = "scrapyard_prop3", piece = "snagem.hideout_engine", x = 880, y = -77, z = 1770, f = 1, scale = 0.16 }, -- cpdoor1: scale 0.16 (as everywhere else; at 1.0 the engine is 310 x 260 u and stood over the bunkhouse's and the HQ's doors)
    { id = "scrapyard_prop4", piece = "snagem.scrap_block", x = 740, y = -77, z = 2050, f = 1 },
    { id = "scrapyard_sign", piece = "signage.signpost", x = 70, y = -77, z = 1730, f = 271 },
    { id = "scrapyard_fence_250_100", piece = "bk_snagem.fence", x = 610, y = -77, z = 1600, f = 91 },
    { id = "scrapyard_fence_730_100", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1600, f = 91 },
    { id = "scrapyard_fence_250_140", piece = "bk_snagem.fence", x = 610, y = -77, z = 1640, f = 91 },
    { id = "scrapyard_fence_730_140", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1640, f = 91 },
    { id = "scrapyard_fence_250_180", piece = "bk_snagem.fence", x = 610, y = -77, z = 1680, f = 91 },
    { id = "scrapyard_fence_730_180", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1680, f = 91 },
    { id = "scrapyard_fence_250_220", piece = "bk_snagem.fence", x = 610, y = -77, z = 1720, f = 91 },
    { id = "scrapyard_fence_730_220", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1720, f = 91 },
    { id = "scrapyard_fence_250_260", piece = "bk_snagem.fence", x = 610, y = -77, z = 1760, f = 91 },
    { id = "scrapyard_fence_730_260", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1760, f = 91 },
    { id = "scrapyard_fence_250_300", piece = "bk_snagem.fence", x = 610, y = -77, z = 1800, f = 91 },
    { id = "scrapyard_fence_730_300", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1800, f = 91 },
    { id = "scrapyard_fence_250_340", piece = "bk_snagem.fence", x = 610, y = -77, z = 1840, f = 91 },
    { id = "scrapyard_fence_730_340", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1840, f = 91 },
    { id = "scrapyard_fence_730_380", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1880, f = 91 },
    { id = "scrapyard_fence_730_420", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1920, f = 91 },
    { id = "scrapyard_fence_250_460", piece = "bk_snagem.fence", x = 610, y = -77, z = 1960, f = 91 },
    { id = "scrapyard_fence_730_460", piece = "bk_snagem.fence", x = 1090, y = -77, z = 1960, f = 91 },
    { id = "scrapyard_fence_250_500", piece = "bk_snagem.fence", x = 610, y = -77, z = 2000, f = 91 },
    { id = "scrapyard_fence_730_500", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2000, f = 91 },
    { id = "scrapyard_fence_250_540", piece = "bk_snagem.fence", x = 610, y = -77, z = 2040, f = 91 },
    { id = "scrapyard_fence_730_540", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2040, f = 91 },
    { id = "scrapyard_fence_250_580", piece = "bk_snagem.fence", x = 610, y = -77, z = 2080, f = 91 },
    { id = "scrapyard_fence_730_580", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2080, f = 91 },
    { id = "scrapyard_fence_250_620", piece = "bk_snagem.fence", x = 610, y = -77, z = 2120, f = 91 },
    { id = "scrapyard_fence_730_620", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2120, f = 91 },
    { id = "scrapyard_fence_250_660", piece = "bk_snagem.fence", x = 610, y = -77, z = 2160, f = 91 },
    { id = "scrapyard_fence_730_660", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2160, f = 91 },
    { id = "scrapyard_fence_250_700", piece = "bk_snagem.fence", x = 610, y = -77, z = 2200, f = 91 },
    { id = "scrapyard_fence_730_700", piece = "bk_snagem.fence", x = 1090, y = -77, z = 2200, f = 91 },
    { id = "scrapyard_fence_270_80", piece = "bk_snagem.fence", x = 630, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_270_720", piece = "bk_snagem.fence", x = 630, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_310_80", piece = "bk_snagem.fence", x = 670, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_310_720", piece = "bk_snagem.fence", x = 670, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_350_80", piece = "bk_snagem.fence", x = 710, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_350_720", piece = "bk_snagem.fence", x = 710, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_390_80", piece = "bk_snagem.fence", x = 750, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_390_720", piece = "bk_snagem.fence", x = 750, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_430_80", piece = "bk_snagem.fence", x = 790, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_430_720", piece = "bk_snagem.fence", x = 790, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_470_80", piece = "bk_snagem.fence", x = 830, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_470_720", piece = "bk_snagem.fence", x = 830, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_510_80", piece = "bk_snagem.fence", x = 870, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_510_720", piece = "bk_snagem.fence", x = 870, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_550_80", piece = "bk_snagem.fence", x = 910, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_550_720", piece = "bk_snagem.fence", x = 910, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_590_80", piece = "bk_snagem.fence", x = 950, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_590_720", piece = "bk_snagem.fence", x = 950, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_630_80", piece = "bk_snagem.fence", x = 990, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_630_720", piece = "bk_snagem.fence", x = 990, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_670_80", piece = "bk_snagem.fence", x = 1030, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_670_720", piece = "bk_snagem.fence", x = 1030, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_fence_710_80", piece = "bk_snagem.fence", x = 1070, y = -77, z = 1580, f = 1 },
    { id = "scrapyard_fence_710_720", piece = "bk_snagem.fence", x = 1070, y = -77, z = 2220, f = 1 },
    { id = "scrapyard_arch", piece = "bk_snagem.arch", x = 610, y = -77, z = 1900, f = 91 },
  },
  zones = { { id = "scrapyard_wild", x = 760, y = -77, z = 1900, w = 330, d = 330, h = 400, table = "roads2.r9_scrapyard", rate = 0.03 } },
  finds = {
    { id = "scrapyard_f1", x = 1000, z = 1600, item = 2, n = 2 },
    { id = "scrapyard_f2", x = 1000, z = 2200, item = 21, n = 3 },
    { id = "scrapyard_f3", x = 760, z = 2180, item = 68, n = 1, hidden = true },
    { id = "r9_box1", x = -171, z = 3800, item = 24, n = 1 },
    { id = "r9_hid1", x = 9, z = 9300, item = 69, n = 1, hidden = true },
  },
  buildings = {
    {
      id = "scrapyard_barracks",
      style = "snagem",
      kit = "shell_warehouse",
      x = 610,
      y = -77,
      z = 1730,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:scrapyard_barracks", entry = 1 }, back = 5, r = 22 },
      interior = {
        room = "plus:scrapyard_barracks",
        title = "SCRAP BUNKHOUSE",
        w = 140,
        d = 100,
        dress = "home_pyrite",
        props = {
          { id = "bunk_a", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
          { id = "bunk_b", piece = "interiors.bed_teal", x = 46, y = 0, z = -30, f = 0 },
        },
        npcs = {
          {
            id = "scrapyard_bunkgrunt",
            char = 41,
            x = 0,
            y = 0,
            z = -20,
            f = 180,
            trainer = "roads2.scrap_bunk",
            sight = 40,
            name = "roads2.scrapyard_bunk_name",
          },
        },
      },
    },
    {
      id = "scrapyard_hq",
      style = "snagem",
      kit = "shell_hall",
      x = 760,
      y = -77,
      z = 1730,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:scrapyard_hq", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:scrapyard_hq",
        title = "BOSS'S SHACK",
        w = 140,
        d = 100,
        dress = "home_pyrite",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = 0, y = 0, z = -30, f = 0 },
          { id = "screen", piece = "signage.screen_green", x = 40, y = 0, z = -46, f = 0 },
        },
        npcs = { { id = "scrapyard_boss", char = 41, x = 0, y = 0, z = -40, f = 0, talk = "roads2.boss_scrapyard", name = "roads2.scrapyard_boss_name" } },
      },
    },
    {
      id = "scrapyard_store",
      style = "snagem",
      kit = "shell_shop",
      x = 910,
      y = -77,
      z = 1730,
      f = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:scrapyard_store", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:scrapyard_store",
        title = "SCRAP STORE",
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
            id = "scrapyard_clerk",
            char = 55,
            x = 0,
            y = 0,
            z = -28,
            f = 0,
            talk = "roads2.mart_scrapyard",
            name = "roads2.scrapyard_clerk_name",
            when = { flag = "roads2.scrapyard_cleared", is = true },
          },
        },
      },
    },
    { id = "scrapyard_side1", style = "snagem", kit = "shell_tower", x = 460, y = -77, z = 1880, f = 1, door = false },
    { id = "scrapyard_side2", style = "snagem", kit = "shell_warehouse", x = 800, y = -77, z = 2160, f = 181, door = false },
    { id = "scrapyard_side3", style = "snagem", kit = "shell_hut", x = 1060, y = -77, z = 1880, f = 1, door = false },
  },
  stops = {
    { id = "scrapyard", title = "SNAGEM SCRAPYARD", kind = "outpost", x = 760, z = 1900, r = 440, fly = 4 },
    { id = "r9_slot", title = "CANYON SLOT CAVE", kind = "cave", x = 35, z = 6000, r = 160 },
  },
  events = {
    {
      id = "r9_chase",
      kind = "roadblock",
      title = "SNAGEM CHASE",
      z = 11000,
      r = 240,
      trainer = "roads2.r9_ev",
      cleared = "roads2.r9_chase_cleared",
      script = "roads2.ev_r9_chase",
      npc = "r9_chase_npc",
    },
  },
  flats = { { id = "scrapyard", x = 760, z = 1900, r = 330, ramp = 420, y = -77, road = false } },
  decor = { { "desert.rock_shards", -25, 5970, 0, 1.4 }, { "desert.boulder_c", 95, 5970, 0, 1.3 } },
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
  if seg.canyons and seg.canyons[1] then seg.canyons[1][1] = 2900 end -- (the canyon starts past the scrapyard)
end
-- ROAD round 3 (COLOSSEUM_PLUS.md 15.17): the world map's look for this road (road/RoadBiome, road/RoadBiomeDecor):
-- the map's brown ranges north of the Stand: MESA country, rising into FOOTHILLS by the Snagem hideout.
do
  local seg = room.segment
  seg.regions = { { id = "r9_foothills", kind = "foothill", z0 = 10400, z1 = 16000, blend = 1600 } }
  seg.decor = seg.decor or {}
  seg.decor.flavour = "mesa"
end
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE AND LOOK: scrapyard (road/RoadLife, rounds' outposts turned to the camera).
-- The outpost faces the ARRIVAL camera (the FLY entry on the road side looking in): the three door buildings in a
-- row across the far side with their fronts to the camera, taller houses behind them, flank huts; its people go
-- about their day (walk loops, work, looking round); laundry, a workbench, a stall, a bench, crates, a vehicle, a
-- village sign. Library pieces by reference; the new pieces are originals (make_library_models6.py).
do
  local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
  local function put(list, id, x, z, f) local e = byId(list, id); if e then e.x, e.z = x, z; if f then e.f = f end end; return e end
  local st; for _, s0 in ipairs(room.segment.stops or {}) do if s0.id == "scrapyard" and s0.kind == "outpost" then st = s0 end end
  if st and st.fly then room.entries[st.fly] = { 770, 0, 1900, 90 } end -- the arrival: on the road side, looking in
  do local b = put(room.buildings, "scrapyard_barracks", 930, 1750, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 872, 0, 1750, 90 } end end
  do local b = put(room.buildings, "scrapyard_hq", 930, 1900, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 872, 0, 1900, 90 } end end
  do local b = put(room.buildings, "scrapyard_store", 930, 2050, 270); if b and b.door and b.door.back then room.entries[b.door.back] = { 872, 0, 2050, 90 } end end
  do local b = put(room.buildings, "scrapyard_side1", 1055, 1825, 270); if b then b.kit = "shell_tower" end end
  do local b = put(room.buildings, "scrapyard_side2", 1055, 1980, 270); if b then b.kit = "shell_warehouse" end end
  do local b = put(room.buildings, "scrapyard_side3", 800, 1635, 270); if b then b.kit = "shell_hut" end end
  put(room.props, "scrapyard_lamp1", 885, 1675, 270)
  put(room.props, "scrapyard_lamp2", 885, 2125, 270)
  put(room.props, "scrapyard_lamp3", 690, 1700, 270)
  put(room.props, "scrapyard_lamp4", 690, 2100, 270)
  room.props[#room.props + 1] = { id = "scrapyard_r6_sign", piece = "original3.village_sign", x = 645, y = -77, z = 1750, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_bench", piece = "original2.stone_bench", x = 888, y = -77, z = 1825, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_workbench", piece = "original3.workbench", x = 820, y = -77, z = 2105, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_x0", piece = "snagem.scrap_bars", x = 755, y = -77, z = 1664, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_x1", piece = "original2.scrap_pile", x = 726, y = -77, z = 1678, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_x2", piece = "snagem.scrap_seat", x = 820, y = -77, z = 2110, f = 270 }
  room.props[#room.props + 1] = { id = "scrapyard_r6_vehicle", piece = "snagem.wreck_hull", x = 665, y = -77, z = 2090, f = 180 }
  put(room.props, "scrapyard_prop1", 820, 1840, 269)
  put(room.props, "scrapyard_prop2", 820, 1760, 239)
  put(room.props, "scrapyard_prop3", 848, 1826, 269) -- cpdoor1: between the bunkhouse and the HQ, clear of both doors (was 866.71, 1786.17)
  put(room.props, "scrapyard_prop4", 850, 1920, 269)
  put(room.npcs, "scrapyard_folk1", 670, 1860, 0)
  put(room.npcs, "scrapyard_folk2", 847, 1952, 0)
  put(room.npcs, "scrapyard_tr1", 789.5, 2070.63, 0)
  put(room.npcs, "scrapyard_tr2", 720, 2080, 0)
  put(room.npcs, "scrapyard_tr3", 857.22, 1749.56, 0)
  put(room.npcs, "scrapyard_ranger", 700, 1990, 359)
  do local e = byId(room.npcs, "scrapyard_folk1"); if e then e.routine = { kind = "walk", pts = { { 840, 1790 }, { 840, 2010 }, { 715, 2020 }, { 715, 1790 } }, pause = { 2, 4 } } end end
  do local e = byId(room.npcs, "scrapyard_folk2"); if e then e.routine = { kind = "work", clips = { { 0, 3 }, { 4, 2 } } } end end
  room.npcs[#room.npcs + 1] = { id = "scrapyard_r6_walker", char = 41, x = 740, y = -77, z = 1710, f = 90, routine = { kind = "walk", pts = { { 740, 1710 }, { 740, 2070 }, { 820, 2070 }, { 820, 1710 } }, pause = { 1.5, 3.5 } } }
  room.npcs[#room.npcs + 1] = { id = "scrapyard_r6_pacer", char = 42, x = 855, y = -77, z = 1770, f = 270, routine = { kind = "walk", pts = { { 855, 1770 }, { 855, 1930 } }, pingpong = true, pause = { 2, 5 }, speed = 18 } }
  room.npcs[#room.npcs + 1] = { id = "scrapyard_r6_worker", char = 43, x = 838, y = -77, z = 2105, f = 270, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } }
end
-- ROAD round 7 ANGLES BEGIN (COLOSSEUM_PLUS.md 15.21): the outpost's buildings at angles, as the disc's towns turn some
-- of theirs (Pyrite, Outskirt Stand): the door row's outer two turn in toward the middle one (16 deg, the doors still face
-- the arrival camera), the side houses 18-34 deg. Buildings.expandRecord moves each door / exit with its building.
do
  local turn = { ["scrapyard_rest"] = 16, ["scrapyard_house"] = -16, ["scrapyard_barracks"] = 16, ["scrapyard_store"] = -16, ["scrapyard_side1"] = 28, ["scrapyard_side2"] = -22, ["scrapyard_side3"] = 34, ["scrapyard_side4"] = -18 }
  for _, b in ipairs(room.buildings or {}) do local t = turn[b.id]; if t then b.f = ((b.f or 0) + t) % 360 end end
end
-- ROAD round 7 ANGLES END
return room
