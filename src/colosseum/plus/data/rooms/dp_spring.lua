-- COLOSSEUM+ DEEP1 room "plus:dp_spring": THE SPRING'S HEART - a last pocket behind the north wall of the OASIS SPRING (quests/dp1 `adds` on plus:oasis_r2_deep):
-- sweet, clear water, reeds of light, the seed of the whole oasis. A small whirlpool turns over the source. Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
return {
  kind = "room", id = "plus:dp_spring", base = "M1_houseA_1F", title = "THE SPRING'S HEART", underwater = true, underBack = false, underLook = "spring",
  entries = { { 0, 0, 104, 180 } },
  ground = { kind = "cave", seatProps = true, x0 = -230, z0 = -260, x1 = 230, z1 = 210, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.04, 0.12, 0.13 } },
  ocean = {
    amb = { 0.54, 0.74, 0.70 }, fog = { 340, 1500, 0.07, 0.27, 0.30 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 60, pts = { { 0, 168 }, { 0, 110 } } },
        { "poly", h = 0, pts = { { -150, 20 }, { -110, 110 }, { 0, 140 }, { 110, 116 }, { 158, 30 }, { 120, -50 }, { 0, -70 }, { -120, -50 } } },
        { "path", h = 0, w = 62, pts = { { 0, -50 }, { 0, -130 } } }, { "disc", 0, -170, 58, h = 0 }, { "disc", 176, 44, 34, h = 0 }, { "cut", -60, 30, 16 }, { "cut", 60, 60, 13 },
      },
      ramps = {},
      face = { h = 70, crown = 3, capDepth = 44, over = 2, amp = 14, scale = 26, low = 12, lowCrown = 34, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 206, 206, 176 }, drips = 14, topDark = 0.4, seed = 281 },
      lowIn = { { -64, 104, 64, 210 }, { -96, -6, -24, 66 }, { 27, 27, 93, 93 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 6, tex = ROCK, tint = { 214, 220, 200 } },
    },
    glows = { { 0, 8, -190, 14, c = { 0.6, 1.0, 0.8 }, pulse = 0.5 }, { 196, 8, 50, 8, c = { 0.6, 0.95, 1.0 } }, { -130, 8, 60, 8, c = { 0.7, 1.0, 0.7 } } },
    jellies = { { 60, 0, 60, 5, c = { 0.8, 1.0, 0.85 } } }, shafts = { { 40, 0, 28, y0 = 0, y1 = 240 }, { 0, -170, 30, y0 = 0, y1 = 240 }, { -90, 60, 20, y0 = 0, y1 = 220 } },
  },
  look = { cam = { dist = 215, pitch = 1.00 } },
  deep = {
    clams = { { id = "s1", x = 186, z = 34, f = 300, item = 106, n = 1, scale = 0.8 } }, shells = { { id = "s1", x = -128, z = 24 } }, chests = { { id = "spring", x = 0, z = -200, f = 0, item = 220, n = 1 } }, -- SEA INCENSE
    grow = { { pieces = { "original.seaweed", U .. "kelp_short", U .. "glow_whips" }, n = 26, seed = 4, edge = { 0, 18 }, scale = { 0.6, 1.0 }, keep = 20 }, { pieces = { U .. "coral_brain", U .. "anemone", U .. "tube_sponge", U .. "amphorae" }, n = 10, seed = 6, edge = { 4, 40 }, scale = { 0.5, 0.8 }, keep = 30 } },
  },
  doors = { { id = "spring_out", x = 0, y = 0, z = 164, r = 14, to = { room = "plus:oasis_r2_deep", entry = 1 } } },
  obstacles = { { id = "spring_whirl", kind = "type", thing = "whirl", x = 0, y = 0, z = -96, f = 0, w = 80, d = 24, knows = 250, flag = "dp1.whirl_spring", look = "dp1.whirl_side", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" } },
  zones = { { id = "spring_a", x = 0, y = 0, z = 40, w = 130, d = 80, h = 30, table = "dp1.spring", rate = 0.03 } },
  finds = { { id = "dp_sa", x = -100, z = 84, item = 97, n = 1, hidden = true }, { id = "dp_sb", x = 40, z = -170, item = 107, n = 1, hidden = true } }, -- WATER STONE, BIG PEARL
}
