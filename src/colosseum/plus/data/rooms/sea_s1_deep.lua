-- COLOSSEUM+ OPEN ROAD, ROAD round 3 (COLOSSEUM_PLUS.md 15.17): THE SALTWIND SEABED - ONE connected underwater map
-- under the whole SALTWIND SEA (road/RoadSeabed). Same segment frame and chunks as `plus:sea_s1`: a sea point (x, z) is
-- the same (x, z) down here, so every DIVE spot lands straight below itself and every LIGHT SHAFT surfaces straight
-- above. Regions are walled apart by rock (some reached only from certain dive spots); the HIDDEN LAGOON's cliff ring
-- is passable only by the tunnel under it (the lagoon above is reached from here alone). Round 2's "under the Coral
-- Bar" room is now the CORAL GARDENS region of this map. A NEW layout; the disc's water / textures by reference.
local isles = { -- the sea's islands (plus:sea_s1 sea.islands): their roots stand as rock pillars down here
  { id = "gull_rock", x = -1500, z = 2400, r = 240, h = 55 },
  { id = "coral_bar", x = 1300, z = 4300, r = 300, h = 6 },
  { id = "lookout", x = -1900, z = 6400, r = 230, h = 110 },
  { id = "twin", x = 1700, z = 7600, r = 200, h = 30 },
  { id = "driftwood", x = 0, z = 10700, r = 1250, h = 70 },
  { id = "lagoon_islet", x = 3010, z = 10690, r = 70, h = 10 },
}
return {
  kind = "room",
  id = "plus:sea_s1_deep",
  base = "M1_out",
  title = "SALTWIND SEABED",
  road = "SEA1D",
  underwater = true,
  underLook = { "reef", regions = { cove = "reef", coral = "reef", trench = { "deep", caus = 0.09, beams = 0.14, near = { 0.05, 0.28, 0.46 }, keep = { 0.38, 0.58, 0.78 } }, kelp = "kelp", drift = "wreck", wreck = "wreck", ruins = "ruin" } }, -- under1: the look below the water (plus/under/UnderLook1)
  entries = {
    { 500, 0, 1500, 0 },        -- (1, 2: no road ends down here)
    { 500, 0, 1500, 0 },
    { 500, 0, 1500, 0 },        -- 3 DIVE 1: Cove Shallows -> COVE SHELF
    { 900, 0, 4000, 0 },        -- 4 DIVE 2: Coral Bar west -> CORAL GARDENS
    { 1760, 0, 4820, 0 },       -- 5 DIVE 3: Coral Bar east -> CORAL GARDENS
    { -2500, 0, 2900, 0 },      -- 6 DIVE 4: Gull Deep -> GULL TRENCH (walled off: this dive only)
    { -1500, 0, 7100, 0 },      -- 7 DIVE 5: Lookout Kelp -> KELP FOREST
    { 2300, 0, 7800, 0 },       -- 8 DIVE 6: Twins Wreck -> WRECK FIELD (the way on to the SUNKEN RUINS)
    { -1100, 0, 9100, 0 },      -- 9 DIVE 7: Driftwood Shelf -> DRIFTWOOD SHELF (joins the kelp forest)
    { 2830, 0, 10540, 0 },      -- 10 DIVE 8: the HIDDEN LAGOON -> under the lagoon (the ruins)
  },
  segment = {
    id = "SEA1D",
    title = "SALTWIND SEABED",
    seed = 61,
    grade = 0,
    dir = 0,
    bike = false,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 6 },
    curve = { { 0, -3900 }, { 14336, -3900 } },
    a = { place = "M1_out", entry = 1, title = "SALTWIND SEABED" },
    b = { place = "M1_out", entry = 1, title = "SALTWIND SEABED" },
    stage = "M1_out_bf",
    -- set pieces (road units): the WRECK, the RUINS' colonnade, the cove's sunk rowboat (the seabed's own scatter -
    -- kelp, coral, barnacle rocks - comes from road/RoadBiomeDecor by each shape's flags)
    decor = { every = 100000, biome = false, place = {
    { "original3.ship_bow", 2400, 7700, 210, 1 },
    { "snagem.wreck_hull", 2050, 7300, 160, 1.4 },
    { "original2.anchor", 2250, 7560, 200, 1 },
    { "original2.rowboat", 300, 1250, 150, 1 },
    { "reef1.column_sunk", 2760, 9560, 190, 1 },
    { "reef1.column_sunk", 3040, 9560, 170, 1 },
    { "reef1.column_sunk", 2760, 9780, 190, 1 },
    { "reef1.column_sunk", 3040, 9780, 170, 1 },
    { "phenac.wall_block", 2900, 9850, 180, 4 },
    { "desert.rock_arch", 2900, 10010, 180, 2.2, solid = false },
    -- under1: landmarks to find the way by, one or two in every region (none blocks the way; big ones stay off the edges of the trench,
    -- the wreck field and the ruins)
    { "reef1.reef_arch", 800, 2560, 0, 2.2, solid = false }, { "reef1.reef_head", 260, 1780, 40, 1.5 }, { "reef1.reef_head", -330, 900, 200, 1.2 }, { "reef1.anchor_chain", 690, 1250, 330, 1.0 },
    { "reef1.giant_clam", 380, 1660, 20, 1.3 }, { "reef1.sea_chest", 1010, 1900, 200, 0.8 }, { "reef1.amphorae", -60, 1390, 60, 0.9 }, { "reef1.shell_bed", 560, 1600, 10, 1.4, solid = false },
    { "reef1.reef_head", 690, 3790, 90, 1.7 }, { "reef1.reef_head", 1080, 3560, 300, 1.3 }, { "reef1.reef_head", 1930, 5020, 180, 1.9 }, { "reef1.reef_head", 1480, 5290, 20, 1.4 }, { "reef1.reef_arch", 1800, 4470, 70, 1.8, solid = false },
    { "reef1.giant_clam", 950, 3890, 340, 1.4 }, { "reef1.giant_clam", 1640, 4900, 60, 1.2 }, { "reef1.coral_table", 800, 4110, 30, 2.6, solid = false }, { "reef1.coral_table", 1880, 4720, 200, 2.8, solid = false },
    { "reef1.whale_bones", -2560, 3150, 25, 1.25, solid = false }, { "reef1.vent_chimney", -2660, 2700, 0, 1.3 }, { "reef1.vent_chimney", -2380, 3380, 90, 1.1 }, { "reef1.glow_whips", -2440, 2960, 0, 1.8, solid = false }, { "reef1.glow_bulbs", -2560, 2850, 0, 1.8, solid = false },
    { "reef1.reef_arch", -1440, 8060, 0, 1.9, solid = false }, { "reef1.reef_head", -1720, 7260, 130, 1.4 }, { "reef1.anchor_chain", -1290, 7240, 40, 0.9 }, { "reef1.mast_broken", -1360, 7560, 300, 1.2 },
    { "reef1.ship_ribs", -900, 9010, 65, 1.15, solid = false }, { "reef1.amphorae", -1250, 9230, 120, 1.0 }, { "reef1.sea_chest", -1010, 9290, 20, 0.8 },
    { "reef1.mast_broken", 2250, 7500, 20, 1.3 }, { "reef1.anchor_chain", 2480, 7900, 250, 1.1 },
    { "reef1.orre_gate", 2900, 9400, 180, 1.7, solid = false }, { "reef1.orre_guardian", 2720, 9690, 60, 1.5 }, { "reef1.amphorae", 3010, 9640, 30, 1.0 }, { "reef1.reef_head", 2800, 10700, 0, 1.0 },
    } },
    seabed = {
      level = 0,
      floor = -170,
      regions = {
        cove = { title = "COVE SHELF", biomes = { all = { table = "roads3.seabed_cove", rate = 0.04 } } },
        coral = { title = "CORAL GARDENS", biomes = { all = { table = "roads3.seabed_coral", rate = 0.04 } } },
        trench = { title = "GULL TRENCH", biomes = { all = { table = "roads3.seabed_trench", rate = 0.04 } } },
        kelp = { title = "KELP FOREST", biomes = { all = { table = "roads3.seabed_kelp", rate = 0.04 } } },
        drift = { title = "DRIFTWOOD SHELF", biomes = { all = { table = "roads3.seabed_drift", rate = 0.04 } } },
        wreck = { title = "WRECK FIELD", biomes = { all = { table = "roads3.seabed_wreck", rate = 0.04 } } },
        ruins = { title = "SUNKEN RUINS", biomes = { all = { table = "roads3.seabed_ruins", rate = 0.04 } } },
      },
      shapes = {
        { id = "cove_shelf", region = "cove", a = { -200, 700 }, b = { 900, 2000 }, r = 620 },
        { id = "cove_pass", region = "cove", a = { 800, 2300 }, b = { 800, 3400 }, r = 220 },
        { id = "coral_gardens", region = "coral", a = { 700, 3400 }, b = { 1900, 5200 }, r = 600, coral = true },
        { id = "gull_trench", region = "trench", a = { -2900, 2200 }, b = { -2200, 3800 }, r = 520, depth = -90 },
        { id = "kelp_forest", region = "kelp", a = { -2200, 6200 }, b = { -1100, 8000 }, r = 640, kelp = true },
        { id = "kelp_pass", region = "kelp", a = { -1500, 8000 }, b = { -1300, 8900 }, r = 210, kelp = true },
        { id = "drift_shelf", region = "drift", a = { -1600, 8800 }, b = { -500, 9400 }, r = 430 },
        { id = "wreck_field", region = "wreck", a = { 1700, 7000 }, b = { 2800, 8200 }, r = 550 },
        { id = "ruins_pass", region = "ruins", a = { 2750, 8300 }, b = { 2850, 9200 }, r = 200, ruins = true },
        { id = "sunken_ruins", region = "ruins", a = { 2600, 9300 }, b = { 3200, 9900 }, r = 440, ruins = true, depth = -40 },
        { id = "lagoon_under", region = "ruins", a = { 2900, 10450 }, b = { 2900, 10750 }, r = 220, ruins = true },
      },
      -- the only way under the HIDDEN LAGOON's cliff ring
      tunnels = { { a = { 2900, 10050 }, b = { 2900, 10500 }, r = 110 } },
      islands = isles,
      rings = { { id = "hidden_lagoon", x = 2900, z = 10600, inner = 300, outer = 470 } },
    },
  },
  -- LIGHT SHAFTS: every surfacing spot (straight up to the same sea point, surfacing - hm/HmSurf)
  obstacles = {
    { id = "shaft_cove", kind = "shaft", x = 500, y = 0, z = 1500, r = 18, to = { room = "plus:sea_s1", entry = 9 } },
    { id = "shaft_coral_w", kind = "shaft", x = 900, y = 0, z = 4000, r = 18, to = { room = "plus:sea_s1", entry = 6 } },
    { id = "shaft_coral_e", kind = "shaft", x = 1760, y = 0, z = 4820, r = 18, to = { room = "plus:sea_s1", entry = 7 } },
    { id = "shaft_trench", kind = "shaft", x = -2500, y = 0, z = 2900, r = 18, to = { room = "plus:sea_s1", entry = 10 } },
    { id = "shaft_kelp", kind = "shaft", x = -1500, y = 0, z = 7100, r = 18, to = { room = "plus:sea_s1", entry = 11 } },
    { id = "shaft_wreck", kind = "shaft", x = 2300, y = 0, z = 7800, r = 18, to = { room = "plus:sea_s1", entry = 12 } },
    { id = "shaft_drift", kind = "shaft", x = -1100, y = 0, z = 9100, r = 18, to = { room = "plus:sea_s1", entry = 13 } },
    { id = "shaft_lagoon", kind = "shaft", x = 2830, y = 0, z = 10540, r = 18, to = { room = "plus:sea_s1", entry = 14 } },
    { id = "ruins_tablet", kind = "sign", x = 2900, y = 0, z = 9620, look = "roads3.ruins_tablet" },
    { id = "wreck_plate", kind = "sign", x = 2350, y = 0, z = 7760, look = "roads3.wreck_plate" },
  },
  finds = {
    { id = "bed_cove_box", x = 120, z = 1150, item = 106, n = 1 },                       -- PEARL
    { id = "bed_coral_hidden", x = 1100, z = 4800, item = 68, n = 1, hidden = true },      -- RARE CANDY (round 2's reef: beside the bar's root)
    { id = "bed_coral_box", x = 1500, z = 4700, item = 25, n = 1 },                       -- MAX REVIVE (round 2's reef wreck)
    { id = "bed_trench_hidden", x = -2700, z = 3500, item = 107, n = 1, hidden = true },  -- BIG PEARL
    { id = "bed_kelp_hidden", x = -1250, z = 6900, item = 111, n = 1, hidden = true },    -- HEART SCALE
    { id = "bed_drift_box", x = -800, z = 9250, item = 69, n = 1 },                       -- PP UP
    { id = "bed_wreck_box", x = 2470, z = 7640, item = 7, n = 3 },                        -- DIVE BALL x3 (the ship's hold)
    { id = "bed_ruins_box", x = 3050, z = 9700, item = 109, n = 1 },                      -- STAR PIECE
    { id = "bed_ruins_hidden", x = 2700, z = 9450, item = 110, n = 1, hidden = true },    -- NUGGET
  },
  npcs = {
    { id = "bed_diver1", char = 27, x = 2100, y = 0, z = 7400, f = 60, trainer = "roads3.bed_diver1", sight = 70, name = "roads3.bed_diver1_name" },
    { id = "bed_diver2", char = 49, x = 2950, y = 0, z = 9450, f = 200, trainer = "roads3.bed_diver2", sight = 70, name = "roads3.bed_diver2_name" },
    { id = "bed_diver3", char = 27, x = -1750, y = 0, z = 7500, f = 120, trainer = "roads3.bed_diver3", sight = 70, name = "roads3.bed_diver3_name" },
  },

}
