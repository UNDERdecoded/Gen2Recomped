-- COLOSSEUM+ REGISTEEL round 1 room "plus:lq12_lasers": RUSTGATE's DEEP LAB - THE LASER HALL (LQ12 "The Deep Lab",
-- COLOSSEUM_PLUS.md 28). A hall that zig-zags north through the red rock - five BAYS joined by four short cuts, and across
-- each cut a LASER CURTAIN (plus/deeplab/DeepField / DeepLook; original). In the middle bay the lab's PULSE EMITTER - a coil
-- the height of a house (plus/lava/LavaLook coils: violet bands, gold once overdriven) - beats every 3.2 s; after each pulse
-- the curtains go dark one after another, north up the hall, each for its WINDOW.
--   * PUZZLE 3 - THE CURTAINS: cross a cut while its curtain is dark; a curtain lighting up round Wes = the alarm (a jolt, back
--     to the bay he came from). The windows (plain lead): 1.0 / 1.0 / 0.9 / 0.8 s - tight; a LIGHT lead (LightRules.tier >= 1)
--     x1.6, a RADIANT or better x2.2: "the curtains wait for the Light" (DeepRules.windowMult). A lit curtain blocks (no walking
--     into it by mistake); the wave runs north at the pace of a run.
--   * LIEUTENANT KORR (+ Shadow NOSEPASS) in the middle bay (sight).
--   * THE PULSE CORE in the north bay: the TAKEOVER's second step - a RADIANT POKeMON (tier >= 2) overdrives the emitter: the
--     curtains die for good (gold) and the way back is free.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local OVER = { any = { { flag = "lq12.overdrive" }, { flag = "lq12.takeover" } } }
local BAYS = {
  { -110, 170, 110, 256 },     -- B0 (south: in from the magnet gallery)
  { -150, 30, 40, 100 },       -- B1
  { -160, -130, 40, -40 },     -- B2 (the emitter's bay; KORR)
  { -40, -270, 168, -200 },    -- B3
  { -60, -378, 170, -340 },    -- B4 (north: the PULSE CORE, the way to the vault)
}
return {
  kind = "room",
  id = "plus:lq12_lasers",
  base = "M2_houseA_1F",
  title = "DEEP LAB - LASER HALL",
  -- 1 = in from the magnet gallery (B0); 2 = back from the weight vault (B4)
  entries = { { 0, 0, 228, 180 }, { 20, 0, -356, 0 } },
  ground = {
    kind = "cave", x0 = -200, z0 = -380, x1 = 200, z1 = 260,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = LPLATE }, -- the mine's own dirt underfoot; the lab's deck plates where it built
    plates = { { -26, 100, 26, 170, 0.6 }, { -116, -40, -64, 30, 0.6 }, { -16, -200, 36, -130, 0.6 }, { 74, -340, 126, -270, 0.6 } },
    levels = { { -160, -130, -96, -40, 10 } },   -- the emitter's plinth (B2, west)
    ramps = { { -96, -110, -76, -60, 10, 0, axis = "x" } },
    clear = { 0.035, 0.02, 0.025 },
    light = { amb = { 0.4, 0.34, 0.36 }, inf = { { 0.25, 0.85, 0.45, 0.55, 0.45, 0.5 } },
      pts = { { 0, 40, 210, 0.95, 0.7, 0.45, k = { 1, 0.003, 0.00006 } }, { -60, 40, 66, 0.9, 0.6, 0.45, k = { 1, 0.004, 0.0001 } },
        { -128, 60, -86, 0.85, 0.3, 0.9, k = { 1, 0.003, 0.00005 } }, { 60, 40, -236, 0.9, 0.6, 0.45, k = { 1, 0.004, 0.0001 } },
        { 100, 40, -360, 0.95, 0.65, 0.42, k = { 1, 0.004, 0.0001 } }, { 0, 30, 135, 1.0, 0.2, 0.15, k = { 1, 0.006, 0.0002 } },
        { -90, 30, -5, 1.0, 0.2, 0.15, k = { 1, 0.006, 0.0002 } }, { 10, 30, -165, 1.0, 0.2, 0.15, k = { 1, 0.006, 0.0002 } },
        { 100, 30, -305, 1.0, 0.2, 0.15, k = { 1, 0.006, 0.0002 } } },
      fog = { 300, 1100, 0.05, 0.03, 0.04 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = 150, z = 200, r = 14, h = 16 }, { x = 120, z = 50, r = 14, h = 18 }, { x = -170, z = -300, r = 14, h = 18 } },
    },
    polish = { doorways = { { x = 20, z = -386, y = 0, f = 0, kind = "door", w = 22, h = 28, depth = 12, jamb = 5 } }, -- cpdoor1: depth 12 (was 4: the rock face covered the whole door) -- polishD doorways (polish/DoorwayB): the lab door's frame round the game's door panel
      
      faces = { inset = 5, peaks = 22, tint = { 196, 150, 126 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = 60, z = 60, r = 30, s = "ash", tint = { 150, 118, 96 } }, { x = 120, z = -100, r = 30, s = "ash", tint = { 150, 118, 96 } } },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 76, low = 14, seed = 141, run = 30,
    open = {
      { -40, 100, 40, 170 },       -- cut 1 (exact: its curtain spans it)
      { -130, -40, -50, 30 },      -- cut 2
      { -30, -200, 50, -130 },     -- cut 3
      { 60, -340, 140, -270 },     -- cut 4
      { -160, -130, -96, -40 },    -- the emitter's plinth (built)
    },
    paths = {
      { pts = { { 0, 262 }, { -6, 214 }, { 0, 172 } }, w = { 90, 190, 90 } },                     -- B0
      { pts = { { 0, 100 }, { -50, 70 }, { -90, 40 } }, w = { 90, 120, 90 } },                     -- B1
      { pts = { { -90, -40 }, { -60, -86 }, { 0, -110 }, { 10, -130 } }, w = { 90, 150, 120, 80 } }, -- B2
      { pts = { { 10, -200 }, { 60, -236 }, { 100, -268 } }, w = { 80, 130, 90 } },               -- B3
      { pts = { { 100, -340 }, { 60, -358 }, { -40, -362 } }, w = { 80, 46, 40 } },               -- B4
    },
    discs = { { -60, 214, 46 }, { 60, 220, 40 }, { -100, 66, 40 }, { -110, -86, 50 }, { 10, -96, 34 }, { 120, -236, 42 }, { 130, -358, 24 }, { -20, -362, 22 } },
    pillars = { { 70, 214, 9 }, { 100, -246, 9 } },
  },
  look = {
    cam = { dist = 250, pitch = 0.82 },
    cave = {
      pts = { { -200, 256 }, { -200, 60 }, { -200, -150 }, { -196, -320 }, { -170, -378 }, { -60, -380 }, { 60, -380 }, { 170, -378 },
        { 196, -320 }, { 200, -150 }, { 200, 60 }, { 200, 256 } },
      h = 180, over = 12, amp = 16, scale = 30, foot = 4, tile = 46, seed = 143, drips = 10,
      tex = ROCK, crownTex = ROCK, crown = 200, tint = { 176, 126, 112 }, topDark = 0.88,
      lip = { pts = { { -210, -26 }, { 26, 210 } }, z = 250, h = 6, r = 8 },
      apron = { z = 248, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -150, 140, 12, 8, s = 3.2 }, { 140, 120, 12, 8, s = 3.2 }, { 130, -60, 10, 7, s = 3 }, { -150, -260, 10, 7, s = 3 } },
    pools = { { 0, 210, 44, c = { 1.0, 0.75, 0.45 }, a = 0.22 }, { -60, 66, 36, c = { 1.0, 0.72, 0.45 }, a = 0.2 }, { 60, -236, 40, c = { 1.0, 0.72, 0.45 }, a = 0.2 },
      { -128, -86, 60, c = { 0.75, 0.3, 1.0 }, a = 0.2 }, { 100, -360, 40, c = { 1.0, 0.72, 0.45 }, a = 0.22 } },
    dust = { rate = 8, x0 = -180, z0 = -370, x1 = 180, z1 = 250, h = 34, c = { 0.95, 0.6, 0.55 }, a = 0.26, wind = 1 },
    grade = { 0.2, 0.06, 0.07, 0.05, vignette = 0.45, vr = 0.04, vg = 0.01, vb = 0.02 },
  },
  lava = {
    ns = "lq12",
    coils = { { x = -128, z = -86, r = 22, h = 130, lit = OVER } },
    conduits = {
      { pts = { { -128, 130, -86 }, { -186, 80, -86 }, { -192, 66, 120 }, { -110, 60, 250 } }, r = 3.4, lit = OVER },    -- along the west wall, south
      { pts = { { -186, 80, -86 }, { -192, 70, -280 }, { -70, 70, -378 }, { 130, 50, -378 } }, r = 3.6, lit = OVER },   -- along the west and north walls to the core
    },
    glows = {
      { -128, 60, -86, 46, c = { 0.62, 0.22, 0.95 }, a = 0.4, pulse = 1.96, when = { flag = "lq12.overdrive", is = false } },
      { -128, 60, -86, 50, c = { 1.0, 0.8, 0.36 }, a = 0.45, pulse = 1.0, when = OVER },
      { 96, 24, -370, 24, c = { 1.0, 0.3, 0.2 }, a = 0.3, pulse = 2, when = { flag = "lq12.overdrive", is = false } },
      { 96, 24, -370, 26, c = { 1.0, 0.8, 0.36 }, a = 0.35, pulse = 1, when = OVER },
    },
  },
  deep = {
    curtains = {
      period = 3.2,
      off = OVER,
      emitter = { -128, 136, -86 },
      list = {
        { id = "k1", x0 = -62, z0 = 120, x1 = 62, z1 = 150, offset = 0.0, window = 1.0 },
        { id = "k2", x0 = -152, z0 = -20, x1 = -28, z1 = 10, offset = 0.6, window = 1.0 },
        { id = "k3", x0 = -52, z0 = -180, x1 = 72, z1 = -150, offset = 1.2, window = 0.9 },
        { id = "k4", x0 = 38, z0 = -320, x1 = 162, z1 = -290, offset = 1.8, window = 0.8 },
      },
      bays = BAYS,
    },
  },
  obstacles = {
    { id = "lq12_lasers_board", kind = "sign", x = 70, y = 0, z = 186, f = 0, look = "lq12.lasers_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq12_korr", char = 108, x = 10, y = 0, z = -70, f = 270, trainer = "lq12.korr", sight = 64, name = "lq12.korr_name" },
  },
  triggers = {
    { id = "lq12_lasers_in", x = 0, y = 0, z = 210, w = 80, d = 14, script = "lq12.lasers_in", when = { flag = "lq12.seen_lasers", is = false } },
    { id = "lq12_lasers_done", x = 100, y = 0, z = -344, w = 80, d = 8, script = "lq12.lasers_done", when = { flag = "lq12.curtains", is = false } },
    { id = "lq12_core", x = 96, y = 0, z = -350, w = 20, d = 10, script = "lq12.core" },
  },
  props = {
    { id = "pD2_d1", piece = "under.crate_pair", x = -43, y = 0, z = 158, f = 330, scale = 0.70, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "cipher_lab.metal_crates", x = 39, y = 0, z = 156, f = 255, scale = 0.65, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "under.barrel", x = -79, y = 0, z = 173, f = 210, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.duct_block", x = -90, y = 0, z = 195, f = 285, scale = 0.95, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "under.barrels_pair", x = -96, y = 0, z = 220, f = 45, scale = 0.88, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.crate_pair", x = 24, y = 0, z = 106, f = 75, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "r1d_1", piece = "under.barrels_shadow", x = -71, y = 0, z = 235, f = 142, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_2", piece = "interiors.crate_stack_small", x = -80, y = 0, z = 251, f = 353, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_3", piece = "under.barrels_shadow", x = -79, y = 0, z = 253, f = 191, scale = 0.83, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_4", piece = "cipher_lab.floor_clamp", x = 69, y = 0, z = 232, f = 43, scale = 0.74, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_5", piece = "cipher_lab.metal_crate", x = 90, y = 0, z = 231, f = 351, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_6", piece = "under.metal_box", x = -134, y = 0, z = 66, f = 322, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_7", piece = "cipher_lab.floor_clamp", x = -138, y = 0, z = 61, f = 161, scale = 0.74, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_8", piece = "under.barrel", x = 24, y = 0, z = 81, f = 30, scale = 0.88, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_9", piece = "cipher_lab.floor_clamp", x = 11, y = 0, z = 76, f = 248, scale = 0.70, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_10", piece = "cipher_lab.steel_cylinder", x = 8, y = 0, z = 79, f = 247, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_11", piece = "under.barrels_shadow", x = -144, y = 0, z = -123, f = 195, scale = 0.83, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_12", piece = "cipher_lab.duct_block", x = -154, y = 0, z = -112, f = 325, scale = 0.59, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_14", piece = "cipher_lab.duct_block", x = 36, y = 0, z = -55, f = 214, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_15", piece = "under.barrel", x = 36, y = 0, z = -47, f = 88, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_16", piece = "cipher_lab.steel_cylinder", x = 147, y = 0, z = -260, f = 181, scale = 0.86, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_17", piece = "cipher_lab.floor_clamp", x = 161, y = 0, z = -254, f = 36, scale = 0.63, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_18", piece = "under.metal_box", x = -19, y = 0, z = -258, f = 315, scale = 0.70, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_19", piece = "interiors.crate_stack_small", x = -35, y = 0, z = -263, f = 336, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_20", piece = "cipher_lab.metal_crate", x = -30, y = 0, z = -257, f = 37, scale = 0.74, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_21", piece = "cipher_lab.steel_cylinder", x = -48, y = 0, z = -372, f = 46, scale = 0.81, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_22", piece = "interiors.crate_stack_small", x = -33, y = 0, z = -377, f = 34, scale = 0.80, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_23", piece = "under.metal_box", x = 153, y = 0, z = -369, f = 326, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_24", piece = "interiors.crate_stack_small", x = 159, y = 0, z = -363, f = 234, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    -- B0: the way in
    { id = "b0_frame_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = 254, f = 0 },
    { id = "b0_frame_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = 254, f = 0 },
    { id = "b0_crates", piece = "cipher_lab.metal_crates", x = -96, y = 0, z = 240, f = 90, scale = 0.7 },
    { id = "b0_lamp", piece = "lights.barrel_lantern", x = 90, y = 0, z = 186, f = 0, solid = false },
    -- B1 / B2 / B3: the drill's stores, the emitter's plinth gear, KORR's post
    { id = "b1_cyls", piece = "cipher_lab.steel_cylinders", x = -136, y = 0, z = 86, f = 90, scale = 0.7 },
    { id = "b1_lamp", piece = "lights.barrel_lantern", x = 26, y = 0, z = 40, f = 0, solid = false },
    { id = "b2_gen", piece = "cipher_lab.generator", x = 26, y = 0, z = -120, f = 270, scale = 0.8 },
    { id = "b2_duct", piece = "cipher_lab.duct_block", x = -40, y = 0, z = -46, f = 0, scale = 0.7, solid = false },
    { id = "b3_crates", piece = "interiors.crate_stack_small", x = 154, y = 0, z = -214, f = 270, scale = 0.8 },
    { id = "b3_lamp", piece = "lights.barrel_lantern", x = -26, y = 0, z = -214, f = 0, solid = false },
    -- B4: the PULSE CORE's housing, tube lights, the way to the vault
    { id = "b4_core", piece = "cipher_lab.machine_pipes", x = 96, y = 0, z = -369, f = 0, scale = 0.8 },
    -- polishD (removed) { id = "b4_frame_w", piece = "cipher_lab.pipe_post_b", x = -10, y = 0, z = -378, f = 0 },
    -- polishD (removed) { id = "b4_frame_e", piece = "cipher_lab.pipe_post_b", x = 50, y = 0, z = -378, f = 0 },
    { id = "b4_bar", piece = "lights.red_light_bar", x = 20, y = 36, z = -383, f = 0, solid = false }, -- polishD
    { id = "las_box1", model = "t_box_00", x = -140, y = 0, z = 44, f = 90, solid = true },
  },
  finds = {
    { id = "las_f1", x = -140, z = 44, item = 20, n = 2 },                  -- MAX POTION x2 (B1)
    { id = "las_f2", x = 150, z = -250, item = 24, n = 1, hidden = true },  -- REVIVE (B3)
  },
  doors = {
    { id = "to_magnet", x = 0, y = 0, z = 258, r = 10, to = { room = "plus:lq12_magnet", entry = 2 } },
    { id = "to_vault", _bld = "polishD", stepIn = true, look = { room = "D1_out", set = 2, x = 20, y = 0, z = -384.8, f = 0 }, x = 20, y = 0, z = -380, r = 10, to = { room = "plus:lq12_vault", entry = 1 } }, -- polishD
  },
}
