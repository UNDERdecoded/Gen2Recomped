-- COLOSSEUM+ LEGENDS round 29 room "plus:bt_arena": THE ORRE BATTLE HALL's ARENA (quests/bt.lua; COLOSSEUM_PLUS.md 19.42k). The host walks
-- challengers in from the lobby (a warp); the run plays out here (the REFEREE calls each battle) and ends back in the lobby. A
-- hall with its corners stepped round round a raised SAND COURT, stands down both sides, the scoreboard over the north wall.
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local GOLD = { 220, 186, 90 }
return {
  kind = "room",
  id = "plus:bt_arena",
  base = "M1_houseA_1F",
  title = "BATTLE HALL ARENA",
  -- 1 = the challenger's mark (from the lobby with the host)
  entries = { { 0, 0, 60, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -140, z0 = -130, x1 = 140, z1 = 130,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    levels = {
      { -44, -80, 44, 20, 12 },                                                                  -- the SAND COURT (the bouts' POKeMON fight on it)
      { -140, -100, -104, 100, 10 }, { -140, -100, -122, 100, 20 }, { 104, -100, 140, 100, 10 }, { 122, -100, 140, 100, 20 }, -- the stands
    },
    light = { amb = { 0.46, 0.43, 0.42 }, pts = { { 0, 70, -30, 1.0, 0.92, 0.75 }, { -100, 40, 0, 0.6, 0.58, 0.62 }, { 100, 40, 0, 0.6, 0.58, 0.62 } } },
    polish = {
      faces = false,
      hall = {
        surfaces = { sand = SAND, carpet = CARPET },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        ledges = { { y = 66, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 16, a = 0.5 },
          inlays = {
            { -60, -96, 60, -80, s = "sand", tint = { 232, 206, 160 } }, { -60, 20, 60, 36, s = "sand", tint = { 232, 206, 160 } },
            { -60, -80, -44, 20, s = "sand", tint = { 232, 206, 160 } }, { 44, -80, 60, 20, s = "sand", tint = { 232, 206, 160 } },
            { -48, -84, 48, -81, s = "plate", tint = GOLD }, { -48, 21, 48, 24, s = "plate", tint = GOLD },
            { -10, 40, 10, 76, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2, h = 0.8, s = "band" } }, -- the challenger's mark
            { -12, 76, 12, 126, s = "carpet", tint = { 200, 90, 90 } } },
          grates = { { -100, -110, -60, -106, s = "band", tint = { 150, 160, 176 } }, { 60, -110, 100, -106, s = "band", tint = { 150, 160, 176 } } } },
        rim = { w = 110, s = "band", face = "wall", tint = { 200, 188, 160 } },
        apron = { depth = 140, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = {
    dust = { rate = 4, x0 = -140, z0 = -130, x1 = 140, z1 = 130, h = 30, c = { 1.0, 0.95, 0.8 }, a = 0.25, wind = 1 },
    glows = { { -16, 15, -30, 34, c = { 1.0, 0.95, 0.8 }, a = 0.22 }, { 16, 15, -30, 34, c = { 1.0, 0.95, 0.8 }, a = 0.22 }, { 0, 60, -126, 18, c = { 0.45, 1.0, 0.6 }, a = 0.3, pulse = 2 } },
  },
  npcs = {
    { id = "bt_ref", char = 26, x = 62, y = 0, z = 44, f = 270, talk = "bt.talk_ref", name = "bt.ref_name" },
    { id = "bt_fan_w", char = 16, x = -116, y = 10, z = -30, f = 90, talk = "bt.talk_fan", name = "bt.fan_name" },
    { id = "bt_fan_e", char = 48, x = 116, y = 10, z = 20, f = 270, talk = "bt.talk_fan", name = "bt.fan_name" },
  },
  props = {
    { id = "bt_scoreboard", piece = "signage.screen_green", x = 0, y = 54, z = -128, f = 0, solid = false, scale = 1.6 },
    { id = "bt_emblem_a", piece = "original2.gym_emblem", x = 0, y = 78, z = -128, f = 0, solid = false },
    { id = "bt_ring_post_1", piece = "lights.lamp_stand", x = -40, y = 12, z = -76, f = 0 },
    { id = "bt_ring_post_2", piece = "lights.lamp_stand", x = 40, y = 12, z = -76, f = 0 },
    { id = "bt_ring_post_3", piece = "lights.lamp_stand", x = -40, y = 12, z = 16, f = 0 },
    { id = "bt_ring_post_4", piece = "lights.lamp_stand", x = 40, y = 12, z = 16, f = 0 },
    { id = "bt_tower_1", piece = "lights.street_lamp", x = -70, y = 0, z = -96, f = 0, scale = 1.3 },
    { id = "bt_tower_2", piece = "lights.street_lamp", x = 70, y = 0, z = -96, f = 0, scale = 1.3 },
    { id = "bt_tower_3", piece = "lights.street_lamp", x = -70, y = 0, z = 36, f = 0, scale = 1.3 },
    { id = "bt_tower_4", piece = "lights.street_lamp", x = 70, y = 0, z = 36, f = 0, scale = 1.3 },
    { id = "bt_bench_w1", piece = "original2.stone_bench", x = -113, y = 10, z = -60, f = 90 },
    { id = "bt_bench_w2", piece = "original2.stone_bench", x = -113, y = 10, z = 40, f = 90 },
    { id = "bt_bench_e1", piece = "original2.stone_bench", x = 113, y = 10, z = -60, f = 270 },
    { id = "bt_bench_e2", piece = "original2.stone_bench", x = 113, y = 10, z = 60, f = 270 },
    { id = "bt_judges", piece = "furnish.mart_counter_white", x = -80, y = 0, z = -30, f = 90, scale = 0.8 },
    { id = "bt_cup", piece = "original.badge_plinth", x = 0, y = 12, z = -30, f = 0 },
  },
  doors = {
    { id = "to_lobby", x = 0, y = 0, z = 152, r = 10, to = { room = "plus:bt_lobby", entry = 2 } },
  },
}