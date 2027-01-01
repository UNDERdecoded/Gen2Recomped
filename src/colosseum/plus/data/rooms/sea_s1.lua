-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): THE SEA ROUTE (ROAD round 2): Saltwind Cove's sea out to DRIFTWOOD ISLE, crossed only by SURF (road/RoadSea).
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
return {
  kind = "room",
  id = "plus:sea_s1",
  base = "M1_out",
  title = "SALTWIND SEA",
  road = "SEA1",
  outdoors = true,
  entries = {
    { 0, 0, 500, 0 },
    { 0, 0, 13000, 180 },
    { 0, 0, 500, 0 },
    { 0, 0, 9660, 180 },
    { -1500, 0, 2250, 180 },
    { 900, 0, 4000, 0 },
    { 1760, 0, 4820, 0 },
    { -300, 0, 8900, 180 },
    -- road3: surfacing spots (the SEABED map's light shafts, plus:sea_s1_deep) - arriving surfing
    { 500, 0, 1500, 0 },      -- 9 Cove Shallows
    { -2500, 0, 2900, 0 },    -- 10 Gull Deep
    { -1500, 0, 7100, 0 },    -- 11 Lookout Kelp
    { 2300, 0, 7800, 0 },     -- 12 Twins Wreck
    { -1100, 0, 9100, 0 },    -- 13 Driftwood Shelf
    { 2830, 0, 10540, 0 },    -- 14 the HIDDEN LAGOON (reached only from the seabed)
    { 2000, 0, 1830, 180 },   -- 15 off the SALTWIND ISLES' beach (kyogre6: E5 - back from the Isles, surfing)
  },
  segment = {
    id = "SEA1",
    title = "SALTWIND SEA",
    seed = 61,
    grade = 0,
    dir = 0,
    bike = false,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 6 },
    curve = { { 0, -3900 }, { 14336, -3900 } },
    a = { place = "M1_out", entry = 1, title = "SALTWIND COVE" },
    b = { place = "M1_out", entry = 1, title = "DRIFTWOOD ISLE" },
    stage = "M1_out_bf",
    sea = {
      level = 0,
      bed = 60,
      shelf = 240,
      wade = 7,
      wild = "dex_roads.sea1_surf",
      rate = 0,
      stage = "M1_out_bf",
      mark = { 0, 500 },
      marks = { { 0, 500 }, { 900, 4000 }, { 1760, 4820 }, { -300, 8900 },
        { 500, 1500 }, { -2500, 2900 }, { -1500, 7100 }, { 2300, 7800 }, { -1100, 9100 }, { 2830, 10540 } }, -- road3: + the surfacing spots
      -- road3: the HIDDEN LAGOON - a ring of sheer cliffs (no landing, nothing surfs through: road/RoadSea rings); inside, a
      -- small lagoon and an islet, reached only by the tunnel under the ring on the seabed (plus:sea_s1_deep)
      rings = { { id = "hidden_lagoon", x = 2900, z = 10600, inner = 300, outer = 470, h = 150, lagoon = 34 },
        { id = "hollowmere_ring", x = -2560, z = 2300, inner = 280, outer = 540, h = 120, lagoon = 40 } }, -- kyogre2: HOLLOWMERE's crater ring seen from the sea (user 2026-12-19: no way in from the surface; Gull Deep's dark water just south of it, the dive down)
      islands = {
        { id = "gull_rock", x = -1500, z = 2400, r = 240, h = 55 },
        { id = "coral_bar", x = 1300, z = 4300, r = 300, h = 6, rough = 0.1 },
        { id = "lookout", x = -1900, z = 6400, r = 230, h = 110 },
        { id = "twin", x = 1700, z = 7600, r = 200, h = 30 },
        { id = "driftwood", x = 0, z = 10700, r = 1250, h = 70 },
        { id = "lagoon_islet", x = 3010, z = 10690, r = 70, h = 10 }, -- road3: inside the hidden lagoon
        { id = "saltwind_isles", x = 2000, z = 2200, r = 300, h = 40 }, -- kyogre6: THE SALTWIND ISLES (E5; plus:saltwind_isles)
        { id = "hollowmere_town", x = -2560, z = 2300, r = 310, h = 22 }, -- (kyogre8: r 200 -> 310: the town's ground runs to the ring's inner wall - no stepped lagoon edge seen from above) -- kyogre7: HOLLOWMERE's distant view - the town's ground inside the ring (no landing: the ring blocks SURF)
      },
    },
    flats = { { id = "quay", x = 0, z = 9720, r = 180, ramp = 220, y = 8, road = false } },
    -- kyogre7: HOLLOWMERE's great fall seen from the sea - on the ring's inner north face, falling into the town's lagoon
    falls = { { id = "hollowmere_fall", x = -2560, z = 2075, f = 0, w = 46, h = 120, top = 60, cliff = { w = 90, back = 60, src3 = 100 }, pool = { r = 34, depth = 4 }, srcLevel = 15.88 } }, -- falls3: srcLevel = the lagoon pool's own level (Terrain: min(land, base + 10) - 4 = 15.877) -> road/RoadFalls gives it its source pool (43.56); src3: the plateau 100 deep with it (the pool mesh's edge under the bank all round); FALLS3OFF = as before
    biomes = {
      sand = { table = "dex_areas.isle1_land", night = "dex_areas.isle1_night", rate = 0.1 },
      green = { table = "dex_areas.isle1_land", night = "dex_areas.isle1_night", rate = 0.1 },
      hardpan = { table = "dex_areas.isle1_land", rate = 0 },
    },
    decor = {
      style = "desert",
      every = 100000,
      place = {
        { "original.palm_short", -1450, 2350, 0, 1.3 },
        { "desert.rock_trio", -1560, 2470, 30, 1.2 },
        { "original2.buoy", -800, 1400, 0, 1, y = 0 },
        { "snagem.wreck_hull", 1350, 4280, 40, 1.4 },
        { "original2.rowboat", 1180, 4180, 120, 1, y = 0.6 },
        { "desert.stone_peak_a", -1900, 6420, 0, 1.6 },
        { "original2.palm_short_v2", -1820, 6300, 0, 1.3 },
        { "original.palm_short", 1700, 7600, 0, 1.2 },
        { "original2.palm_short_v2", 1760, 7660, 90, 1.2 },
        { "phenac.palm", -300, 9750, 0, 1.3 },
        { "phenac.palm", 300, 9750, 0, 1.3 },
        { "original2.pier", 0, 9560, 180, 1.2 },
        { "original2.bollard", -40, 9600, 0, 1 },
        { "original2.bollard", 40, 9600, 0, 1 },
        { "signage.signpost", 90, 9700, 180, 1.4 },
        { "original2.palm_short_v2", -700, 10100, 30, 1.4 },
        { "original.palm_short", 650, 10050, 0, 1.5 },
        { "desert.rock_pair_tall", 900, 10600, 0, 1.6 },
        -- road3: the hidden lagoon's islet (an old shrine stone, a palm); ocean1: the buoy over every DIVE spot is drawn by ocean/DiveLook1
        { "original3.ruin_column", 3030, 10720, 180, 1 },
        { "original2.palm_short_v2", 2985, 10700, 30, 1 },
        -- ocean1: the long legs of the sea: stacks, an arch to ride under, low rocks, reef tops, a sandbar, a light, channel markers (y = 0: the water's level)
        { "ocean1.sea_stack", -700, 3300, 0, 1, y = 0 },
        { "ocean1.sea_stack", 640, 5650, 200, 0.85, y = 0 },
        { "ocean1.sea_stack", -960, 5250, 110, 0.85, y = 0 },
        { "ocean1.sea_arch", 298, 6500, 0, 1, y = 0 },
        { "ocean1.sea_rocks", -360, 2700, 20, 1, y = 0 },
        { "ocean1.sea_rocks", 520, 3350, 140, 1, y = 0 },
        { "ocean1.sea_rocks", -430, 7950, 250, 1.1, y = 0 },
        { "ocean1.sea_rocks", 800, 8300, 60, 1, y = 0 },
        { "ocean1.sea_rocks", 1980, 5500, 300, 1, y = 0 },
        { "ocean1.reef_top", 700, 4650, 0, 1.1, y = 0 },
        { "ocean1.reef_top", 1240, 4930, 80, 1.1, y = 0 },
        { "ocean1.sandbar", -560, 4300, 15, 1, y = 0 },
        { "ocean1.beacon", -860, 8420, 0, 1, y = 0 },
        { "ocean1.channel_marker", 130, 900, 0, 1, y = 0 },
        { "ocean1.channel_marker", -130, 2300, 0, 1, y = 0 },
        { "ocean1.channel_marker", 130, 3700, 0, 1, y = 0 },
        { "ocean1.channel_marker", -130, 5100, 0, 1, y = 0 },
        { "ocean1.channel_marker", 130, 6100, 0, 1, y = 0 },
        { "ocean1.channel_marker", -130, 7400, 0, 1, y = 0 },
        { "ocean1.channel_marker", 130, 8600, 0, 1, y = 0 },
        { "ocean1.gull_post", 170, 9230, 0, 1, y = 0 },
        { "ocean1.gull_post", -170, 9230, 120, 1, y = 0 },
        -- kyogre7: HOLLOWMERE SEEN FROM THE SEA (the coordinator / user: "the town must be visible from outside"): a low-cost
        -- distant-view proxy of the crater town in the town's own pieces - the TIDE SHRINE (a tall white domed tower) on its
        -- island in the middle, the white town stacked on the ring's north / west / east tops (as the real town climbs its
        -- walls), palms on the near rim and the island; the great fall on the ring's inner north face (segment `falls`).
        -- Render only: the ring blocks SURF; the way in stays the DIVE at GULL DEEP (its buoy just south of the ring)
        { "phenac.house_a", -2560, 2330, 0, 3.4, solid = false },             -- the TIDE SHRINE: the landmark - the tallest building, white, in the middle (kyogre8: x3.4, no dome piece)
        { "mp_town.white_tower", -2600, 2340, 0, 1.3, solid = false },
        { "mp_town.white_tower", -2520, 2340, 0, 1.3, solid = false },
        { "mp_town.white_house", -2945, 2160, 70, 1.2, solid = false },
        { "mp_town.white_house", -2900, 2071, 56, 1.2, solid = false },
        { "mp_town.white_house", -2834, 1995, 42, 1.2, solid = false },
        { "mp_town.white_house", -2752, 1938, 28, 1.2, solid = false },
        { "mp_town.white_house", -2659, 1902, 14, 1.2, solid = false },
        { "mp_town.white_house", -2560, 1890, 0, 1.2, solid = false },
        { "mp_town.white_house", -2461, 1902, 346, 1.2, solid = false },
        { "mp_town.white_house", -2368, 1938, 332, 1.2, solid = false },
        { "mp_town.white_house", -2286, 1995, 318, 1.2, solid = false },
        { "mp_town.white_house", -2220, 2071, 304, 1.2, solid = false },
        { "mp_town.white_house", -2175, 2160, 290, 1.2, solid = false },
        { "mp_town.white_house", -2906, 2500, 120, 1.1, solid = false },
        { "mp_town.white_house", -2946, 2404, 105, 1.1, solid = false },
        { "mp_town.white_house", -2946, 2196, 75, 1.1, solid = false },
        { "mp_town.white_house", -2174, 2196, 285, 1.1, solid = false },
        { "mp_town.white_house", -2174, 2404, 255, 1.1, solid = false },
        { "mp_town.white_house", -2214, 2500, 240, 1.1, solid = false },
        { "phenac.palm", -2350, 2664, 0, 1.6, solid = false },
        { "phenac.palm", -2451, 2706, 0, 1.6, solid = false },
        { "phenac.palm", -2560, 2720, 0, 1.6, solid = false },
        { "phenac.palm", -2669, 2706, 0, 1.6, solid = false },
        { "phenac.palm", -2770, 2664, 0, 1.6, solid = false },
        { "phenac.palm", -2650, 2420, 0, 1.3, solid = false },
        { "phenac.palm", -2470, 2420, 0, 1.3, solid = false },
        { "phenac.palm", -2620, 2360, 0, 1.3, solid = false },
        { "phenac.palm", -2500, 2360, 0, 1.3, solid = false },
      },
    },
    stops = {
      { id = "gull_rock", title = "GULL ROCK", kind = "islet", x = -1500, z = 2400, r = 300 },
      { id = "coral_bar", title = "CORAL BAR", kind = "reef", x = 1300, z = 4300, r = 360 },
      { id = "lookout", title = "LOOKOUT ISLET", kind = "islet", x = -1900, z = 6400, r = 280 },
      { id = "driftwood_quay", title = "DRIFTWOOD ISLE", kind = "town", x = 0, z = 9700, r = 380, fly = 4 },
      { id = "hidden_lagoon", title = "HIDDEN LAGOON", kind = "islet", x = 2900, z = 10600, r = 300 }, -- road3 (no FLY: the seabed is the way in)
      { id = "saltwind_isles", title = "SALTWIND ISLES", kind = "islet", x = 2000, z = 2200, r = 340 }, -- kyogre6
    },
  },
  doors = {
    { id = "to_cove", x = 0, y = 0, z = 150, r = 40, h = 4000, to = { room = "plus:saltwind_cove", entry = 5 }, surface = true },
    { id = "to_town", x = 0, y = 0, z = 9790, r = 16, h = 4000, to = { room = "plus:driftwood_town", entry = 1 } },
    { id = "to_seacave", x = -1500, y = 0, z = 2220, r = 14, h = 4000, to = { room = "plus:sea_cave", entry = 1 } },
    { id = "to_isles", x = 2000, y = 0, z = 1880, r = 30, h = 4000, to = { room = "plus:saltwind_isles", entry = 1 } }, -- kyogre6: E5 - land on the Isles' beach
  },
  obstacles = {
    -- road3: every DIVE spot lands straight below on the ONE seabed map (plus:sea_s1_deep, same x / z)
    { id = "reef_deep_w", kind = "deep", x = 900, y = 0, z = 4000, r = 34, to = { room = "plus:sea_s1_deep", entry = 4 } },
    { id = "reef_deep_e", kind = "deep", x = 1760, y = 0, z = 4820, r = 30, to = { room = "plus:sea_s1_deep", entry = 5 } },
    { id = "dive_cove", kind = "deep", x = 500, y = 0, z = 1500, r = 34, to = { room = "plus:sea_s1_deep", entry = 3 } },
    { id = "dive_gull", kind = "deep", x = -2500, y = 0, z = 2900, r = 34, to = { room = "plus:sea_s1_deep", entry = 6 } },
    { id = "dive_kelp", kind = "deep", x = -1500, y = 0, z = 7100, r = 34, to = { room = "plus:sea_s1_deep", entry = 7 } },
    { id = "dive_wreck", kind = "deep", x = 2300, y = 0, z = 7800, r = 34, to = { room = "plus:sea_s1_deep", entry = 8 } },
    { id = "dive_drift", kind = "deep", x = -1100, y = 0, z = 9100, r = 34, to = { room = "plus:sea_s1_deep", entry = 9 } },
    { id = "dive_lagoon", kind = "deep", x = 2830, y = 0, z = 10540, r = 30, to = { room = "plus:sea_s1_deep", entry = 10 } },
    { id = "lagoon_stone", kind = "sign", x = 3030, y = 0, z = 10700, look = "roads3.lagoon_stone" },
  },
  zones = {
    { id = "gull_wild", x = -1500, y = 30, z = 2400, w = 220, d = 220, h = 200, table = "roads2.sea_gull", rate = 0.03 },
    { id = "lookout_wild", x = -1900, y = 60, z = 6400, w = 210, d = 210, h = 200, table = "roads2.sea_lookout", rate = 0.03 },
    { id = "lagoon_wild", x = 3010, y = 0, z = 10690, w = 70, d = 70, h = 200, table = "roads3.lagoon_land", rate = 0.036 }, -- road3
  },
  finds = {
    { id = "sea_gull_box", x = -1420, z = 2470, item = 21, n = 2 },
    { id = "sea_bar_hidden", x = 1300, z = 4300, item = 68, n = 1, hidden = true },
    { id = "sea_lookout_box", x = -1880, z = 6460, item = 25, n = 1 },
    { id = "sea_twin_hidden", x = 1700, z = 7560, item = 69, n = 1, hidden = true },
    { id = "lagoon_box", x = 2990, z = 10660, item = 2, n = 3 },                -- road3: ULTRA BALL x3 on the hidden islet
    { id = "lagoon_hidden", x = 3050, z = 10730, item = 109, n = 2, hidden = true }, -- road3: STAR PIECE x2
  },
  npcs = {
    { id = "sea_swim1", char = 49, x = -1280, y = 0, z = 2300, f = 90, trainer = "roads2.sea_swim1", sight = 80, name = "roads2.sea_swim1_name" },
    { id = "sea_swim2", char = 27, x = 1050, y = 0, z = 4250, f = 270, trainer = "roads2.sea_swim2", sight = 80, name = "roads2.sea_swim2_name" },
    { id = "sea_fisher1", char = 14, x = -1720, y = 0, z = 6330, f = 90, trainer = "roads2.sea_fisher1", sight = 80, name = "roads2.sea_fisher1_name" },
    { id = "sea_fisher2", char = 49, x = 1540, y = 0, z = 7560, f = 90, trainer = "roads2.sea_fisher2", sight = 80, name = "roads2.sea_fisher2_name" },
  },
}
