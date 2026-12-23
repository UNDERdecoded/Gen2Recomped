-- COLOSSEUM+ REGISTEEL round 1 room "plus:lq12_upper": RUSTGATE's DEEP LAB, LEVEL FOUR - THE UPPER FLOOR (LQ12 "The Deep Lab",
-- COLOSSEUM_PLUS.md 28). VOSSLER's lab is CUT INTO THE MINE's RED ROCK (Pyrite's rock and dirt by reference, the rock drawn
-- sculpted - plus/lava/LavaShape -> polish/PolishShape cave, plus/lava/LavaRock) and lined with the Cipher lab's own floor,
-- panels and machines (D1_labo_B1, the disc's terminals with live screens - DiscSets D1_garage_1F set 3), the Under's
-- girders and lamps; ORIGINAL (plus/deeplab/DeepLook, plus/lava/LavaLook): the STEEL SHUTTERS, the lab's SECURITY LINES
-- (violet with the remnant's Shadow energy, gold once the hub is re-keyed).
-- The plan is no box: a raised LANDING where the cage comes down (south), a west passage to the mine's FREIGHT STAIR, the
-- SHUTTER CORRIDOR running north with a BARRACKS WING off it to the west and the SECURITY HUB's chamber to the east, then
-- BRASK's NORTH HALL with two raised lookout galleries either side of the stair head.
--   * shutter A (z 132): a STEEL type standing; shutter B (z 28): a STEEL type at the HEAD of the party; shutter C (z -86): a
--     STEEL lead AND the hub re-keyed (plus/deeplab/DeepRules.shutter; the lab's TEST UNIT stands in when the party has no
--     STEEL type at all - never a soft-lock);
--   * the BARRACKS (west): SQUAD GUARD PELL (sight), the guards' MEDICAL LOCKER;
--   * the SECURITY HUB (east): SQUAD GUARD MAURA (sight), the HUB - the TAKEOVER's first step (a LIGHT POKeMON);
--   * the NORTH HALL: BRASK at the stair head (the reveal scene; a double battle; his back door - down the stair).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local HUB = { any = { { flag = "lq12.hub" }, { flag = "lq12.takeover" } } }
return {
  kind = "room",
  id = "plus:lq12_upper",
  base = "M2_houseA_1F",
  title = "DEEP LAB - UPPER FLOOR",
  -- 1 = off the OLD SHAFT's cage (the landing); 2 = up the mine's FREIGHT STAIR (west passage); 3 = back up from the magnet
  -- gallery (the north stair); 4 = off VOSSLER's SERVICE LIFT (the north hall's east gallery foot)
  entries = { { 0, 8, 204, 180 }, { -182, 0, 186, 90 }, { 0, 0, -266, 0 }, { 128, 0, -150, 270 } },
  ground = {
    kind = "cave", x0 = -200, z0 = -300, x1 = 200, z1 = 240,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = LPLATE }, -- the mine's own dirt underfoot; the lab's deck plates where it built
    plates = { { -44, 192, 44, 236, 0.6 }, { -26, -96, 26, 150, 0.6 }, { 124, -50, 176, -6, 0.6 } },
    levels = {
      { -44, 192, 44, 236, 8 },          -- the cage's LANDING (raised)
      { -168, -286, -96, -196, 20 },     -- the west lookout gallery
      { 96, -286, 168, -196, 20 },       -- the east lookout gallery
    },
    ramps = {
      { -44, 168, 44, 192, 0, 8, axis = "z" },     -- down off the landing (8 at its foot -> 0 north)
      { -150, -196, -114, -170, 20, 0, axis = "z" },
      { 114, -196, 150, -170, 20, 0, axis = "z" },
    },
    clear = { 0.045, 0.035, 0.03 },
    light = { amb = { 0.46, 0.4, 0.38 }, inf = { { 0.25, 0.85, 0.45, 0.62, 0.55, 0.5 } },
      pts = { { 0, 44, 200, 0.95, 0.7, 0.45, k = { 1, 0.003, 0.00006 } }, { 0, 40, 90, 0.8, 0.86, 1.0, k = { 1, 0.003, 0.00006 } },
        { -130, 36, 80, 0.95, 0.72, 0.46, k = { 1, 0.004, 0.0001 } }, { 130, 36, -30, 0.7, 0.4, 0.95, k = { 1, 0.004, 0.0001 } },
        { 0, 40, -20, 0.8, 0.86, 1.0, k = { 1, 0.003, 0.00006 } }, { 0, 50, -200, 0.95, 0.65, 0.42, k = { 1, 0.003, 0.00006 } },
        { -130, 50, -240, 0.8, 0.6, 0.4, k = { 1, 0.004, 0.0001 } }, { 130, 50, -240, 0.8, 0.6, 0.4, k = { 1, 0.004, 0.0001 } },
        { -170, 30, 186, 0.8, 0.55, 0.35, k = { 1, 0.004, 0.0001 } } },
      fog = { 280, 1100, 0.07, 0.05, 0.045 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -186, z = 120, r = 12, h = 16 }, { x = 186, z = 100, r = 12, h = 14 }, { x = -60, z = -120, r = 9, h = 10 }, { x = 60, z = -118, r = 9, h = 10 } },
    },
    polish = { doorways = { { x = -206, z = 186, y = 0, f = 90, kind = "stair", w = 22, h = 28, depth = 6 }, { x = 0, z = -302, y = 0, f = 0, kind = "door", w = 22, h = 28, depth = 4, jamb = 5 } }, -- polishD doorways (polish/DoorwayB): the lab door's frame round the game's door panel
      
      faces = { inset = 5, peaks = 22, tint = { 196, 150, 126 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = -140, z = 70, r = 34, s = "ash", tint = { 150, 118, 96 } }, { x = 0, z = -240, r = 50, s = "ash", tint = { 140, 112, 94 } } },
    },
  },
  -- the room shape standard (23): the walkable plan; the rock round it is sculpted (LavaRock), never a box wall
  shape = {
    cell = 8, fill = "rock", tall = 70, low = 14, seed = 121, run = 30,
    open = {
      { -34, 118, 34, 152 }, { -34, 16, 34, 44 }, { -34, -100, 34, -70 },   -- the corridor at the three shutters (exact)
      { -44, 192, 44, 236 },            -- the cage's raised landing (built)
      { -168, -286, -96, -196 }, { 96, -286, 168, -196 },                  -- the north hall's lookout galleries (built)
    },
    paths = {
      { pts = { { 0, 238 }, { -10, 196 }, { 6, 160 } }, w = { 110, 150, 96 } },                       -- the landing bay
      { pts = { { -70, 190 }, { -130, 180 }, { -204, 186 } }, w = { 54, 44, 40 } },                     -- the west passage to the freight stair
      { pts = { { 0, 150 }, { 8, 110 }, { -6, 72 }, { 6, 44 } }, w = { 64, 72, 66, 64 } },            -- the corridor, landing -> shutter B
      { pts = { { 0, 16 }, { -8, -24 }, { 6, -70 } }, w = { 64, 70, 64 } },                              -- shutter B -> shutter C
      { pts = { { 0, 82 }, { -70, 76 }, { -150, 84 } }, w = { 56, 62, 54 } },                            -- the BARRACKS wing
      { pts = { { 0, -26 }, { 80, -34 }, { 156, -24 } }, w = { 56, 64, 60 } },                           -- the SECURITY HUB's wing
      { pts = { { 0, -100 }, { -20, -150 }, { 10, -200 }, { 0, -292 } }, w = { 90, 150, 170, 110 } },  -- BRASK's NORTH HALL
    },
    discs = { { -150, 80, 38 }, { -100, 60, 26 }, { 150, -28, 42 }, { 100, -46, 28 }, { -60, 200, 36 }, { 70, 192, 36 }, { 0, -250, 60 },
      { -120, -150, 48 }, { 126, -150, 46 }, { -150, 186, 26 } },
    pillars = { { -64, -160, 12 }, { 64, -160, 12 }, { -128, 96, 9 } },
  },
  look = {
    cam = { dist = 250, pitch = 0.8 },
    cave = {
      pts = { { -200, 236 }, { -200, 60 }, { -200, -120 }, { -196, -250 }, { -170, -298 }, { -60, -300 }, { 60, -300 }, { 170, -298 },
        { 196, -250 }, { 200, -120 }, { 200, 60 }, { 200, 236 } },
      h = 170, over = 12, amp = 14, scale = 30, foot = 4, tile = 46, seed = 123, drips = 10,
      tex = ROCK, crownTex = ROCK, crown = 190, tint = { 190, 140, 120 }, topDark = 0.85,
      lip = { pts = { { -210, -26 }, { 26, 210 } }, z = 230, h = 6, r = 8 },
      apron = { z = 228, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -186, 150, 12, 8, s = 3.2 }, { 186, 140, 12, 8, s = 3.2 }, { -186, -60, 10, 7, s = 3 }, { 186, -100, 10, 7, s = 3 } },
    pools = { { 0, 200, 40, c = { 1.0, 0.75, 0.45 }, a = 0.25 }, { -130, 80, 34, c = { 1.0, 0.75, 0.45 }, a = 0.22 }, { 130, -30, 40, c = { 0.7, 0.45, 1.0 }, a = 0.22 },
      { 0, -230, 50, c = { 1.0, 0.7, 0.45 }, a = 0.22 }, { -170, 186, 26, c = { 1.0, 0.7, 0.45 }, a = 0.2 } },
    dust = { rate = 8, x0 = -180, z0 = -280, x1 = 180, z1 = 230, h = 30, c = { 0.95, 0.85, 0.75 }, a = 0.3, wind = 1.5 },
    mist = { { 0, -270, 90, y = 2, c = { 0.5, 0.42, 0.36 }, a = 0.12, rise = 3, top = 40 } },
    grade = { 0.18, 0.08, 0.06, 0.05, vignette = 0.42, vr = 0.03, vg = 0.015, vb = 0.01 },
  },
  -- the lab's look-only parts (plus/lava/LavaLook): the security lines (violet -> gold), soft glows; ns = this quest's vars
  lava = {
    ns = "lq12",
    conduits = {
      { pts = { { -196, 60, 190 }, { -110, 60, 150 }, { -40, 60, 140 } }, r = 3.2, lit = HUB },              -- the landing's line to shutter A
      { pts = { { -40, 54, 140 }, { -40, 54, 30 }, { -40, 54, -86 } }, r = 3, lit = HUB },                    -- along the corridor's west wall to the shutters
      { pts = { { 40, 54, -86 }, { 40, 54, 30 }, { 120, 60, 20 }, { 176, 60, -20 } }, r = 3.2, lit = HUB },  -- the hub's trunk
      { pts = { { 176, 60, -20 }, { 196, 80, -150 }, { 120, 90, -296 } }, r = 3.5, lit = HUB },              -- the hub down to the lab
      { pts = { { -176, 40, 60 }, { -196, 70, -150 }, { -100, 90, -296 } }, r = 3, lit = HUB },
    },
    glows = {
      { 150, 24, -40, 26, c = { 0.62, 0.22, 0.95 }, a = 0.45, pulse = 2.4, when = { flag = "lq12.hub", is = false } },
      { 150, 24, -40, 30, c = { 1.0, 0.8, 0.38 }, a = 0.5, pulse = 1.6, when = HUB },
      { 0, 30, -292, 30, c = { 1.0, 0.55, 0.3 }, a = 0.22, pulse = 1.2 },
      { 0, 70, 220, 22, c = { 1.0, 0.85, 0.6 }, a = 0.3, pulse = 0.8 },
    },
  },
  deep = {
    shutters = {
      { id = "sa", x0 = -54, z0 = 126, x1 = 54, z1 = 138, open = { flag = "lq12.sa" } },
      { id = "sb", x0 = -54, z0 = 22, x1 = 54, z1 = 34, open = { flag = "lq12.sb" } },
      { id = "sc", x0 = -54, z0 = -92, x1 = 54, z1 = -80, open = { flag = "lq12.sc" } },
    },
  },
  discSets = {
    { id = "lq12_term_hub", room = "D1_garage_1F", set = 3, x = 150, y = 0, z = -60, f = 0, mode = "loop", clip = 1 },
    { id = "lq12_term_n", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -290, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq12_notice", kind = "sign", x = 54, y = 0, z = 166, f = 0, look = "lq12.upper_notice", piece = "signage.chalkboard" },
    { id = "lq12_lift_sign_up", kind = "sign", x = 150, y = 0, z = -124, f = 270, look = "lq12.lift_on", piece = "original3.signpost_old", when = { flag = "lq12.takeover" } },
  },
  npcs = {
    { id = "lq12_guard1", char = 108, x = -140, y = 0, z = 84, f = 90, trainer = "lq12.guard1", sight = 60, name = "lq12.guard1_name" },
    { id = "lq12_guard2", char = 30, x = 110, y = 0, z = -10, f = 270, trainer = "lq12.guard2", sight = 56, name = "lq12.guard2_name" },
    { id = "lq12_brask", char = 113, x = 0, y = 0, z = -226, f = 0, talk = "lq12.talk_brask", name = "lq12.brask_name", when = { flag = "lq12.brask_gone", is = false } },
  },
  triggers = {
    { id = "lq12_arrive", x = 0, y = 0, z = 188, w = 70, d = 14, script = "lq12.arrive", when = { flag = "lq12.asked", is = false } },
    { id = "lq12_aid", x = -76, y = 0, z = 220, w = 18, d = 12, script = "lq12.first_aid" },
    { id = "lq12_sa", x = 0, y = 0, z = 148, w = 50, d = 12, script = "lq12.shutter_a", when = { flag = "lq12.sa", is = false } },
    { id = "lq12_sb", x = 0, y = 0, z = 44, w = 50, d = 12, script = "lq12.shutter_b", when = { flag = "lq12.sb", is = false } },
    { id = "lq12_sc", x = 0, y = 0, z = -70, w = 50, d = 12, script = "lq12.shutter_c", when = { flag = "lq12.sc", is = false } },
    { id = "lq12_hub", x = 156, y = 0, z = -30, w = 18, d = 14, script = "lq12.hub" },
    { id = "lq12_aid_hub", x = 120, y = 0, z = 6, w = 16, d = 10, script = "lq12.first_aid" },   -- the guards' locker in the hub wing (a rest before BRASK)
    { id = "lq12_brask_in", x = 0, y = 0, z = -110, w = 60, d = 12, script = "lq12.brask_in", when = { flag = "lq12.seen_brask", is = false } },
  },
  props = {
    { id = "r1d_1", piece = "cipher_lab.steel_cylinder", x = -86, y = 0, z = 227, f = 73, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_2", piece = "cipher_lab.floor_clamp", x = -90, y = 0, z = 227, f = 235, scale = 0.72, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_3", piece = "under.metal_box", x = -89, y = 0, z = 227, f = 74, scale = 0.82, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_4", piece = "interiors.crate_stack_small", x = 76, y = 0, z = 218, f = 295, scale = 0.79, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_5", piece = "under.barrel", x = 80, y = 0, z = 230, f = 348, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_6", piece = "under.barrel", x = 68, y = 0, z = 215, f = 338, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_7", piece = "under.barrels_shadow", x = -169, y = 0, z = 162, f = 216, scale = 0.87, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_8", piece = "cipher_lab.floor_clamp", x = -171, y = 0, z = 171, f = 356, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_9", piece = "under.barrel", x = -152, y = 0, z = 110, f = 305, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_10", piece = "under.barrels_shadow", x = -149, y = 0, z = 115, f = 42, scale = 0.87, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_11", piece = "cipher_lab.floor_clamp", x = -159, y = 0, z = 61, f = 197, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_12", piece = "under.barrel", x = -176, y = 0, z = 51, f = 190, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_13", piece = "interiors.crate_stack_small", x = -181, y = 0, z = 60, f = 220, scale = 0.64, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_14", piece = "under.metal_box", x = 180, y = 0, z = -9, f = 104, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_15", piece = "under.barrel", x = 182, y = 0, z = -6, f = 39, scale = 0.82, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_16", piece = "under.barrels_shadow", x = 105, y = 0, z = -65, f = 326, scale = 0.83, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_17", piece = "cipher_lab.duct_block", x = 107, y = 0, z = -65, f = 233, scale = 0.58, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_18", piece = "under.metal_box", x = -139, y = 0, z = -127, f = 281, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_19", piece = "under.metal_box", x = -144, y = 0, z = -126, f = 310, scale = 0.64, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_20", piece = "cipher_lab.steel_cylinder", x = -140, y = 0, z = -114, f = 91, scale = 0.73, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_21", piece = "cipher_lab.metal_crate", x = 144, y = 0, z = -128, f = 184, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_22", piece = "interiors.crate_stack_small", x = 139, y = 0, z = -124, f = 342, scale = 0.79, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_23", piece = "under.metal_box", x = -73, y = 0, z = -270, f = 250, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_24", piece = "cipher_lab.steel_cylinder", x = -76, y = 0, z = -271, f = 83, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_25", piece = "cipher_lab.steel_cylinder", x = 76, y = 0, z = -265, f = 327, scale = 0.82, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_26", piece = "under.metal_box", x = 86, y = 0, z = -272, f = 14, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_27", piece = "interiors.crate_stack_small", x = -39, y = 0, z = -115, f = 70, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_28", piece = "under.barrels_shadow", x = -41, y = 0, z = -119, f = 291, scale = 0.80, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_29", piece = "cipher_lab.metal_crate", x = 38, y = 0, z = -110, f = 207, scale = 0.73, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_30", piece = "cipher_lab.floor_clamp", x = 52, y = 0, z = -109, f = 197, scale = 0.69, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_31", piece = "cipher_lab.metal_crate", x = 45, y = 0, z = -119, f = 15, scale = 0.73, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    -- the LANDING: the cage's guides and a work lamp, the guards' stores, the medical locker
    { id = "l_guide_w", piece = "cipher_lab.pipe_post_b", x = -38, y = 8, z = 228, f = 0 },
    { id = "l_guide_e", piece = "cipher_lab.pipe_post_b", x = 38, y = 8, z = 228, f = 0 },
    { id = "l_locker", piece = "interiors.locker", x = -80, y = 0, z = 232, f = 0, scale = 0.7 },
    { id = "l_crates", piece = "cipher_lab.metal_crates", x = 88, y = 0, z = 222, f = 270, scale = 0.7 },
    { id = "l_cyls", piece = "cipher_lab.steel_cylinders", x = -96, y = 0, z = 170, f = 90, scale = 0.7 },
    { id = "l_drums", piece = "under.barrels_pair", x = 96, y = 0, z = 168, f = 270, scale = 0.8, solid = false },
    { id = "l_lamp_w", piece = "lights.barrel_lantern", x = -50, y = 0, z = 186, f = 0, solid = false },
    { id = "l_lamp_e", piece = "lights.barrel_lantern", x = 50, y = 0, z = 186, f = 0, solid = false },
    { id = "w_stair_lamp", piece = "lights.red_light_bar", x = -190, y = 30, z = 186, f = 90, solid = false },
    { id = "w_crate", piece = "under.metal_box", x = -150, y = 0, z = 200, f = 20, scale = 0.7, solid = false },
    -- the corridor: tube lights over each shutter, girders
    { id = "c_tube_a", piece = "lights.tube_light", x = 0, y = 52, z = 124, f = 0, solid = false },
    { id = "c_tube_b", piece = "lights.tube_light", x = 0, y = 52, z = 20, f = 0, solid = false },
    { id = "c_tube_c", piece = "lights.tube_light", x = 0, y = 52, z = -94, f = 0, solid = false },
    { id = "c_vent", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 80, f = 0, solid = false },
    { id = "c_vent2", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = -30, f = 0, solid = false },
    -- the BARRACKS: bunks (lockers), a desk, crates
    { id = "b_lockers", piece = "interiors.locker", x = -174, y = 0, z = 60, f = 90, scale = 0.7 },
    { id = "b_lockers2", piece = "interiors.locker", x = -174, y = 0, z = 76, f = 90, scale = 0.7 },
    { id = "b_desk", piece = "interiors.desk_b", x = -110, y = 0, z = 104, f = 180, scale = 0.8 },
    { id = "b_chair", piece = "interiors.office_chair", x = -110, y = 0, z = 92, f = 0, solid = false },
    { id = "b_crates", piece = "interiors.crate_stack_small", x = -160, y = 0, z = 104, f = 30, scale = 0.8 },
    { id = "b_lamp", piece = "lights.barrel_lantern", x = -70, y = 0, z = 56, f = 0, solid = false },
    -- the SECURITY HUB: the readers' bank (generator + machine pipes), monitors, cylinders
    { id = "h_bank", piece = "cipher_lab.machine_pipes", x = 156, y = 0, z = -56, f = 0, scale = 0.9 },
    { id = "h_gen", piece = "cipher_lab.generator", x = 170, y = 0, z = -4, f = 270, scale = 0.8 },
    { id = "h_cyls", piece = "cipher_lab.steel_cylinders", x = 60, y = 0, z = -56, f = 0, scale = 0.7 },
    { id = "h_duct", piece = "cipher_lab.duct_block", x = 100, y = 0, z = 6, f = 0, scale = 0.7, solid = false },
    { id = "h_tube", piece = "lights.tube_light_b", x = 176, y = 46, z = -30, f = 270, solid = false },
    { id = "h_locker", piece = "interiors.locker", x = 120, y = 0, z = 16, f = 0, scale = 0.7 },
    -- the NORTH HALL: the stair head's frame, the galleries' rails, the service lift's gate (VOSSLER's), crates
    -- polishD (removed) { id = "n_frame_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = -290, f = 0 },
    -- polishD (removed) { id = "n_frame_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = -290, f = 0 },
    { id = "n_bar", piece = "lights.red_light_bar", x = 0, y = 36, z = -299, f = 0, solid = false }, -- polishD
    { id = "n_girder_w", piece = "under.girder_tower", x = -150, y = 20, z = -290, f = 0, scale = 0.32, solid = false },
    { id = "n_girder_e", piece = "under.girder_tower", x = 150, y = 20, z = -290, f = 0, scale = 0.32, solid = false },
    { id = "n_crates_w", piece = "cipher_lab.metal_crates", x = -140, y = 20, z = -260, f = 90, scale = 0.6 },
    { id = "n_cyls_e", piece = "cipher_lab.steel_cylinders", x = 150, y = 20, z = -250, f = 270, scale = 0.6 },
    { id = "n_lift", piece = "under.lamp_platform_small", x = 150, y = 0, z = -150, f = 270, solid = false, scale = 0.6 },
    { id = "n_lamp_w", piece = "lights.barrel_lantern", x = -90, y = 0, z = -120, f = 0, solid = false },
    { id = "n_lamp_e", piece = "lights.barrel_lantern", x = 90, y = 0, z = -120, f = 0, solid = false },
    { id = "n_drums", piece = "under.barrels_shadow", x = -110, y = 0, z = -110, f = 0, solid = false },
    { id = "up_box1", model = "t_box_00", x = -160, y = 0, z = 50, f = 90, solid = true },
  },
  finds = {
    { id = "up_f1", x = -160, z = 50, item = 21, n = 2 },                  -- HYPER POTION x2 (the barracks)
    { id = "up_f2", x = 160, z = -270, item = 24, n = 1, hidden = true }, -- REVIVE (the east gallery)
  },
  doors = {
    { id = "to_pyrite", x = 0, y = 8, z = 236, r = 10, to = { room = "M2_out", entry = 1, at = { 56, 264, 270 } } },
    { id = "to_mine", x = -200, y = 0, z = 186, r = 8, to = { room = "plus:i3_lab", entry = 1 } },  -- (DeepLink: the mine's keyed entry)
    { id = "to_magnet", _bld = "polishD", stepIn = true, look = { room = "D1_out", set = 2, x = 0, y = 0, z = -300.8, f = 0 }, x = 0, y = 0, z = -296, r = 10, to = { room = "plus:lq12_magnet", entry = 1 } }, -- polishD
    -- VOSSLER's SERVICE LIFT down to the TEST CHAMBER: running once the rig is taken (the way home - and back down)
    { id = "to_chamber", x = 156, y = 0, z = -150, r = 8, to = { room = "plus:lq12_chamber", entry = 2 }, when = { flag = "lq12.takeover" } },
  },
}
