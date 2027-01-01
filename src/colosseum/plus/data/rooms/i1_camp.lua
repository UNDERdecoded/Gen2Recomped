-- COLOSSEUM+ LEGENDS round 8 room "plus:i1_camp": DACE's CAMP in the dunes beyond the Phenac outskirts trail
-- (COLOSSEUM_PLUS.md 9 #3 "1 + camp", chapter I1 "Dust Trail"). A NEW outdoor basin (hm/HmGround `canyon`) ASSEMBLED IN
-- THE ORRE LOOK BY REFERENCE: Phenac's desert sand as dunes (polish/PolishRelief), Pyrite's cliff rock tinted to sandstone
-- for the basin's walls, the disc's desert rock / outskirt crates / drums / fence / Cipher lab crates and truck pieces, the
-- library's camp tents and campfire. Original: the layout.
--   * the camp in the basin's middle: two tents, the campfire, DACE's loot (crates, drums, the SQ09 sack), the Cipher
--     truck parked against the east wall; a CIPHER LOOKOUT on the way in (sight);
--   * DACE by the fire (Shadow HOUNDOUR + Shadow TRAPINCH, the roster's I1 rows) - beaten, he runs off into the dunes;
--   * CORRA's EGG CRATE (one egg left in it; the main quest), the drag marks of the second egg running west to an
--     ANTLION PIT (SQ11 "Second Egg": TYPE PUZZLE GROUND digs it out; the loan SANDSHREW otherwise).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local ASKED = { flag = "i1.asked" }
local NOT_BEATEN = { flag = "i1.beat_dace", is = false }
return {
  kind = "room",
  id = "plus:i1_camp",
  base = "M1_houseA_1F",
  title = "DACE'S CAMP",
  entries = { { 0, 0, 70, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -260, x1 = 200, z1 = 300,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    blocks = { { -200, 124, 200, 300 } },                -- (behind the camera: the dune gap from the trail)
    walls = {
      { -200, -260, 200, -236, 50 },                      -- the basin's north wall
      { -200, 86, -40, 104, 30 }, { 40, 86, 200, 104, 30 },   -- the dune shoulders either side of the way in
    },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 1, peaks = 4, tint = { 214, 184, 150 } }, -- legends r10: a thin skin behind the cliff models (the old 5 u skin stood in front of their tops); the low shelves keep it scree = { n = 5, r = 8, h = 6 },
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 110 }, { 8, 60 }, { -8, 10 }, { 0, -40 } }, w = 20, lift = 1.0, tint = { 214, 190, 156 } },
        -- the second egg's drag groove from the crate to the pit
        { pts = { { 44, -150 }, { -10, -158 }, { -60, -150 }, { -104, -150 } }, w = 7, lift = 1.0, tint = { 176, 146, 112 } },
        -- the camp's trodden ground round the fire
        { pts = { { -60, -110 }, { 0, -96 }, { 70, -110 }, { 60, -170 }, { 0, -176 }, { -60, -110 } }, w = 30, lift = 1.0, tint = { 216, 194, 162 } },
      },
      relief = { seed = 37, noise = { amp = 1.8, scale = 44 }, trails = 1.2,
        mounds = { { -150, 50, 40, 26, 16, 20 }, { 150, 50, 36, 26, 14, -10 }, { -160, -190, 34, 26, 14, 0 }, { 166, -40, 28, 40, 12, 0 },
          { 100, 20, 24, 14, 6, 30 }, { -110, 10, 22, 16, 6, -20 }, { 150, -200, 26, 20, 10, 0 } },
        ridges = { { pts = { { -190, -60 }, { -170, 20 }, { -186, 90 } }, w = 20, h = 10 } },
        flat = { { 0, 70, 24 }, { 55, 66, 12 }, { -34, 66, 10 }, { 0, -120, 70 }, { -120, -150, 26 }, { 50, -150, 20 }, { 60, -96, 16 }, { -44, 0, 16 }, { 130, -150, 30 } },
        shade = { k = 0.3 } } },
    clear = { 0.8, 0.66, 0.48 },
    light = { amb = { 0.6, 0.54, 0.46 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.88, 0.72 } },
      pts = { { 0, 14, -120, 1.0, 0.6, 0.28 } } },        -- the campfire
    terrain = {
      surfaces = { rock = ROCK, sand = SAND, dirt = DIRT },
      cliffs = { surface = "rock" },
      lumps = { { x = -190, z = 30, r = 16, h = 10 }, { x = 190, z = 0, r = 16, h = 10 } },
    },
  },
  fx = { haze = { 0.96, 0.84, 0.66, 0.06 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -155, -198, 19, 18, 2, kind = "cracks", c = { 120, 86, 52 }, a = 0.29 },
      { 13, 20, 11, 11, 229, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { -29, 22, 9, 8, 184, kind = "pebbles", c = { 120, 86, 52 }, a = 0.57 },
      { 83, -16, 19, 11, 8, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { 141, -227, 14, 12, 241, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { 10, 177, 26, 17, 236, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { 101, -159, 10, 6, 147, kind = "cracks", c = { 120, 86, 52 }, a = 0.24 },
      { 124, 59, 17, 12, 72, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { -88, 48, 13, 12, 121, kind = "blot", c = { 120, 86, 52 }, a = 0.50 },
      { 84, -59, 27, 17, 346, kind = "cracks", c = { 120, 86, 52 }, a = 0.29 },
      { -57, -91, 8, 6, 116, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { 29, -163, 21, 19, 149, kind = "blot", c = { 120, 86, 52 }, a = 0.64 },
      { -153, -214, 14, 10, 32, kind = "cracks", c = { 120, 86, 52 }, a = 0.30 },
      { 29, -221, 26, 25, 206, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { -69, -230, 14, 11, 205, kind = "pebbles", c = { 120, 86, 52 }, a = 0.64 },
      { 112, -240, 20, 19, 218, kind = "blot", c = { 120, 86, 52 }, a = 0.67 },
      { 55, -194, 17, 13, 89, kind = "blot", c = { 120, 86, 52 }, a = 0.50 },
      { -81, -203, 22, 20, 263, kind = "cracks", c = { 120, 86, 52 }, a = 0.22 },
      { 150, 153, 14, 13, 354, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { -8, 38, 22, 20, 249, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { -47, 0, 18, 12, 40, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { -36, 110, 12, 12, 33, kind = "pebbles", c = { 120, 86, 52 }, a = 0.58 },
      { 127, 16, 13, 13, 301, kind = "blot", c = { 120, 86, 52 }, a = 0.55 },
      { 156, 255, 29, 21, 149, kind = "cracks", c = { 120, 86, 52 }, a = 0.21 },
      { -8, 126, 22, 14, 167, kind = "blot", c = { 120, 86, 52 }, a = 0.70 },
      { -23, -104, 13, 12, 108, kind = "pebbles", c = { 120, 86, 52 }, a = 0.61 },
      { -45, -49, 17, 11, 322, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { 110, -8, 14, 9, 232, kind = "pebbles", c = { 120, 86, 52 }, a = 0.68 },
      { 61, -39, 26, 24, 173, kind = "blot", c = { 120, 86, 52 }, a = 0.70 },
      { 147, -13, 25, 20, 173, kind = "cracks", c = { 120, 86, 52 }, a = 0.23 },
      { 43, -55, 29, 18, 54, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { -136, 104, 12, 10, 177, kind = "pebbles", c = { 120, 86, 52 }, a = 0.53 },
      { -156, -40, 13, 10, 305, kind = "pebbles", c = { 120, 86, 52 }, a = 0.52 },
      { -96, 1, 16, 16, 150, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { 78, -135, 23, 20, 67, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { -147, 279, 13, 10, 263, kind = "cracks", c = { 120, 86, 52 }, a = 0.24 },
      { -63, 241, 12, 9, 224, kind = "blot", c = { 120, 86, 52 }, a = 0.50 },
      { 50, 123, 13, 9, 177, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { 8, -205, 14, 9, 51, kind = "pebbles", c = { 120, 86, 52 }, a = 0.50 },
      { -48, 65, 22, 21, 123, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -132, 24, 16, 10, 2, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { 77, 60, 14, 9, 91, kind = "cracks", c = { 120, 86, 52 }, a = 0.29 },
      { 15, 169, 8, 7, 162, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { 71, -191, 23, 22, 244, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { 45, 273, 28, 25, 26, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { 169, 196, 11, 10, 196, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { 73, -37, 20, 12, 250, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { -55, 177, 19, 14, 179, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { 94, -209, 29, 29, 236, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { 13, 40, 10, 9, 337, kind = "pebbles", c = { 120, 86, 52 }, a = 0.61 },
      { -119, -23, 23, 17, 174, kind = "blot", c = { 120, 86, 52 }, a = 0.57 },
      { 88, -100, 10, 10, 357, kind = "pebbles", c = { 120, 86, 52 }, a = 0.54 },
      { -133, -90, 20, 13, 68, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { 4, 85, 9, 25, -171, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, 35, 9, 26, 162, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -4, -15, 9, 25, -171, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -30, -103, 14, 31, -77, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 35, -103, 14, 36, -101, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 65, -140, 14, 30, 171, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 30, -173, 14, 30, 96, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -30, -143, 14, 45, 42, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 0, -116, 26, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { 40, -36, 26, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { -24, -96, 26, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { 34, -146, 26, c = { 1.0, 0.8, 0.5 }, a = 0.16 }, { 0, -120, 34, c = { 1.00, 0.60, 0.28 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    birds = { { -78, -104, 130, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { -63, 60, 160, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -260, x1 = 200, z1 = 300, h = 34, c = { 1.0, 0.9, 0.72 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    flags = { { -50, 34, -170, w = 12, h = 6, f = 110, c = { 170, 46, 40 }, c2 = { 220, 200, 160 }, wind = 1.2 }, { 60, 34, -190, w = 12, h = 6, f = 430, c = { 170, 46, 40 }, c2 = { 220, 200, 160 }, wind = 1.2 }, { -96, 34, -100, w = 12, h = 6, f = 160, c = { 170, 46, 40 }, c2 = { 220, 200, 160 }, wind = 1.2 } }, -- l11gen: cloth in the wind
    -- the campfire's glow and smoke, dust over the basin
    glows = { { 0, 8, -120, 14, c = { 1.0, 0.6, 0.25 }, a = 0.45, pulse = 6 } },
    mist = { { 0, -120, 10, c = { 0.5, 0.48, 0.46 }, a = 0.3, rise = 10, top = 60 }, { -100, 60, 60, c = { 0.92, 0.8, 0.62 }, a = 0.1 } },
    grade = { 1.0, 0.84, 0.64, 0.05, vignette = 0.25 },
  },
  obstacles = {
    -- SQ11: the ANTLION PIT where the second egg rolled (TYPE PUZZLE: GROUND digs it out)
    { id = "pit", kind = "type", thing = "sand_mound", x = -120, y = 0, z = -150, f = 0, w = 30, d = 24, h = 14, flag = "sq11.dug",
      solvedScript = "sq11.egg", left = "sq11.done", item = 109, n = 1, look = "sq11.pit_look", hint = "sq11.pit_hint", solvedLine = "sq11.pit_solved", doneLook = "sq11.pit_done" }, -- (no `when`: obstacles are built on entry - round 8 play: shown only after the crate, it was missing until the room was re-entered)
    { id = "camp_sign", kind = "sign", x = -34, y = 0, z = 66, f = 0, look = "i1.camp_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "i1_lookout", char = 30, x = -44, y = 0, z = 0, f = 90, trainer = "i1.lookout", sight = 60, name = "i1.peon_name", when = NOT_BEATEN },
    { id = "i1_dace", char = 30, x = 0, y = 0, z = -96, f = 0, talk = "i1.talk_dace", name = "i1.dace_name", when = NOT_BEATEN },
  },
  triggers = {
    { id = "i1_aid_camp", x = 50, y = 0, z = 66, w = 10, d = 8, script = "i1.first_aid" },          -- the courier's supply crate at the camp's edge
    { id = "i1_camp_in", x = 0, y = 0, z = 58, w = 40, d = 14, script = "i1.camp" },
    -- DACE sees Wes come up to the fire
    { id = "i1_dace_stop", x = 0, y = 0, z = -60, w = 70, d = 10, script = "i1.talk_dace", when = { all = { ASKED, NOT_BEATEN } } },
    -- CORRA's egg crate (by the east tent), DACE's loot sack (SQ09), the egg in the dug-out pit (SQ11)
    { id = "i1_crate", x = 50, y = 0, z = -150, w = 12, d = 10, script = "i1.crate" },
    { id = "sq09_sack", x = 60, y = 0, z = -96, w = 10, d = 10, script = "sq09.sack", when = { flag = "sq09.asked" } },
    { id = "sq11_egg", x = -120, y = 0, z = -150, w = 14, d = 12, script = "sq11.egg", when = { flag = "sq11.dug" } },
  },
  zones = { { id = "i1_camp_wild", x = 150, y = 0, z = 30, w = 40, d = 60, h = 30, table = "dex_roads.r2_sand", rate = 0.03 } },
  props = {
    { id = "l11_1", piece = "original.desert_shrub", x = 19, y = 0, z = 49, f = 124, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_2", piece = "original3.dry_grass", x = -20, y = 0, z = 39, f = 313, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_3", piece = "original.desert_shrub", x = 10, y = 0, z = 10, f = 253, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_4", piece = "original3.dry_grass", x = -16, y = 0, z = -24, f = 27, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_5", piece = "original.desert_shrub", x = 3, y = 0, z = -145, f = 53, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_6", piece = "desert.stone_a", x = -34, y = 0, z = -167, f = 42, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "original3.dry_grass", x = -66, y = 0, z = -157, f = 348, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_8", piece = "original.desert_shrub", x = -52, y = 0, z = -87, f = 281, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_9", piece = "original3.dry_grass", x = -21, y = 0, z = -122, f = 129, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_10", piece = "desert.stone_a", x = 0, y = 0, z = -121, f = 276, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_11", piece = "original3.dry_grass", x = 12, y = 0, z = -74, f = 130, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_12", piece = "desert.stone_c", x = 29, y = 0, z = -80, f = 6, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_13", piece = "desert.stone_a", x = 20, y = 0, z = -125, f = 324, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_14", piece = "desert.stone_c", x = 51, y = 0, z = -80, f = 147, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_15", piece = "original3.dry_grass", x = 89, y = 0, z = -119, f = 63, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_16", piece = "original3.dry_grass", x = 89, y = 0, z = -142, f = 205, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_17", piece = "desert.stone_b", x = 84, y = 0, z = -165, f = 141, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_18", piece = "original.desert_shrub", x = 58, y = 0, z = -193, f = 88, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_19", piece = "desert.stone_a", x = -21, y = 0, z = -182, f = 216, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_20", piece = "original3.dry_grass", x = -40, y = 0, z = -169, f = 181, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_21", piece = "original3.dry_grass", x = -6, y = 0, z = -138, f = 12, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_22", piece = "original3.cactus_saguaro", x = -163, y = 0, z = -207, f = 98, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_23", piece = "original3.bones", x = -153, y = 0, z = -201, f = 330, scale = 0.80 }, -- l11gen
    { id = "l11_24", piece = "pyrite.barrel_lying", x = -107, y = 0, z = -204, f = 244, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_25", piece = "desert.stone_a", x = 98, y = 0, z = -221, f = 18, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_26", piece = "original3.bones", x = 89, y = 0, z = -213, f = 151, scale = 0.80 }, -- l11gen
    { id = "l11_27", piece = "original2.rope_coil", x = 151, y = 0, z = -211, f = 86, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_28", piece = "original3.cactus_barrel", x = -86, y = 0, z = 51, f = 256, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_29", piece = "original3.bones", x = -98, y = 0, z = 53, f = 158, scale = 0.80 }, -- l11gen
    { id = "l11_30", piece = "desert.rock_cluster", x = -189, y = 0, z = -226, f = 115, scale = 0.59 }, -- l11gen
    { id = "l11_31", piece = "outskirt.crate_weathered_b", x = -160, y = 0, z = -223, f = 309, scale = 0.56 }, -- l11gen
    { id = "l11_32", piece = "pyrite.crate_stack_a", x = -137, y = 0, z = -231, f = 106, scale = 0.51 }, -- l11gen
    { id = "l11_33", piece = "pyrite.barrel_group", x = -94, y = 0, z = -230, f = 133, scale = 0.59 }, -- l11gen
    { id = "l11_34", piece = "pyrite.barrel_group", x = -66, y = 0, z = -230, f = 158, scale = 0.63 }, -- l11gen
    { id = "l11_35", piece = "pyrite.crates_red_teal", x = -48, y = 0, z = -230, f = 32, scale = 0.52 }, -- l11gen
    { id = "l11_36", piece = "desert.rock_cluster", x = -25, y = 0, z = -228, f = 40, scale = 0.47 }, -- l11gen
    { id = "l11_37", piece = "original2.scrap_pile", x = -4, y = 0, z = -231, f = 87, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_38", piece = "pyrite.barrel_group", x = 17, y = 0, z = -231, f = 135, scale = 0.46 }, -- l11gen
    { id = "l11_39", piece = "outskirt.crate_weathered_b", x = 36, y = 0, z = -223, f = 61, scale = 0.56 }, -- l11gen
    { id = "l11_40", piece = "pyrite.barrel_group", x = 82, y = 0, z = -231, f = 205, scale = 0.47 }, -- l11gen
    { id = "l11_41", piece = "desert.rock_cluster", x = 127, y = 0, z = -226, f = 252, scale = 0.62 }, -- l11gen
    { id = "l11_42", piece = "outskirt.drums_green_trio", x = 166, y = 0, z = -229, f = 197, scale = 0.57 }, -- l11gen
    { id = "l11_43", piece = "pyrite.barrel_group", x = 190, y = 0, z = -230, f = 52, scale = 0.50 }, -- l11gen
    { id = "l11_44", piece = "desert.rock_cluster", x = -169, y = 0, z = 113, f = 179, scale = 0.52 }, -- l11gen
    { id = "l11_45", piece = "desert.rock_cluster", x = -151, y = 0, z = 78, f = 287, scale = 0.46 }, -- l11gen
    { id = "l11_46", piece = "pyrite.crates_red_teal", x = -125, y = 0, z = 79, f = 351, scale = 0.63 }, -- l11gen
    { id = "l11_47", piece = "outskirt.drums_green_trio", x = -96, y = 0, z = 111, f = 206, scale = 0.48 }, -- l11gen
    { id = "l11_48", piece = "outskirt.drums_green_trio", x = -96, y = 0, z = 79, f = 4, scale = 0.56 }, -- l11gen
    { id = "l11_49", piece = "pyrite.barrel_group", x = 48, y = 0, z = 110, f = 99, scale = 0.53 }, -- l11gen
    { id = "l11_50", piece = "pyrite.crate_stack_a", x = 68, y = 0, z = 109, f = 320, scale = 0.52 }, -- l11gen
    { id = "l11_51", piece = "pyrite.barrel_group", x = 94, y = 0, z = 110, f = 204, scale = 0.57 }, -- l11gen
    { id = "l11_52", piece = "pyrite.crate_stack_a", x = 94, y = 0, z = 80, f = 11, scale = 0.54 }, -- l11gen
    { id = "l11_53", piece = "original2.scrap_pile", x = 116, y = 0, z = 109, f = 195, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_54", piece = "desert.rock_cluster", x = 116, y = 0, z = 77, f = 194, scale = 0.56 }, -- l11gen
    { id = "l11_55", piece = "pyrite.crate_stack_a", x = 144, y = 0, z = 80, f = 303, scale = 0.66 }, -- l11gen
    { id = "l11_56", piece = "pyrite.crate_stack_a", x = 163, y = 0, z = 109, f = 360, scale = 0.49 }, -- l11gen
    { id = "l11_57", piece = "desert.rock_cluster", x = 163, y = 0, z = 77, f = 26, scale = 0.55 }, -- l11gen
    { id = "l11_58", piece = "outskirt.drums_green_trio", x = 191, y = 0, z = 112, f = 55, scale = 0.62 }, -- l11gen
    { id = "l11_59", piece = "outskirt.drums_green_trio", x = 191, y = 0, z = 79, f = 210, scale = 0.52 }, -- l11gen
    { id = "l11_60", piece = "original3.cactus_saguaro", x = -166, y = 0, z = -168, f = 227, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_61", piece = "original3.cactus_barrel", x = -169, y = 0, z = -163, f = 45, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_62", piece = "desert.stone_c", x = -161, y = 0, z = -161, f = 342, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_63", piece = "pyrite.crate_stack_a", x = -183, y = 0, z = -42, f = 134, scale = 1.05 }, -- l11gen
    { id = "l11_64", piece = "original3.dry_grass", x = -182, y = 0, z = -60, f = 336, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_65", piece = "desert.boulder_j", x = -172, y = 0, z = 10, f = 150, scale = 0.83 }, -- l11gen
    { id = "l11_66", piece = "desert.stone_b", x = -163, y = 0, z = 24, f = 58, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_67", piece = "pyrite.crate_stack_a", x = 169, y = 0, z = -128, f = 131, scale = 1.05 }, -- l11gen
    { id = "l11_68", piece = "outskirt.drums_green_trio", x = 175, y = 0, z = -78, f = 162, scale = 0.76 }, -- l11gen
    { id = "l11_69", piece = "original3.dry_grass", x = 156, y = 0, z = -66, f = 299, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_70", piece = "original3.dry_grass", x = 188, y = 0, z = -78, f = 35, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_71", piece = "pyrite.barrel_group", x = 162, y = 0, z = -25, f = 0, scale = 0.60 }, -- l11gen
    { id = "l11_72", piece = "pyrite.crates_red_teal", x = 168, y = 0, z = 21, f = 271, scale = 1.02 }, -- l11gen
    { id = "l11_73", piece = "outskirt.drum_green", x = 183, y = 0, z = 32, f = 70, scale = 0.94 }, -- l11gen
    { id = "l11_74", piece = "outskirt.drums_green_trio", x = -115, y = 0, z = -221, f = 354, scale = 0.60 }, -- l11gen
    -- legends r10 (coordinator: straight box cliff walls): CLIFF SEGMENTS + BUTTRESSES (original models, data/models/library_l10.lua)
    -- stand along every wall face the camera sees: the walls read as cliffs with depth, ribs and ledges
    { id = "cw_w0", piece = "legends.mesa_wall", x = -194, y = 0, z = -182, f = 89, scale = 1.07, solid = false },
    { id = "cw_w1", piece = "legends.mesa_wall", x = -194, y = 0, z = -75, f = 91, scale = 1.07, solid = false },
    { id = "cw_w2", piece = "legends.mesa_wall", x = -194, y = 0, z = 32, f = 91, scale = 1.07, solid = false },
    { id = "cw_s3", piece = "legends.mesa_spur", x = -192, y = 0, z = -124, f = 77, scale = 0.85, solid = false },
    { id = "ce_w0", piece = "legends.mesa_wall", x = 194, y = 0, z = -182, f = 268, scale = 1.07, solid = false },
    { id = "ce_w1", piece = "legends.mesa_wall", x = 194, y = 0, z = -75, f = 268, scale = 1.07, solid = false },
    { id = "ce_w2", piece = "legends.mesa_wall", x = 194, y = 0, z = 32, f = 271, scale = 1.07, solid = false },
    { id = "ce_s3", piece = "legends.mesa_spur", x = 192, y = 0, z = -133, f = 271, scale = 0.85, solid = false },
    { id = "cn_w0", piece = "legends.mesa_wall", x = -160, y = 0, z = -230, f = -1, scale = 0.80, solid = false },
    { id = "cn_w1", piece = "legends.mesa_wall", x = -80, y = 0, z = -230, f = -0, scale = 0.80, solid = false },
    { id = "cn_w2", piece = "legends.mesa_wall", x = 0, y = 0, z = -230, f = 2, scale = 0.80, solid = false },
    { id = "cn_w3", piece = "legends.mesa_wall", x = 80, y = 0, z = -230, f = 1, scale = 0.80, solid = false },
    { id = "cn_w4", piece = "legends.mesa_wall", x = 160, y = 0, z = -230, f = -3, scale = 0.80, solid = false },
    { id = "cn_s5", piece = "legends.mesa_spur", x = -123, y = 0, z = -228, f = -14, scale = 0.74, solid = false },
    { id = "cn_s6", piece = "legends.mesa_spur", x = 44, y = 0, z = -228, f = 12, scale = 0.73, solid = false },
    { id = "c_aid", piece = "legends.trail_box", x = 64, y = 0, z = 66, f = 0, scale = 0.8 },
    -- the camp: tents, the fire, loot crates and drums, the truck against the east wall, a fence run as a windbreak
    { id = "c_tent1", piece = "original.camp_tent", x = -50, y = 0, z = -170, f = 20 },
    { id = "c_tent2", piece = "original.camp_tent", x = 60, y = 0, z = -190, f = 340 },
    { id = "c_fire", piece = "original.campfire", x = 0, y = 0, z = -120, f = 0 },
    { id = "c_crates1", piece = "cipher_lab.metal_crates", x = 120, y = 0, z = -110, f = 270 },
    { id = "c_crate_eggs", piece = "pyrite.crate_pair", x = 50, y = 0, z = -162, f = 0, scale = 0.5 },
    { id = "c_sack", piece = "outskirt.crate_weathered_b", x = 72, y = 0, z = -96, f = 30, scale = 0.4 },
    { id = "c_drums", piece = "outskirt.drums_green_trio", x = -120, y = 0, z = -60, f = 90 },
    { id = "c_drum", piece = "outskirt.drum_green", x = 100, y = 0, z = -40, f = 0, solid = false },
    { id = "c_truck", piece = "cipher_lab.cipher_truck", x = 150, y = 0, z = -170, f = 270, scale = 0.6 },
    { id = "c_fence1", piece = "outskirt.fence_run_a", x = -150, y = 0, z = -100, f = 90, scale = 0.5 },
    { id = "c_wheel", piece = "outskirt.wagon_wheel", x = -30, y = 0, z = -60, f = 60, scale = 0.6, solid = false },
    { id = "c_tent3", piece = "original.camp_tent", x = -96, y = 0, z = -100, f = 70, scale = 0.9 },
    { id = "c_awning", piece = "original2.canvas_awning", x = 104, y = 0, z = -90, f = 270, scale = 0.8 },
    { id = "c_loot1", piece = "pyrite.crates_red_teal", x = 120, y = 0, z = -70, f = 270, scale = 0.7 },
    { id = "c_loot2", piece = "pyrite.crate_pair", x = 90, y = 0, z = -130, f = 200, scale = 0.6 },
    { id = "c_loot3", piece = "cipher_lab.metal_crates", x = -40, y = 0, z = -210, f = 0, scale = 0.8 },
    { id = "c_rope", piece = "original2.rope_coil", x = 20, y = 0, z = -150, f = 0, solid = false },
    { id = "c_barrel", piece = "pyrite.barrel_lying", x = -60, y = 0, z = -40, f = 30, solid = false },
    { id = "c_drums2", piece = "outskirt.drums_green_pair", x = 140, y = 0, z = -20, f = 0 },
    { id = "c_post", piece = "original3.lantern_post", x = 40, y = 0, z = -40, f = 180, solid = false },
    { id = "c_scrap", piece = "snagem.scrap_bars", x = -150, y = 0, z = -30, f = 90, scale = 0.6, solid = false },
    { id = "c_lamp1", piece = "lights.barrel_lantern", x = -24, y = 0, z = -100, f = 0, solid = false },
    { id = "c_lamp2", piece = "lights.barrel_lantern", x = 34, y = 0, z = -150, f = 0, solid = false },
    -- the basin: desert rock round its rim, cacti, bones, the antlion pit's rim stones
    { id = "c_rock3", piece = "desert.rock_cluster", x = -186, y = 0, z = 60, f = 0 },
    { id = "c_rock5", piece = "desert.rock_stack", x = -60, y = 0, z = 84, f = 0, scale = 0.8, solid = false },
    { id = "c_rock6", piece = "desert.stone_peak_a", x = 70, y = 0, z = 80, f = 40, scale = 1.6, solid = false },
    { id = "c_pit1", piece = "desert.stone_a", x = -146, y = 0, z = -150, f = 0, solid = false },
    { id = "c_pit2", piece = "desert.stone_c", x = -96, y = 0, z = -166, f = 90, solid = false },
    { id = "c_cact1", piece = "original3.cactus_saguaro", x = 140, y = 0, z = 60, f = 0 },
    { id = "c_cact2", piece = "original3.cactus_barrel", x = -140, y = 0, z = 64, f = 0 },
    { id = "c_bones", piece = "original3.bones", x = 120, y = 0, z = 10, f = 110, scale = 0.7, solid = false },
  },
  doors = {
    { id = "camp_out", x = 0, y = 0, z = 100, r = 12, to = { room = "plus:i1_trail", entry = 2 } },
  },
  finds = {
    { id = "i1_find_camp", x = -180, z = -100, item = 4, n = 2, hidden = true }, -- POKe BALL x2 behind the drums (hidden)
  },
}
