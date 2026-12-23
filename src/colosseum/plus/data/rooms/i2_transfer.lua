-- COLOSSEUM+ LEGENDS round 6 room "plus:i2_transfer": THE PHENAC WATERWORKS, room 5 of 5 - THE TRANSFER ROOM (chapter I2
-- "The Old Waterworks", COLOSSEUM_PLUS.md 3 / 9 #4). The old switch room behind the steam engine, where the Cipher cell
-- bolted its TRANSFER MACHINE onto the city's power mains (the pumps' power drained into it - why the fountains ran low).
-- ASSEMBLED BY REFERENCE: Phenac's sandstone walls, the Under's concrete floor, the Cipher lab's machines, generator,
-- fan frame, ducts and crates (by reference) for the machine; original: the layout. PEON SLUICE, the cell's foreman, makes
-- his stand here with a Shadow KOFFING and a Shadow MAGNEMITE (a double battle); beaten, he runs for the drains and the
-- machine dies. ILKA comes in to shut it down for good.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local LIVE = { flag = "i2.beat_sluice", is = false }
return {
  kind = "room",
  id = "plus:i2_transfer",
  base = "M1_houseA_1F",
  title = "TRANSFER ROOM",
  entries = { { 0, 0, 106, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -110, z0 = -120, x1 = 110, z1 = 120,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    walls = { { -110, 96, -86, 120, 10 }, { 86, 96, 110, 120, 10 }, -- sewer1: 24 -> 10 (the audit's c SOUTH)
      -- sewer1 (the audit: an empty plate - walk 0.98): Cipher's TRANSFORMER BED east of the walk, a CABLE TRENCH cover west
      { 4, -6, 40, 26, 8 }, { -44, -6, -15, 22, 8 }, { -56, 46, -30, 70, 8 } }, -- (a 19 u walk between the two beds)
    levels = { { -60, -120, 60, -72, 8 } },           -- the machine's dais
    ramps = { { -18, -72, 18, -52, 8, 0 } },          -- its steps (high end north)
    plates = { { -40, -118, 40, -84, 8.6 } },
    clear = { 0.03, 0.02, 0.04 },
    light = { amb = { 0.34, 0.32, 0.38 }, inf = { { 0.3, 0.85, 0.45, 0.5, 0.5, 0.56 } },
      pts = { { 0, 34, -96, 0.75, 0.35, 0.9 }, { 0, 34, 60, 0.6, 0.58, 0.52 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME },
      patches = { { x = 50, z = 20, r = 22, s = "grime", tint = { 110, 100, 90 } }, { x = -60, z = -30, r = 18, s = "grime", tint = { 110, 100, 90 } } },
      hall = {
        surfaces = { grime = GRIME },
        pilasters = { every = 54, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 48, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        -- the cables from the mains to the machine (dark runs on the floor)
        boxes = {
          { -106, 0, -60, -100, 1.2, 60, "grime", tint = { 40, 40, 46 } }, { 100, 0, -60, 106, 1.2, 60, "grime", tint = { 40, 40, 46 } },
          { -100, 0, -66, -56, 1.2, -60, "grime", tint = { 40, 40, 46 } }, { 56, 0, -66, 100, 1.2, -60, "grime", tint = { 40, 40, 46 } },
        },
        floor = { nosing = { s = "band", h = 2.4, d = 2.5 }, ao = { w = 16, a = 0.55 } },
        rim = { w = 100, s = "trim", face = "wall", tint = { 170, 160, 146 } },
        apron = { depth = 140, s = "floor", tint = { 120, 120, 126 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -68, 43, 11, 8, 219, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { 11, -68, 13, 12, 305, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 34, -84, 12, 8, 54, kind = "pebbles", c = { 36, 38, 44 }, a = 0.30 },
      { 33, 41, 11, 7, 24, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -35, 24, 14, 11, 185, kind = "blot", c = { 36, 38, 44 }, a = 0.36 },
      { 26, -93, 9, 6, 222, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { -16, -11, 12, 11, 318, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { 67, -3, 12, 8, 46, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { -88, -7, 13, 11, 298, kind = "pebbles", c = { 36, 38, 44 }, a = 0.41 },
      { -53, 26, 7, 6, 30, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { 64, 70, 15, 11, 16, kind = "blot", c = { 36, 38, 44 }, a = 0.32 },
      { -3, -97, 10, 6, 186, kind = "pebbles", c = { 36, 38, 44 }, a = 0.36 },
      { 72, 87, 8, 5, 253, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { 14, 55, 11, 10, 342, kind = "blot", c = { 36, 38, 44 }, a = 0.41 } },
    pools = { { -108, 4, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 108, 4, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, -96, 34, c = { 0.75, 0.35, 0.90 }, a = 0.22 }, { 0, 60, 34, c = { 0.60, 0.58, 0.52 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -110, z0 = -120, x1 = 110, z1 = 120, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 30, -104, 26, c = { 0.75, 0.3, 1.0 }, a = 0.4, pulse = 3, when = LIVE },   -- the machine drawing power
      { -40, 20, -100, 10, c = { 0.75, 0.3, 1.0 }, a = 0.35, pulse = 4, when = LIVE },
      { 40, 20, -100, 10, c = { 0.75, 0.3, 1.0 }, a = 0.35, pulse = 4, when = LIVE },
      { 0, 30, -104, 14, c = { 0.4, 0.6, 0.9 }, a = 0.2, when = { flag = "i2.beat_sluice" } },
    },
    mist = { { 0, -96, 40, y = 10, c = { 0.6, 0.5, 0.75 }, a = 0.12, when = LIVE } },
  },
  obstacles = {
    { id = "machine_sign", kind = "sign", x = 70, y = 0, z = -64, f = 0, look = "i2.machine_look", piece = "signage.wall_terminal", scale = 2.0 },
  },
  npcs = {
    { id = "i2_sluice", char = 30, x = 0, y = 8, z = -78, f = 0, talk = "i2.talk_sluice", name = "i2.sluice_name", when = LIVE },
    { id = "i2_ilka_end", char = 118, x = -40, y = 0, z = -30, f = 90, talk = "i2.talk_ilka_end", name = "i2.ilka_name",
      when = { all = { { flag = "i2.beat_sluice" }, { flag = "i2.done", is = false } } } },
  },
  triggers = { { id = "i2_transfer_in", x = 0, y = 0, z = 80, w = 60, d = 24, script = "i2.transfer" } },
  props = {
    { id = "l11_1", piece = "under.barrel", x = -79, y = 0, z = -20, f = 353, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.metal_box", x = -83, y = 0, z = -28, f = 290, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "interiors.crate_stack_small", x = -19, y = 0, z = 33, f = 97, scale = 0.83 }, -- l11gen
    { id = "l11_4", piece = "cipher_lab.floor_clamp", x = -9, y = 0, z = 40, f = 322, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "cipher_lab.steel_cylinders", x = -91, y = 0, z = -82, f = 26, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.steel_cylinder", x = -85, y = 0, z = -76, f = 263, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.steel_cylinders", x = -98, y = 0, z = -45, f = 193, scale = 1.10, solid = false }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.floor_clamp", x = -84, y = 0, z = -46, f = 8, scale = 0.86 }, -- l11gen
    { id = "l11_9", piece = "under.barrel", x = -101, y = 0, z = -34, f = 130, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_10", piece = "cipher_lab.steel_cylinder", x = -85, y = 0, z = -43, f = 204, scale = 0.90, solid = false }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinders", x = -99, y = 0, z = 28, f = 326, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_12", piece = "cipher_lab.metal_crate", x = -82, y = 0, z = 21, f = 86, scale = 0.75 }, -- l11gen
    { id = "l11_13", piece = "under.crate_stack", x = 90, y = 0, z = -5, f = 228, scale = 0.60 }, -- l11gen
    { id = "l11_14", piece = "cipher_lab.metal_crate", x = 66, y = 0, z = 2, f = 186, scale = 0.84 }, -- l11gen
    { id = "l11_15", piece = "cipher_lab.metal_crates", x = 92, y = 0, z = 33, f = 220, scale = 0.60 }, -- l11gen
    { id = "l11_16", piece = "under.metal_box", x = -76, y = 0, z = 101, f = 125, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_17", piece = "cipher_lab.floor_clamp", x = 67, y = 0, z = 100, f = 137, scale = 1.03 }, -- l11gen
    -- THE TRANSFER MACHINE on its dais (the Cipher lab's machines by reference)
    { id = "s1_transformer", piece = "crawler.cable", x = 24, y = 8, z = 10, f = 0, scale = 0.9 },
    { id = "s1_tf_crates", piece = "cipher_lab.metal_crates", x = 34, y = 8, z = 20, f = 0, scale = 0.6 },
    { id = "s1_tf_box", piece = "cipher_lab.generator", x = -31, y = 8, z = 8, f = 90, scale = 0.7 },
    { id = "s1_rack", piece = "legends.relay_rack", x = -43, y = 8, z = 58, f = 90, scale = 0.8 },
    { id = "m_core", piece = "cipher_lab.generator", x = 0, y = 8, z = -108, f = 0, scale = 1.4 },
    { id = "m_left", piece = "cipher_lab.machine_pipes", x = -40, y = 8, z = -106, f = 0 },
    { id = "m_right", piece = "cipher_lab.machine_pipes", x = 40, y = 8, z = -106, f = 0 },
    { id = "m_fan", piece = "cipher_lab.fan_frame", x = 0, y = 40, z = -118, f = 0, solid = false },
    { id = "m_duct", piece = "cipher_lab.duct_block", x = -80, y = 0, z = -104, f = 0 },
    { id = "m_clamp1", piece = "cipher_lab.floor_clamp", x = -30, y = 8, z = -80, f = 0, solid = false },
    { id = "m_clamp2", piece = "cipher_lab.floor_clamp", x = 30, y = 8, z = -80, f = 0, solid = false },
    { id = "m_crates", piece = "cipher_lab.metal_crates", x = 84, y = 0, z = -100, f = 0 },
    { id = "m_cyl", piece = "cipher_lab.steel_cylinders", x = -88, y = 0, z = 40, f = 90 },
    { id = "m_vent", piece = "cipher_lab.floor_vent", x = 60, y = 0, z = 40, f = 0, solid = false },
    { id = "lamp_w", piece = "lights.wall_lamp_round", x = -108, y = 36, z = 0, f = 90, solid = false },
    { id = "lamp_e", piece = "lights.wall_lamp_round", x = 108, y = 36, z = 0, f = 270, solid = false },
    { id = "screen", piece = "signage.screen_green", x = 70, y = 20, z = -118, f = 0, solid = false },
  },
  doors = {
    { id = "to_oldpump", x = 0, y = 0, z = 142, r = 10, to = { room = "plus:i2_oldpump", entry = 2 } },
  },
}
