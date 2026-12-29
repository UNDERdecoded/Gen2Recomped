-- COLOSSEUM+ LEGENDS round 7 room "plus:i3_lab": THE RUSTGATE MINE, room 5 of 7 (5 built) - THE DEEP LAB (chapter I3
-- "Rustgate", COLOSSEUM_PLUS.md 9 #5 "Rustgate Mine + Deep Lab"; E7 opens the lab's four lower rooms later). Cipher's
-- survey office in the mine's deepest working: the Cipher lab's own white panels and circuit walls BY REFERENCE
-- (D1_labo_B1, as gym 7 and the Glass Annex's lab) cut into Pyrite's red rock; the disc's lab machines - terminals with
-- live screens (D1_garage_1F set 3, plus/dischunt/DiscSets), lab pods, generator, cylinders - and a BORING MACHINE sunk
-- into the north face (the gang's engine block on a Pyrite tank). Original: the layout.
--   * BRASK, the Cipher cell boss, at the boring machine: a double (GRAVEL's Shadow ONIX first); beaten, he escapes up
--     the old ventilation shaft's cage lift (north-east);
--   * BRASK's desk (west): his LEDGER once he has run (side quest SQ21 "Duking's Ledger").
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local RUNNING = { flag = "i3.beat_brask", is = false }
return {
  kind = "room",
  id = "plus:i3_lab",
  base = "M2_houseA_1F",
  title = "DEEP LAB",
  -- 1 = in from the holding cells (south doorway)
  entries = { { 0, 0, 150, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -180, x1 = 150, z1 = 180,
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera)
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the boring machine's bed (north) and the rock it is cutting
      { -60, -180, 60, -156, 18 },
      -- the lift shaft's casing (north-east corner)
      { 104, -180, 150, -136, 70 },
      -- low lab benches
      { -150, -40, -110, 20, 14 }, { 110, -10, 150, 50, 14 },
    },
    plates = { { -40, -150, 40, -90, 0.6 }, { -130, -150, -80, -100, 0.6 } },
    clear = { 0.04, 0.05, 0.07 },
    light = { amb = { 0.5, 0.54, 0.6 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.64, 0.7 } },
      pts = { { 0, 50, -130, 0.95, 0.55, 0.4 }, { -100, 50, 80, 0.8, 0.88, 1.0 }, { 100, 50, 60, 0.8, 0.88, 1.0 }, { 120, 40, -140, 0.6, 0.85, 1.0 } } },
    polish = {
      faces = false,
      surfaces = { rock = ROCK },
      patches = {
        { x = 0, z = -150, r = 30, s = "rock", tint = { 190, 160, 140 } }, { x = -120, z = 140, r = 20, s = "rock", tint = { 170, 140, 120 } },
      },
      hall = {
        surfaces = { rock = ROCK, wood = TIMBER },
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 54, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { { -100, 100, -60, 112, s = "band", tint = { 160, 170, 180 } }, { 60, 100, 100, 112, s = "band", tint = { 160, 170, 180 } } },
          inlays = { { -36, -146, 36, -94, s = "plate", tint = { 190, 196, 206 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.5 },
        },
        rim = { w = 110, s = "rock", face = "rock", tint = { 180, 150, 130 } },
        apron = { depth = 140, s = "floor", tint = { 150, 156, 166 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -13, 145, 16, 13, 256, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { -77, -45, 11, 8, 143, kind = "pebbles", c = { 36, 38, 44 }, a = 0.42 },
      { -32, 57, 8, 6, 190, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { 31, 49, 10, 7, 311, kind = "pebbles", c = { 36, 38, 44 }, a = 0.41 },
      { 79, -78, 15, 9, 11, kind = "pebbles", c = { 36, 38, 44 }, a = 0.41 },
      { 111, -141, 13, 9, 108, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { -37, -46, 9, 9, 145, kind = "pebbles", c = { 36, 38, 44 }, a = 0.37 },
      { -115, -118, 9, 6, 359, kind = "blot", c = { 36, 38, 44 }, a = 0.29 },
      { -108, 82, 11, 11, 355, kind = "pebbles", c = { 36, 38, 44 }, a = 0.38 },
      { 57, -80, 15, 15, 43, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { -23, 156, 10, 7, 218, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { 84, 142, 13, 12, 161, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { -46, 37, 9, 6, 279, kind = "pebbles", c = { 36, 38, 44 }, a = 0.33 },
      { -108, -154, 15, 15, 355, kind = "pebbles", c = { 36, 38, 44 }, a = 0.38 },
      { -85, -75, 11, 9, 134, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { 56, 160, 17, 11, 155, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { -46, -157, 9, 8, 93, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { -104, 99, 10, 9, 230, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { -77, -141, 16, 13, 151, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { 100, -116, 11, 9, 227, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { 23, -94, 10, 7, 245, kind = "blot", c = { 36, 38, 44 }, a = 0.35 },
      { -115, 38, 16, 13, 344, kind = "blot", c = { 36, 38, 44 }, a = 0.29 },
      { -5, 71, 13, 8, 239, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { -13, 83, 13, 9, 315, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { 48, -49, 9, 8, 316, kind = "oil", c = { 24, 22, 22 }, a = 0.30 },
      { -55, 129, 13, 13, 151, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { -111, 89, 12, 9, 286, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { -49, 32, 14, 11, 199, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { -47, -60, 9, 6, 204, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { 87, 43, 9, 8, 38, kind = "blot", c = { 36, 38, 44 }, a = 0.37 } },
    pools = { { -60, -174, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 60, -174, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { -148, 84, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 148, 124, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, -130, 34, c = { 0.95, 0.55, 0.40 }, a = 0.22 }, { -100, 80, 34, c = { 0.80, 0.88, 1.00 }, a = 0.22 }, { 100, 60, 34, c = { 0.80, 0.88, 1.00 }, a = 0.22 }, { 120, -140, 34, c = { 0.60, 0.85, 1.00 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -180, x1 = 150, z1 = 180, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 20, -170, 14, c = { 1.0, 0.5, 0.25 }, a = 0.55, pulse = 9, when = RUNNING },         -- the drill head's heat
      { -60, 30, -150, 8, c = { 0.5, 0.85, 1.0 }, a = 0.35 }, { 60, 30, -150, 8, c = { 0.5, 0.85, 1.0 }, a = 0.35 },
      { 126, 40, -150, 10, c = { 0.6, 0.9, 1.0 }, a = 0.3 },
    },
    mist = { { 0, -160, 40, y = 4, c = { 0.6, 0.5, 0.42 }, a = 0.16, when = RUNNING } },
  },
  discSets = {
    { id = "i3_term_w", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -160, f = 0, mode = "loop", clip = 1 },
    { id = "i3_term_e", room = "D1_garage_1F", set = 3, x = 60, y = 0, z = -160, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lab_sign", kind = "sign", x = -60, y = 0, z = 150, f = 0, look = "i3.lab_sign", piece = "labkit.lab_sign" }, -- cpmodel2: the steel lab board, same spot
    { id = "lift", kind = "sign", x = 126, y = 0, z = -126, f = 0, look = "i3.lift_look", piece = "cipher_lab.fan_frame" },
  },
  npcs = {
    { id = "i3_brask", char = 113, x = 0, y = 0, z = -110, f = 0, talk = "i3.talk_brask", name = "i3.brask_name", when = RUNNING },
  },
  triggers = {
    { id = "i3_lab_in", x = 0, y = 0, z = 120, w = 40, d = 16, script = "i3.lab" },
    { id = "sq21_desk", x = -104, y = 0, z = -110, w = 14, d = 10, script = "sq21.ledger", when = { flag = "i3.asked" } },
  },
  props = {
    { id = "l11_1", piece = "interiors.crate_stack_small", x = -55, y = 0, z = -92, f = 359, scale = 0.69 }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.metal_crate", x = -61, y = 0, z = -105, f = 5, scale = 0.80 }, -- l11gen
    { id = "l11_3", piece = "interiors.crate_stack_small", x = -96, y = 0, z = -42, f = 309, scale = 0.74 }, -- l11gen
    { id = "l11_4", piece = "under.barrel", x = -41, y = 0, z = -44, f = 62, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.barrel", x = -50, y = 0, z = -45, f = 345, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_6", piece = "under.metal_box", x = -0, y = 0, z = -38, f = 88, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.floor_clamp", x = -1, y = 0, z = -28, f = 295, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.steel_cylinder", x = 60, y = 0, z = -42, f = 179, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_9", piece = "cipher_lab.floor_clamp", x = 56, y = 0, z = -34, f = 142, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_10", piece = "cipher_lab.metal_crate", x = 104, y = 0, z = -30, f = 242, scale = 0.87 }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinder", x = 115, y = 0, z = -39, f = 201, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_12", piece = "cipher_lab.metal_crate", x = 19, y = 0, z = 3, f = 318, scale = 0.60 }, -- l11gen
    { id = "l11_13", piece = "cipher_lab.steel_cylinder", x = 18, y = 0, z = 14, f = 13, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_14", piece = "cipher_lab.floor_clamp", x = 51, y = 0, z = -1, f = 8, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_15", piece = "interiors.crate_stack_small", x = -79, y = 0, z = 46, f = 72, scale = 0.85 }, -- l11gen
    { id = "l11_16", piece = "cipher_lab.metal_crate", x = -95, y = 0, z = 43, f = 35, scale = 0.80 }, -- l11gen
    { id = "l11_17", piece = "cipher_lab.metal_crate", x = -104, y = 0, z = 89, f = 346, scale = 0.68 }, -- l11gen
    { id = "l11_18", piece = "cipher_lab.steel_cylinder", x = -94, y = 0, z = 85, f = 10, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = -57, y = 0, z = 87, f = 350, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_20", piece = "under.metal_box", x = -54, y = 0, z = 79, f = 292, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_21", piece = "interiors.crate_stack_small", x = 79, y = 0, z = 99, f = 72, scale = 0.89 }, -- l11gen
    { id = "l11_22", piece = "interiors.crate_stack_small", x = 86, y = 0, z = 88, f = 85, scale = 0.80 }, -- l11gen
    { id = "l11_23", piece = "interiors.locker", x = -127, y = 0, z = -56, f = 259, scale = 0.60 }, -- l11gen
    { id = "l11_24", piece = "under.barrel", x = -109, y = 0, z = -63, f = 185, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_25", piece = "under.barrel", x = -134, y = 0, z = -66, f = 277, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_26", piece = "cipher_lab.duct_block", x = -127, y = 0, z = 108, f = 226, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_27", piece = "under.barrel", x = -124, y = 0, z = 96, f = 266, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_28", piece = "cipher_lab.metal_crates", x = 131, y = 0, z = -63, f = 263, scale = 0.77 }, -- l11gen
    { id = "l11_29", piece = "under.metal_box", x = 123, y = 0, z = -46, f = 360, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_30", piece = "interiors.crate_stack_small", x = 106, y = 0, z = -57, f = 313, scale = 0.89 }, -- l11gen
    { id = "l11_31", piece = "cipher_lab.steel_cylinders", x = 137, y = 0, z = -23, f = 319, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_32", piece = "under.barrel", x = 127, y = 0, z = -17, f = 18, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_33", piece = "under.barrel", x = 135, y = 0, z = -33, f = 24, scale = 1.01, solid = false }, -- l11gen
    { id = "l11_34", piece = "cipher_lab.metal_crates", x = -103, y = 0, z = -156, f = 147, scale = 0.60 }, -- l11gen
    { id = "l11_35", piece = "cipher_lab.steel_cylinder", x = -115, y = 0, z = -161, f = 354, scale = 1.01, solid = false }, -- l11gen
    { id = "l11_36", piece = "cipher_lab.floor_vent", x = -110, y = 0, z = 152, f = 30, scale = 0.80 }, -- l11gen
    { id = "l11_37", piece = "under.metal_box", x = 47, y = 0, z = 165, f = 78, scale = 0.99 }, -- l11gen
    { id = "l11_38", piece = "under.metal_box", x = 97, y = 0, z = 164, f = 284, scale = 0.82, solid = false }, -- l11gen
    -- the BORING MACHINE in the north face: the gang's engine block on a riveted tank, the Cipher machine's pipes
    { id = "drill", piece = "snagem.hideout_engine", x = 0, y = 18, z = -172, f = 0, scale = 0.14 },
    { id = "drill_tank", piece = "pyrite.water_tank", x = -40, y = 18, z = -170, f = 0, scale = 0.26 },
    { id = "drill_pipes", piece = "cipher_lab.machine_pipes", x = 40, y = 18, z = -168, f = 0, solid = false },
    { id = "transfer", piece = "cipher_lab.metal_crates", x = 70, y = 0, z = -110, f = 0 },
    -- BRASK's desk and the lab's kit
    { id = "desk", piece = "interiors.desk_b", x = -104, y = 0, z = -124, f = 0 },
    { id = "chair", piece = "interiors.office_chair", x = -104, y = 0, z = -110, f = 180, solid = false },
    { id = "pod_1", piece = "realgam2.lab_pod", x = -126, y = 0, z = 60, f = 90 },
    { id = "pod_2", piece = "realgam2.lab_pod", x = 126, y = 0, z = 100, f = 270 },
    { id = "gen", piece = "cipher_lab.generator", x = 130, y = 14, z = 20, f = 270 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = -130, y = 14, z = -10, f = 90 },
    { id = "vent_1", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = 40, f = 0, solid = false },
    { id = "vent_2", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 40, f = 0, solid = false },
    { id = "tube_l", piece = "lights.tube_light", x = -60, y = 50, z = -178, f = 0, solid = false },
    { id = "tube_r", piece = "lights.tube_light", x = 60, y = 50, z = -178, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -148, y = 50, z = 80, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 148, y = 50, z = 120, f = 270, solid = false },
    { id = "lift_cage", piece = "under.lamp_platform_small", x = 126, y = 0, z = -158, f = 0, solid = false, scale = 0.6 },
    { id = "lift_wheel", piece = "outskirt.wagon_wheel", x = 126, y = 74, z = -170, f = 0, solid = false, scale = 1.2 },
    { id = "crates_s", piece = "pyrite.crate_stack_a", x = 120, y = 0, z = 160, f = 270 },
  },
  doors = {
    { id = "to_cells", x = 0, y = 0, z = 202, r = 10, to = { room = "plus:i3_cells", entry = 2 } },
  },
}
