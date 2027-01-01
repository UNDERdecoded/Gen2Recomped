-- COLOSSEUM+ room "plus:rt_f2" (RT1, user 2026-12-30: "newly modeled radio tower it's rooms with spiral staircases 3-4 floors"):
-- ORRE RADIO on R8 THE TOWER ROAD, floor 2 of 4 - ORRE RADIO: STUDIO. A round drum: the corners are walled off in steps. The way up is the
-- iron spiral stair (east), the way down the stair well (west). Original layout; surfaces by reference, machines from radio1.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
return {
  kind = "room",
  id = "plus:rt_f2",
  base = "M1_houseA_1F",
  title = "ORRE RADIO: STUDIO",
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
      pts = { { 0, 60, 50, 1.0, 0.7, 0.55 }, { 0, 60, -80, 0.7, 0.85, 1.0 } } },
  },
  look = {
    cam = { dist = 150, pitch = 0.72 },
    dust = { rate = 6, x0 = -120, z0 = -120, x1 = 120, z1 = 120, h = 30, c = { 1.0, 0.92, 0.78 }, a = 0.30, wind = 1 },
    pools = { { 0, 40, 30, c = { 1.0, 0.6, 0.45 }, a = 0.3 }, { 0, -84, 30, c = { 0.6, 0.85, 1.0 }, a = 0.3 } },
    glows = { { 0, 62, -124, 10, c = { 1.0, 0.25, 0.2 }, a = 0.5, pulse = 2 } },
  },
  npcs = {
    { id = "rt_dj", char = 25, x = 0, y = 0, z = -96, f = 0, talk = "rt1.talk_dj", across = 52, name = "rt1.dj_name" },
    { id = "rt_roadie", char = 119, x = -30, y = 0, z = 44, f = 90, trainer = "rt1.roadie", sight = 60, name = "rt1.roadie_name" },
    { id = "rt_singer", char = 118, x = 96, y = 0, z = 60, f = 270, trainer = "rt1.singer", sight = 50, name = "rt1.singer_name" },
  },
  triggers = {
  },
  props = {
    { id = "rt_hall", piece = "fossil1.radio_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "rt_well", piece = "radio1.stair_well", x = -64, y = 0, z = -44, f = 0 },
    { id = "rt_stair", piece = "radio1.spiral_stair", x = 64, y = 0, z = -44, f = 0 },
    { id = "st_desk", piece = "radio1.radio_desk", x = 0, y = 0, z = -72, f = 180, scale = 1 },
    { id = "st_r1", piece = "radio1.tape_rack", x = -30, y = 0, z = -116, f = 0, scale = 1 },
    { id = "st_r2", piece = "radio1.tape_rack", x = 0, y = 0, z = -118, f = 0, scale = 1 },
    { id = "st_r3", piece = "radio1.tape_rack", x = 30, y = 0, z = -116, f = 0, scale = 1 },
    { id = "st_couch", piece = "interiors.diner_booth", x = -104, y = 0, z = 50, f = 90, scale = 1 },
    { id = "st_amp1", piece = "outskirt.drum_green", x = 108, y = 0, z = 16, f = 0, scale = 0.6, solid = false },
    { id = "st_rug", piece = "interiors.table_stools", x = -70, y = 0, z = 84, f = 0, scale = 1 },
    { id = "st_shelf", piece = "interiors.dish_shelf", x = 108, y = 0, z = 96, f = 270, scale = 1 },
    { id = "st_poster1", piece = "signage.poster", x = -44, y = 34, z = -152, f = 0, scale = 1, solid = false },
    { id = "st_poster2", piece = "signage.poster", x = 44, y = 34, z = -152, f = 0, scale = 1, solid = false },
    { id = "st_lamp", piece = "lights.lamp_stand", x = -112, y = 0, z = 100, f = 0, scale = 1 },
    { id = "st_crates", piece = "interiors.crate_stack_small", x = 112, y = 0, z = 40, f = 10, scale = 0.8 },
  },
  doors = {
    { id = "rt_down2", x = -64, y = 0, z = -3, r = 13, to = { room = "plus:rt_f1", entry = 2 } },
    { id = "rt_down2_r", x = -39, y = 0, z = -20, r = 13, to = { room = "plus:rt_f1", entry = 2 } },
    { id = "rt_down2_l", x = -86, y = 0, z = -16, r = 11, to = { room = "plus:rt_f1", entry = 2 } }, -- spiral1 (user: "can't go up the spiral stairs"): the steps wind round to the sides; only a spot in front counted
    { id = "rt_up2", x = 64, y = 0, z = -3, r = 13, to = { room = "plus:rt_f3", entry = 1 } },
    { id = "rt_up2_r", x = 89, y = 0, z = -20, r = 13, to = { room = "plus:rt_f3", entry = 1 } },
    { id = "rt_up2_l", x = 42, y = 0, z = -16, r = 11, to = { room = "plus:rt_f3", entry = 1 } }, -- spiral1 (user: "can't go up the spiral stairs"): the steps wind round to the sides; only a spot in front counted
  },
  finds = {
    { id = "rt_f2_tape", x = -112, z = 84, item = 65, n = 1, hidden = true },
  },
}
