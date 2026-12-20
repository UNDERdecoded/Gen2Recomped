-- COLOSSEUM+ LEGENDS round 6 room "plus:i2_intake": THE PHENAC WATERWORKS, room 1 of 5 - THE INTAKE HALL (chapter I2
-- "The Old Waterworks", COLOSSEUM_PLUS.md 3 / 9 #4). Down the stair of the WATERWORKS GATEHOUSE on Phenac's south plaza
-- (overlays/M1_out_i2.lua). A NEW layout (hm/HmGround "hall"), ASSEMBLED BY REFERENCE in Phenac's own sandstone and
-- blue-glyph plaster (sub-textures of M1_out's atlas, as the gym-4 pump hall above it) - the city's oldest stonework,
-- darker, damp, stained by a century of water; the disc's pool water on the stagnant intake channel; the Under's pipe
-- runs and Cipher's lab machinery by reference. Original: the layout.
--   * the lobby (south): OLD MOSS, the night keeper (side quest SQ12 "Pump Codes"), ILKA at her desk while the pumps
--     are down; a CIPHER PEON watching the way to the pumps;
--   * PUMP ONE's motor (east, before its machine housing): stalled - an ELECTRIC-type POKeMON jolts it back to life (the
--     TYPE PUZZLE kit's `generator`; the ORRE RANGERS' loan POKeMON otherwise);
--   * the stagnant INTAKE CHANNEL across the middle (the pumps draw from it; it blocks Wes);
--   * the north GALLERY up the west stair: the SLUICE GATE lifts once pump one runs -> the service stair down to the
--     tunnels (plus:i2_tunnels).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local ASKED = { flag = "i2.asked" }
return {
  kind = "room",
  id = "plus:i2_intake",
  base = "M1_houseA_1F",
  title = "WATERWORKS INTAKE",
  -- 1 = down the gatehouse stair from Phenac; 2 = back up the service stair from the tunnels (on the gallery)
  entries = { { 0, 0, 164, 180 }, { 0, 16, -128, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -140, z0 = -180, x1 = 140, z1 = 180,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    walls = {
      { 96, -40, 140, 50, 12 },                          -- PUMP ONE's machine bed (east): the pump on it
      { -140, 150, -116, 180, 24 }, { 116, 150, 140, 180, 24 }, -- the lobby's planter corners
    },
    levels = { { -140, -180, 140, -110, 16 } },          -- the north GALLERY
    ramps = { { -140, -110, -104, -70, 16, 0 } },        -- its stair in the west corner (high end north)
    plates = { { -26, 118, 26, 160, 0.6 } },             -- the lobby's tiled floor by ILKA's desk
    clear = { 0.04, 0.045, 0.05 },
    light = { amb = { 0.36, 0.38, 0.42 }, inf = { { 0.3, 0.85, 0.45, 0.62, 0.6, 0.54 } },
      pts = { { 0, 40, 130, 0.75, 0.62, 0.4 }, { 110, 34, 80, 0.4, 0.6, 0.8 }, { 0, 50, -150, 0.5, 0.6, 0.75 } } },
    polish = {
      faces = false,
      surfaces = { wet = FLOOR, grime = GRIME },
      patches = {
        { x = -70, z = 40, r = 26, s = "wet", tint = { 110, 122, 136 } }, { x = 60, z = 60, r = 22, s = "wet", tint = { 110, 122, 136 } },
        { x = -110, z = -60, r = 20, s = "grime", tint = { 120, 110, 96 } }, { x = 80, z = 120, r = 16, s = "grime", tint = { 120, 110, 96 } },
        { x = 30, z = -90, r = 18, s = "wet", tint = { 120, 130, 144 } },
      },
      hall = {
        surfaces = { grime = GRIME },
        pilasters = { every = 56, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 58, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        floor = {
          inlays = { { -22, 122, 22, 158, s = "band", tint = { 200, 208, 220 }, tile = 26, frame = { w = 2.5, h = 0.8, s = "trim" } } },
          grates = { { -100, 100, -80, 112, s = "trim", tint = { 150, 150, 156 } }, { 70, 132, 90, 144, s = "trim", tint = { 150, 150, 156 } } },
          nosing = { s = "band", h = 2.4, d = 2.5 },
          ao = { w = 16, a = 0.5 },
        },
        -- the INTAKE CHANNEL's stone curbs (the water is the tide below), a footbridge plank by the east end
        boxes = {
          { -96, 0, -66, 44, 4.5, -60, "trim" }, { -96, 0, 6, 44, 4.5, 12, "trim" },
          { -102, 0, -66, -96, 4.5, 12, "trim" }, { 44, 0, -66, 50, 4.5, 12, "trim" },
          { -96, 4.5, -65.4, 44, 5.1, -60.6, "band" }, { -96, 4.5, 6.6, 44, 5.1, 11.4, "band" },
          { -96, -0.2, -60, 44, 0.2, 6, "grime", tint = { 70, 76, 80 } },
        },
        rim = { w = 110, s = "trim", face = "wall", tint = { 190, 182, 166 } },
        apron = { depth = 160, s = "floor", tint = { 200, 190, 174 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 118, 158, 8, 6, 336, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { -23, 141, 10, 6, 71, kind = "oil", c = { 24, 22, 22 }, a = 0.32 },
      { 57, 68, 12, 8, 120, kind = "oil", c = { 24, 22, 22 }, a = 0.30 },
      { 69, -22, 16, 13, 171, kind = "blot", c = { 46, 58, 60 }, a = 0.39 },
      { 20, 140, 14, 12, 33, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { 35, 92, 12, 9, 95, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -36, -26, 8, 5, 103, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { 19, -89, 9, 7, 219, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { -86, 147, 9, 7, 136, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 53, 71, 8, 6, 256, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { 48, 1, 8, 5, 116, kind = "blot", c = { 46, 58, 60 }, a = 0.35 },
      { 91, -111, 14, 11, 359, kind = "pebbles", c = { 46, 58, 60 }, a = 0.38 },
      { -44, 133, 8, 5, 101, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { -39, 89, 12, 12, 53, kind = "pebbles", c = { 46, 58, 60 }, a = 0.34 },
      { 98, -37, 11, 7, 17, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -115, 86, 13, 13, 26, kind = "blot", c = { 46, 58, 60 }, a = 0.40 },
      { -59, -40, 7, 6, 264, kind = "blot", c = { 46, 58, 60 }, a = 0.28 },
      { 40, 35, 13, 13, 19, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { -97, -102, 13, 9, 310, kind = "pebbles", c = { 46, 58, 60 }, a = 0.41 },
      { 29, -9, 15, 11, 179, kind = "pebbles", c = { 46, 58, 60 }, a = 0.35 },
      { 32, -47, 11, 11, 224, kind = "blot", c = { 46, 58, 60 }, a = 0.42 },
      { 37, -61, 14, 10, 146, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { -29, 135, 13, 9, 94, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { 71, -122, 15, 15, 221, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { 78, -81, 15, 15, 239, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { -42, 77, 8, 7, 316, kind = "blot", c = { 46, 58, 60 }, a = 0.28 },
      { -62, -11, 7, 6, 236, kind = "blot", c = { 46, 58, 60 }, a = 0.40 },
      { -53, 6, 7, 5, 70, kind = "blot", c = { 46, 58, 60 }, a = 0.32 } },
    pools = { { -60, 144, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 60, 144, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -40, -174, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, -174, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 100, -174, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, 130, 34, c = { 0.75, 0.62, 0.40 }, a = 0.22 }, { 110, 80, 34, c = { 0.40, 0.60, 0.80 }, a = 0.22 }, { 0, -150, 34, c = { 0.50, 0.60, 0.75 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -140, z0 = -180, x1 = 140, z1 = 180, h = 26, c = { 0.85, 0.95, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    mist = { { -30, -30, 50, y = 3, c = { 0.62, 0.7, 0.72 }, a = 0.12 }, { 116, 100, 30, y = 4, c = { 0.7, 0.75, 0.8 }, a = 0.1, when = { flag = "i2.pump1" } } },
    glows = {
      { 118, 24, 80, 10, c = { 0.95, 0.35, 0.2 }, a = 0.45, pulse = 1.5, when = { flag = "i2.pump1", is = false } }, -- the dead motor's warning lamp
      { 118, 24, 80, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = { flag = "i2.pump1" } },                               -- running
      { 0, 44, -176, 16, c = { 0.6, 0.85, 1.0 }, a = 0.35 },
    },
  },
  obstacles = {
    -- the stagnant INTAKE CHANNEL (the disc's water by reference; it blocks Wes)
    { id = "channel", kind = "tide", x = -26, y = 0, z = -27, x0 = -96, z0 = -60, x1 = 44, z1 = 6, levels = { 1.6 }, level = 1,
      wade = { { -102, -66, 50, 12, above = 0 } } },
    -- PUMP ONE: the stalled motor (TYPE PUZZLE: ELECTRIC; the loan POKeMON otherwise)
    { id = "pump1", kind = "type", thing = "generator", x = 112, y = 0, z = 70, f = 270, flag = "i2.pump1",
      look = "i2.pump1_look", hint = "i2.pump1_hint", solvedLine = "i2.pump1_solved", doneLook = "i2.pump1_done", when = ASKED },
    -- the gallery's SLUICE GATE: lifts once pump one runs
    { id = "sluice_gate", kind = "gate", x = 0, y = 16, z = -158, w = 44, d = 8, look = "i2.gate_look", when = { flag = "i2.pump1" } },
    { id = "intake_sign", kind = "sign", x = -48, y = 0, z = 150, f = 0, look = "i2.intake_sign", piece = "original3.village_sign" },
  },
  -- the motor wears the Cipher lab's generator unit (by reference) - the kit's primitive is the fallback
  legendSkins = { { id = "pump1", piece = "cipher_lab.generator", scale = 0.9 } },
  npcs = {
    { id = "i2_ilka_desk", char = 118, x = -30, y = 0, z = 122, f = 0, talk = "i2.talk_ilka", name = "i2.ilka_name",
      when = { all = { ASKED, { flag = "i2.pump2", is = false } } } },
    { id = "sq12_moss", char = 11, x = -112, y = 0, z = 96, f = 90, talk = "sq12.talk_moss", name = "sq12.moss_name", when = ASKED },
    { id = "i2_peon1", char = 30, x = 60, y = 0, z = 116, f = 270, trainer = "i2.peon1", sight = 50, name = "i2.peon_name" },
  },
  triggers = {
    { id = "sq12_plate1", x = 124, y = 0, z = -60, w = 24, d = 20, script = "sq12.plate1", when = { flag = "sq12.asked" } },
  },
  props = {
    { id = "l11_1", piece = "pyrite.barrel_lying", x = -87, y = 16, z = -140, f = 77, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.floor_clamp", x = -97, y = 16, z = -137, f = 9, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = 58, y = 16, z = -134, f = 40, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_4", piece = "pyrite.barrel_lying", x = -43, y = 0, z = -85, f = 42, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_5", piece = "pyrite.barrel", x = -91, y = 0, z = 39, f = 256, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_6", piece = "pyrite.pipe_bend", x = -95, y = 0, z = 30, f = 317, scale = 0.80 }, -- l11gen
    { id = "l11_7", piece = "pyrite.barrel_lying", x = -39, y = 0, z = 59, f = 30, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.floor_clamp", x = -39, y = 0, z = 70, f = 36, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "under.metal_box", x = -5, y = 0, z = 60, f = 174, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_10", piece = "pyrite.crates_low", x = 11, y = 0, z = 77, f = 54, scale = 0.80 }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinder", x = 55, y = 0, z = 47, f = 65, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_12", piece = "cipher_lab.steel_cylinder", x = -67, y = 0, z = 109, f = 285, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_13", piece = "pyrite.barrel", x = -63, y = 0, z = 113, f = 259, scale = 0.80, solid = false }, -- l11gen
    -- pump one's machine housing (east): the Cipher lab's machine, pipes and cylinders on the housing, the Under's ducts
    { id = "pump1_tank", piece = "pyrite.water_tank", x = 118, y = 12, z = -16, f = 270, scale = 0.32 },
    { id = "pump1_machine", piece = "cipher_lab.machine_pipes", x = 120, y = 12, z = 30, f = 270, solid = false },
    { id = "pump1_pipes", piece = "cipher_lab.pipe_post_a", x = 100, y = 0, z = 48, f = 270, solid = false },
    { id = "pump1_cyl", piece = "cipher_lab.steel_cylinders", x = 128, y = 0, z = -100, f = 270 },
    { id = "pipe_e", piece = "pyrite.pipe_l", x = 132, y = 46, z = -20, f = 270, solid = false, scale = 2.5 },
    { id = "pipe_w1", piece = "pyrite.pipe_u", x = -134, y = 30, z = 20, f = 90, solid = false, scale = 2.5 },
    { id = "pipe_w2", piece = "under.pipe_elbow", x = -132, y = 0, z = -40, f = 90, solid = false },
    { id = "pipe_n", piece = "pyrite.pipe_bend", x = -60, y = 52, z = -176, f = 0, solid = false, scale = 2.5 },
    { id = "pipe_n2", piece = "pyrite.pipe_bend", x = 60, y = 52, z = -176, f = 0, solid = false, scale = 2.5 },
    -- the lobby: ILKA's work desk, crates of spares, the city's planters and lamps
    { id = "desk", piece = "interiors.desk", x = -30, y = 0, z = 108, f = 0 },
    { id = "spares", piece = "interiors.crate_stack_small", x = 92, y = 0, z = 160, f = 0 },
    { id = "barrels", piece = "pyrite.barrel_group", x = -96, y = 0, z = 160, f = 0, solid = false },
    { id = "palm_w", piece = "phenac.planter_round", x = -128, y = 24, z = 166, f = 0, scale = 0.6 },
    { id = "palm_e", piece = "phenac.planter_round", x = 128, y = 24, z = 166, f = 0, scale = 0.6 },
    { id = "lamp_w", piece = "lights.glass_lamp", x = -60, y = 0, z = 140, f = 0, solid = false },
    { id = "lamp_e", piece = "lights.glass_lamp", x = 60, y = 0, z = 140, f = 0, solid = false },
    { id = "sconce_n1", piece = "lights.wall_sconce", x = -40, y = 46, z = -178, f = 0, solid = false },
    { id = "sconce_n2", piece = "lights.wall_sconce", x = 40, y = 46, z = -178, f = 0, solid = false },
    { id = "tube_gal", piece = "lights.tube_light", x = 100, y = 50, z = -178, f = 0, solid = false },
    -- the gallery: the sluice gate's frame, the service stair's door down (the Phenac kit's door frame)
    { id = "gal_door", piece = "bk_phenac.door_frame", x = 0, y = 16, z = -178, f = 0, solid = false },
    { id = "gal_crates", piece = "pyrite.crate_stack_a", x = -110, y = 16, z = -164, f = 0 },
  },
  doors = {
    { id = "to_phenac", x = 0, y = 0, z = 202, r = 10, to = { room = "M1_out", entry = 1, building = "i2_gate", at = { 61.8, 303, 330 } } }, -- legends r8: the gatehouse moved (M1_out_i2.lua)
    { id = "to_tunnels", x = 0, y = 16, z = -172, r = 10, to = { room = "plus:i2_tunnels", entry = 1 }, when = { flag = "i2.pump1" } },
  },
}
