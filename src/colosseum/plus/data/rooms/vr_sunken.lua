-- COLOSSEUM+ CPLUS-LEAGUE-3 (tag "-- league3") room "plus:vr_sunken": VICTORY ROAD 5 - THE DROWNED GALLERY
-- (COLOSSEUM_PLUS.md 50.3). Under the UNDERLAKE's rock well: the rangers' old survey gallery, drowned when the mesa's
-- water rose. `underwater = true` (hm/HmUnderwater: Wes swims). In under the well's light shaft (south-east; its field
-- move takes Wes back up into the well); a winding bore west past the drowned survey rails and columns into THE
-- GALLERY chamber; a side bore east to the SURVEY CACHE (a sunken TM); up the silt ramp to THE NORTH SHELF (20) where a
-- second light shaft rises into the WELLSPRING camp's pool (VR 6) - the only way on to the far shore. No trainers.
-- A NEW layout (plus/ocean/OceanShape, the Mere Tunnel's way) ASSEMBLED BY REFERENCE (the Kyogre caves' rock, Phenac's
-- sand and wall stone, the library's kelp / seaweed / coral / barnacle rock, the Relic forest's mossy planks as rails).
-- Original data only.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:vr_sunken",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - DROWNED GALLERY",
  densityClass = "cave",
  underwater = true,
  underLook = { "ruin", surface = 240, caus = 0.28 }, -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = dived down from the UNDERLAKE's rock well (under its shaft); 2 = dived down from the WELLSPRING's pool
  entries = { { 150, 0, 226, 180 }, { -130, 20, -196, 0 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -260, z0 = -320, x1 = 260, z1 = 300,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.01, 0.035, 0.06 },
  },
  ocean = {
    amb = { 0.3, 0.42, 0.52 },
    fog = { 220, 1000, 0.02, 0.08, 0.14 },
    shape = {
      cell = 8,
      areas = {
        -- under the well (0)
        { "disc", 150, 230, 50, h = 0 },
        -- the bore west, past the drowned rails
        { "path", h = 0, w = 46, pts = { { 150, 220 }, { 90, 176 }, { 20, 150 }, { -40, 110 } } },
        { "disc", 60, 196, 20, h = 0 }, { "disc", -10, 170, 18, h = 0 },
        -- THE GALLERY chamber
        { "disc", -70, 80, 62, h = 0 },
        { "path", h = 0, w = 52, pts = { { -90, 60 }, { -120, 10 } } },
        { "disc", -124, 18, 44, h = 0 },
        -- the side bore east to THE SURVEY CACHE
        { "path", h = 0, w = 38, pts = { { -20, 70 }, { 60, 40 }, { 130, -10 } } },
        { "disc", 150, -30, 36, h = 0 }, { "disc", 186, -60, 18, h = 0 },
        -- THE NORTH SHELF (20)
        { "poly", h = 20, pts = { { -230, -66 }, { -150, -72 }, { -70, -86 }, { -30, -140 }, { -40, -250 }, { -100, -296 }, { -180, -292 }, { -236, -240 } } },
        { "disc", -60, -200, 22, h = 20 }, { "disc", -226, -150, 20, h = 20 },
        -- rock teeth
        { "cut", -70, 80, 14 }, { "cut", 20, 110, 10 }, { "cut", -160, -160, 12 }, { "cut", 70, 80, 9 },
      },
      ramps = {
        { -150, -72, -102, -16, 20, 0, axis = "z" },   -- the silt ramp: the gallery up to the north shelf
      },
      face = { h = 110, over = 22, amp = 15, scale = 26, low = 14, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 150, 190, 204 }, drips = 26, topDark = 0.75, seed = 505 },
      ledge = { amp = 6, tex = ROCK, tint = { 176, 210, 220 } },
    },
    dark = { radius = { none = 80, water = 100, light = 110, radiant = 130, irid = 140 }, strength = 0.6 },
    boulders = { { 200, 250, 12, 8 }, { -130, 110, 12, 8 }, { -20, 40, 9, 6 }, { 170, -70, 10, 7 }, { -200, -260, 12, 8, y = 20 }, { -60, -250, 10, 7, y = 20 } },
    glows = {
      { 150, 6, 230, 12, c = { 0.5, 0.85, 1.0 } }, { -130, 26, -220, 12, c = { 0.5, 0.9, 1.0 } },
      { -70, 6, 100, 8, c = { 1.0, 0.75, 0.45 }, pulse = 1.2 }, { 160, 6, -30, 7, c = { 0.95, 0.6, 0.85 } },
    },
    jellies = { { 40, 170, 60, 6 }, { -90, 40, 70, 7, c = { 0.5, 0.85, 1.0 } }, { -150, -200, 90, 7, c = { 0.95, 0.6, 0.85 } } },
  },
  look = { cam = { dist = 250, pitch = 0.8 } },
  zones = { { id = "vr_sunken_wild", x = -60, y = 0, z = 90, w = 150, d = 130, h = 40, table = "league.vr5", rate = 0.04 } },
  obstacles = {
    { id = "vs_up_lake", kind = "shaft", x = 150, y = 0, z = 240, r = 16, to = { room = "plus:vr_lake", entry = 2 } },
    { id = "vs_up_spring", kind = "shaft", x = -130, y = 20, z = -226, r = 18, to = { room = "plus:vr_spring", entry = 1 } },
    { id = "vs_mark", kind = "sign", x = -150, y = 0, z = 40, f = 90, look = "league.vs_mark", piece = "desert.stone_a" },
    { id = "vs_rails", kind = "sign", x = 30, y = 0, z = 136, f = 200, look = "league.vs_rails", piece = "phenac.wall_block" },
  },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.sea_fan", x = 66, y = 0, z = 26, f = 2, scale = 1.02, solid = false }, { id = "un_2", piece = "reef1.sea_fan", x = -234, y = 20, z = -144, f = 107, scale = 1.18, solid = false },
    { id = "un_3", piece = "original.seaweed", x = 146, y = 0, z = -24, f = 240, scale = 1.18, solid = false }, { id = "un_4", piece = "original.seaweed", x = -114, y = 20, z = -284, f = 152, scale = 1.05, solid = false },
    { id = "un_5", piece = "original.seaweed", x = -4, y = 0, z = 66, f = 335, scale = 0.81, solid = false }, { id = "un_6", piece = "original.seaweed", x = -224, y = 20, z = -204, f = 158, scale = 1.03, solid = false },
    { id = "un_7", piece = "reef1.kelp_short", x = -124, y = 0, z = 66, f = 159, scale = 0.97, solid = false }, { id = "un_8", piece = "reef1.kelp_short", x = 76, y = 0, z = 186, f = 162, scale = 1.07, solid = false },
    { id = "un_9", piece = "reef1.kelp_short", x = -54, y = 0, z = 106, f = 244, scale = 0.95, solid = false }, { id = "un_10", piece = "reef1.kelp_short", x = -64, y = 0, z = 26, f = 310, scale = 0.98, solid = false },
    { id = "un_11", piece = "reef1.kelp_short", x = -184, y = 20, z = -174, f = 218, scale = 0.86, solid = false }, { id = "un_12", piece = "reef1.glow_bulbs", x = -134, y = 20, z = -164, f = 151, scale = 1.09, solid = false },
    { id = "un_13", piece = "reef1.glow_bulbs", x = -184, y = 20, z = -84, f = 344, scale = 0.96, solid = false }, { id = "un_14", piece = "reef1.glow_bulbs", x = -104, y = 0, z = 116, f = 251, scale = 0.86, solid = false },
    { id = "un_15", piece = "original3.ruin_column", x = 166, y = 0, z = 196, f = 25, scale = 0.94, solid = false }, { id = "un_16", piece = "original3.ruin_column", x = -64, y = 20, z = -134, f = 212, scale = 0.93, solid = false },
    { id = "un_17", piece = "reef1.shell_bed", x = -114, y = 20, z = -104, f = 109, scale = 0.82, solid = false }, { id = "un_18", piece = "reef1.shell_bed", x = -54, y = 20, z = -204, f = 359, scale = 0.94, solid = false },
    { id = "un_19", piece = "reef1.shell_bed", x = -174, y = 20, z = -244, f = 129, scale = 0.94, solid = false }, { id = "un_20", piece = "reef1.amphorae", x = -4, y = 0, z = 156, f = 86, scale = 0.64, solid = false },
    { id = "un_21", piece = "reef1.amphorae", x = -104, y = 0, z = -4, f = 302, scale = 0.77, solid = false }, { id = "un_22", piece = "reef1.amphorae", x = -164, y = 20, z = -134, f = 18, scale = 0.69, solid = false },
    -- /under1
    -- the bore: the drowned survey rails (mossy planks), kelp, the rangers' old crates
    { id = "vs_rail1", piece = "reef1.planks_sunk", x = 100, y = 0, z = 186, f = 35, scale = 1, solid = false },
    { id = "vs_rail2", piece = "reef1.planks_sunk", x = 56, y = 0, z = 164, f = 30, scale = 1, solid = false },
    { id = "vs_kelp1", piece = "original3.kelp_tall", x = 190, y = 0, z = 250, f = 0, solid = false, scale = 1.2 },
    { id = "vs_kelp2", piece = "original3.kelp_tall", x = 110, y = 0, z = 250, f = 90, solid = false },
    { id = "vs_weed1", piece = "original.seaweed", x = 70, y = 0, z = 210, f = 40, solid = false },
    { id = "vs_crate1", piece = "reef1.crate_sunk", x = -6, y = 0, z = 178, f = 20, scale = 0.84 },
    -- the gallery: the survey hall's columns and wall stone, coral
    { id = "vs_col1", piece = "reef1.column_sunk", x = -120, y = 0, z = 110, f = 0, scale = 0.9 },
    { id = "vs_col2", piece = "reef1.column_sunk", x = -20, y = 0, z = 60, f = 30, scale = 0.8 },
    { id = "vs_col3", piece = "reef1.column_sunk", x = -150, y = 0, z = -6, f = 0, scale = 0.8 },
    { id = "vs_block", piece = "phenac.wall_block", x = -40, y = 0, z = 126, f = 15, scale = 0.6 },
    { id = "vs_coral1", piece = "original.coral_rock", x = -100, y = 0, z = 40, f = 60, scale = 0.8 },
    { id = "vs_weed2", piece = "original.seaweed", x = -30, y = 0, z = 96, f = 0, solid = false },
    { id = "vs_weed3", piece = "original.seaweed", x = -150, y = 0, z = 30, f = 120, solid = false, scale = 1.2 },
    -- the survey cache: a sunken crate stack, barnacled rock
    { id = "vs_crate2", piece = "reef1.crate_sunk", x = 176, y = 0, z = -46, f = 300, scale = 0.84 },
    { id = "vs_barn1", piece = "original3.barnacle_rock", x = 130, y = 0, z = -56, f = 0, scale = 0.7 },
    { id = "vs_kelp3", piece = "original3.kelp_tall", x = 166, y = 0, z = -10, f = 30, solid = false },
    -- the north shelf: kelp round the shaft, a fallen column
    { id = "vs_kelp4", piece = "original3.kelp_tall", x = -190, y = 20, z = -240, f = 0, solid = false },
    { id = "vs_kelp5", piece = "original3.kelp_tall", x = -80, y = 20, z = -250, f = 60, solid = false, scale = 1.1 },
    { id = "vs_col4", piece = "reef1.column_sunk", x = -200, y = 20, z = -110, f = 10, scale = 0.7 },
    { id = "vs_coral2", piece = "original.coral_rock", x = -60, y = 20, z = -150, f = 200, scale = 0.8 },
  },
  finds = {
    { id = "vs_f1", x = 160, z = -36, item = 291, n = 1 },                   -- TM03 WATER PULSE (the survey cache)
    { id = "vs_f2", x = -214, z = -150, item = 69, n = 1, hidden = true },   -- PP UP (the north shelf's west nook, hidden)
  },
}
