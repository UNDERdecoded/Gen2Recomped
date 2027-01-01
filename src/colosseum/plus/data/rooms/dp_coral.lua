-- COLOSSEUM+ DEEP1 room "plus:dp_coral": THE PAINTED CAVE under the CORAL GARDENS - bright and shallow: the roof has fallen in, the sun stands in it in
-- pillars, every rock is alive. Three giant clams open and close by themselves (deep.clams). A pool of light in the west leads up to THE BREATHING
-- ROOM (plus:dp_air), a pocket of air under the roof. Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
return {
  kind = "room", id = "plus:dp_coral", base = "M1_houseA_1F", title = "THE PAINTED CAVE", underwater = true, underBack = false, underLook = "reef",
  entries = { { 0, 0, 172, 180 }, { -176, 24, -96, 90 } }, -- 1 = in from the CORAL GARDENS, 2 = back down from the BREATHING ROOM
  ground = { kind = "cave", seatProps = true, x0 = -320, z0 = -300, x1 = 320, z1 = 290, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.05, 0.16, 0.22 } },
  ocean = {
    amb = { 0.62, 0.78, 0.80 }, fog = { 420, 1800, 0.10, 0.34, 0.42 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 66, pts = { { 0, 240 }, { 0, 180 } } },
        { "poly", h = 0, pts = { { -210, 40 }, { -160, 130 }, { -80, 196 }, { 40, 210 }, { 150, 186 }, { 236, 120 }, { 262, 20 }, { 222, -80 }, { 130, -140 }, { 20, -150 }, { -60, -120 }, { -130, -60 } } },
        { "poly", h = 24, pts = { { -260, -40 }, { -266, -130 }, { -210, -190 }, { -120, -190 }, { -96, -130 }, { -130, -70 }, { -190, -16 } } },   -- the west terrace: the pool of light
        { "disc", 90, -196, 56, h = 0 }, { "disc", -214, 116, 40, h = 0 }, { "disc", 208, 200, 36, h = 0 },     -- four nooks
        { "path", h = 0, w = 40, pts = { { -170, 100 }, { -214, 116 } } }, { "path", h = 0, w = 40, pts = { { 180, 160 }, { 208, 200 } } },
        { "cut", 60, 10, 22 }, { "cut", 150, 60, 16 }, { "cut", -90, 90, 15 },
      },
      ramps = { { -158, -72, -100, -16, 24, 0, axis = "z" } },
      face = { h = 74, crown = 3, capDepth = 44, over = 2, amp = 15, scale = 28, low = 13, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 236, 214, 206 }, drips = 12, topDark = 0.25, seed = 231 },
      lowIn = { { -64, 168, 64, 290 }, { 18, -32, 102, 52 }, { 114, 24, 186, 96 }, { -125, 55, -55, 125 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 6, tex = ROCK, tint = { 240, 226, 214 } },
    },
    boulders = { { -180, 60, 12, 8 }, { 210, 70, 12, 9 }, { 110, 150, 10, 7 } },
    glows = { { -176, 28, -130, 16, c = { 0.75, 1.0, 1.0 }, pulse = 0.4 }, { 90, 6, -220, 8, c = { 1.0, 0.7, 0.8 } }, { 244, 6, 14, 7, c = { 1.0, 0.8, 0.5 } }, { -230, 6, 124, 8, c = { 0.6, 1.0, 0.8 } }, { 216, 6, 214, 8, c = { 0.9, 0.7, 1.0 } } },
    jellies = { { 60, -40, 80, 6, c = { 1.0, 0.75, 0.85 } }, { -30, 120, 70, 5, c = { 0.8, 0.95, 1.0 } }, { 180, 0, 80, 5, c = { 1.0, 0.85, 0.7 } } },
    shafts = { { -30, 60, 34, y0 = 0, y1 = 260 }, { 90, 100, 26, y0 = 0, y1 = 260 }, { 100, -40, 30, y0 = 0, y1 = 260 }, { 200, 20, 22, y0 = 0, y1 = 260 }, { 80, -196, 24, y0 = 0, y1 = 220 }, { -80, -20, 20, y0 = 0, y1 = 240 } },
  },
  look = { cam = { dist = 235, pitch = 0.98 } },
  deep = {
    clams = { { id = "c1", x = 84, z = 116, f = 0, item = 107, n = 1 }, { id = "c2", x = 236, z = 60, f = 300, item = 106, n = 2, phase = 1.6 }, { id = "c3", x = -224, z = 98, f = 60, item = 106, n = 1, scale = 0.85 } },
    shells = { { id = "c1", x = 236, z = 8 }, { id = "c2", x = 44, z = 58 } },
    grow = {
      { pieces = { U .. "coral_stag", U .. "coral_brain", U .. "coral_table", U .. "tube_sponge", U .. "anemone", U .. "sea_fan" }, n = 58, seed = 6, edge = { 0, 34 }, scale = { 0.6, 1.25 }, keep = 21 },
      { pieces = { "original.seaweed", U .. "kelp_short", U .. "sea_fan" }, n = 20, seed = 2, edge = { 0, 14 }, scale = { 0.6, 1.0 }, keep = 19 },
      { pieces = { U .. "shell_bed" }, n = 8, seed = 11, edge = { 20, 70 }, scale = { 0.8, 1.2 }, keep = 44 },
    },
  },
  doors = { { id = "coral_out", x = 0, y = 0, z = 238, r = 16, to = { room = "plus:sea_s1_deep", entry = 4 } } },
  obstacles = { { id = "coral_up", kind = "shaft", x = -186, y = 24, z = -130, r = 20, to = { room = "plus:dp_air", entry = 1 } } },
  npcs = { { id = "dp_tilda", char = 6, x = 150, y = 0, z = -60, f = 230, trainer = "dp1.swim1", sight = 60, name = "dp1.swim1_name" } },
  triggers = {
    { id = "coral_l1", x = -20, y = 0, z = -72, w = 60, d = 20, h = 30, script = "dp1.paint_whale", uxHint = "clue" }, { id = "coral_l2", x = 184, y = 0, z = -20, w = 40, d = 24, h = 30, script = "dp1.paint_school", uxHint = "clue" }, { id = "coral_l3", x = -136, y = 0, z = 102, w = 40, d = 24, h = 30, script = "dp1.paint_village", uxHint = "clue" },
    { id = "coral_marker", x = 10, y = 0, z = 130, w = 34, d = 34, h = 30, script = "dp1.mark_coral", when = { all = { { flag = "dp1.asked" }, { flag = "dp1.m_coral", is = false } } }, uxHint = "clue" } },
  zones = { { id = "coral_a", x = 20, y = 0, z = 30, w = 220, d = 160, h = 30, table = "dp1.coral", rate = 0.03 } },
  props = {
    { id = "coral_p1", piece = "deep1.painting_whale", x = -20, y = 0, z = -104, f = 0, keep = 70 }, { id = "coral_p2", piece = "deep1.painting_school", x = 200, y = 0, z = -50, f = 330, scale = 0.86, keep = 62 }, { id = "coral_p3", piece = "deep1.painting_village", x = -176, y = 0, z = 54, f = 40, scale = 0.8, keep = 58 },
    { id = "coral_arch", piece = U .. "reef_arch", x = 92, y = 0, z = -146, f = 0, scale = 0.9, solid = false, keep = 30 },
    { id = "coral_h1", piece = U .. "reef_head", x = 20, y = 0, z = -6, f = 0, scale = 0.9, solid = false }, { id = "coral_h2", piece = U .. "reef_head", x = 150, y = 0, z = 100, f = 120, scale = 0.7 }, { id = "coral_h3", piece = U .. "reef_head", x = -70, y = 0, z = -60, f = 220, scale = 0.6 },
    { id = "coral_mk", piece = "deep1.survey_marker", x = 10, y = 0, z = 130, f = 0, solid = false, when = { flag = "dp1.m_coral" } },
  },
  finds = { { id = "dp_ca", x = 208, z = 208, item = 111, n = 1, hidden = true }, { id = "dp_cb", x = -60, z = 150, item = 97, n = 1 }, { id = "dp_cc", x = 90, z = -206, item = 108, n = 2, hidden = true }, { id = "dp_cd", x = -236, y = 24, z = -90, item = 6, n = 5 } }, -- HEART SCALE, WATER STONE, STARDUST, NET BALL
}
