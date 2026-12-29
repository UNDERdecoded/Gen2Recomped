-- COLOSSEUM+ LEGENDS round 10 room "plus:i6_tower": THE RELAY STATION, room 4 of 5 - THE MAST TOWER (chapter I6 "Signal at
-- the Mesa", COLOSSEUM_PLUS.md 9 #9). The mast's shaft above the hall: the lift car lands on the lower deck; a catwalk
-- runs north to the roof stair, its middle rusted away over the drop (TYPE PUZZLE: STEEL braces a plate; the loan POKeMON
-- otherwise). ASSEMBLED BY REFERENCE: the Under subway's steel deck plates and the Cipher lab's bands, the Under's girder
-- tower / ducts / lamps, Pyrite's pipes. LINEMAN VANCE beyond the catwalk; the third CODE RACK (SQ34); a first-aid box
-- before the roof.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 48 }
return {
  kind = "room",
  id = "plus:i6_tower",
  base = "M1_houseA_1F",
  title = "MAST TOWER",
  -- 1 = out of the lift (south deck); 2 = down the roof stair (north)
  entries = { { 0, 0, 120, 180 }, { 0, 0, -176, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -110, z0 = -200, x1 = 110, z1 = 150,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the SHAFT across the tower at z -40..-20: the catwalk's gap (x -14..14) the only way north
      { -110, -40, -14, -20, 40 }, { 14, -40, 110, -20, 40 },
    },
    clear = { 0.05, 0.05, 0.07 },
    light = { amb = { 0.44, 0.46, 0.52 }, inf = { { 0.3, 0.85, 0.45, 0.6, 0.62, 0.7 } },
      pts = { { 0, 50, 60, 0.9, 0.85, 0.7 }, { 0, 50, -120, 0.9, 0.5, 0.4 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 44, w = 8, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 40, h = 3, d = 5, s = "band" }, { y = 80, h = 3, d = 5, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { nosing = { s = "band", h = 2.4, d = 2.5 }, ao = { w = 16, a = 0.5 } },
        rim = { w = 100, s = "band", face = "wall", tint = { 160, 164, 172 } },
        apron = { depth = 140, s = "floor", tint = { 130, 132, 140 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 24, 88, 12, 10, 34, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { 25, -29, 13, 13, 65, kind = "blot", c = { 36, 38, 44 }, a = 0.37 },
      { -70, -121, 18, 17, 52, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { 56, -168, 16, 14, 102, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { 45, -5, 14, 9, 58, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { 7, -63, 8, 7, 12, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { 26, 115, 14, 13, 136, kind = "blot", c = { 36, 38, 44 }, a = 0.29 },
      { -22, -108, 9, 8, 238, kind = "pebbles", c = { 36, 38, 44 }, a = 0.39 },
      { -2, -172, 10, 7, 284, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { -78, 94, 7, 5, 284, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 34, -34, 11, 7, 92, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { -67, 27, 14, 12, 82, kind = "blot", c = { 36, 38, 44 }, a = 0.37 },
      { 71, 73, 12, 8, 104, kind = "pebbles", c = { 36, 38, 44 }, a = 0.28 },
      { -84, -96, 14, 12, 168, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { -47, 21, 11, 8, 209, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { -46, 77, 13, 11, 230, kind = "blot", c = { 36, 38, 44 }, a = 0.36 },
      { -56, 118, 17, 12, 9, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { -2, -65, 11, 10, 151, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { -71, -37, 14, 12, 119, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { -60, 89, 17, 16, 42, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { -83, -57, 11, 8, 341, kind = "blot", c = { 36, 38, 44 }, a = 0.40 } },
    pools = { { -60, -194, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { -108, 64, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 108, 64, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 60, 34, c = { 0.90, 0.85, 0.70 }, a = 0.22 }, { 0, -120, 34, c = { 0.90, 0.50, 0.40 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -110, z0 = -200, x1 = 110, z1 = 150, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = { { 0, 70, -190, 10, c = { 1.0, 0.25, 0.2 }, a = 0.5, pulse = 2, when = { flag = "i6.cut", is = false } } },
    mist = { { 0, -30, 40, y = -10, c = { 0.5, 0.52, 0.6 }, a = 0.18 } },   -- the shaft's draught
  },
  obstacles = {
    -- the rusted CATWALK over the shaft (TYPE PUZZLE: STEEL)
    { id = "i6_plate", kind = "type", thing = "metal_plate", x = 0, y = 0, z = -30, f = 0, w = 28, d = 20, flag = "i6.plate",
      look = "i6.plate_look", hint = "i6.plate_hint", solvedLine = "i6.plate_solved", doneLook = "i6.plate_done" },
    { id = "tower_sign", kind = "sign", x = 40, y = 0, z = 100, f = 0, look = "i6.tower_sign", piece = "labkit.sign_tower" }, -- cpmodel3: a steel TOWER board, same spot
  },
  npcs = {
    { id = "i6_vance", char = 29, x = 0, y = 0, z = -110, f = 0, trainer = "i6.vance", sight = 50, name = "i6.vance_name" },
  },
  triggers = {
    { id = "i6_aid_tower", x = 64, y = 0, z = -150, w = 10, d = 8, script = "i6.first_aid" },
    { id = "sq34_rack3", x = -70, y = 0, z = 66, w = 20, d = 12, script = "sq34.c3", when = { flag = "i6.asked" } },
  },
  props = {
    { id = "l11_1", piece = "under.metal_box", x = -50, y = 0, z = -62, f = 263, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.metal_box", x = -43, y = 0, z = -56, f = 20, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.barrel", x = -57, y = 0, z = -5, f = 301, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = -50, y = 0, z = 0, f = 349, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.barrel", x = -37, y = 0, z = 32, f = 295, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_6", piece = "under.barrel", x = -30, y = 0, z = 37, f = 181, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "under.metal_box", x = 21, y = 0, z = 32, f = 185, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.metal_crate", x = 16, y = 0, z = 19, f = 347, scale = 0.80 }, -- l11gen
    { id = "l11_9", piece = "cipher_lab.generator", x = -86, y = 0, z = -62, f = 65, scale = 0.60 }, -- l11gen
    { id = "l11_10", piece = "cipher_lab.floor_clamp", x = -63, y = 0, z = -55, f = 113, scale = 0.87 }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.metal_crates", x = -93, y = 0, z = -1, f = 341, scale = 0.60 }, -- l11gen
    { id = "l11_12", piece = "under.metal_box", x = -73, y = 0, z = -5, f = 120, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_13", piece = "under.barrel", x = -100, y = 0, z = 12, f = 105, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_14", piece = "cipher_lab.floor_clamp", x = -90, y = 0, z = 18, f = 202, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_15", piece = "cipher_lab.steel_cylinders", x = -97, y = 0, z = 63, f = 295, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_16", piece = "cipher_lab.duct_block", x = 96, y = 0, z = -46, f = 38, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_17", piece = "cipher_lab.floor_clamp", x = 98, y = 0, z = -53, f = 326, scale = 0.94 }, -- l11gen
    { id = "l11_18", piece = "cipher_lab.floor_clamp", x = 84, y = 0, z = -48, f = 162, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_19", piece = "cipher_lab.steel_cylinders", x = 97, y = 0, z = 27, f = 47, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_20", piece = "cipher_lab.steel_cylinder", x = 99, y = 0, z = 32, f = 61, scale = 1.07, solid = false }, -- l11gen
    { id = "l11_21", piece = "cipher_lab.steel_cylinders", x = 99, y = 0, z = 65, f = 127, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_22", piece = "interiors.locker", x = -67, y = 0, z = -179, f = 17, scale = 0.84 }, -- l11gen
    { id = "l11_23", piece = "cipher_lab.floor_clamp", x = -85, y = 0, z = -177, f = 360, scale = 0.93 }, -- l11gen
    { id = "l11_24", piece = "under.metal_box", x = -63, y = 0, z = 126, f = 303, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_25", piece = "under.metal_box", x = 67, y = 0, z = 133, f = 189, scale = 1.09 }, -- l11gen
    -- the lift car's frame (south), the girder lattice up the walls, ducts, lamps
    { id = "t_lift", piece = "cipher_lab.fan_frame", x = 0, y = 0, z = 146, f = 180, solid = false },
    { id = "t_girder_w", piece = "under.girder_tower", x = -100, y = 0, z = -120, f = 90, scale = 0.8, solid = false },
    { id = "t_girder_e", piece = "under.girder_tower", x = 100, y = 0, z = -120, f = 270, scale = 0.8, solid = false },
    { id = "t_rack_code", piece = "legends.relay_rack", x = -70, y = 0, z = 52, f = 0, scale = 0.9 },
    { id = "t_spools", piece = "outskirt.wagon_wheel", x = 80, y = 0, z = 40, f = 90, scale = 0.7, solid = false },
    { id = "t_cyl", piece = "cipher_lab.steel_cylinders", x = 90, y = 0, z = 100, f = 0 },
    { id = "t_aid", piece = "legends.trail_box", x = 82, y = 0, z = -150, f = 0 },
    { id = "t_duct", piece = "under.duct_corrugated", x = -90, y = 0, z = 100, f = 0, solid = false },
    { id = "t_lamp1", piece = "lights.red_light_bar", x = -60, y = 60, z = -198, f = 0, solid = false },
    { id = "t_lamp2", piece = "lights.wall_lamp_round", x = -108, y = 40, z = 60, f = 90, solid = false },
    { id = "t_lamp3", piece = "lights.wall_lamp_round", x = 108, y = 40, z = 60, f = 270, solid = false },
    { id = "t_stair", piece = "bk_under.door_frame", x = 0, y = 0, z = -198, f = 0, kit = { dw = 26, dh = 30, open = true } },
  },
  doors = {
    { id = "tower_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:i6_hall", entry = 3 } },
    { id = "to_roof", x = 0, y = 0, z = -194, r = 10, to = { room = "plus:i6_roof", entry = 1 } },
  },
}
