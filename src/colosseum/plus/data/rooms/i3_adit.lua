-- COLOSSEUM+ LEGENDS round 7 room "plus:i3_adit": THE RUSTGATE MINE, room 1 of 7 (5 built) - THE ADIT (chapter I3
-- "Rustgate", COLOSSEUM_PLUS.md 3.4 I3 / 9 #5 "Pyrite cave, Under tunnels, lab; new track"). In from the LAMP HOUSE at
-- the mine head in Pyrite's south canyon (overlays/M2_out_i3.lua). A NEW layout (hm/HmGround "hall"), ASSEMBLED BY
-- REFERENCE in Pyrite's own red cliff rock and packed dirt (sub-textures of the town's outdoor sheet M2_out, as gym 1's
-- quarry pit), the Under's plank timber for the mine's timber sets, the police station's rusty rail strip and the Under
-- subway's sleepers for the track; Pyrite's lamps, crates and barrels. Original: the layout.
--   * the LAMP ROOM (south): the old lamp racks (lockers), the miners' bench, the tally board; GRAVEL's SNAGEM LOOKOUT;
--   * the DRIFT north between rock masses, timbered, the track running up it; a bright seam in the west mass's face (SQ19;
--     round 7 play: first placed inside the rock, moved to the face);
--   * the CAVE-IN across the drift (TYPE PUZZLE: ROCK - the ORRE RANGERS' loan GEODUDE otherwise) -> the HAULAGE SHAFT.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }   -- Pyrite's red cliff rock
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }   -- Pyrite's packed dirt
local CONC = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }     -- worn concrete
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }  -- the rusty rail strip
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }  -- the Under's plank timber
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }    -- riveted iron
local ASKED = { flag = "i3.asked" }
return {
  kind = "room",
  id = "plus:i3_adit",
  base = "M2_houseA_1F",
  title = "RUSTGATE ADIT",
  -- 1 = in from the lamp house (south doorway); 2 = back from the haulage shaft (the drift's north end)
  entries = { { 0, 0, 186, 180 }, { 0, 0, -214, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -250, x1 = 150, z1 = 210,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    walls = {
      -- the DRIFT: rock masses either side of the timbered way north (the seam in the west mass's face)
      { -150, -250, -46, -110, 28 }, { 46, -250, 150, -110, 28 },
      { -150, -110, -96, -30, 28 },
      -- the lamp room's rock corners
      { -150, 172, -122, 210, 40 }, { 122, 172, 150, 210, 40 },
    },
    plates = { { -40, 120, 40, 176, 0.6 } },          -- the lamp room's concrete apron by the door
    clear = { 0.05, 0.035, 0.025 },
    light = { amb = { 0.4, 0.34, 0.3 }, inf = { { 0.25, 0.85, 0.45, 0.7, 0.58, 0.44 } },
      pts = { { 0, 40, 150, 0.95, 0.62, 0.3 }, { -100, 30, 60, 0.85, 0.55, 0.26 }, { 90, 30, 40, 0.85, 0.55, 0.26 }, { 0, 30, -120, 0.8, 0.5, 0.24 }, { -120, 24, -70, 0.7, 0.5, 0.3 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = {
        { x = -140, z = 150, r = 12, h = 26, n = 7 }, { x = 140, z = 130, r = 12, h = 24, n = 7 },
        { x = -140, z = 20, r = 12, h = 22, n = 6 }, { x = 140, z = -40, r = 12, h = 24, n = 7 },
        { x = -120, y = 28, z = -200, r = 16, h = 36, n = 8 }, { x = 110, y = 28, z = -200, r = 16, h = 36, n = 8 },
        { x = -122, y = 28, z = -80, r = 12, h = 20, n = 6 },
      },
    },
    polish = {
      doorways = { { x = 0, z = -250, f = 0, kind = "mine", w = 28, h = 32, depth = 12, s = "rock", s2 = "wood" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = { inset = 5, peaks = 22, tint = { 210, 186, 168 } },
      scree = { n = 1.3, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = {
        { x = -60, z = 140, r = 26, s = "conc", tint = { 200, 190, 176 } }, { x = 60, z = 60, r = 30, s = "gravel", tint = { 170, 150, 130 } },
        { x = -20, z = -40, r = 28, s = "gravel", tint = { 150, 128, 108 } }, { x = 20, z = -190, r = 24, s = "gravel", tint = { 140, 118, 100 } },
      },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        -- the mine's TIMBER SETS: posts round the walls with a cap beam, and sets across the drift
        pilasters = { every = 56, w = 7, d = 10, s = "wood", to = 70, cap = { h = 5, d = 3, s = "wood" } },
        ledges = { { y = 70, h = 5, d = 12, s = "wood" } },
        posts = {
          { x = -42, z = -60, w = 6, h = 46, s = "wood" }, { x = 42, z = -60, w = 6, h = 46, s = "wood" },
          { x = -42, z = -120, w = 6, h = 46, s = "wood" }, { x = 42, z = -120, w = 6, h = 46, s = "wood" },
          { x = -42, z = -200, w = 6, h = 46, s = "wood" }, { x = 42, z = -200, w = 6, h = 46, s = "wood" },
        },
        beams = {
          { -46, -60, 46, -60, 46, 6, 5, s = "wood" }, { -46, -120, 46, -120, 46, 6, 5, s = "wood" }, { -46, -200, 46, -200, 46, 6, 5, s = "wood" },
        },
        floor = {
          -- the TRACK up the drift: the rusty rail strip as two rails on a plank bed
          inlays = { { -10, -244, 10, 110, s = "wood", tint = { 150, 120, 96 } } },
          grates = { { -6, -244, -4, 110, s = "rail", tint = { 170, 150, 140 } }, { 4, -244, 6, 110, s = "rail", tint = { 170, 150, 140 } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 120, s = "rock", face = "rock", tint = { 180, 150, 130 } },
        apron = { depth = 160, s = "floor", tint = { 170, 150, 130 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 27, -9, 15, 12, 59, kind = "pebbles", c = { 60, 40, 26 }, a = 0.29 },
      { -76, -226, 12, 8, 100, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 33, -218, 15, 11, 251, kind = "pebbles", c = { 60, 40, 26 }, a = 0.41 },
      { 54, 151, 13, 12, 318, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { -52, 44, 16, 12, 15, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { 80, 135, 9, 9, 35, kind = "pebbles", c = { 60, 40, 26 }, a = 0.42 },
      { 96, 153, 11, 10, 32, kind = "pebbles", c = { 60, 40, 26 }, a = 0.39 },
      { 4, -162, 12, 9, 346, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { 11, -141, 18, 15, 308, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { -116, -215, 14, 14, 177, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 7, -108, 14, 12, 38, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { 4, -148, 9, 7, 166, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 56, 149, 8, 7, 186, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { 80, 115, 12, 7, 203, kind = "blot", c = { 60, 40, 26 }, a = 0.37 },
      { -47, 57, 15, 13, 9, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { -19, 53, 11, 8, 25, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 92, -111, 10, 7, 88, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 16, -101, 16, 10, 170, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { 25, -227, 16, 11, 64, kind = "blot", c = { 60, 40, 26 }, a = 0.42 },
      { 13, 169, 10, 7, 270, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -79, -45, 13, 10, 32, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { -83, 42, 14, 13, 220, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { 22, 176, 18, 11, 211, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { -113, -224, 9, 5, 160, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { 52, -85, 14, 10, 232, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 106, -55, 18, 14, 340, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { -127, 109, 18, 15, 181, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 114, 185, 17, 15, 87, kind = "blot", c = { 60, 40, 26 }, a = 0.42 },
      { -63, -212, 8, 6, 100, kind = "blot", c = { 60, 40, 26 }, a = 0.37 },
      { 43, 55, 12, 8, 344, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 120, -164, 17, 17, 43, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 49, -134, 8, 6, 175, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -35, -42, 10, 7, 239, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { -20, -195, 9, 6, 270, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { 46, 184, 10, 8, 267, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { -1, -167, 15, 13, 75, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -129, 49, 15, 11, 252, kind = "pebbles", c = { 60, 40, 26 }, a = 0.39 },
      { 97, -49, 13, 11, 5, kind = "blot", c = { 60, 40, 26 }, a = 0.34 } },
    pools = { { -36, 194, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 36, 194, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -100, 64, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 92, 40, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -44, -116, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 150, 34, c = { 0.95, 0.62, 0.30 }, a = 0.22 }, { -100, 60, 34, c = { 0.85, 0.55, 0.26 }, a = 0.22 }, { 90, 40, 34, c = { 0.85, 0.55, 0.26 }, a = 0.22 }, { 0, -120, 34, c = { 0.80, 0.50, 0.24 }, a = 0.22 }, { -120, -70, 34, c = { 0.70, 0.50, 0.30 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -250, x1 = 150, z1 = 210, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    flags = { { -100, 28, 60, w = 12, h = 5, f = 80, c = { 210, 170, 30 }, c2 = { 30, 30, 30 }, wind = 0.5 }, { 92, 28, 36, w = 12, h = 5, f = 80, c = { 210, 170, 30 }, c2 = { 30, 30, 30 }, wind = 0.5 } }, -- l11gen: cloth in the wind
    glows = {
      { -100, 30, 60, 10, c = { 1.0, 0.7, 0.35 }, a = 0.4, pulse = 7 }, { 90, 30, 40, 10, c = { 1.0, 0.7, 0.35 }, a = 0.4, pulse = 8 },
      { 0, 34, -120, 10, c = { 1.0, 0.68, 0.32 }, a = 0.4, pulse = 6 }, { -98, 20, -70, 7, c = { 1.0, 0.9, 0.55 }, a = 0.45, pulse = 3 }, -- the bright seam
    },
    mist = { { 0, -170, 40, y = 3, c = { 0.55, 0.45, 0.38 }, a = 0.14 } },
  },
  obstacles = {
    -- the CAVE-IN across the drift (TYPE PUZZLE: ROCK; the loan GEODUDE otherwise)
    { id = "rubble", kind = "type", thing = "rubble", x = 0, y = 0, z = -158, f = 0, w = 92, d = 18, h = 30, flag = "i3.rubble",
      look = "i3.rubble_look", hint = "i3.rubble_hint", solvedLine = "i3.rubble_solved", doneLook = "i3.rubble_done", when = ASKED },
    { id = "adit_sign", kind = "sign", x = 52, y = 0, z = 150, f = 0, look = "i3.adit_sign", piece = "original3.village_sign" },
  },
  legendSkins = { { id = "rubble", piece = "desert.rock_blocks", scale = 0.7, unsolved = true } },
  npcs = {
    { id = "i3_lookout", char = 108, x = 60, y = 0, z = 70, f = 270, trainer = "i3.lookout", sight = 60, name = "i3.lookout_name" },
  },
  triggers = {
    { id = "i3_adit_in", x = 0, y = 0, z = 160, w = 40, d = 16, script = "i3.adit" },
    { id = "i3_aid_adit", x = 90, y = 0, z = 126, w = 12, d = 8, script = "i3.first_aid" },        -- the first-aid box by the bench
    { id = "sq19_s1", x = -84, y = 0, z = -70, w = 10, d = 16, script = "sq19.s1", when = { flag = "sq19.asked" } },
  },
  zones = { { id = "i3_adit_wild", x = 0, y = 0, z = -60, w = 90, d = 90, h = 30, table = "dex_areas.rustgate_floor", rate = 0.03 } },
  props = {
    { id = "l11_1", piece = "outskirt.wagon_wheel", x = -28, y = 0, z = -49, f = 102, scale = 0.77 }, -- l11gen
    { id = "l11_2", piece = "desert.stone_c", x = -30, y = 0, z = -38, f = 306, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "desert.stone_c", x = 79, y = 0, z = -48, f = 52, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = 87, y = 0, z = -48, f = 131, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "pyrite.barrel_lying", x = -99, y = 0, z = 9, f = 231, scale = 0.89 }, -- l11gen
    { id = "l11_6", piece = "pyrite.barrel", x = -3, y = 0, z = -11, f = 144, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_7", piece = "pyrite.barrel", x = 60, y = 0, z = 4, f = 298, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_8", piece = "pyrite.barrel", x = 63, y = 0, z = -2, f = 77, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "desert.stone_a", x = -66, y = 0, z = 59, f = 159, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_10", piece = "under.metal_box", x = -75, y = 0, z = 56, f = 207, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_11", piece = "desert.stone_a", x = -1, y = 0, z = 43, f = 302, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_12", piece = "pyrite.barrel", x = -8, y = 0, z = 42, f = 73, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_13", piece = "pyrite.barrel_lying", x = -42, y = 0, z = 81, f = 21, scale = 0.87 }, -- l11gen
    { id = "l11_14", piece = "under.metal_box", x = -32, y = 0, z = 82, f = 126, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_15", piece = "pyrite.barrel_group", x = -121, y = 0, z = 15, f = 35, scale = 0.86 }, -- l11gen
    { id = "l11_16", piece = "pyrite.barrel_lying", x = -131, y = 0, z = 8, f = 9, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_17", piece = "outskirt.wagon_wheel", x = -137, y = 0, z = 15, f = 187, scale = 0.88 }, -- l11gen
    { id = "l11_18", piece = "pyrite.barrel_lying", x = -128, y = 0, z = 26, f = 308, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_19", piece = "desert.rock_shards", x = -134, y = 0, z = 133, f = 226, scale = 0.77 }, -- l11gen
    { id = "l11_20", piece = "pyrite.crate_stack_a", x = 137, y = 0, z = -87, f = 159, scale = 0.90 }, -- l11gen
    { id = "l11_21", piece = "under.metal_box", x = 128, y = 0, z = -104, f = 227, scale = 1.01 }, -- l11gen
    { id = "l11_22", piece = "under.metal_box", x = 117, y = 0, z = -89, f = 354, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_23", piece = "pyrite.crate_stack_a", x = 125, y = 0, z = -38, f = 343, scale = 0.90 }, -- l11gen
    { id = "l11_24", piece = "desert.stone_a", x = 108, y = 0, z = -31, f = 327, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_25", piece = "pyrite.crate_pair", x = 131, y = 0, z = 48, f = 120, scale = 0.60 }, -- l11gen -- polishB: (was the pale Outskirt crate)
    { id = "l11_26", piece = "under.metal_box", x = 107, y = 0, z = 58, f = 316, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_27", piece = "desert.stone_a", x = -102, y = 0, z = 183, f = 29, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_28", piece = "desert.stone_c", x = -52, y = 0, z = 186, f = 233, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_29", piece = "under.metal_box", x = 65, y = 0, z = 187, f = 94, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_30", piece = "desert.stone_c", x = 103, y = 0, z = 193, f = 221, scale = 1.10, solid = false }, -- l11gen
    -- the lamp room: lamp racks (lockers), the miners' bench, the tally board, crates and barrels, lanterns
    { id = "racks_w", piece = "pyrite.crate_stack_b", x = -112, y = 0, z = 150, f = 90 },
    { id = "racks_w2", piece = "under.crate_stack", x = -112, y = 0, z = 116, f = 90 },
    { id = "bench", piece = "original3.workbench", x = 100, y = 0, z = 150, f = 270 },
    { id = "aid_box", piece = "pyrite.crate_pair", x = 112, y = 0, z = 124, f = 270, scale = 0.5 },
    { id = "tally", piece = "signage.chalkboard", x = -60, y = 0, z = 200, f = 0, solid = false },
    { id = "crates_e", piece = "pyrite.crate_stack_a", x = 120, y = 0, z = 96, f = 270 },
    { id = "barrels_w", piece = "pyrite.barrel_group", x = -120, y = 0, z = 90, f = 90, solid = false },
    { id = "lamp_s1", piece = "lights.barrel_lantern", x = -36, y = 0, z = 190, f = 0, solid = false },
    { id = "lamp_s2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 190, f = 0, solid = false },
    { id = "lamp_w", piece = "original3.lantern_post", x = -100, y = 0, z = 60, f = 90, solid = false },
    { id = "lamp_e", piece = "original3.lantern_post", x = 92, y = 0, z = 36, f = 270, solid = false },
    { id = "lamp_d", piece = "lights.wall_sconce", x = -44, y = 34, z = -120, f = 90, solid = false },
    -- the drift: an old cart wheel and crate, a lying barrel, pipe for the old air line, the drift's dark end
    { id = "cartwheel", piece = "pyrite.crates_barrel", x = 120, y = 0, z = 10, f = 270, scale = 0.8 }, -- polishB: Outskirt's pale crate read as a bare white cube in the mine's light: Pyrite's crates
    { id = "barrel_d", piece = "pyrite.barrel_lying", x = -36, y = 0, z = -80, f = 0, solid = false },
    { id = "air_line", piece = "pyrite.pipe_l", x = 44, y = 30, z = -90, f = 270, solid = false, scale = 2.2 },
    { id = "spoil", piece = "desert.rock_shards", x = -70, y = 0, z = -10, f = 0, solid = false, scale = 0.5 },
    { id = "seam_rock", piece = "desert.boulder_b", x = -102, y = 0, z = -74, f = 0, scale = 0.5 },
  },
  doors = {
    { id = "to_pyrite", x = 0, y = 0, z = 232, r = 10, to = { room = "M2_out", entry = 1, at = { 20, 238, 90 } } }, -- legends r8: out of the ADIT MOUTH (the lamp house has no door now)
    { id = "to_haulage", x = 0, y = 0, z = -238, r = 10, to = { room = "plus:i3_haulage", entry = 1 }, when = { flag = "i3.rubble" } },
  },
}
