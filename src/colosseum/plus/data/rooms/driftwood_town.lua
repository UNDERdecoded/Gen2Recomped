-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): DRIFTWOOD ISLE (ROAD round 2): the island town reachable ONLY by SURF over the Saltwind Sea; new assembled layout, kit buildings (south-open interiors).
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
-- islesground: THE GROUND, painted (ground/ShorePaint): sun-bleached sand, grey boards from the square to the quay and the south way, crushed
-- shell to the doors, worn ways to the sheds, nets, the tide's weed line. Drawing only.
local PAINT = {
  kind = "shore", seed = 3, wood = true, rim = true,
  look = { sand = { 0.90, 0.82, 0.66 }, sand2 = { 0.81, 0.72, 0.56 }, worn = { 0.70, 0.60, 0.45 }, wood = { 0.63, 0.61, 0.57 }, grass = { 0.50, 0.54, 0.30 }, grass2 = { 0.72, 0.69, 0.42 } },
  mood = { 0.9, 1, 1.1 },
  decks = { { -70, 2, 70, 70 } },
  walks = {
    { w = 22, gone = 0.04, pts = { { 0, 71 }, { -3, 100 }, { 4, 135 }, { 5, 165 }, { -4, 200 }, { -1, 244 } } },              -- the south way
    { w = 17, gone = 0.05, pts = { { -136, -91 }, { -100, -95 }, { -60, -97 }, { -20, -95 }, { 22, -91 }, { 48, -88 } } },     -- the quay
  },
  ways = {
    { kind = "shell", w = 19, pts = { { -28, 4 }, { -34, -24 }, { -50, -56 }, { -58, -90 } } },                  -- the square to the pier
    { kind = "shell", w = 15, pts = { { -68, 40 }, { -92, 40 }, { -112, 28 }, { -126, 10 } } },                  -- the rest house
    { kind = "shell", w = 15, pts = { { 68, 44 }, { 96, 46 }, { 128, 66 }, { 156, 100 }, { 182, 108 } } },       -- the elder
    { w = 15, pts = { { -118, 24 }, { -150, 26 }, { -178, 8 }, { -188, -30 } } },                               -- the light
    { w = 15, pts = { { -4, 142 }, { -46, 150 }, { -92, 168 }, { -138, 170 }, { -174, 154 } } },                 -- the net loft
    { w = 14, pts = { { 6, 176 }, { 44, 186 }, { 84, 184 }, { 104, 176 } } },                                   -- the fisher's shack
    { w = 14, pts = { { 116, 58 }, { 128, 26 }, { 150, -8 }, { 172, -24 } } },                                  -- the boathouse
    { w = 15, pts = { { 44, -88 }, { 92, -92 }, { 140, -96 }, { 176, -92 } } },                                 -- along the water
    { w = 13, pts = { { -134, -90 }, { -172, -96 }, { -204, -88 } } },
  },
  steps = {
    { { 20, 232 }, { 34, 212 }, { 58, 204 }, { 92, 200 } }, { { -60, 118 }, { -100, 128 }, { -150, 150 } }, { { -40, -70 }, { 0, -60 }, { 26, -50 }, { 30, -30 } },
    { { 100, 100 }, { 132, 122 }, { 150, 160 } }, { { -140, 60 }, { -110, 70 }, { -84, 60 } }, { { 140, -70 }, { 112, -60 }, { 104, -30 } },
  },
  grass = { { -212, 178, 34, 16 }, { 212, 186, 32, 15 }, { -234, 40, 24, 9 }, { 236, 24, 24, 9 }, { -76, 226, 24, 9 }, { 88, 222, 26, 9 }, { 150, 122, 12, 5 }, { -110, 92, 16, 6 },
    { 70, 170, 13, 5 }, { -236, -44, 15, 6 }, { 238, -36, 13, 5 }, { -62, 178, 13, 5 }, { -84, 0, 8, 4 }, { 104, 10, 9, 4 }, { -226, 110, 14, 5 }, { 226, 118, 13, 5 }, { -150, 226, 18, 6 }, { 150, 226, 20, 7 } },
  rock = { { -262, -100, 18 }, { -264, -40, 14 }, { -260, 20, 16 }, { -264, 90, 20 }, { -262, 150, 15 }, { -264, 214, 18 }, { 262, -100, 18 }, { 264, -40, 14 }, { 260, 20, 16 }, { 264, 90, 20 }, { 262, 150, 15 }, { 264, 214, 18 }, { -228, -104, 18 }, { 228, -106, 18 } },
  nets = { { 26, -62, 12, 17, 10 }, { -146, 88, -24, 16, 10 }, { 134, -72, 8, 15, 9 }, { -214, 142, 70, 13, 8 } },
  keels = { { 172, -88, 84, 44 }, { 196, -92, 96, 40 }, { -98, -106, 80, 26 } },
  wrack = { { w = 4.5, pts = { { -246, -100 }, { -206, -106 }, { -166, -108 }, { -134, -105 } } }, { w = 4.5, pts = { { 58, -104 }, { 96, -107 }, { 138, -107 }, { 180, -106 }, { 222, -100 }, { 246, -96 } } } },
  finds = { { -30, 100, 10, 6 }, { 44, 96, 11, 7 }, { -90, 118, 11, 7 }, { 28, 214, 10, 7 }, { -44, 212, 10, 6 }, { 76, 136, 10, 6 }, { -190, 60, 11, 6 }, { 206, 134, 9, 6 }, { 0, -76, 11, 8 }, { 112, -100, 13, 8 }, { -168, -84, 11, 7 }, { 82, 22, 8, 5 }, { -96, 64, 8, 5 } },
  tufts = { { -86, 24, 5, 3 }, { 26, 92, 4, 3 }, { -22, 162, 4, 3 }, { 18, 128, 4, 2 }, { 132, 46, 5, 3 }, { -148, 2, 5, 3 }, { 176, 60, 6, 4 }, { -152, 140, 6, 4 }, { 140, 176, 6, 4 }, { 22, -20, 6, 3 }, { -84, -56, 5, 3 }, { 98, -50, 5, 3 } },
  stones = { { -243, -30, 9, 5, 3.6 }, { 243, -24, 9, 5, 3.6 }, { -244, 132, 8, 4, 3.4 }, { 243, 142, 9, 5, 3.6 }, { -20, 88, 4, 3, 1.7 }, { 20, 150, 5, 4, 1.8 }, { -80, 52, 4, 3, 1.6 }, { 88, 60, 5, 4, 1.8 }, { 146, 76, 5, 3, 1.7 }, { -240, -78, 12, 6, 3.4 }, { 240, -78, 12, 6, 3.4 }, { -246, 74, 9, 5, 3.2 }, { 246, 66, 9, 5, 3.2 }, { -244, 196, 9, 4, 2.8 }, { 244, 210, 9, 4, 2.8 },
    { -26, -52, 4, 3, 1.6 }, { -66, -30, 4, 3, 1.6 }, { 66, -104, 8, 4, 2.2 } },
  sticks = { { -196, -98, 20, 26, 1.6 }, { 78, -100, -16, 24, 1.5 }, { -34, 134, 35, 15, 1.0 }, { 146, 196, -28, 20, 1.3 }, { -120, 204, 14, 22, 1.4 }, { 212, -92, 40, 18, 1.2 }, { -204, 96, 64, 14, 0.9 }, { 44, 146, 150, 12, 0.8 } },
  stakes = { { -38, -62, 9 }, { -70, -72, 9 }, { 18, 148, 9 } },
}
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
    paint = PAINT,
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
    { id = "d0", piece = "original2.pier", x = -60, y = 1.25, z = -104, f = 180 }, -- mo1: y 0 dropped it to the sea bed and the deck lay under water (1.25 = where Saltwind's stands)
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
