-- COLOSSEUM+ DEOXYS round 2 room "plus:lq14_lab1": THE SELENE DEEP LAB - B1 SURVEY LABS (LQ14 The Fallen Star, COLOSSEUM_PLUS.md
-- 24). Below the dome, cut into the regolith. A U PLAN (PolishShape): the south gallery and two long wings round the
-- sealed SPECIMEN BLOCK (its south face the survey's big TRACKING SCREEN - the star's fall, seen from the moon, in the
-- records); the west wing's north end a raised RECORDS MEZZANINE on its stair, the old MED BAY (a rest) at its foot; the
-- east wing closed by the crew's UMBRAL FILM (a LIGHT POKeMON burns it, P1's rule again) before the lift to B2.
-- SURVEYOR-TURNED-CREW NELL (+ Shadow ARMALDO) in the east wing.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 36 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local SEAL = { flag = "lq14.seal1" }
return {
  kind = "room",
  id = "plus:lq14_lab1",
  base = "M1_houseA_1F",
  title = "B1 SURVEY LABS",
  -- 1 = down the lift from the dome (the west wing's south end); 2 = up the lift from B2 (the east wing's north end)
  entries = { { -130, 0, 140, 180 }, { 130, 0, -180, 0 } },
  ground = { portalsE = { { x = 130, z = -210, w = 18, h = 25, face = 0, kind = "steel", depth = 10 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "hall", camCut = { h = 12 },
    x0 = -170, z0 = -210, x1 = 170, z1 = 170,
    wallH = 76,
    south = { h = 9, gaps = { { -146, -114 } }, porch = 20 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- the shape (plus/polish/PolishShape via the kit's gen/d2/gen.lua; 1 walls)
    walls = {
      { -90, -210, 90, 98, 76, shape11 = true }, 
    },
    levels = {
      { -170, -210, -90, -130, 20, shape11 = true }, 
    },
    ramps = {
      { -150, -130, -110, -106, 20, 0, axis = "z", shape11 = true }, 
    },
    blocks = {
      { -60, 118, 60, 132 }, { -168, 60, -150, 96 }, { -112, -60, -92, -20 }, { 150, 100, 168, 150 }, 
    },
    plates = { { -166, -206, -94, -134, 0.6 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.24, 0.25, 0.3 }, inf = { { -0.3, 0.8, -0.5, 0.5, 0.55, 0.68 } },
      pts = { { -130, 46, 120, 0.9, 0.85, 0.7 }, { 0, 46, 130, 0.5, 0.8, 0.7 }, { 130, 46, 100, 0.8, 0.7, 0.5 }, { -130, 50, -170, 0.6, 0.7, 1.0 },
        { 130, 40, -100, 0.6, 0.3, 0.9 }, { 130, 46, -190, 0.9, 0.6, 0.4 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 8, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 54, h = 3, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          grates = { { 110, -200, 150, 90, s = "band", tint = { 96, 96, 110 } }, { -150, -120, -110, 90, s = "band", tint = { 96, 96, 110 } } },
          inlays = { { -86, 110, 86, 162, s = "plate", tint = { 150, 154, 170 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    screens = { { x0 = -76, x1 = 76, z = 100, y0 = 14, y1 = 60 } },
    screenLit = { flag = "lq14.marrick_won" },
    consoles = { { -60, 118, 60, 132, h = 10, screens = 4 }, { -168, 60, -150, 96, h = 10, screens = 2 }, { -112, -60, -92, -20, h = 10, screens = 2 },
      { 150, 100, 168, 150, h = 10, screens = 2 } },
    cables = { { pts = { { -166, 70, 160 }, { -166, 70, -120 } }, pipe = true, r = 1.8 }, { pts = { { 166, 66, 160 }, { 166, 66, -90 } }, sag = 3 },
      { pts = { { -90, 60, 100 }, { 90, 60, 100 } }, pipe = true, r = 1.4 } },
    steam = { { 160, 4, 120, rate = 1.5, vy = 6, life = 1.8, c = { 0.8, 0.85, 0.95 } } },
    grade = { 0.6, 0.72, 1.0, 0.04 },
  },
  umbral = {
    section = { flag = "lq14.seal1" },
    films = { { id = "seal1", x0 = 90, x1 = 170, z = -100, h = 54, open = SEAL } },
    pods = { { id = "pod_b1", x = 30, z = -190, r = 10, h = 26, species = 348, f = 0, free = { flag = "lq14.marrick_won" } } },
    glows = { { 130, 24, -110, 36, a = 0.4 }, { 30, 20, -190, 20, a = 0.3 } },
    stripes = { { 92, -96, 168, -92 } },
    lamps = { { -166, 50, -40 }, { 166, 50, 20 }, { -60, 52, 102 }, { 60, 52, 102 } },
    grade = { a = 0.05, vignette = 0.45 },
  },
  look = {
    pools = { { -130, 120, 36, c = { 1.0, 0.9, 0.7 }, a = 0.18 }, { -130, 20, 34, c = { 0.6, 0.8, 1.0 }, a = 0.16 }, { -130, -100, 34, c = { 1.0, 0.85, 0.6 }, a = 0.14 },
      { 0, 140, 50, c = { 0.5, 1.0, 0.7 }, a = 0.12 }, { 130, 60, 34, c = { 1.0, 0.85, 0.6 }, a = 0.14 }, { 130, -150, 34, c = { 0.7, 0.4, 1.0 }, a = 0.16 } },
  },
  npcs = {
    { id = "lq14_nell", char = 43, x = 120, y = 0, z = -30, f = 0, trainer = "lq14.nell", sight = 80, name = "lq14.nell_name" },
  },
  obstacles = {
    { id = "lq14_lab1_records", kind = "sign", x = -130, y = 20, z = -200, f = 0, look = "lq14.records", piece = "signage.wall_terminal" },
    { id = "lq14_lab1_medbay", kind = "sign", x = -164, y = 0, z = 0, f = 90, look = "lq14.medbay_look", piece = "interiors.water_heater" },
  },
  triggers = {
    { id = "lq14_lab1_in", x = -130, y = 0, z = 126, w = 40, d = 12, script = "lq14.lab1_in" },
    { id = "lq14_lab1_rest", x = -150, y = 0, z = 0, w = 14, d = 24, script = "lq14.medbay" },
    { id = "lq14_seal1_at", x = 130, y = 0, z = -86, w = 70, d = 10, script = "lq14.seal1", when = { flag = "lq14.seal1", is = false } },
    { id = "lq14_records_at", x = -130, y = 20, z = -186, w = 30, d = 10, script = "lq14.records" },
  },
  props = {
    -- the gallery (south): lab benches, the specimen racks, crates
    { id = "l1_bench1", piece = "original3.workbench", x = -60, y = 0, z = 158, f = 180, scale = 0.8 },
    { id = "l1_bench2", piece = "original3.workbench", x = 60, y = 0, z = 158, f = 180, scale = 0.8 },
    { id = "l1_cr1", piece = "interiors.crate_stack_small", x = 160, y = 0, z = 150, f = 0, scale = 0.8 },
    { id = "l1_box", piece = "under.metal_box", x = 156, y = 0, z = 110, f = 270, scale = 0.6 },
    -- the west wing: the med bay's lockers, the mezzanine's posts, cylinders
    { id = "l1_lock1", piece = "interiors.locker", x = -164, y = 0, z = 40, f = 90 },
    { id = "l1_lock2", piece = "interiors.locker", x = -164, y = 0, z = -40, f = 90 },
    { id = "l1_desk", piece = "interiors.desk", x = -110, y = 20, z = -190, f = 180, scale = 0.8 },
    { id = "l1_post1", piece = "cipher_lab.pipe_post_a", x = -100, y = 20, z = -140, f = 0 },
    { id = "l1_cyl", piece = "cipher_lab.steel_cylinders", x = -100, y = 0, z = -100, f = 270 },
    -- the east wing: the crew's dosing kit, crates, the lift's lamps
    { id = "l1_mach", piece = "cipher_lab.machine_pipes", x = 160, y = 0, z = 40, f = 270, scale = 0.7 },
    { id = "l1_crates", piece = "cipher_lab.metal_crates", x = 100, y = 0, z = 60, f = 90, scale = 0.6 },
    { id = "l1_gen", piece = "cipher_lab.generator", x = 160, y = 0, z = -150, f = 270, scale = 0.6 },
    { id = "l1_red", piece = "lights.red_light_bar", x = 130, y = 56, z = -208, f = 0, solid = false },
    { id = "l1_tube1", piece = "lights.tube_light_b", x = -168, y = 46, z = 100, f = 90, solid = false },
    { id = "l1_tube2", piece = "lights.tube_light_b", x = 168, y = 46, z = 0, f = 270, solid = false },
    { id = "l1_racks1", piece = "interiors.locker", x = -100, y = 0, z = 60, f = 270 },
    { id = "l1_racks2", piece = "interiors.locker", x = -100, y = 0, z = 40, f = 270 },
    { id = "l1_bench3", piece = "original3.workbench", x = -104, y = 0, z = -40, f = 270, scale = 0.7 },
    { id = "l1_cyl2", piece = "cipher_lab.steel_cylinder", x = -160, y = 0, z = -80, f = 0, scale = 0.8 },
    { id = "l1_crates2", piece = "interiors.crate_stack_small", x = 100, y = 0, z = -120, f = 0, scale = 0.7 },
    { id = "l1_vent1", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 140, f = 0, solid = false },
    { id = "l1_vent2", piece = "cipher_lab.floor_vent", x = 130, y = 0, z = -60, f = 0, solid = false },
  },
  doors = {
    { id = "to_lab0", x = -130, y = 0, z = 188, r = 10, to = { room = "plus:lq14_lab0", entry = 2 } },
    { id = "to_lab2", x = 130, y = 0, z = -204, r = 10, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 130, y = 0, z = -202, f = 0 }, to = { room = "plus:lq14_lab2", entry = 1 } }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
