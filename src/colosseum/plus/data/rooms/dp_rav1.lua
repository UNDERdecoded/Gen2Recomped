-- COLOSSEUM+ DEEP1 room "plus:dp_rav1" (user 2026-12-31: "Make underwater caves, ravines, etc to explore"): THE LONG SPLIT, upper part - a tear in
-- the bed of the GULL TRENCH (quests/dp1 `adds`: deep1.split_lip). Three floors step down toward the camera: the lit lip (60), the ledge road (30)
-- with two side pockets, the bed (0). There THE NARROWS carry him on to the wide basin (one way) and THE BACKWATER carries him home by the east side.
-- An underwater WHIRLPOOL stands in the throat to the ravine's floor (plus:dp_rav2), another before a side pocket. Original layout, surfaces by reference.
local U, O3 = "reef1.", "original3."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
return {
  kind = "room", id = "plus:dp_rav1", base = "M1_houseA_1F", title = "THE LONG SPLIT", underwater = true, underBack = false, underLook = { "cave", caus = 0.20, fish = 2 },
  entries = { { 0, 60, -500, 0 }, { -10, 0, 520, 180 } }, -- 1 = in from the GULL TRENCH, 2 = back up from the ravine's floor
  ground = { kind = "cave", seatProps = true, x0 = -260, z0 = -600, x1 = 270, z1 = 640, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.01, 0.05, 0.09 } },
  ocean = {
    amb = { 0.34, 0.50, 0.62 }, fog = { 260, 1250, 0.02, 0.11, 0.20 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "poly", h = 60, pts = { { -96, -560 }, { 10, -584 }, { 104, -552 }, { 150, -490 }, { 130, -420 }, { 60, -396 }, { -40, -404 }, { -116, -440 }, { -128, -506 } } }, -- the lip
        { "path", h = 60, w = 62, pts = { { 90, -430 }, { 140, -370 }, { 134, -300 } } },
        { "path", h = 30, w = 64, pts = { { 134, -236 }, { 96, -180 }, { 10, -170 }, { -80, -190 }, { -146, -150 }, { -150, -80 } } },                                      -- the ledge road
        { "disc", 176, -190, 38, h = 30 }, { "disc", -20, -228, 34, h = 30 }, { "disc", -196, -178, 36, h = 30 },                                                        -- its pockets
        { "poly", h = 0, pts = { { -200, -20 }, { -110, -34 }, { -20, -60 }, { 90, -52 }, { 150, -10 }, { 160, 60 }, { 110, 116 }, { 20, 130 }, { -70, 124 }, { -160, 90 }, { -214, 40 } } }, -- the bed
        { "path", h = 0, w = 50, pts = { { -96, 100 }, { -120, 170 }, { -84, 240 }, { -104, 310 }, { -60, 370 } } },                                                       -- THE NARROWS (down)
        { "path", h = 0, w = 48, pts = { { 120, 380 }, { 184, 320 }, { 196, 230 }, { 170, 150 }, { 128, 80 } } },                                                            -- THE BACKWATER (home)
        { "poly", h = 0, pts = { { -120, 372 }, { -40, 346 }, { 60, 350 }, { 140, 372 }, { 168, 430 }, { 120, 486 }, { 20, 500 }, { -80, 490 }, { -140, 440 } } },            -- the basin
        { "path", h = 0, w = 60, pts = { { -10, 480 }, { -10, 600 } } },                                                                                                       -- the throat
        { "path", h = 0, w = 54, pts = { { -120, 430 }, { -200, 440 } } }, { "disc", -214, 440, 36, h = 0 },                                                                    -- the shut pocket
        { "cut", 40, 40, 20 }, { "cut", -60, 30, 16 }, { "cut", 30, 424, 20 }, { "cut", 60, -480, 14 },
      },
      ramps = { { 104, -300, 164, -230, 60, 30, axis = "z" }, { -182, -84, -118, -20, 30, 0, axis = "z" } },
      face = { h = 96, crown = 3, capDepth = 44, over = 2, amp = 16, scale = 30, low = 16, lowCrown = 44, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 140, 184, 200 }, drips = 18, topDark = 0.3, seed = 211 },
      lowIn = { { -64, 474, 46, 640 }, { 0, 0, 80, 80 }, { -96, -6, -24, 66 }, { -10, 384, 70, 464 }, { 26, -514, 94, -446 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 7, tex = ROCK, tint = { 176, 214, 224 } },
    },
    currents = {
      { id = "nar1", x0 = -150, z0 = 142, x1 = -66, z1 = 236, dir = { 0.10, 1 }, speed = 104 }, { id = "nar2", x0 = -136, z0 = 236, x1 = -52, z1 = 316, dir = { -0.12, 1 }, speed = 104 }, { id = "nar3", x0 = -136, z0 = 316, x1 = -34, z1 = 372, dir = { 0.62, 0.78 }, speed = 104 },
      { id = "back1", x0 = 134, z0 = 318, x1 = 206, z1 = 372, dir = { 0.72, -0.70 }, speed = 104 }, { id = "back2", x0 = 164, z0 = 226, x1 = 226, z1 = 318, dir = { 0.10, -1 }, speed = 104 }, { id = "back3", x0 = 140, z0 = 136, x1 = 222, z1 = 226, dir = { -0.30, -0.95 }, speed = 104 },
    },
    boulders = { { -88, -530, 14, 10, y = 60 }, { 120, -520, 12, 9, y = 60 }, { 40, -196, 9, 6, y = 30 }, { -176, 10, 13, 9 }, { 128, 20, 12, 8 }, { 130, 440, 14, 10 }, { -90, 470, 12, 8 } },
    glows = {
      { -110, 64, -480, 8, c = { 0.4, 0.95, 1.0 } }, { 196, 36, -214, 8, c = { 0.95, 0.6, 0.85 } }, { -30, 36, -250, 7, c = { 0.4, 1.0, 0.8 } }, { -216, 36, -196, 8, c = { 0.5, 0.8, 1.0 } }, { -196, 6, 60, 8, c = { 0.35, 0.95, 0.95 } },
      { 150, 6, 90, 8, c = { 0.9, 0.55, 0.95 } }, { -140, 6, 250, 7, c = { 0.3, 0.95, 1.0 } }, { 216, 6, 260, 7, c = { 0.4, 1.0, 0.85 } }, { 160, 6, 456, 8, c = { 0.95, 0.55, 0.85 } }, { -230, 6, 460, 9, c = { 0.5, 0.9, 1.0 } }, { -34, 6, 586, 8, c = { 0.35, 0.7, 1.0 } }, { 14, 6, 586, 8, c = { 0.35, 0.7, 1.0 } },
    },
    jellies = { { 20, -300, 90, 7 }, { -60, -60, 90, 6, c = { 0.5, 0.85, 1.0 } }, { 90, 40, 70, 7, c = { 0.95, 0.6, 0.85 } }, { 0, 420, 80, 7 }, { 70, 450, 60, 5, c = { 0.6, 0.9, 1.0 } } },
    shafts = { { -20, -480, 34, y0 = 60, y1 = 300 } },
  },
  look = { cam = { dist = 235, pitch = 1.00 } },
  deep = {
    shells = { { id = "r1", x = -206, y = 30, z = -190 }, { id = "r2", x = 140, z = 40 } },
    chests = { { id = "split", x = -222, z = 452, f = 90, item = 209, n = 1 } }, -- MYSTIC WATER behind the side whirl
    grow = {
      { pieces = { U .. "kelp_mid", U .. "kelp_giant" }, n = 12, seed = 3, edge = { 0, 16 }, scale = { 0.7, 1.0 }, keep = 26, tall = true },
      { pieces = { U .. "kelp_short", "original.seaweed", "original.seaweed" }, n = 18, seed = 23, edge = { 0, 16 }, scale = { 0.7, 1.1 }, keep = 22 },
      { pieces = { U .. "sea_fan", U .. "tube_sponge", U .. "anemone", U .. "coral_stag", U .. "coral_table" }, n = 26, seed = 8, edge = { 4, 26 }, scale = { 0.55, 1.0 }, keep = 24 },
      { pieces = { U .. "shell_bed" }, n = 7, seed = 5, edge = { 16, 60 }, scale = { 0.8, 1.1 }, keep = 40 },
    },
  },
  doors = {
    { id = "rav1_out", x = 0, y = 60, z = -556, r = 16, to = { room = "plus:sea_s1_deep", entry = 4 } },
    { id = "rav1_down", x = -10, y = 0, z = 588, r = 16, to = { room = "plus:dp_rav2", entry = 1 } },
  },
  obstacles = {
    { id = "rav1_whirl", kind = "type", thing = "whirl", x = -10, y = 0, z = 532, f = 0, w = 76, d = 24, knows = 250, flag = "dp1.whirl_rav1", look = "dp1.whirl_look", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" },
    { id = "rav1_whirl2", kind = "type", thing = "whirl", x = -166, y = 0, z = 436, f = 90, w = 76, d = 24, knows = 250, flag = "dp1.whirl_rav2", look = "dp1.whirl_side", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" },
    { id = "rav1_sign", kind = "sign", x = 40, y = 60, z = -540, f = 0, look = "dp1.split_sign", piece = "deep1.dive_sign" },
  },
  npcs = { { id = "dp_holm", char = 5, x = 70, y = 0, z = 84, f = 250, trainer = "dp1.diver1", sight = 60, name = "dp1.diver1_name" } },
  triggers = { { id = "rav1_marker", x = 0, y = 0, z = 400, w = 34, d = 34, h = 30, script = "dp1.mark_rav", when = { all = { { flag = "dp1.asked" }, { flag = "dp1.m_rav", is = false } } }, uxHint = "clue" } },
  zones = { { id = "rav1_bed", x = -10, y = 0, z = 40, w = 160, d = 80, h = 30, table = "dp1.ravine", rate = 0.03 }, { id = "rav1_basin", x = 10, y = 0, z = 425, w = 130, d = 66, h = 30, table = "dp1.ravine", rate = 0.03 }, { id = "rav1_ledge", x = -10, y = 30, z = -180, w = 150, d = 50, h = 20, table = "dp1.ravine", rate = 0.03 } },
  props = {
    { id = "rav1_bridge", piece = "deep1.split_bridge", x = -20, y = 0, z = -14, f = 4, scale = 1.35, solid = false, keep = 10 },
    { id = "rav1_arch", piece = U .. "reef_arch", x = 108, y = 60, z = -404, f = 40, scale = 0.7, solid = false },
    { id = "rav1_head", piece = U .. "reef_head", x = -170, y = 0, z = 74, f = 30, scale = 0.7 },
    { id = "rav1_head2", piece = U .. "reef_head", x = 122, y = 0, z = 470, f = 200, scale = 0.6 },
    { id = "rav1_chain", piece = U .. "anchor_chain", x = 6, y = 30, z = -196, f = 80, solid = false },
    { id = "rav1_mk", piece = "deep1.survey_marker", x = 0, y = 0, z = 400, f = 0, solid = false, when = { flag = "dp1.m_rav" } },
  },
  finds = {
    { id = "dp_ra", x = 184, z = -196, item = 106, n = 2 }, { id = "dp_rb", x = -20, z = -240, item = 108, n = 2, hidden = true }, { id = "dp_rc", x = -180, z = 44, item = 7, n = 5 },
    { id = "dp_rd", x = 108, z = 456, item = 107, n = 1, hidden = true }, { id = "dp_re", x = 104, z = -476, item = 21, n = 2, hidden = true },
  },
}
