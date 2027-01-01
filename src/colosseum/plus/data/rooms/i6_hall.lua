-- COLOSSEUM+ LEGENDS round 10 room "plus:i6_hall": THE RELAY STATION, room 2 of 5 - THE SIGNALS HALL (chapter I6 "Signal
-- at the Mesa", COLOSSEUM_PLUS.md 9 #9). The station's ground floor: rows of signals racks, live screens, the operator's
-- desk. ASSEMBLED BY REFERENCE: the Cipher lab's own white panels and circuit walls (D1_labo_B1, as I3's deep lab), the
-- disc's lab terminals with live screens (D1_garage_1F set 3, plus/dischunt/DiscSets), generator / ducts / crates; the
-- signals racks are original (legends.relay_rack). The game's interior rule (16.4a): the camera-side wall a low cut, the
-- doorway and porch running into the dark.
--   * OPERATOR ROWE at the console (a trainer); the first CODE RACK (SQ34) by the west racks;
--   * north-west: the STAIR DOWN to the cable vault (plus:i6_vault); north-east: the MAST LIFT, dead until the vault's
--     junctions are thrown (then the door into plus:i6_tower).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local POWER = { flag = "i6.power" }
return {
  kind = "room",
  id = "plus:i6_hall",
  base = "M2_houseA_1F",
  title = "SIGNALS HALL",
  -- 1 = in from the yard (south doorway); 2 = up the stair from the vault (north-west); 3 = out of the mast lift (north-east)
  entries = { { 0, 0, 120, 180 }, { -110, 0, -112, 0 }, { 110, 0, -112, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -150, x1 = 150, z1 = 150,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    openWalls = true, -- im1 (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles"): im1.signals_hall is the four walls: the outside's patched plates, beams and shuttered windows
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -150, -20, -120, 60, 14 },   -- the west rack row's plinth
      { 120, -20, 150, 60, 14 },     -- the east rack row's plinth
      { -40, -100, 40, -84, 12 },    -- the operator's console
    },
    plates = { { -30, -150, 30, -104, 0.6 } },
    clear = { 0.04, 0.05, 0.07 },
    light = { amb = { 0.48, 0.52, 0.58 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.64, 0.7 } },
      pts = { { 0, 50, -90, 0.6, 0.9, 0.7 }, { -110, 50, 20, 0.8, 0.88, 1.0 }, { 110, 50, 20, 0.8, 0.88, 1.0 } } },
    polish = {
      doorways = { { x = 110, z = -150, f = 0, kind = "door", w = 21, h = 25, depth = 3, s = "trim", s2 = "plate" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = false,
      hall = {
        floor = {
          grates = { { -100, 100, -60, 112, s = "band", tint = { 160, 170, 180 } }, { 60, 100, 100, 112, s = "band", tint = { 160, 170, 180 } } },
          inlays = { { -30, -146, 30, -106, s = "plate", tint = { 190, 196, 206 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.5 },
        },
        apron = { depth = 140, s = "floor", tint = { 150, 156, 166 } },
      },
    },
  },
  look = {
    cam = { dist = 215, pitch = 0.70 }, -- im1: the walls are in the picture
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -77, 32, 8, 6, 332, kind = "pebbles", c = { 36, 38, 44 }, a = 0.32 },
      { -5, 95, 17, 15, 226, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { -3, 35, 11, 10, 346, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { -129, -65, 11, 7, 284, kind = "blot", c = { 36, 38, 44 }, a = 0.36 },
      { -74, 93, 14, 14, 292, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 117, 125, 17, 11, 231, kind = "blot", c = { 36, 38, 44 }, a = 0.36 },
      { -25, -52, 8, 6, 243, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { 114, 45, 8, 6, 105, kind = "pebbles", c = { 36, 38, 44 }, a = 0.38 },
      { 78, -47, 17, 17, 309, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { 94, 94, 17, 10, 185, kind = "blot", c = { 36, 38, 44 }, a = 0.36 },
      { 109, 86, 9, 9, 354, kind = "blot", c = { 36, 38, 44 }, a = 0.28 },
      { -39, -9, 9, 8, 194, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { 25, 36, 11, 7, 69, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { -20, -125, 13, 11, 340, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { 113, 14, 17, 13, 180, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { -11, 123, 16, 12, 336, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { -8, 75, 15, 11, 94, kind = "pebbles", c = { 36, 38, 44 }, a = 0.29 },
      { -8, 63, 17, 15, 334, kind = "blot", c = { 36, 38, 44 }, a = 0.32 },
      { -76, -39, 16, 15, 308, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { 124, -53, 15, 12, 45, kind = "pebbles", c = { 36, 38, 44 }, a = 0.32 },
      { 55, 95, 15, 15, 144, kind = "pebbles", c = { 36, 38, 44 }, a = 0.29 },
      { 40, -23, 13, 9, 320, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { 121, -90, 16, 11, 335, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { 80, -17, 9, 8, 296, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { -84, 29, 16, 14, 331, kind = "blot", c = { 36, 38, 44 }, a = 0.32 } },
    pools = { { -148, -76, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 148, -76, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, -90, 34, c = { 0.60, 0.90, 0.70 }, a = 0.22 }, { -110, 20, 34, c = { 0.80, 0.88, 1.00 }, a = 0.22 }, { 110, 20, 34, c = { 0.80, 0.88, 1.00 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -150, x1 = 150, z1 = 150, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 24, -96, 10, c = { 0.4, 1.0, 0.7 }, a = 0.35, pulse = 2 },
      { 110, 30, -146, 8, c = { 1.0, 0.3, 0.2 }, a = 0.5, when = { flag = "i6.power", is = false } },   -- the dead lift's red lamp
      { 110, 30, -146, 8, c = { 0.4, 1.0, 0.5 }, a = 0.5, when = POWER },
    },
  },
  discSets = {
    { id = "i6_term_w", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -140, f = 0, mode = "loop", clip = 1 },
    { id = "i6_term_e", room = "D1_garage_1F", set = 3, x = 40, y = 0, z = -140, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "hall_sign", kind = "sign", x = 60, y = 0, z = 130, f = 0, look = "i6.station_sign", piece = "labkit.sign_hall" }, -- cpmodel3: a steel HALL board, same spot
  },
  npcs = {
    { id = "i6_rowe", char = 25, x = 0, y = 0, z = -74, f = 0, trainer = "i6.rowe", sight = 50, name = "i6.rowe_name" },
  },
  triggers = {
    { id = "i6_hall_in", x = 0, y = 0, z = 126, w = 40, d = 14, script = "i6.hall" },
    { id = "i6_lift_dead", x = 110, y = 0, z = -126, w = 30, d = 12, script = "i6.lift_door", when = { flag = "i6.power", is = false } },
    { id = "sq34_rack1", x = -100, y = 0, z = 76, w = 20, d = 12, script = "sq34.c1", when = { flag = "i6.asked" } },
  },
  props = {
    { id = "im1_walls", piece = "im1.signals_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "l11_1", piece = "under.barrel", x = -60, y = 0, z = -94, f = 115, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.floor_clamp", x = -52, y = 0, z = -89, f = 207, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "cipher_lab.steel_cylinder", x = -92, y = 0, z = -48, f = 28, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_4", piece = "cipher_lab.floor_clamp", x = -98, y = 0, z = -55, f = 115, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "cipher_lab.steel_cylinder", x = 32, y = 0, z = -41, f = 191, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_6", piece = "under.metal_box", x = 26, y = 0, z = -36, f = 108, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "under.barrel", x = 94, y = 0, z = -50, f = 67, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.steel_cylinder", x = 90, y = 0, z = -43, f = 201, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "interiors.crate_stack_small", x = -93, y = 0, z = -5, f = 13, scale = 0.89 }, -- l11gen
    { id = "l11_10", piece = "cipher_lab.floor_clamp", x = -105, y = 0, z = -0, f = 73, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_11", piece = "under.barrel", x = -11, y = 0, z = -2, f = 309, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_12", piece = "interiors.crate_stack_small", x = -3, y = 0, z = -8, f = 294, scale = 0.80 }, -- l11gen
    { id = "l11_13", piece = "under.barrel", x = 81, y = 0, z = -6, f = 256, scale = 0.90, solid = false }, -- l11gen
    { id = "l11_14", piece = "cipher_lab.metal_crate", x = 95, y = 0, z = -1, f = 310, scale = 0.80 }, -- l11gen
    { id = "l11_15", piece = "cipher_lab.steel_cylinder", x = -96, y = 0, z = 39, f = 136, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_16", piece = "cipher_lab.floor_clamp", x = -104, y = 0, z = 39, f = 13, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_17", piece = "under.metal_box", x = -50, y = 0, z = 59, f = 217, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_18", piece = "under.metal_box", x = 1, y = 0, z = 47, f = 62, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = -8, y = 0, z = 45, f = 337, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_20", piece = "under.barrel", x = 48, y = 0, z = 55, f = 25, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_21", piece = "under.barrel", x = 49, y = 0, z = 46, f = 183, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_22", piece = "cipher_lab.floor_clamp", x = 101, y = 0, z = 44, f = 60, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_23", piece = "under.metal_box", x = 94, y = 0, z = 37, f = 335, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_24", piece = "under.metal_box", x = 57, y = 0, z = 88, f = 207, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_25", piece = "cipher_lab.duct_block", x = -129, y = 0, z = -44, f = 282, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_26", piece = "under.metal_box", x = -136, y = 0, z = -40, f = 212, scale = 1.00 }, -- l11gen
    { id = "l11_27", piece = "interiors.crate_stack_small", x = -129, y = 0, z = -31, f = 194, scale = 0.95 }, -- l11gen
    { id = "l11_28", piece = "interiors.locker", x = 131, y = 0, z = -75, f = 291, scale = 0.60 }, -- l11gen
    { id = "l11_29", piece = "under.metal_box", x = 135, y = 0, z = -61, f = 284, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_30", piece = "interiors.locker", x = 133, y = 0, z = 70, f = 246, scale = 0.60 }, -- l11gen
    { id = "l11_31", piece = "interiors.locker", x = -64, y = 0, z = -137, f = 340, scale = 0.60 }, -- l11gen
    { id = "l11_32", piece = "interiors.locker", x = 19, y = 0, z = -128, f = 160, scale = 0.60 }, -- l11gen
    { id = "l11_33", piece = "interiors.crate_stack_small", x = 5, y = 0, z = -118, f = 46, scale = 0.91 }, -- l11gen
    { id = "l11_34", piece = "cipher_lab.floor_clamp", x = 34, y = 0, z = -122, f = 113, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_35", piece = "under.barrel", x = 4, y = 0, z = -126, f = 137, scale = 1.08 }, -- l11gen
    { id = "l11_36", piece = "cipher_lab.duct_block", x = 55, y = 0, z = -128, f = 174, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_37", piece = "under.metal_box", x = 57, y = 0, z = -114, f = 4, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_38", piece = "cipher_lab.floor_vent", x = -118, y = 0, z = 121, f = 6, scale = 0.96 }, -- l11gen
    { id = "l11_39", piece = "under.metal_box", x = -71, y = 0, z = 121, f = 177, scale = 0.96 }, -- l11gen
    -- the rack rows (original signals racks) on their plinths, the operator's console, screens
    { id = "h_rack_w1", piece = "legends.relay_rack", x = -136, y = 14, z = -6, f = 90 }, { id = "h_rack_w2", piece = "legends.relay_rack", x = -136, y = 14, z = 22, f = 90 },
    { id = "h_rack_w3", piece = "legends.relay_rack", x = -136, y = 14, z = 50, f = 90 },
    { id = "h_rack_e1", piece = "legends.relay_rack", x = 136, y = 14, z = -6, f = 270 }, { id = "h_rack_e2", piece = "legends.relay_rack", x = 136, y = 14, z = 22, f = 270 },
    { id = "h_rack_e3", piece = "legends.relay_rack", x = 136, y = 14, z = 50, f = 270 },
    { id = "h_rack_code", piece = "legends.relay_rack", x = -100, y = 0, z = 92, f = 0, scale = 0.9 },   -- SQ34's first code rack
    { id = "h_console", piece = "cipher_lab.machine_pipes", x = 0, y = 0, z = -96, f = 0, scale = 0.8 },
    { id = "h_screen", piece = "signage.screen_green", x = 0, y = 26, z = -148, f = 0, solid = false },
    { id = "h_gen", piece = "cipher_lab.generator", x = -136, y = 0, z = -86, f = 90, scale = 0.7 }, -- (round 10 play: at -100,-130 it blocked the vault stair)
    { id = "h_crates", piece = "cipher_lab.metal_crates", x = 100, y = 0, z = 100, f = 0, scale = 0.7 },
    { id = "h_duct", piece = "cipher_lab.duct_block", x = -40, y = 60, z = -148, f = 0, solid = false },
    { id = "h_lamp_w", piece = "lights.wall_lamp_round", x = -148, y = 40, z = -80, f = 90, solid = false },
    { id = "h_lamp_e", piece = "lights.wall_lamp_round", x = 148, y = 40, z = -80, f = 270, solid = false },
    -- the stair down (north-west) and the mast lift (north-east): their frames
    { id = "h_stair", piece = "bk_under.door_frame", x = -110, y = 0, z = -148, f = 0, kit = { dw = 26, dh = 30, open = true } },
    -- polishB: (the fan grille h_lift that stood for the tower door: a framed doorway + door panel now)
    { id = "h_lift_sign", piece = "signage.neon_arrow", x = 132, y = 40, z = -146, f = 0, solid = false },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:i6_yard", entry = 2 } },
    { id = "to_vault", x = -110, y = 0, z = -140, r = 10, to = { room = "plus:i6_vault", entry = 1 } },
    { id = "to_tower", x = 110, y = 0, z = -140, r = 10, to = { room = "plus:i6_tower", entry = 1 }, when = POWER,
      look = { room = "D1_out", set = 2, x = 110, y = 0, z = -148.8, f = 0 }, stepIn = true, _bld = "polishB" }, -- polishB: Realgam's door panel opens, Wes walks in (polish/DoorStepB); _bld = shut while locked (hm/HmDoor)
  },
}
