-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): DRIFTWOOD ISLE (ROAD round 2): the island town reachable ONLY by SURF over the Saltwind Sea; new assembled layout, kit buildings (south-open interiors).
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
return {
  kind = "room",
  outdoors = true,
  id = "plus:driftwood_town",
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "DRIFTWOOD ISLE",
  townMap = { near = "plus:saltwind_cove", at = { 180, 214 }, entry = 1, blurb = "mapmarks.driftwood_isle" }, -- mapmarks1: across the sea from the cove (town/MapMarks); lands on the island's square
  entries = { { 0, 0, 200, 0 }, { 0, 0, 200, 0 }, { 0, 0, 200, 0 }, { 0, 0, 200, 0 }, { 0, 0, -500, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon",
    x0 = -250,
    z0 = -560,
    x1 = 250,
    z1 = 240,
    wallH = 0.6,
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }, -- polish1: plain sand (was a tile-lined rect stretched x2)
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      plate = { room = "M3_out", mat = 1, px = { 514, 458, 124, 308 }, tile = 24 },
    },
    plates = { { -132, -104, 44, -84, 1.2 }, { -14, 70, 14, 240, 0.6 } }, -- polish2: the quay boards only by the pier (was the whole shore: a ruler-straight line) -- polish2: the square ({ -70, -10, 70, 70 }) is a raised plaza now (polish.relief)
    -- polish1: plain beach sand (the old floor rect carried Phenac's paving lines - a blocky grid), drifts of shingle,
    -- wet sand at the waterline, coarse grass round the houses, rocks on the shore (town/TownTerrain, by reference)
    polish = { -- polish1: soft ground patches only (the walls here are lips / built walls)
      -- polish3: the sea as ROAD's open-sea surface (polish/PolishSea: the disc's ripple, depth colour from this relief, swells,
      -- sky, shore foam) out past the room's edges - was the flat pool water ending at the room's edge
      sea = { water = { "sea" }, skirt = { { -26000, -26000, 26000, -560 }, { -26000, 240, 26000, 26000 }, { -26000, -560, -250, 240 }, { 250, -560, 26000, 240 } }, far = true, pad = 2048, dt = 32 }, -- polish4: out to the horizon (the road's far plane and skirt reach) - the 4,000 u skirt past the town's 3,000 u far plane ended in a hard rectangle at the top of the view
      -- polish3: the PIER with depth - piles down into the water (the Under's plank timber, by reference) with a stringer under
      -- each edge and cross-braces near the waterline; the deck itself is the library pier (original2.pier)
      hall = {
        surfaces = { wood = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 3 } },
        boxes = {
          { -70.8, -12, -111.3, -68.2, 6.2, -108.7, "wood" },
          { -51.8, -12, -111.3, -49.2, 6.2, -108.7, "wood" },
          { -70.8, -12, -125.3, -68.2, 6.2, -122.7, "wood" },
          { -51.8, -12, -125.3, -49.2, 6.2, -122.7, "wood" },
          { -70.8, -12, -139.3, -68.2, 6.2, -136.7, "wood" },
          { -51.8, -12, -139.3, -49.2, 6.2, -136.7, "wood" },
          { -70.8, -12, -153.3, -68.2, 6.2, -150.7, "wood" },
          { -51.8, -12, -153.3, -49.2, 6.2, -150.7, "wood" },
          { -70.8, -12, -167.3, -68.2, 6.2, -164.7, "wood" },
          { -51.8, -12, -167.3, -49.2, 6.2, -164.7, "wood" },
          { -70.8, -12, -181.3, -68.2, 6.2, -178.7, "wood" },
          { -51.8, -12, -181.3, -49.2, 6.2, -178.7, "wood" },
          { -70.3, 1.6, -190, -68.7, 2.6, -106, "wood", tint = { 170, 150, 130 } },
          { -70.2, -1.4, -190, -68.8, -0.6, -106, "wood", tint = { 120, 108, 96 } },
          { -51.3, 1.6, -190, -49.7, 2.6, -106, "wood", tint = { 170, 150, 130 } },
          { -51.2, -1.4, -190, -49.8, -0.6, -106, "wood", tint = { 120, 108, 96 } },
          { -69.5, -1.2, -110.6, -50.5, -0.4, -109.4, "wood", tint = { 120, 108, 96 } },
          { -69.5, -1.2, -138.6, -50.5, -0.4, -137.4, "wood", tint = { 120, 108, 96 } },
          { -69.5, -1.2, -166.6, -50.5, -0.4, -165.4, "wood", tint = { 120, 108, 96 } },
        },
      },
      faces = false,
      -- polish2: RELIEF (polish/PolishRelief) - the beach falls into the sea along a wandering waterline (foam, wet sand,
      -- the bed darkening under the water), dunes along the south / east / west fringes, a gentle roll everywhere,
      -- the boardwalk square raised a step; soft shade beside the houses and under the palms
      relief = {
        seed = 31,
        noise = { amp = 0.7, scale = 70 },
        shore = { { water = "sea", band = 80, rise = 4.5, depth = 11, wav = 30, slope = 0.3 } },
        mounds = {
          { -212, 178, 50, 30, 9, 18 }, { 212, 186, 46, 28, 8.5, -14 }, { -236, 40, 28, 46, 7 }, { 238, 24, 26, 48, 7.5 },
          { -76, 226, 46, 18, 5 }, { 88, 220, 48, 20, 5.5 }, { -150, 226, 30, 16, 4 }, { 150, 112, 22, 16, 3.5 },
          { -236, -44, 22, 30, 4.5 }, { 238, -40, 18, 26, 4 }, { -62, 150, 34, 22, 7, 30 }, { 66, 176, 34, 20, 6.5, -20 },
          { -110, 96, 26, 18, 4.5 }, { 120, 60, 22, 16, 4 }, { -96, 196, 30, 16, 5.5, 10 },
        },
        plazas = { { -70, 2, 70, 70, 2.4, steps = 1, sw = 4, s = "deck", curb = "deck", tint = { 226, 220, 212 } } }, -- (polish2: from the store's front - a boardwalk against it, the door on the deck)
        shade = { k = 0.18 }, -- polish3: was 0.36 - the palms' baked shade read as brown leaf piles
        surfaces = {
          foam = { room = "M1_out", mat = 1, px = { 6, 6, 116, 116 }, tile = 24 },
          deck = { room = "M3_out", mat = 1, px = { 514, 458, 124, 308 }, tile = 24 },
        },
      },
      patches = {
        { x = -200, z = -70, r = 40, s = "sand", tint = { 176, 168, 150 } },
        { x = 160, z = -76, r = 46, s = "sand", tint = { 176, 168, 150 } },
        { x = 40, z = -72, r = 30, s = "sand", tint = { 186, 178, 160 } },
        { x = -160, z = 60, r = 34, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
        { x = 120, z = 30, r = 30, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
        { x = -60, z = 140, r = 26, s = "sand", tint = { 214, 200, 170 } },
        { x = 60, z = 150, r = 22, s = "sand", tint = { 214, 200, 170 } },
        { x = -210, z = 170, r = 30, s = "sand", tint = { 214, 200, 170 } },
        { x = 215, z = 160, r = 28, s = "sand", tint = { 214, 200, 170 } },
        { x = -100, z = 30, r = 20, s = "sand", tint = { 214, 200, 170 } },
        { x = 100, z = 100, r = 24, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
    },
    terrain = {
      surfaces = {
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 36 },
        grass = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 26 },
      },
      lumps = {
        { x = -236, z = -123, r = 10, h = 5, s = "rock" },
        { x = -214, z = -122, r = 8, h = 4, s = "rock" },
        { x = -180, z = -123, r = 6, h = 3, s = "rock" },
        { x = 214, z = -122, r = 9, h = 5, s = "rock" },
        { x = 238, z = -118, r = 11, h = 6, s = "rock" },
        { x = 176, z = -119, r = 6, h = 3, s = "rock" },
        { x = 120, z = -119, r = 5, h = 3, s = "rock" },
        { x = -120, z = -119, r = 6, h = 3, s = "rock" },
      },
    },
  },
  obstacles = {
    { id = "sea", kind = "water", x = 0, y = 0, z = -900, r = 800, wild = "dex_roads.sea1_surf", rate = 0.1 },
    { id = "isle_sign", kind = "sign", x = 30, y = 0, z = 190, f = 0, look = "roads2.isle_sign", piece = "original3.village_sign" }, -- polish1: the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  buildings = {
    {
      id = "isle_rest",
      style = "coast", -- polish2: the coast kit (weathered planks, whitewash, tin) - was Agate's green-roofed cottage
      kit = "shell_shop",
      x = -130,
      z = -20,
      f = 12, -- polish4: turned +12 deg (door still toward the camera)
      sign = { w = 30, h = 7, y = 20 },
      door = { stepIn = true, at = 0, to = { room = "plus:driftwood_pc", entry = 1 }, back = 2 },
      interior = {
        room = "plus:driftwood_pc",
        title = "DRIFTWOOD REST HOUSE",
        w = 140,
        d = 100,
        dress = "pc",
        props = { { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 } },
        npcs = { { id = "isle_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "roads2.rest_isle", name = "roads2.isle_nurse_name" } },
      },
    },
    {
      id = "isle_store",
      style = "coast", -- polish2: the coast kit, one storey and a canvas awning (was Agate's)
      kit = "shell_shop",
      floors = 1,
      awning = { w = 40, d = 12, y = 22 },
      x = 60,
      z = -20,
      f = 0,
      sign = { w = 30, h = 7, y = 20 },
      door = { stepIn = true, at = 0, to = { room = "plus:driftwood_mart", entry = 1 }, back = 3 },
      interior = {
        room = "plus:driftwood_mart",
        title = "ISLAND STORE",
        w = 140,
        d = 100,
        dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "nets", piece = "original2.net_rack", x = -58, y = 0, z = 18, f = 90 },
        },
        npcs = { { id = "isle_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "roads2.mart_isle", name = "roads2.isle_clerk_name" } },
      },
    },
    {
      id = "isle_elder",
      style = "coast", -- polish2: a porch cottage of the coast kit (was Agate's L-house)
      kit = "shell_cottage",
      x = 190,
      z = 80,
      f = 342, -- polish1: its door faces the camera (was f 270: the door faced east, the side to the camera) -- polish4: turned -18 deg (door still toward the camera)
      door = { stepIn = true, at = 0, to = { room = "plus:driftwood_elder", entry = 1 }, back = 4 },
      interior = {
        room = "plus:driftwood_elder",
        title = "ELDER'S HOUSE",
        w = 130,
        d = 96,
        dress = "home_wood",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "isle_elder", char = 53, x = 14, y = 0, z = -26, f = 180, talk = "roads2.quest_isle", name = "roads2.isle_asker_name" } },
      },
    },
    { id = "isle_light", style = "gateon", kit = "shell_tower", x = -200, z = -60, f = 90, door = false },
    { id = "isle_loft", style = "coast", kit = "shell_netloft", x = -180, z = 120, f = 10, door = false }, -- polish2: a net loft on stilts (was Agate's hut, side-on) -- polish4: turned +10 deg
    { id = "isle_cottage", style = "coast", kit = "shell_shack", x = 110, z = 150, f = 336, door = false }, -- polish2: a fisher's shack facing the camera (was Agate's house, back to it) -- polish4: turned -24 deg
    { id = "isle_boatshed", style = "coast", kit = "shell_boathouse", x = 180, z = -56, f = 15, door = false }, -- polish2: a boathouse on stilts (was a warehouse, side-on) -- polish4: turned +15 deg
  },
  props = {
    { id = "d0", piece = "original2.pier", x = -60, y = 0, z = -104, f = 180 },
    { id = "d1", piece = "original2.rowboat", x = -40, y = 0, z = -150, f = 0 },
    { id = "d2", piece = "original2.bollard", x = -60, y = 1.2, z = -100, f = 0 },
    { id = "d3", piece = "original2.buoy", x = 140, y = 0, z = -210, f = 0 },
    { id = "d4", piece = "original3.harbour_lamp", x = -60, y = 0, z = -76, f = 0 }, -- polish2: the harbour lamp
    { id = "d5", piece = "original3.harbour_lamp", x = 60, y = 0, z = 80, f = 0 }, -- polish2: the harbour lamp
    { id = "d6", piece = "original3.harbour_lamp", x = -40, y = 0, z = 200, f = 0 }, -- polish2: the harbour lamp
    { id = "d7", piece = "original2.net_rack", x = 20, y = 0, z = -74, f = 0 },
    { id = "d8", piece = "original2.fish_crates", x = 100, y = 0, z = -76, f = 0 },
    { id = "d9", piece = "original2.anchor", x = 200, y = 0, z = -80, f = 30 },
    { id = "d10", piece = "phenac.palm", x = -90, y = 0, z = 100, f = 0 },
    { id = "d11", piece = "original2.palm_short_v2", x = 40, y = 0, z = 120, f = 80 },
    { id = "d12", piece = "phenac.palm", x = 215, y = 0, z = 190, f = 140 },
    { id = "d13", piece = "phenac.palm", x = -220, y = 0, z = 200, f = 0 },
    { id = "d14", piece = "desert.rock_trio", x = -230, y = 0, z = -96, f = 0 },
    { id = "d15", piece = "desert.boulder_a", x = 230, y = 0, z = -100, f = 60 },
    { id = "d16", piece = "original2.coast_cliff", x = -272, y = 0, z = 60, f = 90 },
    { id = "d17", piece = "original2.coast_cliff", x = 272, y = 0, z = 60, f = 270 },
    { id = "d18", piece = "original2.dune_skirt", x = -150, y = 0, z = 244, f = 180 },
    { id = "d19", piece = "original2.dune_skirt", x = 150, y = 0, z = 244, f = 180 },
    -- polish2: DENSITY - the clutter of a working fishing village (beside the houses, off every walk)
    { id = "p2_d1", piece = "pyrite.barrel_group", x = -86, y = 0, z = -8, f = 0 }, -- polish2
    { id = "p2_d2", piece = "original2.produce_crates", x = 106, y = 0, z = -6, f = 0 }, -- polish2
    { id = "p2_d3", piece = "lights.barrel_lantern", x = -38, y = 0, z = -78, f = 0 }, -- polish2
    { id = "p2_d4", piece = "original2.rope_coil", x = -84, y = 0, z = -84, f = 0 }, -- polish2
    { id = "p2_d5", piece = "original3.barnacle_rock", x = -150, y = 0, z = -114, f = 0, coll = "none" }, -- polish2
    { id = "p2_d6", piece = "original3.barnacle_rock", x = 92, y = 0, z = -118, f = 120, coll = "none" }, -- polish2
    { id = "p2_d7", piece = "original2.stone_bench", x = -40, y = 0, z = 62, f = 0 }, -- polish2
    { id = "p2_d8", piece = "outskirt.crate_weathered_a", x = 222, y = 0, z = -40, f = 15 }, -- polish2
    { id = "p2_d9", piece = "mt_battle.bush_a", x = -142, y = 0, z = 142, f = 0 }, -- polish2
    { id = "p2_d10", piece = "mt_battle.fern_cluster_a", x = 140, y = 0, z = 168, f = 0, coll = "none" }, -- polish2
    { id = "p2_d11", piece = "outskirt.crate_weathered_b", x = 150, y = 0, z = -40, f = 0 }, -- polish2
    { id = "p1_dg0", piece = "original3.dry_grass", x = -215, y = 0, z = 165, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg1", piece = "original3.dry_grass", x = -200, y = 0, z = 180, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg2", piece = "original3.dry_grass", x = 214, y = 0, z = 150, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg3", piece = "original3.dry_grass", x = 200, y = 0, z = 170, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg4", piece = "original3.dry_grass", x = -60, y = 0, z = 145, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg5", piece = "original3.dry_grass", x = 64, y = 0, z = 156, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg6", piece = "original3.dry_grass", x = -108, y = 0, z = 40, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg7", piece = "original3.dry_grass", x = 118, y = 0, z = 104, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg8", piece = "original3.dry_grass", x = -236, y = 0, z = 20, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg9", piece = "original3.dry_grass", x = 236, y = 0, z = 10, f = 0, coll = "none" }, -- polish1: dune grass
  },
  npcs = {
    { id = "isle_folk1", char = 14, x = -20, y = 1.2, z = -94, f = 0, talk = "roads2.line_isle_folk1", name = "roads2.isle_folk1_name" },
    { id = "isle_folk2", char = 48, x = 40, y = 0, z = 40, f = 90, talk = "roads2.line_isle_folk2", name = "roads2.isle_folk2_name" },
    { id = "isle_folk3", char = 25, x = -120, y = 0, z = 160, f = 180, talk = "roads2.line_isle_folk3", name = "roads2.isle_folk3_name" },
    { id = "isle_sailor", char = 43, x = 150, y = 0, z = 30, f = 270, sight = 60, name = "roads2.isle_sailor_name", trainer = "roads2.isle_sailor" },
  },
  doors = {
    { id = "to_quay", x = 0, y = 0, z = 232, r = 12, to = { room = "plus:sea_s1", entry = 4 } },
    { id = "to_sea", x = 0, y = 0, z = -540, r = 18, to = { room = "plus:sea_s1", entry = 8 }, surface = true },
  },
}
