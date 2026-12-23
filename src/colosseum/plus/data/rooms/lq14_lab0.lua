-- COLOSSEUM+ DEOXYS round 2 room "plus:lq14_lab0": THE SELENE DEEP LAB - THE DOME (LQ14 The Fallen Star, COLOSSEUM_PLUS.md
-- 24). Inside the survey dome on MARE ORRIS: a ROUND hall (PolishShape: a circular floor, its rim of instrument bays,
-- the porch from the airlock) with a raised north DAIS round the LIFT SHAFT down; the survey's consoles in an arc under
-- two windows on the surface (SpaceLook stage 5: the regolith horizon), the crew's sentry VOID HAND TOVE (+ Shadow
-- CRADILY). Air: sealed (no O2 drain inside). The Cipher lab's panels by reference; original: the windows, consoles.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 36 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
return {
  kind = "room",
  id = "plus:lq14_lab0",
  base = "M1_houseA_1F",
  title = "SELENE DEEP LAB",
  -- 1 = in from the surface (the airlock, south); 2 = up the lift from B1 (the dais)
  entries = { { 0, 0, 118, 180 }, { 0, 10, -112, 0 } },
  ground = {
    kind = "hall", camCut = { h = 12 },
    x0 = -130, z0 = -150, x1 = 130, z1 = 140,
    wallH = 72,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 22 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- the shape (plus/polish/PolishShape via the kit's gen/d2/gen.lua; 61 walls)
    walls = {
      { -130, -30, -118, 10, 72, shape11 = true }, { -130, -46, -114, -30, 72, shape11 = true }, 
      { -130, 10, -114, 26, 72, shape11 = true }, { -130, -58, -110, -46, 72, shape11 = true }, 
      { -130, 26, -110, 38, 72, shape11 = true }, { -130, -66, -106, -58, 72, shape11 = true }, 
      { -130, 38, -106, 46, 72, shape11 = true }, { -130, -74, -102, -66, 72, shape11 = true }, 
      { -130, 46, -102, 54, 72, shape11 = true }, { -130, -138, -98, -106, 72, shape11 = true }, 
      { -130, -78, -98, -74, 72, shape11 = true }, { -130, 54, -98, 58, 72, shape11 = true }, 
      { -130, -82, -94, -78, 72, shape11 = true }, { -130, 58, -94, 62, 72, shape11 = true }, 
      { -130, -90, -90, -82, 72, shape11 = true }, { -130, 62, -90, 70, 72, shape11 = true }, 
      { -130, -94, -86, -90, 72, shape11 = true }, { -130, 70, -86, 74, 72, shape11 = true }, 
      { -130, -98, -82, -94, 72, shape11 = true }, { -130, 74, -82, 78, 72, shape11 = true }, 
      { -130, -102, -78, -98, 72, shape11 = true }, { -130, 78, -78, 82, 72, shape11 = true }, 
      { -130, -106, -70, -102, 72, shape11 = true }, { -130, 82, -70, 86, 72, shape11 = true }, 
      { -130, 86, -66, 90, 72, shape11 = true }, { -130, 90, -58, 94, 72, shape11 = true }, 
      { -130, 94, -50, 98, 72, shape11 = true }, { -130, 98, -42, 102, 72, shape11 = true }, 
      { -130, 102, -30, 106, 72, shape11 = true }, { -130, 106, -22, 138, 72, shape11 = true }, 
      { -130, -150, 130, -138, 72, shape11 = true }, { 22, 106, 130, 138, 72, shape11 = true }, 
      { 30, 102, 130, 106, 72, shape11 = true }, { 42, 98, 130, 102, 72, shape11 = true }, 
      { 50, 94, 130, 98, 72, shape11 = true }, { 58, 90, 130, 94, 72, shape11 = true }, { 66, 86, 130, 90, 72, shape11 = true }, 
      { 70, -106, 130, -102, 72, shape11 = true }, { 70, 82, 130, 86, 72, shape11 = true }, 
      { 78, -102, 130, -98, 72, shape11 = true }, { 78, 78, 130, 82, 72, shape11 = true }, 
      { 82, -98, 130, -94, 72, shape11 = true }, { 82, 74, 130, 78, 72, shape11 = true }, 
      { 86, -94, 130, -90, 72, shape11 = true }, { 86, 70, 130, 74, 72, shape11 = true }, 
      { 90, -90, 130, -82, 72, shape11 = true }, { 90, 62, 130, 70, 72, shape11 = true }, 
      { 94, -82, 130, -78, 72, shape11 = true }, { 94, 58, 130, 62, 72, shape11 = true }, 
      { 98, -138, 130, -106, 72, shape11 = true }, { 98, -78, 130, -74, 72, shape11 = true }, 
      { 98, 54, 130, 58, 72, shape11 = true }, { 102, -74, 130, -66, 72, shape11 = true }, 
      { 102, 46, 130, 54, 72, shape11 = true }, { 106, -66, 130, -58, 72, shape11 = true }, 
      { 106, 38, 130, 46, 72, shape11 = true }, { 110, -58, 130, -46, 72, shape11 = true }, 
      { 110, 26, 130, 38, 72, shape11 = true }, { 114, -46, 130, -30, 72, shape11 = true }, 
      { 114, 10, 130, 26, 72, shape11 = true }, { 118, -30, 130, 10, 72, shape11 = true }, 
    },
    levels = {
      { -18, -138, 18, -62, 10, shape11 = true }, { -26, -134, -18, -66, 10, shape11 = true }, 
      { 18, -134, 26, -66, 10, shape11 = true }, { -30, -130, -26, -70, 10, shape11 = true }, 
      { 26, -130, 30, -70, 10, shape11 = true }, { -34, -126, -30, -74, 10, shape11 = true }, 
      { 30, -126, 34, -74, 10, shape11 = true }, { -38, -118, -34, -82, 10, shape11 = true }, 
      { 34, -118, 38, -82, 10, shape11 = true }, { -42, -102, -38, -98, 10, shape11 = true }, 
      { 38, -102, 42, -98, 10, shape11 = true }, { -2, -62, 2, -58, 10, shape11 = true }, 
    },
    ramps = {
      { -16, -64, 16, -52, 10, 0, axis = "z", shape11 = true }, 
    },
    plates = { { -20, 100, 20, 138, 0.6 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.26, 0.27, 0.32 }, inf = { { -0.3, 0.8, -0.5, 0.5, 0.55, 0.68 } },
      pts = { { 0, 50, -90, 0.6, 0.75, 1.0 }, { -80, 40, -20, 0.8, 0.7, 0.5 }, { 80, 40, -20, 0.8, 0.7, 0.5 }, { 0, 40, 90, 0.7, 0.7, 0.8 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 40, w = 7, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -60, -40, 60, 60, s = "plate", tint = { 150, 154, 170 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    windows = { { x0 = -88, x1 = -36, z = -134, y0 = 22, y1 = 56, earth = 0.5 }, { x0 = 36, x1 = 88, z = -134, y0 = 22, y1 = 56, earth = 0.5 } },
    stage = 5,
    consoles = { { -110, -80, -60, -66, h = 12, screens = 2 }, { 60, -80, 110, -66, h = 12, screens = 2 }, { -40, 20, 40, 34, h = 10, screens = 3 } },
    screenLit = { flag = "lq14.marrick_won" },
    grade = { 0.6, 0.72, 1.0, 0.04 },
  },
  umbral = {
    glows = { { 0, 20, -110, 30, a = 0.35 } },
    stripes = { { -30, -62, 30, -58 } },
    lamps = { { -120, 50, -10 }, { 120, 50, -10 }, { 0, 56, -128 } },
    grade = { a = 0.04, vignette = 0.45 },
  },
  npcs = {
    { id = "lq14_tove", char = 29, x = 70, y = 0, z = -30, f = 270, trainer = "lq14.tove", sight = 70, name = "lq14.tove_name" },
  },
  obstacles = {
    { id = "lq14_lab0_log", kind = "sign", x = -40, y = 0, z = 40, f = 0, look = "lq14.lab0_log", piece = "signage.wall_terminal" },
  },
  triggers = {
    { id = "lq14_lab0_in", x = 0, y = 0, z = 104, w = 40, d = 12, script = "lq14.lab0_in" },
  },
  props = {
    { id = "pe2_d1_1", piece = "realgam2.lab_pod", x = 0, y = 0, z = -14, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "furnish.pc_terminal", x = 16, y = 0, z = -12, f = 270 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "cipher_lab.floor_vent", x = -14, y = 0, z = -6, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "realgam2.lab_pod", x = 55, y = 0, z = 10, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "furnish.pc_terminal", x = 71, y = 0, z = 12, f = 270 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "cipher_lab.floor_vent", x = 41, y = 0, z = 18, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "l0_lock1", piece = "interiors.locker", x = -100, y = 0, z = 60, f = 90 },
    { id = "l0_lock2", piece = "interiors.locker", x = -104, y = 0, z = 40, f = 90 },
    { id = "l0_cyl", piece = "cipher_lab.steel_cylinders", x = 104, y = 0, z = 50, f = 270 },
    { id = "l0_box", piece = "under.metal_box", x = 90, y = 0, z = 80, f = 0, scale = 0.6 },
    { id = "l0_crates", piece = "interiors.crate_stack_small", x = -80, y = 0, z = 90, f = 0 },
    { id = "l0_gen", piece = "cipher_lab.generator", x = -108, y = 0, z = -30, f = 90, scale = 0.6 },
    { id = "l0_mach", piece = "cipher_lab.machine_pipes", x = 110, y = 0, z = -40, f = 270, scale = 0.7 },
    { id = "l0_post1", piece = "cipher_lab.pipe_post_b", x = -30, y = 10, z = -120, f = 0 },
    { id = "l0_post2", piece = "cipher_lab.pipe_post_b", x = 30, y = 10, z = -120, f = 0 },
    { id = "l0_red", piece = "lights.red_light_bar", x = 0, y = 60, z = -130, f = 0, solid = false },
    { id = "l0_vent", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 70, f = 0, solid = false },
    { id = "l0_vent2", piece = "cipher_lab.floor_vent", x = -60, y = 0, z = -20, f = 0, solid = false },
    { id = "l0_chair1", piece = "interiors.office_chair", x = -84, y = 0, z = -56, f = 180, solid = false },
    { id = "l0_chair2", piece = "interiors.office_chair", x = 84, y = 0, z = -56, f = 180, solid = false },
  },
  doors = {
    { id = "to_moon", x = 0, y = 0, z = 158, r = 10, to = { room = "plus:lq14_moon", entry = 2 } },
    { id = "to_lab1", x = 0, y = 10, z = -130, r = 10, to = { room = "plus:lq14_lab1", entry = 1 } },
  },
}
