-- COLOSSEUM+ KYOGRE round 1 room "plus:lq05_grotto": THE MERE TUNNEL - the UNDERWATER CAVE up into the crater (LQ05 "The
-- Tide Cave"; COLOSSEUM_PLUS.md, LQ05 as built; the user's mechanic 2026-12-18: dive -> a seabed trench -> an underwater cave
-- -> surface inside a crater's lake). Through the BLACKWATER's throat; it climbs north-west toward the light.
--   * THE MOUTH (0 u, south-east): kelp round the throat's end;
--   * THE SIPHON (PUZZLE 3, AIR POCKETS): the tunnel breathes with the crater's lake - a PULL drags Wes back toward the
--     last AIR POCKET he passed (bubble columns in alcoves off the bore), then SLACK water lets him swim on. Wait in a pocket
--     through the pull, dash on in the slack (the gauge shows the phase). Never a soft-lock: the pull only ever returns
--     him to a pocket he reached, the phases always come round;
--   * THE GALLERY (20 u) and THE STAIR OF SHELVES (40 u): drip rock, glowing anemones;
--   * THE MERE POOL (40 u, north-west): a LIGHT SHAFT - daylight from the crater's lake above (hm/HmSurf: SURFACE ->
--     HOLLOWMERE's lake, riding).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:lq05_grotto",
  base = "M1_houseA_1F",
  title = "THE MERE TUNNEL",
  underwater = true,
  underLook = "cave", -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = from the Blackwater Trench (the mouth); 2 = dived down from HOLLOWMERE's lake (under the shaft)
  entries = { { 196, 0, 236, 180 }, { -142, 40, -210, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -260, z0 = -300, x1 = 260, z1 = 300,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.01, 0.04, 0.07 },
  },
  ocean = {
    amb = { 0.32, 0.46, 0.54 },   -- brighter than the trench (plus/ocean)
    fog = { 240, 1100, 0.02, 0.09, 0.15 },   -- the water's depth (plus/ocean: the deep reads further than the shallows' haze)
    shape = {
      cell = 8,
      areas = {
        -- THE MOUTH (0)
        { "disc", 190, 226, 58, h = 0 },
        { "path", h = 0, w = 40, pts = { { 204, 260 }, { 214, 296 } } },
        -- THE SIPHON: a winding bore with three air-pocket alcoves
        { "path", h = 0, w = 44, pts = { { 186, 196 }, { 130, 140 }, { 50, 150 }, { -20, 108 }, { -90, 64 }, { -120, 30 } } },
        { "disc", 150, 186, 22, h = 0 },  -- pocket 1 (north of the bore)
        { "disc", 40, 186, 22, h = 0 },   -- pocket 2 (south)
        { "disc", -70, 112, 22, h = 0 },  -- pocket 3 (south)
        -- the chamber at its head
        { "disc", -130, 20, 54, h = 0 },
        -- THE GALLERY (20)
        { "poly", h = 20, pts = { { -214, -126 }, { -120, -140 }, { -40, -112 }, { -10, -64 }, { -60, -36 }, { -150, -32 }, { -220, -60 } } },
        -- THE STAIR OF SHELVES (40) and THE MERE POOL
        { "disc", -142, -214, 70, h = 40 },
        { "disc", -214, -172, 32, h = 40 }, { "disc", -198, -190, 26, h = 40 },
        { "disc", -60, -236, 34, h = 40 },
        { "cut", -100, -84, 14 }, { "cut", -30, 150, 12 }, { "cut", 100, 120, 14 },
        { "disc", -230, -90, 22, h = 20 }, { "disc", -20, -150, 20, h = 20 }, { "disc", -30, -270, 20, h = 40 }, { "cut", -130, -90, 10 }, { "disc", 236, 260, 18, h = 0 },
      },
      ramps = {
        { -180, -40, -110, 0, 20, 0, axis = "z" },     -- the chamber up to the gallery
        { -228, -172, -180, -116, 40, 20, axis = "z" }, -- the gallery up to the pool (cell-aligned)
      },
      face = { h = 110, over = 22, amp = 15, scale = 26, low = 14, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 164, 204, 214 }, drips = 30, topDark = 0.75, seed = 93 },
      ledge = { amp = 6, tex = ROCK, tint = { 186, 220, 228 } },
    },
    siphon = {
      rects = { { -150, 60, 220, 214 }, { -150, -4, 0, 140 } },
      dir = { -1, -0.45 }, speed = 92, period = 7.5, pull = 3.2, phase = 0,
      start = { 190, 226 },
      pockets = { { 150, 188, 18 }, { 40, 188, 18 }, { -70, 114, 18 } },
    },
    dark = { radius = { none = 70, water = 90, light = 100, radiant = 120, irid = 130 }, strength = 0.72 },
    boulders = { { 230, 190, 12, 8 }, { 140, 250, 10, 7 }, { -190, 60, 14, 9 }, { -80, -20, 9, 6 }, { -10, -90, 10, 7, y = 20 }, { -200, -230, 12, 8, y = 40 } },
    glows = {
      { 230, 6, 210, 8, c = { 0.35, 1.0, 0.9 } }, { 150, 6, 200, 6, c = { 0.5, 0.85, 1.0 } }, { 40, 6, 200, 6, c = { 0.5, 0.85, 1.0 } },
      { -70, 6, 126, 6, c = { 0.5, 0.85, 1.0 } }, { -170, 6, 40, 9, c = { 0.95, 0.5, 0.9 } }, { -200, 26, -90, 8, c = { 0.3, 0.95, 1.0 } },
      { -40, 26, -100, 7, c = { 0.95, 0.6, 0.85 } }, { -240, 46, -160, 8, c = { 0.4, 1.0, 0.85 } }, { -60, 46, -250, 8, c = { 0.3, 0.9, 1.0 } },
    },
    jellies = { { 60, 120, 60, 6 }, { -160, -60, 70, 7, c = { 0.5, 0.85, 1.0 } }, { -100, -200, 90, 7, c = { 0.95, 0.6, 0.85 } } },
  },
  look = { cam = { dist = 250, pitch = 0.8 } },
  obstacles = {
    { id = "mere_shaft", kind = "shaft", x = -142, y = 40, z = -226, r = 18, to = { room = "plus:hollowmere", entry = 2 } },
    { id = "lq05_tunnel_mark", kind = "sign", x = -172, y = 20, z = -112, look = "lq05.tunnel_mark", f = 0, piece = "desert.stone_a" },
  },
  triggers = {
    { id = "lq05_aid2", x = -196, y = 40, z = -222, w = 18, d = 12, h = 30, script = "lq05.first_aid" },  -- an old wardens' cache by the pool (a rest before surfacing)
    { id = "lq05_tunnel_in", x = 196, y = 0, z = 222, w = 60, d = 14, h = 30, script = "lq05.arrive_tunnel", when = { flag = "lq05.seen_tunnel", is = false } },
    { id = "lq05_siphon_done", x = -130, y = 0, z = -6, w = 60, d = 12, h = 30, script = "lq05.siphon_done", when = { flag = "lq05.siphon", is = false } },
    { id = "lq05_pool", x = -142, y = 40, z = -186, w = 60, d = 12, h = 30, script = "lq05.pool_seen", when = { flag = "lq05.pool", is = false } },
    { id = "sq64_shell1", x = 40, y = 0, z = 192, w = 16, d = 16, h = 30, script = "sq64.shell1", when = { flag = "sq64.shell1", is = false } },
    { id = "sq64_shell3", x = -60, y = 40, z = -246, w = 16, d = 16, h = 30, script = "sq64.shell3", when = { flag = "sq64.shell3", is = false } },
  },
  zones = { { id = "lq05_grotto_wild", x = -120, y = 20, z = -80, w = 140, d = 60, h = 30, table = "dex_post.deep_cave", rate = 0.03 } },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.sea_fan", x = -44, y = 0, z = 106, f = -135, scale = 0.91, solid = false }, { id = "un_2", piece = "reef1.sea_fan", x = -154, y = 20, z = -84, f = -90, scale = 1.01, solid = false },
    { id = "un_3", piece = "reef1.sea_fan", x = -44, y = 40, z = -264, f = -5, scale = 1.14, solid = false }, { id = "un_4", piece = "reef1.glow_bulbs", x = -204, y = 20, z = -104, f = 143, scale = 1.08, solid = false },
    { id = "un_5", piece = "reef1.glow_bulbs", x = -74, y = 20, z = -94, f = 312, scale = 0.97, solid = false }, { id = "un_6", piece = "reef1.glow_bulbs", x = 146, y = 0, z = 206, f = 288, scale = 0.83, solid = false },
    { id = "un_7", piece = "reef1.glow_bulbs", x = 136, y = 0, z = 136, f = 20, scale = 0.94, solid = false }, { id = "un_8", piece = "reef1.anemone", x = 36, y = 0, z = 166, f = 9, scale = 1.02, solid = false },
    { id = "un_9", piece = "reef1.anemone", x = -74, y = 0, z = 66, f = 84, scale = 0.87, solid = false }, { id = "un_10", piece = "reef1.anemone", x = 156, y = 0, z = 256, f = 234, scale = 0.97, solid = false },
    { id = "un_11", piece = "reef1.anemone", x = -134, y = 0, z = 66, f = 115, scale = 1.00, solid = false }, { id = "un_12", piece = "reef1.kelp_short", x = 86, y = 0, z = 146, f = 144, scale = 0.82, solid = false },
    { id = "un_13", piece = "reef1.kelp_short", x = -44, y = 20, z = -54, f = 75, scale = 0.83, solid = false }, { id = "un_14", piece = "reef1.kelp_short", x = -184, y = 40, z = -244, f = 170, scale = 0.85, solid = false },
    { id = "un_15", piece = "reef1.shell_bed", x = -74, y = 40, z = -224, f = 218, scale = 0.80, solid = false }, { id = "un_16", piece = "reef1.shell_bed", x = -94, y = 0, z = 26, f = 334, scale = 0.77, solid = false },
    { id = "un_17", piece = "reef1.shell_bed", x = -184, y = 40, z = -204, f = 109, scale = 0.91, solid = false }, { id = "un_18", piece = "reef1.coral_brain", x = -124, y = 40, z = -274, f = 89, scale = 0.66, solid = false },
    { id = "un_19", piece = "reef1.coral_brain", x = -134, y = 20, z = -124, f = 305, scale = 0.79, solid = false },
    -- /under1
    { id = "m_kelp1", piece = "original3.kelp_tall", x = 236, y = 0, z = 250, f = 0, solid = false, scale = 1.2 },
    { id = "m_kelp2", piece = "original3.kelp_tall", x = 150, y = 0, z = 240, f = 90, solid = false },
    { id = "m_weed", piece = "original.seaweed", x = 220, y = 0, z = 200, f = 40, solid = false },
    { id = "s_barn1", piece = "original3.barnacle_rock", x = 96, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "s_coral1", piece = "original.coral_rock", x = -30, y = 0, z = 86, f = 60, scale = 0.8 },
    { id = "c_coral", piece = "original.coral_rock", x = -170, y = 0, z = 10, f = 120 },
    { id = "c_weed", piece = "original.seaweed", x = -90, y = 0, z = 0, f = 0, solid = false },
    { id = "c_ruin", piece = "reef1.column_sunk", x = -180, y = 0, z = 50, f = 20, scale = 0.8 },
    { id = "g_weed", piece = "original.seaweed", x = -190, y = 20, z = -70, f = 200, solid = false },
    { id = "g_coral", piece = "original.coral_rock", x = -70, y = 20, z = -120, f = 30, scale = 0.9 },
    { id = "g_tablet", piece = "phenac.wall_block", x = -172, y = 20, z = -128, f = 0, scale = 0.5 },
    { id = "p_kelp1", piece = "original3.kelp_tall", x = -200, y = 40, z = -250, f = 0, solid = false },
    { id = "p_kelp2", piece = "original3.kelp_tall", x = -90, y = 40, z = -260, f = 60, solid = false, scale = 1.1 },
    { id = "p_steps", piece = "phenac.stairs", x = -142, y = 40, z = -270, f = 0, scale = 0.6 },
    { id = "p_cache", piece = "reef1.crate_sunk", x = -206, y = 40, z = -236, f = 20, scale = 0.84 },
    { id = "p_col1", piece = "reef1.column_sunk", x = -196, y = 40, z = -230, f = 10, scale = 0.7 },
    { id = "p_col2", piece = "reef1.column_sunk", x = -88, y = 40, z = -230, f = 190, scale = 0.7 },
  },
  finds = {
    { id = "grotto_f1", x = -214, z = -172, item = 109, n = 1, hidden = true },   -- STAR PIECE (the pool's west shelf)
  },
  doors = {
    { id = "to_trench", x = 214, y = 0, z = 292, r = 12, to = { room = "plus:lq05_trench", entry = 2 } },
  },
}
