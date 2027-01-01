-- COLOSSEUM+ KYOGRE round 1 room "plus:lq05_shelf": THE DEEP, zone 1 - THE KELP STEPS (LQ05 "The Tide Cave"; COLOSSEUM_PLUS.md,
-- LQ05 as built). Through the DROP-OFF at the far end of the SALTWIND SEABED's GULL TRENCH (plus/ocean/OceanLink). An
-- ORGANIC room (plus/ocean/OceanShape: no box walls - the footprint, the three floor tiers and the sculpted rock are traced
-- from the shapes below; the user's Pyrite-cave rule, 2026-12-18). The descent runs TOWARD THE CAMERA:
--   * the UPPER SHELF (60 u, north): the drop-off's anchor line, kelp against the back wall, an alcove;
--   * a slope down its east end to the KELP TERRACE (30 u): the remnant divers' JET MANIFOLD - one jet, two valve wheels;
--   * THE KELP CHUTE (PUZZLE 1): the terrace ends over a chasm; only the manifold's DROP CHUTE carries Wes down it (the
--     LIFT CHUTE carries him back up); the start setting runs the EAST RUN across the terrace and sweeps him back;
--   * the LOWER GROVE (0 u): a kelp forest round rock pillars, DIVER NERISE (+ Shadow MANTINE), the manifold's second
--     pair of wheels (the way back up never needs the terrace), and the way on south-west into THE BLACKWATER TRENCH.
-- Pieces: the library's kelp / coral / barnacle rocks / anchor / buoys (originals), the Under / Cipher lab kit and the
-- disc's lamps by reference. Rock: Pyrite's canyon rock, sand: Phenac's, both disc atlas rectangles by reference.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:lq05_shelf",
  base = "M1_houseA_1F",
  title = "THE KELP STEPS",
  underwater = true,
  underLook = { "kelp", surface = 230 }, -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = through the drop-off (the upper shelf, facing the camera); 2 = back from the trench (the lower grove's south-west)
  entries = { { -168, 60, -258, 0 }, { -60, 0, 262, 180 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -260, z0 = -320, x1 = 260, z1 = 300,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.02, 0.06, 0.1 },
  },
  ocean = {
    amb = { 0.36, 0.52, 0.62 },   -- brighter than the trench (plus/ocean)
    fog = { 260, 1300, 0.03, 0.14, 0.24 },   -- the water's depth (plus/ocean: the deep reads further than the shallows' haze)
    shape = {
      cell = 8,
      areas = {
        -- the UPPER SHELF (60)
        { "poly", h = 60, pts = { { -222, -300 }, { -120, -312 }, { 0, -296 }, { 110, -306 }, { 210, -282 }, { 228, -230 }, { 204, -196 },
          { 140, -170 }, { 80, -164 }, { 0, -160 }, { -80, -164 }, { -160, -152 }, { -212, -176 } } },
        { "disc", -170, -262, 48, h = 60 },          -- the drop-off nook (the anchor line)
        { "disc", 58, -280, 36, h = 60 },            -- a kelp alcove in the back wall
        -- the KELP TERRACE (30): a winding band from the slope's foot west to the chute
        { "path", h = 30, w = 66, pts = { { 178, -128 }, { 120, -108 }, { 40, -118 }, { -40, -100 }, { -120, -112 }, { -168, -96 } } },
        { "disc", -176, -98, 42, h = 30 },           -- the chute's lip
        { "disc", 64, -140, 30, h = 30 },            -- the manifold's bay
        { "disc", -64, -72, 26, h = 30 },            -- a ledge out over the grove
        -- THE KELP CHUTE (0): the chasm the jet crosses (a wall while the jet runs elsewhere: ocean.currents gap)
        { "poly", h = 0, pts = { { -208, -62 }, { -118, -62 }, { -112, 40 }, { -212, 40 } } },
        -- the LOWER GROVE (0)
        { "poly", h = 0, pts = { { -232, 40 }, { -110, 40 }, { -40, 22 }, { 60, 38 }, { 160, 8 }, { 232, 58 }, { 240, 178 }, { 168, 236 },
          { 70, 216 }, { 10, 250 }, { -70, 238 }, { -150, 252 }, { -214, 222 }, { -244, 150 } } },
        { "path", h = 0, w = 44, pts = { { -90, 220 }, { -66, 262 }, { -60, 292 } } },   -- the way on (south-west, toward the camera)
        { "disc", 196, 120, 40, h = 0 },             -- the east hollow
        -- rock pillars and teeth in the grove (the room is not a box: pillars, narrows)
        { "cut", 86, 124, 26 }, { "cut", -128, 148, 20 }, { "cut", 20, 30, 16 }, { "cut", 150, 220, 18 }, { "cut", -230, 60, 18 },
        -- (shape standard: more teeth and nooks - the grove winds round them)
        { "cut", -10, 160, 14 }, { "cut", 190, 30, 12 }, { "cut", -190, 180, 14 }, { "cut", 60, 64, 10 }, { "cut", -20, -244, 12 }, { "cut", 124, -250, 12 },
        { "disc", -90, -300, 22, h = 60 }, { "disc", 160, -296, 24, h = 60 }, { "disc", 236, 236, 20, h = 0 }, { "disc", -236, 236, 20, h = 0 },
      },
      ramps = { { 150, -206, 206, -130, 60, 30, axis = "z" } },   -- the slope from the shelf down to the terrace
      face = { h = 120, over = 16, amp = 14, scale = 32, low = 16, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 176, 214, 222 }, drips = 18, topDark = 0.7, seed = 51 },
      ledge = { amp = 6, tex = ROCK, tint = { 186, 220, 228 } },
    },
    boulders = { { -230, 200, 14, 10 }, { 240, 70, 16, 12 }, { 210, 210, 12, 9 }, { -100, 30, 10, 7 }, { 30, 230, 10, 7 }, { -200, -230, 12, 8, y = 60 },
      { 190, -250, 14, 10, y = 60 }, { -10, -290, 12, 9, y = 60 }, { 150, -150, 9, 6, y = 30 }, { -20, -92, 8, 6, y = 30 } },
    -- THE JET MANIFOLD: wheel A / wheel B (vars) -> the outlet
    manifold = { id = "kelp", a = "lq05.va", b = "lq05.vb", table = { ["00"] = "E", ["01"] = "S", ["10"] = "W", ["11"] = "N" } },
    currents = {
      { id = "east_run", x0 = -124, z0 = -152, x1 = 40, z1 = -52, y = 30, dir = { 1, 0 }, speed = 120, out = "E" },     -- sweeps the terrace east
      { id = "west_run", x0 = -124, z0 = -152, x1 = 40, z1 = -52, y = 30, dir = { -1, 0 }, speed = 70, out = "W" },     -- blows toward the lip (harmless)
      { id = "drop_chute", x0 = -196, z0 = -84, x1 = -126, z1 = 60, dir = { 0, 1 }, speed = 130, out = "S",
        gap = { -210, -60, -112, 38 } },                                                                                  -- down the chute
      { id = "lift_chute", x0 = -196, z0 = -84, x1 = -126, z1 = 60, dir = { 0, -1 }, speed = 120, out = "N",
        gap = { -210, -60, -112, 38 } },                                                                                  -- back up
    },
    wheels = {
      { id = "wa", x = 52, z = -150, f = 0, var = "lq05.va", y = 30, good = "S" }, { id = "wb", x = 82, z = -150, f = 0, var = "lq05.vb", y = 30, good = "S" },
      { id = "wa2", x = -78, z = 70, f = 0, var = "lq05.va", y = 0, good = "N" }, { id = "wb2", x = -48, z = 70, f = 0, var = "lq05.vb", y = 0, good = "N" },
    },
    glows = {
      { -186, 8, -282, 9, c = { 0.3, 0.95, 1.0 } }, { -140, 66, -292, 7, c = { 0.5, 0.8, 1.0 } }, { 70, 66, -296, 8, c = { 0.95, 0.5, 0.9 } },
      { 196, 66, -260, 7, c = { 0.3, 1.0, 0.8 } }, { -206, 36, -120, 8, c = { 0.3, 0.95, 1.0 } }, { 160, 36, -100, 7, c = { 0.95, 0.6, 0.85 } },
      { -226, 6, 120, 9, c = { 0.4, 1.0, 0.85 } }, { 214, 6, 150, 9, c = { 0.95, 0.55, 0.9 } }, { 100, 6, 160, 7, c = { 0.3, 0.9, 1.0 } },
      { -120, 6, 190, 7, c = { 0.9, 0.5, 1.0 } }, { -84, 6, 268, 8, c = { 0.35, 1.0, 0.9 } }, { -36, 6, 268, 8, c = { 0.35, 1.0, 0.9 } },
    },
    jellies = { { -40, -220, 110, 7 }, { 120, -40, 80, 6, c = { 0.5, 0.85, 1.0 } }, { -160, 120, 60, 6 }, { 60, 120, 70, 7, c = { 0.95, 0.6, 0.8 } } },
  },
  look = { cam = { dist = 250, pitch = 0.78 } },
  obstacles = {
    { id = "lq05_board", kind = "sign", x = 104, y = 30, z = -146, look = "lq05.board", piece = "signage.chalkboard", f = 0 },
    { id = "lq05_dropoff_sign", kind = "sign", x = -126, y = 60, z = -276, look = "lq05.anchor_line", f = 0, piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq05_nerise", char = 49, x = 120, y = 0, z = 120, f = 270, trainer = "lq05.nerise", sight = 70, name = "lq05.nerise_name" },
  },
  triggers = {
    { id = "lq05_aid", x = -110, y = 60, z = -268, w = 18, d = 12, h = 30, script = "lq05.first_aid" },   -- the divers' air station (a rest: never stranded without a DIVE user)
    { id = "lq05_arrive", x = -168, y = 60, z = -246, w = 60, d = 16, h = 30, script = "lq05.arrive_shelf", when = { flag = "lq05.seen_shelf", is = false } },
    { id = "lq05_wheel_a", x = 52, y = 30, z = -138, w = 18, d = 10, h = 30, script = "lq05.wheel_a" },
    { id = "lq05_wheel_b", x = 82, y = 30, z = -138, w = 18, d = 10, h = 30, script = "lq05.wheel_b" },
    { id = "lq05_wheel_a2", x = -78, y = 0, z = 82, w = 18, d = 10, h = 30, script = "lq05.wheel_a" },
    { id = "lq05_wheel_b2", x = -48, y = 0, z = 82, w = 18, d = 10, h = 30, script = "lq05.wheel_b" },
    { id = "lq05_down", x = -60, y = 0, z = 80, w = 120, d = 10, h = 30, script = "lq05.down_grove", when = { flag = "lq05.chute", is = false } },
  },
  zones = { { id = "lq05_shelf_wild", x = 120, y = 0, z = 180, w = 160, d = 70, h = 30, table = "dex_post.deep_dive", rate = 0.03 } },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.sea_fan", x = 196, y = 0, z = 86, f = -142, scale = 1.03, solid = false }, { id = "un_2", piece = "reef1.sea_fan", x = -234, y = 0, z = 126, f = 68, scale = 1.19, solid = false },
    { id = "un_3", piece = "reef1.sea_fan", x = 86, y = 0, z = 86, f = -180, scale = 1.10, solid = false }, { id = "un_4", piece = "reef1.sea_fan", x = 166, y = 60, z = -254, f = -63, scale = 1.44, solid = false },
    { id = "un_5", piece = "reef1.kelp_short", x = 56, y = 0, z = 146, f = 300, scale = 1.08, solid = false }, { id = "un_6", piece = "reef1.kelp_short", x = -54, y = 60, z = -234, f = 114, scale = 1.03, solid = false },
    { id = "un_7", piece = "reef1.kelp_short", x = 106, y = 60, z = -294, f = 206, scale = 1.15, solid = false }, { id = "un_8", piece = "reef1.kelp_short", x = 196, y = 30, z = -114, f = 270, scale = 1.11, solid = false },
    { id = "un_9", piece = "reef1.kelp_short", x = -164, y = 0, z = 226, f = 95, scale = 0.95, solid = false }, { id = "un_10", piece = "reef1.tube_sponge", x = 36, y = 0, z = 216, f = 67, scale = 0.89, solid = false },
    { id = "un_11", piece = "reef1.tube_sponge", x = -174, y = 0, z = 156, f = 147, scale = 0.87, solid = false }, { id = "un_12", piece = "reef1.tube_sponge", x = 126, y = 60, z = -224, f = 59, scale = 0.91, solid = false },
    { id = "un_13", piece = "reef1.coral_stag", x = -14, y = 0, z = 136, f = 164, scale = 1.19, solid = false }, { id = "un_14", piece = "reef1.coral_stag", x = -134, y = 60, z = -174, f = 14, scale = 1.01, solid = false },
    { id = "un_15", piece = "reef1.coral_stag", x = 56, y = 60, z = -184, f = 9, scale = 0.95, solid = false }, { id = "un_16", piece = "reef1.anemone", x = -14, y = 0, z = 236, f = 356, scale = 1.10, solid = false },
    { id = "un_17", piece = "reef1.anemone", x = 156, y = 0, z = 46, f = 248, scale = 1.06, solid = false }, { id = "un_18", piece = "reef1.anemone", x = 56, y = 30, z = -94, f = 183, scale = 1.02, solid = false },
    { id = "un_19", piece = "reef1.anemone", x = -24, y = 60, z = -174, f = 340, scale = 1.16, solid = false }, { id = "un_20", piece = "reef1.coral_table", x = 216, y = 0, z = 146, f = 318, scale = 0.96, solid = false },
    { id = "un_21", piece = "reef1.coral_table", x = -64, y = 0, z = 196, f = 341, scale = 1.08, solid = false }, { id = "un_22", piece = "reef1.kelp_mid", x = 116, y = 30, z = -84, f = 280, scale = 0.85, solid = false },
    { id = "un_23", piece = "reef1.kelp_mid", x = 96, y = 0, z = 206, f = 14, scale = 0.98, solid = false }, { id = "un_24", piece = "reef1.kelp_mid", x = 106, y = 0, z = 36, f = 220, scale = 0.83, solid = false },
    { id = "un_25", piece = "reef1.kelp_mid", x = 156, y = 0, z = 186, f = 184, scale = 0.91, solid = false }, { id = "un_26", piece = "reef1.kelp_mid", x = -84, y = 0, z = 246, f = 127, scale = 1.03, solid = false },
    { id = "un_27", piece = "reef1.kelp_mid", x = 6, y = 60, z = -234, f = 199, scale = 0.96, solid = false }, { id = "un_28", piece = "reef1.shell_bed", x = -164, y = 0, z = 76, f = 137, scale = 0.87, solid = false },
    { id = "un_29", piece = "reef1.shell_bed", x = 126, y = 0, z = 146, f = 357, scale = 0.88, solid = false }, { id = "un_30", piece = "reef1.shell_bed", x = 36, y = 60, z = -274, f = 191, scale = 0.96, solid = false },
    -- /under1
    -- the drop-off: the remnant's anchor line down from the trench above, a buoy on its line, crates they lowered
    { id = "drop_anchor", piece = "original2.anchor", x = -196, y = 60, z = -286, f = 20 },
    { id = "drop_buoy", seat = false, piece = "original2.buoy", x = -150, y = 92, z = -292, f = 0, solid = false },
    { id = "drop_crates", piece = "cipher_lab.metal_crates", x = -110, y = 60, z = -290, f = 0, scale = 0.6 },
    { id = "drop_lamp", piece = "lights.barrel_lantern", x = -132, y = 60, z = -248, f = 0, solid = false },
    -- the shelf's back wall: kelp stands and coral in clusters, barnacled rocks
    { id = "u_kelp1", piece = "original3.kelp_tall", x = -60, y = 60, z = -292, f = 0, solid = false },
    { id = "u_kelp2", piece = "original3.kelp_tall", x = -30, y = 60, z = -300, f = 40, solid = false, scale = 1.2 },
    { id = "u_kelp3", piece = "original3.kelp_tall", x = 30, y = 60, z = -290, f = 80, solid = false, scale = 0.9 },
    { id = "u_kelp4", piece = "original3.kelp_tall", x = 86, y = 60, z = -298, f = 10, solid = false, scale = 1.3 },
    { id = "u_kelp5", piece = "original3.kelp_tall", x = 150, y = 60, z = -286, f = 120, solid = false },
    { id = "u_weed1", piece = "original.seaweed", x = 0, y = 60, z = -270, f = 30, solid = false },
    { id = "u_weed2", piece = "original.seaweed", x = 120, y = 60, z = -262, f = 200, solid = false, scale = 1.2 },
    { id = "u_coral1", piece = "original.coral_rock", x = 186, y = 60, z = -262, f = 0 },
    { id = "u_coral2", piece = "original.coral_rock", x = -60, y = 60, z = -250, f = 120, scale = 0.8 },
    { id = "u_barn1", piece = "original3.barnacle_rock", x = 210, y = 60, z = -236, f = 30 },
    -- the terrace: the manifold (the remnant's pump on its skid, pipes, a red work lamp), kelp along the back
    { id = "man_pump", piece = "cipher_lab.machine_pipes", x = 70, y = 30, z = -170, f = 0, scale = 0.55 },
    { id = "man_lamp", piece = "lights.barrel_lantern", x = 98, y = 30, z = -156, f = 0, solid = false }, -- audit k1 (HIGH b FLAT: the red bar sat on the ledge): a lantern on the bay floor
    { id = "man_pipe", piece = "under.pipe_straight", x = -30, y = 30, z = -146, f = 90, solid = false, scale = 0.9 },
    { id = "man_pipe2", piece = "under.pipe_elbow", x = -150, y = 30, z = -136, f = 0, solid = false, scale = 0.8 },
    { id = "man_cyl", piece = "cipher_lab.steel_cylinders", x = 126, y = 30, z = -150, f = 0, scale = 0.6 },
    { id = "t_kelp1", piece = "original3.kelp_tall", x = -100, y = 30, z = -138, f = 0, solid = false, scale = 0.8 },
    { id = "t_kelp2", piece = "original3.kelp_tall", x = 0, y = 30, z = -140, f = 50, solid = false, scale = 0.9 },
    { id = "t_weed1", piece = "original.seaweed", x = -190, y = 30, z = -120, f = 0, solid = false },
    { id = "t_coral", piece = "original.coral_rock", x = 30, y = 30, z = -150, f = 60, scale = 0.7 },
    -- the grove: kelp forests clustered round the pillars, coral and barnacles at the walls' feet, a sunk rowboat
    { id = "g_kelp1", piece = "original3.kelp_tall", x = 60, y = 0, z = 100, f = 0, solid = false, scale = 1.4 },
    { id = "g_kelp2", piece = "original3.kelp_tall", x = 110, y = 0, z = 100, f = 90, solid = false, scale = 1.2 },
    { id = "g_kelp3", piece = "original3.kelp_tall", x = 70, y = 0, z = 152, f = 30, solid = false, scale = 1.5 },
    { id = "g_kelp4", piece = "original3.kelp_tall", x = -150, y = 0, z = 130, f = 200, solid = false, scale = 1.3 },
    { id = "g_kelp5", piece = "original3.kelp_tall", x = -110, y = 0, z = 170, f = 140, solid = false, scale = 1.1 },
    { id = "g_kelp6", piece = "original3.kelp_tall", x = 200, y = 0, z = 60, f = 10, solid = false, scale = 1.3 },
    { id = "g_kelp7", piece = "original3.kelp_tall", x = -220, y = 0, z = 100, f = 60, solid = false, scale = 1.2 },
    { id = "g_kelp8", piece = "original3.kelp_tall", x = 0, y = 0, z = 50, f = 300, solid = false },
    { id = "g_weed1", piece = "original.seaweed", x = 30, y = 0, z = 200, f = 0, solid = false, scale = 1.3 },
    { id = "g_weed2", piece = "original.seaweed", x = -180, y = 0, z = 210, f = 90, solid = false },
    { id = "g_weed3", piece = "original.seaweed", x = 170, y = 0, z = 180, f = 180, solid = false, scale = 1.2 },
    { id = "g_coral1", piece = "original.coral_rock", x = 214, y = 0, z = 130, f = 0, scale = 1.2 },
    { id = "g_coral2", piece = "original.coral_rock", x = -200, y = 0, z = 60, f = 90 },
    { id = "g_coral3", piece = "original.coral_rock", x = 120, y = 0, z = 210, f = 200, scale = 0.9 },
    { id = "g_barn1", piece = "original3.barnacle_rock", x = -40, y = 0, z = 200, f = 0 },
    { id = "g_barn2", piece = "original3.barnacle_rock", x = 150, y = 0, z = 30, f = 70, scale = 0.8 },
    { id = "g_boat", seat = false, piece = "original2.rowboat", x = 170, y = 0, z = 150, f = 130, solid = false },
    { id = "g_crates", piece = "reef1.crate_sunk", x = -20, y = 0, z = 100, f = 20, scale = 0.98 },
    { id = "g_lamp", piece = "lights.barrel_lantern", x = -100, y = 0, z = 250, f = 0, solid = false },
    -- (kyogre2: the item box is no longer a solid prop here - its collider kept Wes beyond the 16 u reach, the user's
    -- "can't open the item boxes": plus/ocean/OceanField stands the disc's box at the find, RoadFinds' small collider)
  },
  finds = {
    { id = "shelf_f1", x = 210, z = 104, f = 270, item = 21, n = 1 },                 -- FULL RESTORE (the east hollow's box)
    { id = "shelf_f2", x = 58, z = -284, item = 111, n = 1, hidden = true },  -- HEART SCALE (the shelf's kelp alcove)
  },
  doors = {
    { id = "to_seabed", x = -200, y = 60, z = -290, r = 12, to = { room = "plus:sea_s1_deep", entry = 6 } },
    { id = "to_trench", x = -60, y = 0, z = 292, r = 12, to = { room = "plus:lq05_trench", entry = 1 } },
  },
}
