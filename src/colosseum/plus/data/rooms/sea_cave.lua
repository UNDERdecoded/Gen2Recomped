-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): the sea route's islet cave (Gull Rock): a ROCK SMASH puzzle and items.
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
return {
  kind = "room",
  id = "plus:sea_cave",
  base = "M1_houseA_1F",
  title = "GULL ROCK CAVE",
  entries = { { 0, 0, 205, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave",
    x0 = -180,
    z0 = -240,
    x1 = 180,
    z1 = 240,
    wallH = 60,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
    },
    walls = { { -40, -60, 40, 160 }, { -180, -150, -80, -136 }, { 80, -150, 180, -136 }, { -180, 180, -110, 240 }, { 110, 180, 180, 240 },
      { -180, -140, -160, -118 }, { -180, 0, -166, 24 }, { 164, -80, 180, -50 }, { 162, 110, 180, 140 } }, -- polishE2 (shape standard 23): rock buttresses out of the straight side walls
    -- polish1 (a bare sand box with flat walls before): sea-worn rock skins on every wall, scree, wet-sand / gravel /
    -- shingle patches, two tide pools (the disc's pool water), driftwood, barnacled rocks and kelp washed in
    polish = {
      faces = { inset = 4.5, peaks = 10, tint = { 196, 188, 182 } }, scree = { n = 3.2, r = 7, h = 6 },
      -- polish2: RELIEF (polish/PolishRelief) - an uneven rock floor, sand banks heaped against the walls, the tide
      -- pools sunk into it (their banks wet, the beds dark)
      relief = {
        seed = 81,
        noise = { amp = 1.6, scale = 40 },
        mounds = { { -150, -200, 30, 30, 7 }, { 150, -200, 30, 30, 7 }, { -150, 200, 26, 30, 6 }, { 150, 210, 24, 26, 6 }, { -60, 40, 20, 16, 3.5 }, { 80, 150, 20, 16, 3.5 }, { 0, -170, 30, 16, 4 } },
        shore = { { water = "tide_pool_w", band = 18, rise = 1.8, depth = 3.5, wav = 2, slope = 0.28, edge = 1, foam = false },  -- polish4: shallower, gentler banks (depth 6 /
                  { water = "tide_pool_e", band = 16, rise = 1.8, depth = 3, wav = 2, slope = 0.28, edge = 1, foam = false } },   -- slope 0.6 showed as a slab's wall through the water;
                  -- rise 0.4 under the 1.3 u lip left a raised ring round each pool: the land now slopes DOWN to the water)
      },
      patches = {
        { x = -120, z = 40, r = 40, s = "wet", tint = { 150, 146, 140 } }, { x = 124, z = 96, r = 34, s = "wet", tint = { 150, 146, 140 } },
        { x = -130, z = -190, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = 130, z = -190, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = 0, z = -110, r = 36, s = "gravel", tint = { 200, 184, 166 } },
        { x = -100, z = 150, r = 26, s = "gravel", tint = { 200, 184, 166 } }, { x = 90, z = -40, r = 28, s = "wet", tint = { 170, 166, 160 } },
        { x = -90, z = -60, r = 24, s = "wet", tint = { 170, 166, 160 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      -- polish3: the cave's rock carried out past the wall tops (no void over the walls) and the wet sand running on past
      -- the mouth into the dark (polish/PolishHall)
      -- polish4: the tide pools drawn as real water sunk in their beds (polish/PolishSea: depth colour from the relief, clear
      -- over the shallows, foam at the waterline, in the cave's own dim light) - the flat water discs read as raised
      -- slabs over the sunk pools
      sea = { water = { "tide_pool_w", "tide_pool_e" }, level = 0.5, bed = 8, depthK = 10,
        light = { sky = { 0.30, 0.36, 0.38 }, low = { 0.20, 0.23, 0.25 }, amb = { 0.40, 0.44, 0.46 }, sun = { 0.25, 0.9, 0.35, 0.50, 0.55, 0.58 }, fog = { 700, 1600, 0.12, 0.11, 0.10 } } },
      hall = {
        rim = { w = 120, s = "rock", face = "wall", tint = { 150, 140, 132 } },
        apron = { depth = 140, s = "wet", tint = { 170, 164, 156 } },
      },
    },
    terrain = {
      surfaces = {
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        wet = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 30 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 },
      },
      lumps = {
        { x = -150, z = 18, r = 6, h = 3, s = "rock" }, { x = -96, z = 66, r = 5, h = 3, s = "rock" }, { x = 142, z = 112, r = 5, h = 3, s = "rock" },
        { x = 60, z = 0, r = 9, h = 6, s = "rock" }, { x = -60, z = -100, r = 8, h = 5, s = "rock" }, { x = 150, z = -40, r = 10, h = 6, s = "rock" },
      },
    },
  },
  -- polish1: the cave's dressing (pieces by reference, square to the camera, clear of the walks / cracks / boxes)
  props = {
    { id = "sea_cave_box1", piece = "outskirt.crate_weathered_b", x = -130, y = 0, z = -200, f = 0 },
    { id = "sea_cave_box2", piece = "outskirt.crate_weathered_b", x = 130, y = 0, z = -200, f = 0 }, -- polish1: square (was f 20)
    { id = "sc_boulder_w", piece = "desert.boulder_d", x = -166, y = 0, z = 120, f = 0 },
    { id = "sc_boulder_e", piece = "desert.boulder_g", x = 166, y = 0, z = 20, f = 0 },
    { id = "sc_cluster", piece = "desert.rock_cluster", x = 150, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "sc_barnacle_a", piece = "original3.barnacle_rock", x = -60, y = 0, z = 120, f = 0 },
    { id = "sc_barnacle_b", piece = "original3.barnacle_rock", x = 70, y = 0, z = 140, f = 0, scale = 0.8 },
    { id = "sc_coral", piece = "original.coral_rock", x = -150, y = 0, z = -90, f = 0 },
    { id = "sc_kelp_a", piece = "original.seaweed", x = -100, y = 0, z = 24, f = 0, coll = "none" },
    { id = "sc_kelp_b", piece = "original.seaweed", x = 108, y = 0, z = 110, f = 0, coll = "none", scale = 0.8 },
    { id = "sc_plank", piece = "relic_forest.plank_mossy", x = 100, y = 0, z = -60, f = 0, coll = "none" },
    { id = "sc_log", piece = "original3.fallen_log", x = -110, y = 0, z = -100, f = 0 },
    { id = "sc_lantern", piece = "lights.barrel_lantern", x = -150, y = 0, z = -200, f = 0 },
    -- polish3: what the sea washed in (the cave read flat and sparse): a sunken ship's bow in the west bay, a stove-in
    -- rowboat, barnacled rocks and coral along the walls, kelp, a buoy and rope from the wreck, boulders in the corners
    { id = "sc_bow", piece = "original3.ship_bow", x = -158, y = -2, z = -40, f = 0, scale = 0.7 },
    { id = "sc_rowboat", piece = "original2.rowboat", x = 150, y = 0, z = 64, f = 0, scale = 0.9, coll = "none" },
    { id = "sc_barnacle_c", piece = "original3.barnacle_rock", x = 164, y = 0, z = -170, f = 0, scale = 1.2 },
    { id = "sc_barnacle_d", piece = "original3.barnacle_rock", x = -164, y = 0, z = 70, f = 0 },
    { id = "sc_barnacle_e", piece = "original3.barnacle_rock", x = 56, y = 0, z = -150, f = 0, scale = 0.7 },
    { id = "sc_coral_b", piece = "original.coral_rock", x = 160, y = 0, z = -110, f = 0, scale = 0.8 },
    { id = "sc_coral_c", piece = "original.coral_rock", x = -46, y = 0, z = 186, f = 0, scale = 0.6 },
    { id = "sc_kelp_c", piece = "original3.kelp_tall", x = -140, y = 0, z = 40, f = 0, coll = "none", scale = 0.5 },
    { id = "sc_kelp_d", piece = "original3.kelp_tall", x = 118, y = 0, z = 96, f = 0, coll = "none", scale = 0.4 },
    { id = "sc_kelp_e", piece = "original.seaweed", x = 52, y = 0, z = 176, f = 0, coll = "none", scale = 0.7 },
    { id = "sc_buoy", piece = "original2.buoy", x = -168, y = 0, z = 150, f = 0, coll = "none", scale = 0.8 },
    { id = "sc_rope", piece = "original2.rope_coil", x = -146, y = 0, z = -160, f = 0, coll = "none" },
    { id = "sc_rocks_n", piece = "desert.rock_pair_low", x = 0, y = 0, z = -224, f = 0 },
    { id = "sc_boulder_n", piece = "desert.boulder_c", x = -168, y = 0, z = -228, f = 0, scale = 0.8 },
    { id = "sc_boulder_s", piece = "desert.boulder_e", x = 170, y = 0, z = 170, f = 0, scale = 0.7 },
  },
  -- polish3: daylight falling in at the mouth, the tide pools' shimmer, low sea mist over the wet sand, glints on the pools
  look = {
    glows = {
      { 0, 30, 214, 70, c = { 1.0, 0.95, 0.85 }, a = 0.22 },
      { -126, 6, 44, 26, c = { 0.5, 0.9, 1.0 }, pulse = 1.6, a = 0.3 }, { 128, 6, 100, 20, c = { 0.5, 0.9, 1.0 }, pulse = 1.9, a = 0.3 },
      { -150, 22, -200, 12, c = { 1.0, 0.7, 0.35 }, pulse = 8, a = 0.45 },
    },
    mist = { { -110, 60, 40, y = 2 }, { 120, 110, 36, y = 2 }, { 0, -150, 44, y = 2 } },
    sparkle = 3,
  },
  doors = { { id = "cave_out", x = 0, y = 0, z = 262, r = 10, to = { room = "plus:sea_s1", entry = 5 } } },
  zones = { { id = "sea_cave_wild", x = 0, y = 0, z = 0, w = 170, d = 230, h = 40, table = "roads2.sea_cave", rate = 0.1 } },
  obstacles = {
    { id = "gull_crack_w", kind = "crack", x = -130, y = 0, z = -110, f = 0 },
    { id = "gull_crack_e", kind = "crack", x = 130, y = 0, z = -110, f = 0 },
    { id = "tide_pool_w", kind = "water", x = -126, y = 0, z = 44, r = 20 }, -- polish1: tide pools (water blocks unless surfing)
    { id = "tide_pool_e", kind = "water", x = 128, y = 0, z = 100, r = 15 }, -- polish1
  },
  finds = {
    { id = "sea_cave_f1", x = -130, z = -152, --[[ polishE: was inside its crate (z -200) ]] item = 24, n = 2 },
    { id = "sea_cave_f2", x = 130, z = -152, --[[ polishE: was inside its crate (z -200) ]] item = 63, n = 1 },
    { id = "sea_cave_f3", x = 0, z = 200, item = 22, n = 3, hidden = true },
  },
  npcs = {  },
}
