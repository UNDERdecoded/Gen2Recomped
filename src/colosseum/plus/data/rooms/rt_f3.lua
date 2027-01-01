-- COLOSSEUM+ room "plus:rt_f3" (RT1, user 2026-12-30: "newly modeled radio tower it's rooms with spiral staircases 3-4 floors"):
-- ORRE RADIO on R8 THE TOWER ROAD, floor 3 of 4 - ORRE RADIO: TRANSMITTER. A round drum: the corners are walled off in steps. The way up is the
-- iron spiral stair (east), the way down the stair well (west). Original layout; surfaces by reference, machines from radio1.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
return {
  kind = "room",
  id = "plus:rt_f3",
  base = "M1_houseA_1F",
  title = "ORRE RADIO: TRANSMITTER",
  -- 1 = up the stair from below; 2 = back down the stair from above
  entries = { { -64, 0, 30, 0 }, { 64, 0, 30, 0 } },
  ground = {
    seatProps = true,
    drawn = "own", -- (one original model is the floor and the wall: fossil1.radio_hall; user 2026-12-31: indoors match the outside)
    kind = "hall", x0 = -168, z0 = -168, x1 = 168, z1 = 164,
    wallH = 14,
    south = { h = 9, gaps = {}, porch = 0 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {},
    blocks = { { -168, -168, 168, -160 }, { -168, -160, 168, -152 }, { -168, -152, -24, -144 }, { 24, -152, 168, -144 }, { -168, -144, -54, -136 }, { 54, -144, 168, -136 }, { -168, -136, -72, -128 }, { 72, -136, 168, -128 }, { -168, -128, -85, -120 }, { 85, -128, 168, -120 }, { -168, -120, -96, -112 }, { 96, -120, 168, -112 }, { -168, -112, -105, -104 }, { 105, -112, 168, -104 }, { -168, -104, -113, -96 }, { 113, -104, 168, -96 }, { -168, -96, -120, -88 }, { 120, -96, 168, -88 }, { -168, -88, -126, -80 }, { 126, -88, 168, -80 }, { -168, -80, -131, -72 }, { 131, -80, 168, -72 }, { -168, -72, -136, -64 }, { 136, -72, 168, -64 }, { -168, -64, -140, -56 }, { 140, -64, 168, -56 }, { -168, -56, -143, -48 }, { 143, -56, 168, -48 }, { -168, -48, -146, -40 }, { 146, -48, 168, -40 }, { -168, -40, -148, -32 }, { 148, -40, 168, -32 }, { -168, -32, -150, -24 }, { 150, -32, 168, -24 }, { -168, -24, -152, -16 }, { 152, -24, 168, -16 }, { -168, -16, -153, -8 }, { 153, -16, 168, -8 }, { -168, -8, -153, 0 }, { 153, -8, 168, 0 }, { -168, 0, -153, 8 }, { 153, 0, 168, 8 }, { -168, 8, -153, 16 }, { 153, 8, 168, 16 }, { -168, 16, -152, 24 }, { 152, 16, 168, 24 }, { -168, 24, -150, 32 }, { 150, 24, 168, 32 }, { -168, 32, -148, 40 }, { 148, 32, 168, 40 }, { -168, 40, -146, 48 }, { 146, 40, 168, 48 }, { -168, 48, -143, 56 }, { 143, 48, 168, 56 }, { -168, 56, -140, 64 }, { 140, 56, 168, 64 }, { -168, 64, -136, 72 }, { 136, 64, 168, 72 }, { -168, 72, -131, 80 }, { 131, 72, 168, 80 }, { -168, 80, -126, 88 }, { 126, 80, 168, 88 }, { -168, 88, -120, 96 }, { 120, 88, 168, 96 }, { -168, 96, -113, 104 }, { 113, 96, 168, 104 }, { -168, 104, -105, 112 }, { 105, 104, 168, 112 }, { -168, 112, -96, 120 }, { 96, 112, 168, 120 }, { -168, 120, -85, 128 }, { 85, 120, 168, 128 }, { -168, 128, -72, 136 }, { 72, 128, 168, 136 }, { -168, 136, -54, 144 }, { 54, 136, 168, 144 }, { -168, 144, -24, 152 }, { 24, 144, 168, 152 }, { -168, 152, 168, 160 }, { -168, 160, 168, 168 } },
    clear = { 0.04, 0.04, 0.05 },
    light = { amb = { 0.50, 0.48, 0.46 }, inf = { { 0.3, 0.85, 0.45, 0.58, 0.55, 0.52 } },
      pts = { { 0, 50, -70, 0.55, 0.9, 1.0 }, { 0, 60, 60, 0.8, 0.82, 0.95 } } },
  },
  look = {
    cam = { dist = 150, pitch = 0.72 },
    dust = { rate = 6, x0 = -120, z0 = -120, x1 = 120, z1 = 120, h = 30, c = { 1.0, 0.92, 0.78 }, a = 0.30, wind = 1 },
    pools = { { 0, -70, 46, c = { 0.45, 0.9, 1.0 }, a = 0.4 }, { 0, 60, 30, c = { 0.8, 0.85, 1.0 }, a = 0.3 } },
    glows = { { 0, 34, -92, 26, c = { 1.0, 0.7, 0.3 }, a = 0.4, pulse = 3 }, { -92, 34, 40, 10, c = { 0.5, 1.0, 0.6 }, a = 0.3, pulse = 2 } },
  },
  npcs = {
    { id = "rt_tech1", char = 43, x = 0, y = 0, z = 22, f = 0, trainer = "rt1.tech1", sight = 60, name = "rt1.tech1_name" },
    { id = "rt_tech2", char = 29, x = 92, y = 0, z = 76, f = 270, trainer = "rt1.tech2", sight = 60, name = "rt1.tech2_name" },
    { id = "rt_eng", char = 55, x = -92, y = 0, z = 84, f = 90, talk = "rt1.talk_eng", name = "rt1.eng_name" },
  },
  triggers = {
  },
  props = {
    { id = "rt_hall", piece = "fossil1.radio_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "rt_well", piece = "radio1.stair_well", x = -64, y = 0, z = -44, f = 0 },
    { id = "rt_stair", piece = "radio1.spiral_stair", x = 64, y = 0, z = -44, f = 0 },
    { id = "tx_main", piece = "radio1.transmitter", x = 0, y = 0, z = -92, f = 0, scale = 1.15 },
    { id = "tx_r1", piece = "radio1.tape_rack", x = -116, y = 0, z = 20, f = 90, scale = 1 },
    { id = "tx_r2", piece = "radio1.tape_rack", x = -116, y = 0, z = 48, f = 90, scale = 1 },
    { id = "tx_r3", piece = "radio1.tape_rack", x = 116, y = 0, z = 20, f = 270, scale = 1 },
    { id = "tx_gen", piece = "cipher_lab.generator", x = 112, y = 0, z = 104, f = 270, scale = 0.7 },
    { id = "tx_cyl", piece = "cipher_lab.steel_cylinders", x = -112, y = 0, z = 106, f = 0, scale = 0.8 },
    { id = "tx_bench", piece = "original3.workbench", x = -84, y = 0, z = 112, f = 0, scale = 1 },
    { id = "tx_crate", piece = "cipher_lab.metal_crates", x = 108, y = 0, z = 50, f = 270, scale = 0.6 },
    { id = "tx_duct", piece = "cipher_lab.duct_block", x = 60, y = 0, z = -118, f = 0, scale = 0.8, solid = false },
    { id = "tx_lamp1", piece = "lights.red_light_bar", x = -34, y = 56, z = -152, f = 0, scale = 1, solid = false },
    { id = "tx_lamp2", piece = "lights.red_light_bar", x = 34, y = 56, z = -152, f = 0, scale = 1, solid = false },
  },
  doors = {
    { id = "rt_down3", x = -64, y = 0, z = -3, r = 13, to = { room = "plus:rt_f2", entry = 2 } },
    { id = "rt_down3_r", x = -39, y = 0, z = -20, r = 13, to = { room = "plus:rt_f2", entry = 2 } },
    { id = "rt_down3_l", x = -86, y = 0, z = -16, r = 11, to = { room = "plus:rt_f2", entry = 2 } }, -- spiral1 (user: "can't go up the spiral stairs"): the steps wind round to the sides; only a spot in front counted
    { id = "rt_up3", x = 64, y = 0, z = -3, r = 13, to = { room = "plus:rt_f4", entry = 1 } },
    { id = "rt_up3_r", x = 89, y = 0, z = -20, r = 13, to = { room = "plus:rt_f4", entry = 1 } },
    { id = "rt_up3_l", x = 42, y = 0, z = -16, r = 11, to = { room = "plus:rt_f4", entry = 1 } }, -- spiral1 (user: "can't go up the spiral stairs"): the steps wind round to the sides; only a spot in front counted
  },
  finds = {
    { id = "rt_f3_box", x = 0, z = 112, item = 25, n = 1 },
  },
}
