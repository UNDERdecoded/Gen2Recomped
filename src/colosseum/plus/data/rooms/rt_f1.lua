-- COLOSSEUM+ room "plus:rt_f1" (RT1, user 2026-12-30: "newly modeled radio tower it's rooms with spiral staircases 3-4 floors"):
-- ORRE RADIO on R8 THE TOWER ROAD, floor 1 of 4 - ORRE RADIO: LOBBY. A round drum: the corners are walled off in steps. The way up is the
-- iron spiral stair (east), the way down the stair well (west). Original layout; surfaces by reference, machines from radio1.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
return {
  kind = "room",
  id = "plus:rt_f1",
  base = "M1_houseA_1F",
  title = "ORRE RADIO: LOBBY",
  -- 1 = in from the porch; 2 = back down the stair from above
  entries = { { 0, 0, 122, 180 }, { 64, 0, 30, 0 } },
  ground = {
    seatProps = true,
    drawn = "own", -- (one original model is the floor and the wall: fossil1.radio_hall; user 2026-12-31: indoors match the outside)
    kind = "hall", x0 = -168, z0 = -168, x1 = 168, z1 = 164,
    wallH = 14,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 44 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {},
    blocks = { { -168, -168, 168, -160 }, { -168, -160, 168, -152 }, { -168, -152, -24, -144 }, { 24, -152, 168, -144 }, { -168, -144, -54, -136 }, { 54, -144, 168, -136 }, { -168, -136, -72, -128 }, { 72, -136, 168, -128 }, { -168, -128, -85, -120 }, { 85, -128, 168, -120 }, { -168, -120, -96, -112 }, { 96, -120, 168, -112 }, { -168, -112, -105, -104 }, { 105, -112, 168, -104 }, { -168, -104, -113, -96 }, { 113, -104, 168, -96 }, { -168, -96, -120, -88 }, { 120, -96, 168, -88 }, { -168, -88, -126, -80 }, { 126, -88, 168, -80 }, { -168, -80, -131, -72 }, { 131, -80, 168, -72 }, { -168, -72, -136, -64 }, { 136, -72, 168, -64 }, { -168, -64, -140, -56 }, { 140, -64, 168, -56 }, { -168, -56, -143, -48 }, { 143, -56, 168, -48 }, { -168, -48, -146, -40 }, { 146, -48, 168, -40 }, { -168, -40, -148, -32 }, { 148, -40, 168, -32 }, { -168, -32, -150, -24 }, { 150, -32, 168, -24 }, { -168, -24, -152, -16 }, { 152, -24, 168, -16 }, { -168, -16, -153, -8 }, { 153, -16, 168, -8 }, { -168, -8, -153, 0 }, { 153, -8, 168, 0 }, { -168, 0, -153, 8 }, { 153, 0, 168, 8 }, { -168, 8, -153, 16 }, { 153, 8, 168, 16 }, { -168, 16, -152, 24 }, { 152, 16, 168, 24 }, { -168, 24, -150, 32 }, { 150, 24, 168, 32 }, { -168, 32, -148, 40 }, { 148, 32, 168, 40 }, { -168, 40, -146, 48 }, { 146, 40, 168, 48 }, { -168, 48, -143, 56 }, { 143, 48, 168, 56 }, { -168, 56, -140, 64 }, { 140, 56, 168, 64 }, { -168, 64, -136, 72 }, { 136, 64, 168, 72 }, { -168, 72, -131, 80 }, { 131, 72, 168, 80 }, { -168, 80, -126, 88 }, { 126, 80, 168, 88 }, { -168, 88, -120, 96 }, { 120, 88, 168, 96 }, { -168, 96, -113, 104 }, { 113, 96, 168, 104 }, { -168, 104, -105, 112 }, { 105, 104, 168, 112 }, { -168, 112, -96, 120 }, { 96, 112, 168, 120 }, { -168, 120, -85, 128 }, { 85, 120, 168, 128 }, { -168, 128, -72, 136 }, { 72, 128, 168, 136 }, { -168, 136, -54, 144 }, { 54, 136, 168, 144 }, { -168, 144, -24, 152 }, { 24, 144, 168, 152 }, { -168, 152, -17, 160 }, { 17, 152, 168, 160 }, { -168, 160, -17, 168 }, { 17, 160, 168, 168 } },
    clear = { 0.04, 0.04, 0.05 },
    light = { amb = { 0.50, 0.48, 0.46 }, inf = { { 0.3, 0.85, 0.45, 0.58, 0.55, 0.52 } },
      pts = { { 0, 60, 40, 1.0, 0.85, 0.6 }, { 0, 60, -80, 1.0, 0.75, 0.5 } } },
  },
  look = {
    cam = { dist = 150, pitch = 0.72 },
    dust = { rate = 6, x0 = -120, z0 = -120, x1 = 120, z1 = 120, h = 30, c = { 1.0, 0.92, 0.78 }, a = 0.30, wind = 1 },
    pools = { { 0, 40, 30, c = { 1.0, 0.82, 0.5 }, a = 0.3 }, { 0, -80, 30, c = { 1.0, 0.7, 0.4 }, a = 0.3 } },
  },
  npcs = {
    { id = "rt_clerk", char = 26, x = 0, y = 0, z = -84, f = 0, talk = "rt1.talk_clerk", across = 32, name = "rt1.clerk_name" },
    { id = "rt_guard", char = 30, x = 34, y = 0, z = 26, f = 180, trainer = "rt1.guard", sight = 60, name = "rt1.guard_name" },
    { id = "rt_fan", char = 49, x = -84, y = 0, z = 40, f = 90, talk = "rt1.line_fan", name = "rt1.fan_name" },
  },
  triggers = {
  },
  props = {
    { id = "rt_hall", piece = "fossil1.radio_hall_door", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "rt_stair", piece = "radio1.spiral_stair", x = 64, y = 0, z = -44, f = 0 },
    { id = "lb_desk", piece = "interiors.reception_desk", x = 0, y = 0, z = -66, f = 0, scale = 1 },
    { id = "lb_rack1", piece = "radio1.tape_rack", x = -34, y = 0, z = -112, f = 0, scale = 1 },
    { id = "lb_rack2", piece = "radio1.tape_rack", x = 34, y = 0, z = -112, f = 0, scale = 1 },
    { id = "lb_booth1", piece = "interiors.diner_booth", x = -104, y = 0, z = 10, f = 90, scale = 1 },
    { id = "lb_booth2", piece = "interiors.diner_booth", x = -104, y = 0, z = 64, f = 90, scale = 1 },
    { id = "lb_plant1", piece = "phenac.palm_planter", x = -110, y = 0, z = 104, f = 0, scale = 0.9 },
    { id = "lb_plant2", piece = "phenac.palm_planter", x = 110, y = 0, z = 104, f = 0, scale = 0.9 },
    { id = "lb_bench", piece = "original2.stone_bench", x = 104, y = 0, z = 60, f = 270, scale = 1 },
    { id = "lb_poster1", piece = "signage.poster", x = -30, y = 34, z = -152, f = 0, scale = 1, solid = false },
    { id = "lb_poster2", piece = "signage.poster", x = 30, y = 34, z = -152, f = 0, scale = 1, solid = false },
    { id = "lb_lamp1", piece = "lights.lamp_stand", x = -46, y = 0, z = 104, f = 0, scale = 1 },
    { id = "lb_lamp2", piece = "lights.lamp_stand", x = 46, y = 0, z = 104, f = 0, scale = 1 },
    { id = "lb_crate", piece = "interiors.crate_stack_small", x = 110, y = 0, z = 14, f = 20, scale = 0.8 },
  },
  doors = {
    { id = "rt_out", x = 0, y = 0, z = 188, r = 11, to = { room = "plus:road_r8", entry = 9 } },
    { id = "rt_up1", x = 64, y = 0, z = -3, r = 13, to = { room = "plus:rt_f2", entry = 1 } },
    { id = "rt_up1_r", x = 89, y = 0, z = -20, r = 13, to = { room = "plus:rt_f2", entry = 1 } },
    { id = "rt_up1_l", x = 42, y = 0, z = -16, r = 11, to = { room = "plus:rt_f2", entry = 1 } }, -- spiral1 (user: "can't go up the spiral stairs"): the steps wind round to the sides; only a spot in front counted
  },
  finds = {
    { id = "rt_f1_box", x = 112, z = 84, item = 21, n = 2 },
  },
}
