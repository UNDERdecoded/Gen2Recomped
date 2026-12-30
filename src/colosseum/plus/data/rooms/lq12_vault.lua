-- COLOSSEUM+ REGISTEEL round 1 room "plus:lq12_vault": RUSTGATE's DEEP LAB - THE WEIGHT VAULT (LQ12 "The Deep Lab",
-- COLOSSEUM_PLUS.md 28). A round vault hewn in the red rock, its floor stepped down in two rings toward the middle where
-- VOSSLER's BALANCE LOCK hangs: a steel beam on a pivot, four pans, a rack of six steel ingots stamped 1-6, a DIAL on a
-- plinth. The vault door north has no handle and no keyhole (plus/deeplab; original).
--   * PUZZLE 4 - THE BALANCE LOCK: the pans hang at -2, -1, +1, +2 from the pivot (the outer pans pull double); one ingot is
--     carried at a time (the rack: take / put back; a pan: put / take / swap); the door opens when the beam hangs LEVEL with
--     the dial's load (12) on it (DeepRules.balanced). Solutions exist in several shapes (DeepRules.solutions(12)); nothing
--     can be lost (the ingots never leave the room) - never a soft-lock.
--   * the guards' second MEDICAL LOCKER (the last rest before VOSSLER).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local OVER = { any = { { flag = "lq12.overdrive" }, { flag = "lq12.takeover" } } }
return {
  kind = "room",
  id = "plus:lq12_vault",
  base = "M2_houseA_1F",
  title = "DEEP LAB - WEIGHT VAULT",
  -- 1 = in from the laser hall (south); 2 = back from the test chamber (through the vault door)
  entries = { { 0, 0, 214, 180 }, { 0, 0, -214, 0 } },
  ground = {
    kind = "cave", x0 = -200, z0 = -260, x1 = 200, z1 = 240,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = LPLATE }, -- the mine's own dirt underfoot; the lab's deck plates where it built
    plates = { { -60, -140, 60, 10, 0.6 } },
    levels = {
      { -170, 60, -60, 150, 12 },      -- the west terrace (the locker)
      { 60, 60, 170, 150, 12 },        -- the east terrace
    },
    ramps = {
      { -60, 80, -34, 130, 12, 0, axis = "x" },
      { 34, 80, 60, 130, 0, 12, axis = "x" },
    },
    clear = { 0.04, 0.03, 0.03 },
    light = { amb = { 0.46, 0.4, 0.38 }, inf = { { 0.25, 0.85, 0.45, 0.62, 0.55, 0.5 } },
      pts = { { 0, 60, -60, 1.0, 0.85, 0.6, k = { 1, 0.002, 0.00003 } }, { 0, 40, 180, 0.95, 0.7, 0.45, k = { 1, 0.003, 0.00006 } },
        { -120, 40, 110, 0.9, 0.65, 0.42, k = { 1, 0.004, 0.0001 } }, { 120, 40, 110, 0.9, 0.65, 0.42, k = { 1, 0.004, 0.0001 } },
        { 0, 50, -220, 0.8, 0.5, 0.9, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.06, 0.045, 0.04 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -176, z = 0, r = 12, h = 16 }, { x = 176, z = -20, r = 12, h = 16 } },
    },
    polish = { doorways = { { x = 0, z = -262, y = 0, f = 0, kind = "door", w = 22, h = 28, depth = 12, jamb = 5 } }, -- cpdoor1: depth 12 (was 4: behind the wall face) -- polishD doorways (polish/DoorwayB): the lab door's frame round the game's door panel
      
      faces = { inset = 5, peaks = 22, tint = { 196, 150, 126 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = -100, z = -120, r = 30, s = "ash", tint = { 150, 118, 96 } }, { x = 110, z = -120, r = 30, s = "ash", tint = { 150, 118, 96 } } },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 80, low = 14, seed = 151, run = 30,
    open = {
      { -40, -246, 40, -150 },          -- the vault door's bay (built)
      { -170, 64, -60, 146 }, { 60, 64, 170, 146 },   -- the two raised terraces (built)
    },
    paths = {
      { pts = { { 0, 248 }, { 0, 180 }, { -10, 120 }, { 0, 30 } }, w = { 70, 90, 110, 160 } },
      { pts = { { -150, 110 }, { -40, 100 }, { 40, 100 }, { 150, 110 } }, w = { 60, 70, 70, 60 } },
    },
    discs = { { 0, -60, 146 }, { -140, 110, 44 }, { 140, 110, 44 }, { -60, 196, 30 }, { 60, 196, 30 } },
    pillars = { { -128, -124, 12 }, { 128, -124, 12 } },
  },
  look = {
    cam = { dist = 260, pitch = 0.8 },
    cave = {
      pts = { { -200, 236 }, { -200, 60 }, { -196, -120 }, { -170, -220 }, { -80, -258 }, { 80, -258 }, { 170, -220 },
        { 196, -120 }, { 200, 60 }, { 200, 236 } },
      h = 180, over = 14, amp = 16, scale = 30, foot = 4, tile = 46, seed = 153, drips = 10,
      tex = ROCK, crownTex = ROCK, crown = 200, tint = { 186, 138, 118 }, topDark = 0.85,
      lip = { pts = { { -210, -26 }, { 26, 210 } }, z = 230, h = 6, r = 8 },
      apron = { z = 228, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -176, 40, 12, 8, s = 3.2 }, { 176, 30, 12, 8, s = 3.2 }, { -150, -170, 10, 7, s = 3 }, { 150, -180, 10, 7, s = 3 } },
    pools = { { 0, -60, 90, c = { 1.0, 0.85, 0.6 }, a = 0.22 }, { 0, 196, 40, c = { 1.0, 0.72, 0.45 }, a = 0.2 }, { -120, 110, 30, c = { 1.0, 0.72, 0.45 }, a = 0.18 },
      { 120, 110, 30, c = { 1.0, 0.72, 0.45 }, a = 0.18 }, { 0, -220, 40, c = { 0.7, 0.4, 1.0 }, a = 0.18 } },
    dust = { rate = 8, x0 = -180, z0 = -250, x1 = 180, z1 = 230, h = 36, c = { 0.95, 0.85, 0.7 }, a = 0.3, wind = 1 },
    grade = { 0.18, 0.08, 0.06, 0.05, vignette = 0.42, vr = 0.03, vg = 0.015, vb = 0.01 },
  },
  lava = {
    ns = "lq12",
    conduits = {
      { pts = { { -196, 100, 220 }, { -190, 110, -150 }, { -40, 110, -250 } }, r = 3.4, lit = OVER },
      { pts = { { 196, 100, 220 }, { 190, 110, -150 }, { 40, 110, -250 } }, r = 3.4, lit = OVER },
    },
    glows = {
      { 0, 70, -60, 50, c = { 1.0, 0.85, 0.55 }, a = 0.22, pulse = 0.7 },
      { 0, 30, -230, 30, c = { 0.62, 0.22, 0.95 }, a = 0.3, pulse = 2.0, when = { flag = "lq12.vault_open", is = false } },
      { 0, 30, -230, 34, c = { 1.0, 0.8, 0.38 }, a = 0.35, pulse = 1.2, when = { flag = "lq12.vault_open" } },
    },
  },
  deep = {
    vault = {
      x = 0, z = -60, dial = 12, arm = 40,
      pans = { { -80, -60 }, { -40, -60 }, { 40, -60 }, { 80, -60 } },
      rack = { 0, 40 },
      dialAt = { 0, -120 },
    },
    shutters = { { id = "vault_door", x0 = -40, z0 = -206, x1 = 40, z1 = -192, open = { flag = "lq12.vault_open" }, h = 56 } },
  },
  obstacles = {
    { id = "lq12_vault_board", kind = "sign", x = 30, y = 0, z = -126, f = 0, look = "lq12.vault_board", piece = "signage.chalkboard" },
  },
  triggers = {
    { id = "lq12_vault_in", x = 0, y = 0, z = 196, w = 80, d = 14, script = "lq12.vault_in", when = { flag = "lq12.seen_vault", is = false } },
    { id = "lq12_aid2", x = -70, y = 0, z = 176, w = 16, d = 12, script = "lq12.first_aid" },
    { id = "lq12_rack", x = 0, y = 0, z = 58, w = 24, d = 10, script = "lq12.rack" },
    { id = "lq12_pan1", x = -80, y = 0, z = -38, w = 18, d = 12, script = "lq12.pan1" },
    { id = "lq12_pan2", x = -40, y = 0, z = -38, w = 18, d = 12, script = "lq12.pan2" },
    { id = "lq12_pan3", x = 40, y = 0, z = -38, w = 18, d = 12, script = "lq12.pan3" },
    { id = "lq12_pan4", x = 80, y = 0, z = -38, w = 18, d = 12, script = "lq12.pan4" },
    { id = "lq12_dial", x = 0, y = 0, z = -100, w = 20, d = 10, script = "lq12.dial" },
  },
  props = {
    { id = "pD2_d1", piece = "under.crate_pair", x = -43, y = 0, z = 144, f = 120, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "cipher_lab.metal_crates", x = 79, y = 0, z = 191, f = 0, scale = 0.73, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "under.barrel", x = 62, y = 12, z = 141, f = 240, scale = 1.02, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.duct_block", x = 41, y = 3.3, z = 112, f = 45, scale = 0.97, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "under.barrels_pair", x = -93, y = 12, z = 132, f = 105, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.crate_pair", x = 119, y = 12, z = 144, f = 135, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "r1d_1", piece = "under.barrels_shadow", x = -111, y = 0, z = -142, f = 139, scale = 0.82, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_2", piece = "under.metal_box", x = -116, y = 0, z = -139, f = 248, scale = 0.73, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_3", piece = "cipher_lab.floor_clamp", x = -113, y = 0, z = -144, f = 12, scale = 0.61, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_4", piece = "under.barrels_shadow", x = 114, y = 0, z = -144, f = 246, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_5", piece = "under.barrels_shadow", x = 112, y = 0, z = -146, f = 216, scale = 0.76, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_6", piece = "cipher_lab.metal_crate", x = 101, y = 0, z = -141, f = 271, scale = 0.65, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_7", piece = "under.metal_box", x = -159, y = 0, z = 47, f = 194, scale = 0.73, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_8", piece = "cipher_lab.steel_cylinder", x = -148, y = 0, z = 49, f = 74, scale = 0.85, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_9", piece = "cipher_lab.steel_cylinder", x = 160, y = 0, z = 31, f = 187, scale = 0.84, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_10", piece = "interiors.crate_stack_small", x = 160, y = 0, z = 35, f = 282, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_11", piece = "under.metal_box", x = 144, y = 0, z = 31, f = 227, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_12", piece = "cipher_lab.metal_crate", x = -62, y = 0, z = 210, f = 252, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_13", piece = "under.barrels_shadow", x = -70, y = 0, z = 221, f = 267, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_14", piece = "cipher_lab.metal_crate", x = 68, y = 0, z = 217, f = 72, scale = 0.60, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_15", piece = "under.barrel", x = 61, y = 0, z = 222, f = 159, scale = 0.72, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_16", piece = "under.barrels_shadow", x = 55, y = 0, z = 220, f = 201, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_17", piece = "cipher_lab.steel_cylinder", x = -26, y = 0, z = -233, f = 146, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_18", piece = "under.barrel", x = -22, y = 0, z = -238, f = 72, scale = 0.69, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_19", piece = "interiors.crate_stack_small", x = 37, y = 0, z = -230, f = 85, scale = 0.67, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_20", piece = "cipher_lab.floor_clamp", x = 41, y = 0, z = -236, f = 206, scale = 0.60, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "v_locker", piece = "interiors.locker", x = -70, y = 0, z = 190, f = 0, scale = 0.7 },
    { id = "v_crates_e", piece = "cipher_lab.metal_crates", x = 150, y = 12, z = 140, f = 270, scale = 0.7 },
    { id = "v_cyls_e", piece = "cipher_lab.steel_cylinders", x = 120, y = 12, z = 76, f = 270, scale = 0.6 },
    { id = "v_lamp_w", piece = "lights.barrel_lantern", x = -60, y = 0, z = 170, f = 0, solid = false },
    { id = "v_lamp_e", piece = "lights.barrel_lantern", x = 60, y = 0, z = 170, f = 0, solid = false },
    { id = "v_frame_w", piece = "cipher_lab.pipe_post_b", x = -46, y = 0, z = -200, f = 0 },
    { id = "v_frame_e", piece = "cipher_lab.pipe_post_b", x = 46, y = 0, z = -200, f = 0 },
    { id = "v_bar", piece = "lights.red_light_bar", x = 0, y = 62, z = -206, f = 0, solid = false },
    { id = "v_tube_n", piece = "lights.tube_light", x = 0, y = 90, z = -150, f = 0, solid = false },
    { id = "v_frame_s_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = 238, f = 0 },
    { id = "v_frame_s_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = 238, f = 0 },
    { id = "v_vent", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 130, f = 0, solid = false },
  },
  doors = {
    { id = "to_lasers", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:lq12_lasers", entry = 2 } },
    { id = "to_chamber", _bld = "polishD", stepIn = true, look = { room = "D1_out", set = 2, x = 0, y = 0, z = -260.8, f = 0 }, x = 0, y = 0, z = -252, r = 10, to = { room = "plus:lq12_chamber", entry = 1 }, when = { flag = "lq12.vault_open" } }, -- polishD
  },
}
