-- COLOSSEUM+ LEGENDS round 10 room "plus:i6_roof": THE RELAY STATION, room 5 of 5 - THE ROOF (chapter I6 "Signal at the
-- Mesa", COLOSSEUM_PLUS.md 9 #9 "4 rooms + roof"). The mast's top deck in open sky: the relay dishes, the mast's last
-- lattice, the coded TRANSMITTER (the supply line's schedule goes out from it every hour), the desert far below.
-- ASSEMBLED BY REFERENCE: the Under subway's steel plates for the deck, the Cipher lab's bands for the low parapet, the
-- Under's girder tower, the Cipher lab's ducts / generator; original: the dishes and racks (make_library_models_l10.py),
-- the layout. Like the Highmesa Overlook the deck's lip is LOW (wallH 8) and the land shows 220 u below it
-- (ground.polish.hall.boxes), so it reads as a roof in the sky, not a pit.
--   * SIGNALS OFFICER SABLE in front of the transmitter (Shadow ELEKID sh65; a 3.7 re-issue holder);
--   * the TRANSMITTER (east of the mast): pull its crystal -> i6.cut; SABLE turns informant (SQ36);
--   * the junction box with the last RELAY FUSE (SQ37).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }   -- (the Cipher lab's deck plate; the subway plate read as a circuit board)
local WALL = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 30 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local LIVE = { flag = "i6.cut", is = false }
return {
  kind = "room",
  id = "plus:i6_roof",
  base = "M1_houseA_1F",
  title = "RELAY STATION ROOF",
  entries = { { 0, 0, 128, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -160, z0 = -200, x1 = 160, z1 = 170,
    wallH = 8,                                                     -- a low parapet: the sky and the desert show
    blocks = { { -160, -200, 160, -192 }, { -160, -200, -152, 170 }, { 152, -200, 160, 170 } }, -- (the low parapet never lets Wes over)
    dress = { floor = FLOOR, wall = WALL, trim = WALL, plate = FLOOR },
    polish = { edge = { h = 4, s = "wall", cap = "trim", face = "wall", drop = 8, faceTint = { 120, 124, 132 }, clear = { 0 }, apron = { s = "floor", tint = { 130, 134, 140 }, hold = 0.5 } },
      faces = false,
      surfaces = { sand = SAND },
      -- the DESERT 220 u below the roof (the mesa's foot), so the deck ends in a drop to the land
      hall = { surfaces = { sand = SAND }, boxes = { { -1800, -226, -1700, 1800, -220, 900, "sand", tint = { 200, 172, 136 } } } } },
    clear = { 0.62, 0.7, 0.84 },
    light = { amb = { 0.62, 0.62, 0.64 }, inf = { { 0.35, 0.85, 0.4, 1.0, 0.94, 0.84 } },
      pts = { { 70, 20, -120, 0.75, 0.35, 0.95 } } },
  },
  fx = { haze = { 0.9, 0.86, 0.8, 0.05 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 91, 78, 14, 10, 151, kind = "cracks", c = { 40, 40, 44 }, a = 0.21 },
      { 65, 103, 20, 13, 42, kind = "cracks", c = { 40, 40, 44 }, a = 0.29 },
      { -58, 124, 12, 10, 239, kind = "cracks", c = { 40, 40, 44 }, a = 0.29 },
      { -134, -23, 11, 9, 148, kind = "blot", c = { 40, 40, 44 }, a = 0.51 },
      { -123, -170, 26, 25, 204, kind = "blot", c = { 40, 40, 44 }, a = 0.59 },
      { 2, 136, 15, 13, 337, kind = "pebbles", c = { 40, 40, 44 }, a = 0.63 },
      { 32, 70, 12, 9, 295, kind = "pebbles", c = { 40, 40, 44 }, a = 0.54 },
      { 78, -136, 13, 10, 166, kind = "blot", c = { 40, 40, 44 }, a = 0.48 },
      { -24, -89, 14, 12, 226, kind = "pebbles", c = { 40, 40, 44 }, a = 0.65 },
      { -13, 9, 16, 13, 3, kind = "blot", c = { 40, 40, 44 }, a = 0.54 },
      { -52, -86, 23, 17, 169, kind = "blot", c = { 40, 40, 44 }, a = 0.49 },
      { 34, -48, 21, 14, 35, kind = "blot", c = { 40, 40, 44 }, a = 0.50 },
      { -37, 102, 14, 10, 214, kind = "blot", c = { 40, 40, 44 }, a = 0.68 },
      { 63, 65, 10, 7, 261, kind = "pebbles", c = { 40, 40, 44 }, a = 0.59 },
      { 124, 103, 27, 16, 166, kind = "blot", c = { 40, 40, 44 }, a = 0.67 },
      { 67, -125, 11, 10, 36, kind = "pebbles", c = { 40, 40, 44 }, a = 0.45 },
      { -31, 26, 16, 16, 61, kind = "blot", c = { 40, 40, 44 }, a = 0.54 },
      { -99, 7, 11, 9, 249, kind = "pebbles", c = { 40, 40, 44 }, a = 0.57 },
      { 38, -16, 12, 11, 315, kind = "blot", c = { 40, 40, 44 }, a = 0.70 },
      { -29, -111, 26, 21, 161, kind = "blot", c = { 40, 40, 44 }, a = 0.58 },
      { 133, 59, 11, 10, 87, kind = "blot", c = { 40, 40, 44 }, a = 0.50 },
      { -32, 6, 21, 19, 183, kind = "cracks", c = { 40, 40, 44 }, a = 0.24 },
      { 4, -179, 15, 13, 160, kind = "pebbles", c = { 40, 40, 44 }, a = 0.61 },
      { -127, -129, 8, 6, 32, kind = "pebbles", c = { 40, 40, 44 }, a = 0.64 },
      { 4, -127, 12, 8, 346, kind = "pebbles", c = { 40, 40, 44 }, a = 0.52 },
      { 12, -110, 29, 26, 308, kind = "blot", c = { 40, 40, 44 }, a = 0.50 },
      { -125, -169, 23, 22, 177, kind = "blot", c = { 40, 40, 44 }, a = 0.54 },
      { 7, -84, 22, 20, 38, kind = "blot", c = { 40, 40, 44 }, a = 0.48 } },
    pools = { { 100, 124, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -100, -16, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 70, -120, 34, c = { 0.75, 0.35, 0.95 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    birds = { { 3, -80, 90, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { -49, 34, 120, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -160, z0 = -200, x1 = 160, z1 = 170, h = 34, c = { 1, 0.95, 0.85 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    glows = {
      { 70, 20, -124, 16, c = { 0.75, 0.3, 1.0 }, a = 0.5, pulse = 3, when = LIVE },     -- the transmitter's crystal
      { -60, 120, -160, 10, c = { 1.0, 0.25, 0.2 }, a = 0.6, pulse = 2, when = LIVE },  -- the mast's warning lamp
    },
    mist = { { 0, -300, 200, c = { 0.92, 0.86, 0.76 }, a = 0.12 } },
    grade = { 0.98, 0.96, 0.98, 0.04, vignette = 0.2 },
  },
  obstacles = {
    { id = "roof_sign", kind = "sign", x = -40, y = 0, z = 140, f = 0, look = "i6.station_sign", piece = "labkit.sign_tower" }, -- cpmodel3: the steel TOWER board, same spot
  },
  npcs = {
    { id = "i6_sable", char = 113, x = 30, y = 0, z = -80, f = 0, talk = "i6.talk_sable", name = "i6.sable_name", when = { flag = "i6.cut", is = false } },
  },
  triggers = {
    -- SABLE sees Wes come up
    { id = "i6_sable_stop", x = 0, y = 0, z = -40, w = 300, d = 12, script = "i6.talk_sable", when = { all = { { flag = "i6.asked" }, { flag = "i6.beat_sable", is = false } } } },
    { id = "i6_tx", x = 70, y = 0, z = -106, w = 26, d = 12, script = "i6.transmitter", when = { flag = "i6.asked" } },
    { id = "sq37_box", x = -120, y = 0, z = -40, w = 16, d = 14, script = "sq37.f3", when = { flag = "i6.asked" } },
  },
  props = {
    { id = "l11_1", piece = "cipher_lab.steel_cylinder", x = -25, y = 0, z = -4, f = 356, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.barrel", x = -30, y = 0, z = -10, f = 68, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "cipher_lab.steel_cylinder", x = 11, y = 0, z = 1, f = 225, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.barrel", x = 5, y = 0, z = 6, f = 298, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "cipher_lab.floor_clamp", x = 75, y = 0, z = -5, f = 66, scale = 0.87 }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.metal_crate", x = 80, y = 0, z = 9, f = 323, scale = 0.80 }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.metal_crate", x = -39, y = 0, z = 56, f = 147, scale = 0.77 }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.steel_cylinder", x = -32, y = 0, z = 46, f = 194, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "under.crate_stack", x = -89, y = 0, z = 102, f = 179, scale = 0.80 }, -- l11gen
    { id = "l11_10", piece = "under.barrel", x = -75, y = 0, z = 93, f = 357, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_11", piece = "under.metal_box", x = 56, y = 0, z = 107, f = 1, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_12", piece = "under.metal_box", x = 46, y = 0, z = 107, f = 74, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_13", piece = "cipher_lab.steel_cylinders", x = -144, y = 0, z = 16, f = 4, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_14", piece = "cipher_lab.duct_block", x = 139, y = 0, z = -116, f = 43, scale = 0.85 }, -- l11gen
    { id = "l11_15", piece = "under.barrel", x = 140, y = 0, z = -106, f = 330, scale = 0.83, solid = false }, -- l11gen
    -- the mast's top lattice, the dishes, the transmitter (original racks round the Cipher lab's generator)
    { id = "r_mast", piece = "under.girder_tower", x = -60, y = 0, z = -160, f = 0, scale = 1.2, solid = false },
    { id = "r_dish1", piece = "legends.relay_dish", x = -120, y = 0, z = -120, f = 30, scale = 1.3 },
    { id = "r_dish2", piece = "legends.relay_dish", x = 120, y = 0, z = 40, f = 330, scale = 1.1 },
    { id = "r_dish3", piece = "legends.relay_dish", x = -120, y = 0, z = 80, f = 10, scale = 0.9 },
    { id = "r_tx_core", piece = "cipher_lab.generator", x = 70, y = 0, z = -130, f = 0, scale = 0.9 },
    { id = "r_tx_l", piece = "legends.relay_rack", x = 46, y = 0, z = -132, f = 0 },
    { id = "r_tx_r", piece = "legends.relay_rack", x = 94, y = 0, z = -132, f = 0 },
    { id = "r_box", piece = "cipher_lab.duct_block", x = -136, y = 0, z = -40, f = 90, scale = 0.7 },
    { id = "r_cyl", piece = "cipher_lab.steel_cylinders", x = 130, y = 0, z = -150, f = 0 },
    { id = "r_vent", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 40, f = 0, solid = false },
    { id = "r_lamp1", piece = "lights.street_lamp", x = 100, y = 0, z = 120, f = 0 },
    { id = "r_lamp2", piece = "lights.street_lamp", x = -100, y = 0, z = -20, f = 0 },
    { id = "r_hatch_b", piece = "crawler.hatch", x = 0, y = 0, z = 164, f = 0, solid = false }, -- polishB: the stair hatch down into the mast tower (roof_out was a bare spot on the deck)
  },
  doors = {
    { id = "roof_out", x = 0, y = 0, z = 158, r = 10, to = { room = "plus:i6_tower", entry = 2 } },
  },
  finds = {
    { id = "i6_find_roof", x = 140, z = -180, item = 96, n = 1, hidden = true },   -- THUNDERSTONE by the parapet (hidden)
  },
}
