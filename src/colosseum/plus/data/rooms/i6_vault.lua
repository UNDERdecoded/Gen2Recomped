-- COLOSSEUM+ LEGENDS round 10 room "plus:i6_vault": THE RELAY STATION, room 3 of 5 - THE CABLE VAULT (chapter I6 "Signal at
-- the Mesa", COLOSSEUM_PLUS.md 9 #9). Under the signals hall: the station's power plant and the mast lift's four JUNCTION
-- BOXES. ASSEMBLED BY REFERENCE: the Under subway's concrete (M4_subway_B1) and the Cipher lab's bands, the disc's
-- generators / ducts / cylinders; the junction boxes wear the Cipher lab's generator unit (legends/LegendField
-- legendSkins). Original: the layout.
--   * THE POWER-JUNCTION TRIAL (puzzle/GymMech14 `statue` trial): the WIRING BOARD says the order - 2 (west), 4 (in the
--     cage), 1 (east), 3 (north); a wrong lever trips them all; the last one latches i6.power (the mast lift wakes);
--   * the FUSE CAGE round junction 4: a rusted padlock (TYPE PUZZLE: POISON eats it; the loan POKeMON otherwise);
--   * the second CODE RACK (SQ34), the workbench's RELAY FUSE (SQ37), SABLE's locker (SQ36).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local TRIAL = "i6_junctions"
return {
  kind = "room",
  id = "plus:i6_vault",
  base = "M1_houseA_1F",
  title = "CABLE VAULT",
  entries = { { 0, 0, 120, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -150, x1 = 150, z1 = 150,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the FUSE CAGE (north-east): its west and east wire sides; the rusted lock is its south door
      { 30, -150, 34, -96, 30 }, { 86, -150, 90, -96, 30 },
    },
    clear = { 0.03, 0.03, 0.04 },
    light = { amb = { 0.36, 0.36, 0.42 }, inf = { { 0.3, 0.85, 0.45, 0.5, 0.52, 0.58 } },
      pts = { { 0, 40, -60, 0.95, 0.7, 0.4 }, { -100, 40, 60, 0.7, 0.75, 0.9 }, { 100, 40, 60, 0.7, 0.75, 0.9 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME },
      patches = { { x = 40, z = 40, r = 26, s = "grime", tint = { 110, 100, 90 } }, { x = -70, z = -40, r = 20, s = "grime", tint = { 110, 100, 90 } } },
      hall = {
        surfaces = { grime = GRIME },
        pilasters = { every = 54, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 44, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        -- the cable runs from the four junctions to the lift shaft (dark runs on the floor)
        boxes = {
          { -112, 0, -40, 112, 1.2, -34, "grime", tint = { 40, 40, 46 } }, { -3, 0, -120, 3, 1.2, -40, "grime", tint = { 40, 40, 46 } },
          { 57, 0, -110, 63, 1.2, -40, "grime", tint = { 40, 40, 46 } },
        },
        floor = { ao = { w = 16, a = 0.55 } },
        rim = { w = 100, s = "trim", face = "wall", tint = { 150, 150, 156 } },
        apron = { depth = 140, s = "floor", tint = { 110, 110, 118 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -79, 16, 8, 5, 296, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { 118, -20, 15, 10, 314, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { -49, 27, 11, 10, 359, kind = "blot", c = { 36, 38, 44 }, a = 0.35 },
      { 112, -63, 10, 7, 192, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -108, 122, 13, 12, 291, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { -98, 35, 15, 11, 95, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { -68, 35, 9, 7, 95, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { 87, -84, 15, 12, 171, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { 63, -87, 14, 9, 81, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { 53, -56, 15, 15, 279, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { 81, -99, 9, 8, 43, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { 35, -14, 16, 15, 307, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { -122, -73, 14, 10, 119, kind = "pebbles", c = { 36, 38, 44 }, a = 0.33 },
      { 125, -92, 12, 10, 43, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 48, -6, 17, 14, 12, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { -126, 40, 16, 13, 173, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { -6, 101, 15, 13, 75, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -54, 99, 16, 16, 48, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { -45, 21, 12, 11, 70, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { 94, -38, 18, 11, 16, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { 31, 27, 14, 10, 29, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { -115, -0, 14, 9, 332, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { -30, 8, 9, 8, 151, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { -130, 127, 13, 11, 162, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { -21, 124, 14, 14, 312, kind = "blot", c = { 36, 38, 44 }, a = 0.38 } },
    pools = { { -40, -144, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { 40, -144, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { 0, -60, 34, c = { 0.95, 0.70, 0.40 }, a = 0.22 }, { -100, 60, 34, c = { 0.70, 0.75, 0.90 }, a = 0.22 }, { 100, 60, 34, c = { 0.70, 0.75, 0.90 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -150, x1 = 150, z1 = 150, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { -110, 24, -40, 8, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 3, when = { flag = "i6.power", is = false } },
      { 110, 24, -40, 8, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 3, when = { flag = "i6.power", is = false } },
      { 0, 24, -120, 8, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 3, when = { flag = "i6.power", is = false } },
      { 60, 24, -120, 8, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 3, when = { flag = "i6.power", is = false } },
      { 0, 30, -60, 30, c = { 0.4, 1.0, 0.5 }, a = 0.25, when = { flag = "i6.power" } },
    },
  },
  obstacles = {
    -- THE JUNCTION TRIAL: thrown in the WIRING BOARD's order (2 west, 4 caged, 1 east, 3 north)
    { id = "j_west", kind = "statue", trial = TRIAL, order = 1, of = 4, x = -110, y = 0, z = -40, f = 90, flag = "i6.power", look = "i6.junction_look", doneLine = "i6.trial_done" },
    { id = "j_cage", kind = "statue", trial = TRIAL, order = 2, of = 4, x = 60, y = 0, z = -126, f = 0, flag = "i6.power", look = "i6.junction_look", doneLine = "i6.trial_done" },
    { id = "j_east", kind = "statue", trial = TRIAL, order = 3, of = 4, x = 110, y = 0, z = -40, f = 270, flag = "i6.power", look = "i6.junction_look", doneLine = "i6.trial_done" },
    { id = "j_north", kind = "statue", trial = TRIAL, order = 4, of = 4, x = 0, y = 0, z = -126, f = 0, flag = "i6.power", look = "i6.junction_look", doneLine = "i6.trial_done" },
    -- the FUSE CAGE's rusted padlock (TYPE PUZZLE: POISON; the loan POKeMON otherwise)
    { id = "i6_cage", kind = "type", thing = "rusted_lock", x = 60, y = 0, z = -94, f = 0, w = 52, d = 8, h = 28, flag = "i6.cage",
      look = "i6.cage_look", hint = "i6.cage_hint", solvedLine = "i6.cage_solved", doneLook = "i6.cage_done" },
    { id = "i6_board", kind = "sign", x = -40, y = 0, z = 60, f = 0, look = "i6.board_look", piece = "signage.lit_panel" },
  },
  legendSkins = {
    { id = "j_west", piece = "cipher_lab.generator", scale = 0.7 }, { id = "j_cage", piece = "cipher_lab.generator", scale = 0.7 },
    { id = "j_east", piece = "cipher_lab.generator", scale = 0.7 }, { id = "j_north", piece = "cipher_lab.generator", scale = 0.7 },
  },
  triggers = {
    { id = "sq34_rack2", x = 100, y = 0, z = 66, w = 20, d = 12, script = "sq34.c2", when = { flag = "i6.asked" } },
    { id = "sq37_bench", x = 112, y = 0, z = 118, w = 20, d = 12, script = "sq37.f2", when = { flag = "i6.asked" } },
    { id = "sq36_locker", x = -126, y = 0, z = 70, w = 14, d = 16, script = "sq36.locker", when = { flag = "i6.cut" } },
  },
  props = {
    { id = "l11_1", piece = "under.barrel", x = -38, y = 0, z = -94, f = 53, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.barrel", x = -35, y = 0, z = -102, f = 345, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.barrel", x = -61, y = 0, z = -57, f = 74, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_4", piece = "cipher_lab.steel_cylinder", x = -54, y = 0, z = -53, f = 279, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.metal_crate", x = 25, y = 0, z = -36, f = 227, scale = 0.80 }, -- l11gen
    { id = "l11_7", piece = "under.metal_box", x = 77, y = 0, z = -61, f = 13, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.steel_cylinder", x = -52, y = 0, z = -12, f = 331, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_9", piece = "cipher_lab.floor_clamp", x = -57, y = 0, z = -19, f = 30, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_10", piece = "interiors.crate_stack_small", x = -15, y = 0, z = -9, f = 56, scale = 0.81 }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinder", x = -15, y = 0, z = -19, f = 28, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_12", piece = "under.metal_box", x = 31, y = 0, z = 1, f = 19, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_13", piece = "under.barrel", x = 39, y = 0, z = 4, f = 9, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_14", piece = "under.metal_box", x = -92, y = 0, z = 26, f = 85, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_15", piece = "cipher_lab.floor_clamp", x = -84, y = 0, z = 21, f = 157, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_16", piece = "cipher_lab.generator", x = -138, y = 0, z = -77, f = 198, scale = 0.60 }, -- l11gen
    { id = "l11_17", piece = "cipher_lab.metal_crate", x = -133, y = 0, z = -101, f = 336, scale = 0.72 }, -- l11gen
    { id = "l11_18", piece = "cipher_lab.duct_block", x = -129, y = 0, z = 37, f = 360, scale = 0.84 }, -- l11gen
    { id = "l11_19", piece = "under.barrel", x = -136, y = 0, z = 32, f = 149, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_20", piece = "cipher_lab.duct_block", x = 135, y = 0, z = -63, f = 198, scale = 0.81 }, -- l11gen
    { id = "l11_21", piece = "under.barrel", x = 131, y = 0, z = -74, f = 101, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_22", piece = "under.metal_box", x = 134, y = 0, z = -72, f = 342, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_23", piece = "cipher_lab.steel_cylinders", x = 126, y = 0, z = 51, f = 166, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_24", piece = "interiors.locker", x = -57, y = 0, z = -126, f = 69, scale = 0.60 }, -- l11gen
    { id = "l11_25", piece = "under.metal_box", x = -69, y = 0, z = -131, f = 317, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_26", piece = "under.metal_box", x = -62, y = 0, z = 121, f = 50, scale = 1.09 }, -- l11gen
    { id = "l11_27", piece = "cipher_lab.floor_clamp", x = 48, y = 0, z = 128, f = 212, scale = 0.98 }, -- l11gen
    { id = "v_rack_code", piece = "legends.relay_rack", x = 100, y = 0, z = 52, f = 0, scale = 0.9 },
    { id = "v_bench", piece = "original3.workbench", x = 118, y = 0, z = 104, f = 0 },
    { id = "v_locker", piece = "cipher_lab.metal_crate", x = -140, y = 0, z = 70, f = 90 },
    { id = "v_gen1", piece = "cipher_lab.generator", x = -100, y = 0, z = -120, f = 0 },
    { id = "v_gen2", piece = "outskirt.generator_slab", x = 120, y = 0, z = -120, f = 0, scale = 0.8 },
    { id = "v_cyl", piece = "cipher_lab.steel_cylinders", x = -120, y = 0, z = 120, f = 0 },
    { id = "v_duct1", piece = "cipher_lab.duct_block", x = -60, y = 50, z = -148, f = 0, solid = false },
    { id = "v_pipe1", piece = "pyrite.pipe_l", x = 140, y = 0, z = 0, f = 270, solid = false },
    { id = "v_pipe2", piece = "pyrite.pipe_u", x = -140, y = 0, z = -10, f = 90, solid = false },
    { id = "v_vent", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 60, f = 0, solid = false },
    { id = "v_lamp1", piece = "lights.red_light_bar", x = -40, y = 46, z = -148, f = 0, solid = false },
    { id = "v_lamp2", piece = "lights.red_light_bar", x = 40, y = 46, z = -148, f = 0, solid = false },
  },
  doors = {
    { id = "vault_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:i6_hall", entry = 2 } },
  },
}
