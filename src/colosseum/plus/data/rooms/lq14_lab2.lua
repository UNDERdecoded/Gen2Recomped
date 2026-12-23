-- COLOSSEUM+ DEOXYS round 2 room "plus:lq14_lab2": THE SELENE DEEP LAB - B2 THE CORE SHAFT (LQ14 The Fallen Star,
-- COLOSSEUM_PLUS.md 24). The survey's deep bore: an OCTAGONAL gallery round an OPEN SHAFT that falls away under the moon
-- (plus/space/SpaceLook `shaft`: ribbed walls dropping to a glowing core - violet while the crew dose it, gold after).
-- CATWALKS cross it (N-S, and an E-W pair of lookout arms); the gallery's west and east runs have COLLAPSED into the
-- shaft, so the north side is reached only along the N-S catwalk - TECH BRANN (+ Shadow LANTURN) holds its middle.
-- The crew's DOSING MACHINERY on a raised west deck (UmbralLook tanks / tubes down into the shaft); the far end of the
-- catwalk is sunk in a BANK of their darkness (a RADIANT POKeMON purges it); north, THE RITUAL LOCK - the lab's
-- sealed door to MARRICK's chamber, opened only by Light together (two Light POKeMON, one of them RADIANT).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 36 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local PURGED = { flag = "lq14.purge2" }
local RITUAL = { flag = "lq14.ritual" }
return {
  kind = "room",
  id = "plus:lq14_lab2",
  base = "M1_houseA_1F",
  title = "B2 CORE SHAFT",
  -- 1 = down the lift from B1 (south); 2 = back from the chamber (north, the ritual door)
  entries = { { 0, 0, 160, 180 }, { 0, 0, -214, 0 } },
  ground = { portalsE = { { x = 0, z = -250, w = 18, h = 25, face = 0, kind = "steel", depth = 10 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "hall", camCut = { h = 12 },
    x0 = -180, z0 = -250, x1 = 180, z1 = 190,
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 22 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- the shape (plus/polish/PolishShape via the kit's gen/d2/gen.lua; 47 walls)
    walls = {
      { -180, -178, -176, -174, 84, shape11 = true }, { -180, 114, -176, 122, 84, shape11 = true }, 
      { -180, -182, -172, -178, 84, shape11 = true }, { -180, 122, -172, 130, 84, shape11 = true }, 
      { -180, -186, -168, -182, 84, shape11 = true }, { -180, 130, -168, 138, 84, shape11 = true }, 
      { -180, -190, -164, -186, 84, shape11 = true }, { -180, 138, -164, 146, 84, shape11 = true }, 
      { -180, -194, -160, -190, 84, shape11 = true }, { -180, 146, -160, 154, 84, shape11 = true }, 
      { -180, -198, -156, -194, 84, shape11 = true }, { -180, 154, -156, 162, 84, shape11 = true }, 
      { -180, -202, -152, -198, 84, shape11 = true }, { -180, 162, -152, 170, 84, shape11 = true }, 
      { -180, -206, -148, -202, 84, shape11 = true }, { -180, -210, -144, -206, 84, shape11 = true }, 
      { -180, -214, -140, -210, 84, shape11 = true }, { -180, -218, -136, -214, 84, shape11 = true }, 
      { -180, -222, -132, -218, 84, shape11 = true }, { -180, -226, -128, -222, 84, shape11 = true }, 
      { -180, -230, -124, -226, 84, shape11 = true }, { -180, -250, -32, -230, 84, shape11 = true }, 
      { -180, 170, -24, 190, 84, shape11 = true }, { 24, 170, 180, 190, 84, shape11 = true }, 
      { 32, -250, 180, -230, 84, shape11 = true }, { 120, -230, 180, -226, 84, shape11 = true }, 
      { 124, -226, 180, -222, 84, shape11 = true }, { 128, -222, 180, -218, 84, shape11 = true }, 
      { 132, -218, 180, -214, 84, shape11 = true }, { 136, -214, 180, -210, 84, shape11 = true }, 
      { 140, -210, 180, -206, 84, shape11 = true }, { 144, -206, 180, -202, 84, shape11 = true }, 
      { 148, -202, 180, -198, 84, shape11 = true }, { 152, -198, 180, -194, 84, shape11 = true }, 
      { 152, 162, 180, 170, 84, shape11 = true }, { 156, -194, 180, -190, 84, shape11 = true }, 
      { 156, 154, 180, 162, 84, shape11 = true }, { 160, -190, 180, -186, 84, shape11 = true }, 
      { 160, 146, 180, 154, 84, shape11 = true }, { 164, -186, 180, -182, 84, shape11 = true }, 
      { 164, 138, 180, 146, 84, shape11 = true }, { 168, -182, 180, -178, 84, shape11 = true }, 
      { 168, 130, 180, 138, 84, shape11 = true }, { 172, -178, 180, -174, 84, shape11 = true }, 
      { 172, 122, 180, 130, 84, shape11 = true }, { 176, -174, 180, -170, 84, shape11 = true }, 
      { 176, 114, 180, 122, 84, shape11 = true }, 
    },
    levels = {
      { -180, 38, -108, 114, 14, shape11 = true }, { -176, 114, -108, 122, 14, shape11 = true }, 
      { -172, 122, -108, 130, 14, shape11 = true }, { -168, 130, -108, 138, 14, shape11 = true }, 
      { -164, 138, -108, 146, 14, shape11 = true }, { -160, 146, -108, 154, 14, shape11 = true }, 
      { -156, 154, -108, 162, 14, shape11 = true }, { -152, 162, -108, 170, 14, shape11 = true }, 
    },
    ramps = {
      { -110, 80, -92, 120, 14, 0, axis = "x", shape11 = true }, 
    },
    blocks = {
      { -95, -41, -71, -17 }, { -95, -53, -23, -41 }, { -95, -17, -23, -5 }, { -89, -71, -11, -53 }, { -89, -5, -11, 13 }, 
      { -83, -83, -11, -71 }, { -83, 13, -11, 19 }, { -77, -89, -11, -83 }, { -77, 19, -11, 31 }, { -71, -95, -11, -89 }, 
      { -71, 31, -11, 37 }, { -65, -101, -11, -95 }, { -65, 37, -11, 43 }, { -59, -107, -11, -101 }, { -59, 43, -11, 49 }, 
      { -53, -113, -11, -107 }, { -47, 49, -11, 55 }, { -41, -119, -11, -113 }, { -35, 55, -11, 61 }, { -23, -125, -11, -119 }, 
      { 13, -125, 25, -119 }, { 13, 55, 37, 61 }, { 13, -119, 43, -113 }, { 13, -113, 49, -107 }, { 13, 49, 49, 55 }, 
      { 13, 43, 55, 49 }, { 13, -107, 61, -101 }, { 13, -101, 67, -95 }, { 13, 37, 67, 43 }, { 13, -95, 73, -89 }, 
      { 13, 25, 73, 37 }, { 13, -89, 79, -77 }, { 13, 19, 79, 25 }, { 13, -77, 85, -65 }, { 13, 7, 85, 19 }, 
      { 13, -65, 91, -53 }, { 13, -5, 91, 7 }, { 25, -53, 91, -41 }, { 25, -17, 91, -5 }, { 73, -41, 97, -17 }, 
      { -180, -60, -95, 0 }, { 95, -60, 180, 0 }, { -166, 74, -134, 106 }, { -164, 116, -136, 144 }, 
    },
    plates = { { -24, -248, 24, -218, 0.6 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.22, 0.22, 0.28 }, inf = { { -0.3, 0.8, -0.5, 0.45, 0.5, 0.62 } },
      pts = { { 0, 20, -30, 0.7, 0.35, 1.0, k = { 1, 0.003, 0.00005 } }, { 0, 46, 150, 0.8, 0.7, 0.55 }, { -140, 44, 80, 0.6, 0.3, 0.9 },
        { 120, 44, 80, 0.5, 0.6, 0.85 }, { 0, 46, -220, 0.95, 0.75, 0.4 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 8, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 58, h = 3, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          grates = { { -10, -126, 10, 66, s = "band", tint = { 120, 112, 90 } }, { -70, -40, 70, -20, s = "band", tint = { 120, 112, 90 } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    shaft = { x = 0, z = -30, r = 95, depth = 360, lit = PURGED, cuts = { { -11, -127, 11, 67 }, { -71, -41, 71, -19 }, { -24, -54, 24, -6 } } },
    catwalks = { { -10, -125, 10, 65 }, { -70, -40, 70, -20 } },
    consoles = { { -170, 50, -120, 64, h = 12, y = 14, screens = 2 } },
    grade = { 0.6, 0.65, 1.0, 0.05 },
  },
  umbral = {
    section = RITUAL,
    tanks = { { id = "dose1", x = -150, z = 90, r = 14, h = 50, level = 0.85, y = 14 }, { id = "dose2", x = -150, z = 130, r = 12, h = 44, level = 0.6, y = 14 } },
    tubes = {
      { id = "dose_a", pts = { { -150, 64, 90 }, { -150, 74, 60 }, { -100, 74, 20 }, { -60, 60, -10 }, { -40, 20, -20 } }, r = 2.4, flow = { flag = "lq14.purge2", is = false } },
      { id = "dose_b", pts = { { -150, 58, 130 }, { -120, 70, 130 }, { -120, 70, 60 } }, r = 1.8 },
    },
    clouds = { { id = "bank2", x0 = -40, z0 = -150, x1 = 40, z1 = -110, h = 54, clear = PURGED } },
    glows = { { 0, 10, -30, 80, a = 0.35 }, { -150, 30, 110, 30, a = 0.35 }, { 0, 30, -232, 30, a = 0.3 } },
    stripes = { { -12, 66, 12, 70 }, { -12, -130, 12, -126 } },
    lamps = { { -176, 50, 0 }, { 176, 50, 0 }, { -40, 56, -236 }, { 40, 56, -236 } },
    grade = { a = 0.05, vignette = 0.5 },
  },
  npcs = {
    { id = "lq14_brann", char = 30, x = 0, y = 0, z = -30, f = 0, trainer = "lq14.brann", sight = 60, name = "lq14.brann_name" },
  },
  obstacles = {
    -- THE RITUAL LOCK (the north door): opens on Light together
    { id = "lq14_ritual_gate", kind = "gate", piece = "station_pole.blast_shutter", scale = 0.87, x = 0, y = 0, z = -232, w = 52, d = 8, when = RITUAL, look = "lq14.ritual_look" }, -- polishE: a steel blast shutter (was the quarry gate's sandstone courses)
    { id = "lq14_core_mon", kind = "sign", x = 76, y = 0, z = -30, f = 270, look = "lq14.core_look", piece = "signage.wall_terminal" },
  },
  triggers = {
    { id = "lq14_lab2_in", x = 0, y = 0, z = 146, w = 40, d = 12, script = "lq14.lab2_in" },
    { id = "lq14_purge2_at", x = 0, y = 0, z = -104, w = 20, d = 8, script = "lq14.purge2", when = { flag = "lq14.purge2", is = false } },
    { id = "lq14_ritual_at", x = 0, y = 0, z = -218, w = 44, d = 10, script = "lq14.ritual", when = { flag = "lq14.ritual", is = false } },
  },
  props = {
    { id = "pe2_d1_1", piece = "realgam2.lab_pod", x = 13, y = 0, z = 92, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "furnish.pc_terminal", x = 29, y = 0, z = 94, f = 270 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "cipher_lab.floor_vent", x = -1, y = 0, z = 100, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "realgam2.lab_pod", x = -45, y = 0, z = 99, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "furnish.pc_terminal", x = -29, y = 0, z = 101, f = 270 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "cipher_lab.floor_vent", x = -59, y = 0, z = 107, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    -- the gallery: the dosing deck's posts, cylinders, crates, the ring's rails and lamps
    { id = "l2_post1", piece = "cipher_lab.pipe_post_a", x = -116, y = 14, z = 46, f = 0 },
    { id = "l2_post2", piece = "cipher_lab.pipe_post_a", x = -116, y = 14, z = 150, f = 0 },
    { id = "l2_cyl1", piece = "cipher_lab.steel_cylinders", x = 160, y = 0, z = 120, f = 270 },
    { id = "l2_crates", piece = "cipher_lab.metal_crates", x = 130, y = 0, z = 160, f = 0, scale = 0.7 },
    { id = "l2_gen", piece = "cipher_lab.generator", x = 160, y = 0, z = 60, f = 270, scale = 0.6 },
    { id = "l2_box", piece = "under.metal_box", x = -60, y = 0, z = 170, f = 0, scale = 0.6 },
    { id = "l2_barrels", piece = "under.barrels_pair", x = 100, y = 0, z = -200, f = 0 },
    { id = "l2_cr2", piece = "interiors.crate_stack_small", x = -110, y = 0, z = -200, f = 0, scale = 0.8 },
    { id = "l2_mach", piece = "cipher_lab.machine_pipes", x = -150, y = 0, z = -150, f = 90, scale = 0.7 },
    { id = "l2_fan", piece = "cipher_lab.fan_frame", x = 0, y = 66, z = -248, f = 0, solid = false },
    { id = "l2_red", piece = "lights.red_light_bar", x = 0, y = 62, z = -248, f = 0, solid = false },
    { id = "l2_tube1", piece = "lights.tube_light_b", x = -178, y = 50, z = -60, f = 90, solid = false },
    { id = "l2_tube2", piece = "lights.tube_light_b", x = 178, y = 50, z = -60, f = 270, solid = false },
  },
  doors = {
    { id = "to_lab1", x = 0, y = 0, z = 208, r = 10, to = { room = "plus:lq14_lab1", entry = 2 } },
    { id = "to_lab3", x = 0, y = 0, z = -244, r = 10, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 0, y = 0, z = -242, f = 0 }, to = { room = "plus:lq14_lab3", entry = 1 }, when = RITUAL }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
