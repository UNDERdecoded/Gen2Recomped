-- COLOSSEUM+ DEEP1 room "plus:dp_rav2": THE LONG SPLIT's floor - the deepest place Wes can reach on the open bed. The light gives out (ocean.dark: the lead
-- decides how far he sees), a great skeleton lies across the middle, hot chimneys breathe along the south wall: one lifts him onto a shelf no swimmer
-- finds, a cool stream lets him down again. THE OLD SHADE, a MANTINE as wide as a house, circles behind the bones (one-off, quests/dp1 `shade`).
-- A whirlpool in the west wall hides a short cut to the LAMPLESS CAVE (plus:dp_glow). Original layout, surfaces by reference.
local U, O3 = "reef1.", "original3."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 34 } -- gravel
return {
  kind = "room", id = "plus:dp_rav2", base = "M1_houseA_1F", title = "THE LONG SPLIT: THE FLOOR", underwater = true, underBack = false, underLook = "deep",
  entries = { { 0, 0, -270, 0 }, { -230, 0, 60, 90 } }, -- 1 = down from the basin, 2 = by the short cut from the LAMPLESS CAVE
  ground = { kind = "cave", seatProps = true, x0 = -330, z0 = -370, x1 = 330, z1 = 330, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.0, 0.02, 0.05 } },
  ocean = {
    amb = { 0.24, 0.36, 0.50 }, fog = { 220, 1050, 0.01, 0.05, 0.11 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 62, pts = { { 0, -320 }, { 0, -250 }, { -20, -180 } } }, { "disc", 0, -262, 52, h = 0 },
        { "poly", h = 0, pts = { { -210, -190 }, { -120, -214 }, { 0, -200 }, { 120, -216 }, { 220, -180 }, { 270, -90 }, { 250, 20 }, { 276, 110 }, { 210, 190 }, { 90, 214 }, { -30, 190 }, { -140, 210 }, { -230, 160 }, { -214, 60 }, { -250, -40 }, { -240, -130 } } },
        { "path", h = 0, w = 56, pts = { { -210, 60 }, { -300, 60 } } },
        { "poly", h = 44, pts = { { 180, 150 }, { 214, 60 }, { 286, 60 }, { 304, 130 }, { 280, 214 }, { 196, 232 } } },                                                       -- the shelf over the chimneys
        { "cut", -110, -120, 24 }, { "cut", 130, -130, 22 }, { "cut", -150, 110, 20 }, { "cut", 70, 130, 18 }, { "cut", 200, -70, 16 }, { "cut", -30, 120, 12 },
        { "disc", -250, 214, 30, h = 0 }, { "path", h = 0, w = 46, pts = { { -250, 214 }, { -180, 150 } } }, { "disc", 60, 236, 34, h = 0 },
      },
      ramps = {},
      face = { h = 104, crown = 3, capDepth = 44, over = 2, amp = 18, scale = 34, low = 16, lowCrown = 44, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 104, 142, 168 }, drips = 24, topDark = 0.35, seed = 223 },
      lowIn = { { -154, -164, -66, -76 }, { 88, -172, 172, -88 }, { -190, 70, -110, 150 }, { 32, 92, 108, 168 }, { 164, -106, 236, -34 }, { -62, 88, 2, 152 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 7, tex = ROCK, tint = { 150, 190, 206 } },
    },
    dark = { radius = { none = 62, water = 96, light = 104, radiant = 120, irid = 136 }, strength = 0.8 },
    boulders = { { -190, -90, 16, 11 }, { 230, -120, 14, 10 }, { 20, 176, 11, 8 }, { -200, 130, 13, 9 }, { 262, 150, 10, 7, y = 44 } },
    glows = {
      { -40, 6, -300, 8, c = { 0.35, 0.7, 1.0 } }, { 40, 6, -300, 8, c = { 0.35, 0.7, 1.0 } }, { -120, 6, -86, 10, c = { 0.35, 0.95, 1.0 } }, { 138, 6, -98, 10, c = { 0.9, 0.55, 0.95 } }, { 0, 20, -20, 12, c = { 0.55, 0.85, 1.0 }, pulse = 0.5 },
      { 168, 10, 96, 12, c = { 1.0, 0.5, 0.22 }, pulse = 1.4 }, { 128, 10, 176, 11, c = { 1.0, 0.45, 0.2 }, pulse = 1.1 }, { -20, 10, 160, 10, c = { 1.0, 0.5, 0.25 }, pulse = 1.7 }, { 252, 52, 90, 9, c = { 0.4, 1.0, 0.85 } }, { 246, 52, 200, 9, c = { 0.95, 0.6, 0.85 } },
      { -262, 6, 40, 9, c = { 0.4, 1.0, 0.8 } }, { -262, 6, 84, 9, c = { 0.4, 1.0, 0.8 } }, { -250, 6, 232, 9, c = { 0.5, 0.85, 1.0 } }, { 66, 6, 252, 8, c = { 0.85, 0.6, 1.0 } }, { 230, 6, -10, 9, c = { 0.35, 0.95, 0.95 } },
    },
    jellies = { { -80, 20, 110, 8, c = { 0.4, 0.75, 1.0 } }, { 120, -40, 100, 8, c = { 0.8, 0.55, 1.0 } }, { -170, -40, 80, 6 }, { 30, 90, 70, 6, c = { 0.4, 1.0, 0.85 } } },
  },
  look = { cam = { dist = 265, pitch = 0.98 } },
  legendShow = { species = 226, x = 40, y = 10, z = -150, f = 20, h = 58, bob = 6, when = { all = { { flag = "dp1.shade", is = false }, { flag = "dp1.shade_rest", is = false } } } }, -- THE OLD SHADE (the disc's MANTINE by reference)
  deep = {
    shells = { { id = "f1", x = -252, z = 220 } },
    chests = { { id = "shelf", x = 262, y = 44, z = 178, f = 270, item = 305, n = 1 } }, -- TM17 PROTECT on the hidden shelf
    clear = { { 0, -20, 96 } },
    grow = {
      { pieces = { U .. "glow_whips", U .. "glow_bulbs" }, n = 22, seed = 4, edge = { 0, 20 }, scale = { 0.7, 1.2 }, keep = 30 },
      { pieces = { U .. "vent_chimney", U .. "basalt_columns" }, n = 9, seed = 12, edge = { 0, 14 }, scale = { 0.45, 0.8 }, keep = 44 },
      { pieces = { U .. "tube_sponge", U .. "sea_fan", O3 .. "barnacle_rock" }, n = 14, seed = 9, edge = { 4, 30 }, scale = { 0.6, 1.0 }, keep = 30 },
    },
  },
  doors = {
    { id = "rav2_up", x = 0, y = 0, z = -322, r = 16, to = { room = "plus:dp_rav1", entry = 2 } },
    { id = "rav2_glow", x = -290, y = 0, z = 60, r = 14, to = { room = "plus:dp_glow", entry = 2 } },
  },
  obstacles = {
    { id = "rav2_whirl", kind = "type", thing = "whirl", x = -232, y = 0, z = 60, f = 90, w = 76, d = 24, knows = 250, flag = "dp1.whirl_rav3", look = "dp1.whirl_side", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" },
    { id = "rav2_lift", kind = "rider", ride = "updraft", auto = true, r = 13, x = 164, y = 0, z = 74, path = { { 164, 0, 74 }, { 176, 30, 88 }, { 214, 60, 104 }, { 240, 44, 116 } } },
    { id = "rav2_down", kind = "rider", ride = "gust", auto = true, r = 10, x = 216, y = 44, z = 212, path = { { 216, 44, 212 }, { 184, 44, 222 }, { 150, 16, 204 }, { 128, 0, 188 } } },
  },
  npcs = { { id = "dp_maris", char = 118, x = -90, y = 0, z = 60, f = 120, trainer = "dp1.diver2", sight = 60, name = "dp1.diver2_name" } },
  triggers = {
    { id = "rav2_shade", x = 40, y = 0, z = -120, w = 60, d = 30, h = 40, script = "dp1.shade", when = { flag = "dp1.shade", is = false }, uxHint = "clue" },
    { id = "rav2_leave", x = 0, y = 0, z = -290, w = 60, d = 14, h = 30, script = "dp1.shade_leave", walkIn = true, when = { flag = "dp1.shade_rest" } },
    { id = "rav2_bones", x = 0, y = 0, z = 34, w = 40, d = 20, h = 30, script = "dp1.bones", uxHint = "clue" },
    { id = "rav2_vent", x = 164, y = 0, z = 46, w = 26, d = 16, h = 30, script = "dp1.vent_look", uxHint = "clue" },
  },
  zones = { { id = "rav2_w", x = -120, y = 0, z = 0, w = 120, d = 170, h = 30, table = "dp1.ravine_floor", rate = 0.035 }, { id = "rav2_e", x = 130, y = 0, z = -80, w = 120, d = 90, h = 30, table = "dp1.ravine_floor", rate = 0.035 } },
  props = {
    { id = "rav2_whale", piece = U .. "whale_bones", x = 0, y = 0, z = -20, f = 80, scale = 1.25, solid = false, keep = 10 },
    { id = "rav2_ch1", piece = U .. "vent_chimney", x = 178, y = 0, z = 104, f = 0, scale = 0.8, solid = false }, { id = "rav2_ch2", piece = U .. "vent_chimney", x = 126, y = 0, z = 168, f = 120, scale = 0.7, solid = false }, { id = "rav2_ch3", piece = U .. "vent_chimney", x = -14, y = 0, z = 156, f = 220, scale = 0.6, solid = false },
    { id = "rav2_head", piece = U .. "reef_head", x = -210, y = 0, z = -140, f = 30, scale = 0.7 },
  },
  finds = {
    { id = "dp_fa", x = 60, z = 240, item = 109, n = 1, hidden = true }, { id = "dp_fb", x = 236, z = 0, item = 37, n = 1 }, { id = "dp_fc", x = -30, z = 0, item = 192, n = 1, hidden = true }, { id = "dp_fd", x = 262, z = 100, item = 110, n = 1 }, -- STAR PIECE, MAX ELIXIR, DEEPSEATOOTH among the ribs, NUGGET on the shelf
  },
}
