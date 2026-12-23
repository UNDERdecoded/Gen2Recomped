-- COLOSSEUM+ REGISTEEL round 1 room "plus:lq12_magnet": RUSTGATE's DEEP LAB - THE MAGNET GALLERY (LQ12 "The Deep Lab",
-- COLOSSEUM_PLUS.md 28). An old ore STOPE - the black drop where the mine's richest vein was hollowed out - crossed by
-- VOSSLER's MAGNET FLOOR: steel plates on girders, red (N) or blue (S), an arrow in each (plus/deeplab/DeepRules / DeepField /
-- DeepLook; original). Pyrite's red rock round it (sculpted, plus/lava/LavaRock), the Cipher lab's deck plates on the
-- landings (D1_labo_B1), the Under's girders and lamps, by reference.
--   * PUZZLE 2 - THE MAGNET PLATES: Wes's CHARGE (+ var lq12.charge, swapped at the CHARGE POSTS and at the entry post);
--     a plate of his own pole REPELS him along its arrow - over the drop, turned by any plate of the same pole he meets - and
--     sets him down on the first floor / post / plate of the other pole; a plate of the other pole HOLDS him like floor. A
--     ride off into rock or off the grid = the FALL (the safety net, back to the last post, a scrape). The grid has no trap
--     cell (every reachable spot leads back to a post - tests/colosseum_registeel1_test.lua); the plan from the entry post is
--     17 moves with 3 swaps.
--   * MAGNET TECH IONE (+ Shadow MAGNETON) on the north landing (sight).
--   * THE SERVICE CATWALK along the east wall: folded until its lever on the north landing is thrown - the way back.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local HUB = { any = { { flag = "lq12.hub" }, { flag = "lq12.takeover" } } }
return {
  kind = "room",
  id = "plus:lq12_magnet",
  base = "M2_houseA_1F",
  title = "DEEP LAB - MAGNET GALLERY",
  -- 1 = down the upper floor's north stair (the south landing); 2 = back from the laser hall (the north landing)
  entries = { { 0, 0, 214, 180 }, { 0, 0, -290, 0 } },
  ground = {
    kind = "cave", x0 = -220, z0 = -330, x1 = 220, z1 = 260,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = LPLATE },
    plates = { { -40, 92, 40, 130, 0.6 }, { -40, -250, 40, -204, 0.6 }, { 152, -200, 194, 90, 0.6 } },
    levels = {
      { -136, -322, -70, -270, 14 },     -- the north landing's tech platform (west)
      { 70, -322, 136, -270, 14 },       -- and its east twin (the lever's)
    },
    ramps = {
      { -136, -270, -100, -244, 14, 0, axis = "z" },
      { 100, -270, 136, -244, 14, 0, axis = "z" },
    },
    clear = { 0.03, 0.025, 0.03 },
    light = { amb = { 0.42, 0.38, 0.4 }, inf = { { 0.25, 0.85, 0.45, 0.55, 0.52, 0.58 } },
      pts = { { 0, 40, 200, 0.95, 0.72, 0.48, k = { 1, 0.003, 0.00006 } }, { 0, 70, -60, 0.75, 0.75, 0.95, k = { 1, 0.002, 0.00003 } },
        { -100, 40, -60, 1.0, 0.35, 0.3, k = { 1, 0.004, 0.0001 } }, { 100, 40, -60, 0.35, 0.5, 1.0, k = { 1, 0.004, 0.0001 } },
        { 0, 44, -270, 0.95, 0.7, 0.45, k = { 1, 0.003, 0.00006 } }, { 174, 30, -60, 0.8, 0.6, 0.4, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.05, 0.04, 0.045 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -200, z = 180, r = 12, h = 14 }, { x = 200, z = 170, r = 12, h = 14 }, { x = -190, z = -270, r = 12, h = 16 } },
    },
    polish = { doorways = { { x = 0, z = -334, y = 0, f = 0, kind = "door", w = 22, h = 28, depth = 4, jamb = 5 } }, -- polishD doorways (polish/DoorwayB): the lab door's frame round the game's door panel
      
      faces = { inset = 5, peaks = 22, tint = { 196, 150, 126 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = -90, z = 180, r = 30, s = "ash", tint = { 150, 118, 96 } }, { x = 90, z = -290, r = 30, s = "ash", tint = { 150, 118, 96 } } },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 80, low = 14, seed = 131, run = 30,
    open = {
      { -16, 56, 16, 90 },              -- the entry post's cell (the grid's start)
      { -112, -168, 112, 56 },          -- THE MAGNET FLOOR (exact; its gaps / rock cells are blocks - DeepLink)
      { -16, -204, 16, -168 },          -- the grid's goal cell
      { 150, -204, 198, 90 },           -- the SERVICE CATWALK along the east wall (built)
      { -136, -322, -70, -270 }, { 70, -322, 136, -270 },   -- the north landing's tech platforms (built)
    },
    paths = {
      { pts = { { 0, 262 }, { -8, 200 }, { 0, 120 }, { 0, 92 } }, w = { 90, 150, 120, 60 } },          -- the south landing
      { pts = { { 60, 150 }, { 130, 120 }, { 174, 92 } }, w = { 50, 46, 44 } },                         -- to the catwalk's foot
      { pts = { { 0, -200 }, { 0, -250 }, { -10, -300 }, { 0, -330 } }, w = { 70, 170, 190, 70 } },     -- the north landing
      { pts = { { 60, -230 }, { 130, -220 }, { 174, -206 } }, w = { 50, 46, 44 } },                     -- to the catwalk's head
    },
    discs = { { -90, 200, 42 }, { 90, 196, 40 }, { -110, -284, 42 }, { 110, -288, 42 }, { 174, 140, 24 } },
    pillars = { { -60, 160, 10 }, { 56, 166, 10 } },
  },
  look = {
    cam = { dist = 260, pitch = 0.86 },
    cave = {
      pts = { { -220, 256 }, { -220, 60 }, { -220, -150 }, { -214, -290 }, { -180, -328 }, { -60, -330 }, { 60, -330 }, { 180, -328 },
        { 214, -290 }, { 220, -150 }, { 220, 60 }, { 220, 256 } },
      h = 190, over = 12, amp = 16, scale = 30, foot = 4, tile = 46, seed = 133, drips = 12,
      tex = ROCK, crownTex = ROCK, crown = 210, tint = { 180, 130, 112 }, topDark = 0.85,
      lip = { pts = { { -230, -26 }, { 26, 230 } }, z = 250, h = 6, r = 8 },
      apron = { z = 248, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -196, 150, 12, 8, s = 3.2 }, { -196, -120, 10, 7, s = 3 }, { 206, -260, 10, 7, s = 3 } },
    pools = { { 0, 200, 46, c = { 1.0, 0.75, 0.45 }, a = 0.24 }, { 0, -270, 46, c = { 1.0, 0.72, 0.45 }, a = 0.22 }, { 174, -60, 26, c = { 1.0, 0.7, 0.45 }, a = 0.18 } },
    dust = { rate = 10, x0 = -200, z0 = -320, x1 = 200, z1 = 250, h = 40, c = { 0.9, 0.8, 0.7 }, a = 0.28, wind = 1.2 },
    mist = { { -60, -60, 90, y = -2, c = { 0.25, 0.2, 0.22 }, a = 0.14, rise = 3, top = 30 }, { 60, -40, 90, y = -2, c = { 0.25, 0.2, 0.22 }, a = 0.14, rise = 3, top = 30 } },
    grade = { 0.16, 0.08, 0.07, 0.05, vignette = 0.45, vr = 0.02, vg = 0.012, vb = 0.02 },
  },
  lava = {
    ns = "lq12",
    conduits = {
      { pts = { { -210, 90, 230 }, { -210, 90, -300 }, { -60, 100, -326 } }, r = 3.4, lit = HUB },
      { pts = { { 210, 90, 230 }, { 210, 90, -300 }, { 60, 100, -326 } }, r = 3.4, lit = HUB },
    },
    glows = {
      { -112, 6, -56, 60, c = { 1.0, 0.25, 0.2 }, a = 0.14, pulse = 1.8 }, { 112, 6, -56, 60, c = { 0.3, 0.5, 1.0 }, a = 0.14, pulse = 2.1 },
      { 0, 70, 226, 20, c = { 1.0, 0.85, 0.6 }, a = 0.25, pulse = 0.8 },
    },
  },
  deep = {
    magnet = {
      x0 = -144, z0 = -200, cell = 32,
      rows = {
        "## ## ## ## GG ## ## ## ##",
        "## __ __ n> n^ __ __ __ ##",
        "## __ n< __ __ .. CC .. ##",
        "## __ __ n< s^ .. __ __ ##",
        "## n^ s< .. __ sv n< __ ##",
        "## __ __ __ __ n> s^ __ ##",
        "## __ n> n< n< CC .. .. ##",
        "## __ CC __ s< __ s^ n> ##",
        "## ## ## ## SS ## ## ## ##",
      },
    },
    -- the SERVICE CATWALK's gate: folded (shut) until the north landing's lever is thrown
    shutters = { { id = "catwalk", x0 = 146, z0 = 66, x1 = 202, z1 = 80, open = { flag = "lq12.catwalk" }, h = 30 } },
  },
  obstacles = {
    { id = "lq12_magnet_board", kind = "sign", x = 60, y = 0, z = 110, f = 0, look = "lq12.magnet_rule", piece = "signage.chalkboard" },
    { id = "lq12_catwalk_board", kind = "sign", x = 176, y = 0, z = 108, f = 0, look = "lq12.magnet_board", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq12_ione", char = 29, x = 0, y = 0, z = -270, f = 0, trainer = "lq12.ione", sight = 64, name = "lq12.ione_name" },
  },
  triggers = {
    { id = "lq12_magnet_in", x = 0, y = 0, z = 196, w = 80, d = 14, script = "lq12.magnet_in", when = { flag = "lq12.seen_magnet", is = false } },
    { id = "lq12_aid_mag", x = -96, y = 0, z = 214, w = 16, d = 12, script = "lq12.first_aid" },   -- the crew's locker on the south landing
    -- the charge posts (the grid's CC cells) and the entry post (the start cell)
    { id = "lq12_post_s", x = 0, y = 0, z = 72, w = 14, d = 14, script = "lq12.post" },
    { id = "lq12_post_1", x = -64, y = 0, z = 40, w = 14, d = 14, script = "lq12.post" },
    { id = "lq12_post_2", x = 32, y = 0, z = 8, w = 14, d = 14, script = "lq12.post" },
    { id = "lq12_post_3", x = 64, y = 0, z = -120, w = 14, d = 14, script = "lq12.post" },
    { id = "lq12_mag_goal", x = 0, y = 0, z = -192, w = 24, d = 12, script = "lq12.mag_goal", when = { flag = "lq12.crossed", is = false } },
    { id = "lq12_catwalk", x = 160, y = 0, z = -222, w = 18, d = 14, script = "lq12.catwalk" },
  },
  props = {
    { id = "pD2_d1", piece = "under.crate_pair", x = 60, y = 0, z = 182, f = 270, scale = 0.75, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "cipher_lab.metal_crates", x = -43, y = 0, z = 144, f = 285, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "under.barrel", x = -87, y = 0, z = 173, f = 105, scale = 0.86, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.duct_block", x = 15, y = 0, z = 105, f = 105, scale = 0.73, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "under.barrels_pair", x = 101, y = 0, z = 171, f = 270, scale = 0.73, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.crate_pair", x = 103, y = 0, z = 145, f = 285, scale = 0.95, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "r1d_1", piece = "under.barrels_shadow", x = -109, y = 0, z = 246, f = 194, scale = 0.84, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_2", piece = "cipher_lab.floor_clamp", x = -117, y = 0, z = 235, f = 352, scale = 0.72, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_3", piece = "under.barrel", x = 103, y = 0, z = 238, f = 347, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_4", piece = "under.metal_box", x = 100, y = 0, z = 233, f = 42, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_5", piece = "interiors.crate_stack_small", x = 114, y = 0, z = 240, f = 159, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_6", piece = "cipher_lab.floor_clamp", x = -68, y = 0, z = 104, f = 318, scale = 0.67, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_7", piece = "interiors.crate_stack_small", x = -71, y = 0, z = 112, f = 233, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_8", piece = "cipher_lab.floor_clamp", x = -70, y = 0, z = 104, f = 184, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_9", piece = "under.barrels_shadow", x = 55, y = 0, z = 104, f = 75, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_10", piece = "cipher_lab.floor_clamp", x = 52, y = 0, z = 103, f = 310, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_11", piece = "cipher_lab.duct_block", x = -151, y = 0, z = -293, f = 116, scale = 0.57, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_12", piece = "under.barrels_shadow", x = -149, y = 0, z = -301, f = 26, scale = 0.87, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_13", piece = "cipher_lab.floor_clamp", x = 156, y = 0, z = -310, f = 255, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_14", piece = "cipher_lab.steel_cylinder", x = 142, y = 0, z = -300, f = 278, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_15", piece = "cipher_lab.duct_block", x = 139, y = 0, z = -294, f = 146, scale = 0.57, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_16", piece = "under.barrels_shadow", x = -52, y = 0, z = -210, f = 310, scale = 0.74, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_17", piece = "interiors.crate_stack_small", x = -66, y = 0, z = -225, f = 337, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_18", piece = "under.barrels_shadow", x = -62, y = 0, z = -214, f = 134, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_19", piece = "cipher_lab.duct_block", x = 57, y = 0, z = -216, f = 93, scale = 0.54, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_20", piece = "under.metal_box", x = 68, y = 0, z = -222, f = 137, scale = 0.74, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_21", piece = "cipher_lab.metal_crate", x = 69, y = 0, z = -211, f = 183, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_22", piece = "interiors.crate_stack_small", x = 189, y = 0, z = 106, f = 108, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_23", piece = "cipher_lab.metal_crate", x = 181, y = 0, z = 101, f = 87, scale = 0.63, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_24", piece = "under.metal_box", x = 185, y = 0, z = 106, f = 97, scale = 0.82, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_25", piece = "cipher_lab.metal_crate", x = -117, y = 0, z = 132, f = 350, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_26", piece = "under.metal_box", x = -121, y = 0, z = 141, f = 333, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_27", piece = "under.barrels_shadow", x = -120, y = 0, z = 143, f = 239, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    -- the south landing: the stair foot, lamps, the crew's gear
    { id = "s_frame_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = 250, f = 0 },
    { id = "s_frame_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = 250, f = 0 },
    { id = "s_lamp_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 108, f = 0, solid = false },
    { id = "s_lamp_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 108, f = 0, solid = false },
    { id = "s_crates", piece = "cipher_lab.metal_crates", x = -110, y = 0, z = 236, f = 90, scale = 0.7 },
    { id = "s_cyls", piece = "cipher_lab.steel_cylinders", x = 110, y = 0, z = 232, f = 270, scale = 0.7 },
    { id = "s_box", piece = "under.metal_box", x = -96, y = 0, z = 120, f = 30, scale = 0.7, solid = false },
    { id = "s_locker", piece = "interiors.locker", x = -96, y = 0, z = 226, f = 0, scale = 0.7 },
    { id = "s_drums", piece = "under.barrels_pair", x = 96, y = 0, z = 126, f = 270, scale = 0.8, solid = false },
    -- the stope: girders standing in the drop at its corners, work lamps on the rock
    { id = "g_girder_sw", piece = "under.girder_tower", x = -128, y = -60, z = 70, f = 0, scale = 0.45, solid = false },
    { id = "g_girder_se", piece = "under.girder_tower", x = 128, y = -60, z = 70, f = 0, scale = 0.45, solid = false },
    { id = "g_girder_nw", piece = "under.girder_tower", x = -128, y = -60, z = -186, f = 0, scale = 0.45, solid = false },
    { id = "g_girder_ne", piece = "under.girder_tower", x = 128, y = -60, z = -186, f = 0, scale = 0.45, solid = false },
    { id = "g_bar_n", piece = "lights.red_light_bar", x = 0, y = 36, z = -331, f = 0, solid = false }, -- polishD
    { id = "g_tube_w", piece = "lights.tube_light_b", x = -212, y = 50, z = -60, f = 90, solid = false },
    { id = "g_tube_e", piece = "lights.tube_light_b", x = 212, y = 50, z = -60, f = 270, solid = false },
    -- the catwalk: its rail posts, the lever's post
    { id = "k_post1", piece = "cipher_lab.pipe_post_b", x = 196, y = 0, z = 40, f = 270 },
    { id = "k_post2", piece = "cipher_lab.pipe_post_b", x = 196, y = 0, z = -80, f = 270 },
    { id = "k_lever", piece = "cipher_lab.pipe_post_b", x = 170, y = 0, z = -236, f = 0 },
    -- the north landing: the tech's bench, machines, crates
    { id = "n_desk", piece = "interiors.desk_b", x = -104, y = 14, z = -300, f = 0, scale = 0.8 },
    { id = "n_mach", piece = "cipher_lab.machine_pipes", x = 104, y = 14, z = -304, f = 0, scale = 0.8 },
    { id = "n_crates", piece = "cipher_lab.metal_crates", x = -130, y = 0, z = -220, f = 90, scale = 0.6 },
    { id = "n_lamp_w", piece = "lights.barrel_lantern", x = -50, y = 0, z = -214, f = 0, solid = false },
    { id = "n_lamp_e", piece = "lights.barrel_lantern", x = 50, y = 0, z = -214, f = 0, solid = false },
    -- polishD (removed) { id = "n_frame_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = -326, f = 0 },
    -- polishD (removed) { id = "n_frame_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = -326, f = 0 },
    { id = "mag_box1", model = "t_box_00", x = 120, y = 0, z = -226, f = 270, solid = true },
  },
  finds = {
    { id = "mag_f1", x = 120, z = -226, item = 208, n = 1 },               -- MAGNET (the north landing)
    { id = "mag_f2", x = -120, z = 200, item = 21, n = 1, hidden = true }, -- HYPER POTION
  },
  doors = {
    { id = "to_upper", x = 0, y = 0, z = 258, r = 10, to = { room = "plus:lq12_upper", entry = 3 } },
    { id = "to_lasers", _bld = "polishD", stepIn = true, look = { room = "D1_out", set = 2, x = 0, y = 0, z = -332.8, f = 0 }, x = 0, y = 0, z = -328, r = 10, to = { room = "plus:lq12_lasers", entry = 1 } }, -- polishD
  },
}
