-- COLOSSEUM+ DEEP1 room "plus:dp_vill": THE DROWNED VILLAGE behind the SUNKEN RUINS - WELLSTEAD, a town of the old coast from before the desert: a square
-- with a round well, five houses, a street up to the TIDE HALL. Four stone guardians keep the hall's gate: the four tablets round the square tell in
-- which order they are to be greeted (a trial, puzzle/GymMech14 `statue`). Two treasure divers got here first. Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local DONE = { flag = "dp1.trial" }
return {
  kind = "room", id = "plus:dp_vill", base = "M1_houseA_1F", title = "THE DROWNED VILLAGE", underwater = true, underBack = false, underLook = { "ruin", fore = 0.28 },
  entries = { { 0, 0, 272, 180 }, { 0, 0, -236, 0 } }, -- 1 = in from the SUNKEN RUINS, 2 = out of the TIDE HALL
  ground = { kind = "cave", seatProps = true, x0 = -400, z0 = -440, x1 = 400, z1 = 380, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE }, clear = { 0.02, 0.08, 0.13 },
    walls = { { -266, -260, -34, -247, 22 }, { 34, -260, 266, -247, 22 } }, -- the hall court's wall: only the gate lets him in
    plates = { { -30, 100, 30, 300, 0.6 }, { -84, -76, 84, 100, 0.6 }, { -30, -230, 30, -76, 0.6 }, { -230, -24, -84, 24, 0.5 }, { 84, -24, 230, 24, 0.5 } } },
  ocean = {
    amb = { 0.44, 0.60, 0.66 }, fog = { 320, 1450, 0.04, 0.18, 0.28 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 76, pts = { { 0, 340 }, { 0, 280 } } },
        { "poly", h = 0, pts = { { -290, 80 }, { -250, 210 }, { -150, 280 }, { 0, 312 }, { 150, 284 }, { 262, 200 }, { 306, 70 }, { 290, -80 }, { 240, -200 }, { 160, -262 }, { -150, -268 }, { -236, -200 }, { -300, -70 } } },
        { "poly", h = 0, pts = { { -130, -250 }, { 130, -250 }, { 128, -392 }, { -128, -392 } } },     -- the hall's court
        { "disc", 316, 10, 44, h = 0 }, { "disc", -308, 0, 40, h = 0 }, { "disc", -200, 262, 34, h = 0 },
        { "cut", -214, 150, 16 }, { "cut", 230, 150, 18 },
      },
      ramps = {},
      face = { h = 96, crown = 3, capDepth = 44, over = 2, amp = 16, scale = 32, low = 14, lowCrown = 44, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 170, 204, 206 }, drips = 16, topDark = 0.3, seed = 261 },
      lowIn = { { -80, 240, 80, 380 }, { -250, 114, -178, 186 }, { 192, 112, 268, 188 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 6, tex = ROCK, tint = { 190, 214, 220 } },
    },
    boulders = { { -250, 60, 12, 8 }, { 250, -140, 13, 9 }, { 190, 220, 12, 8 } },
    glows = { { 0, 12, 0, 16, c = { 0.4, 0.95, 1.0 }, pulse = 0.5 }, { -40, 10, -262, 8, c = { 0.4, 0.9, 1.0 } }, { 40, 10, -262, 8, c = { 0.4, 0.9, 1.0 } }, { 330, 6, 20, 8, c = { 0.95, 0.65, 0.9 } }, { -324, 6, 8, 8, c = { 0.45, 1.0, 0.85 } }, { -210, 6, 274, 8, c = { 0.5, 0.85, 1.0 } } },
    jellies = { { -120, 60, 90, 7 }, { 140, -60, 90, 7, c = { 0.95, 0.65, 0.85 } }, { 40, 180, 80, 6, c = { 0.55, 0.85, 1.0 } } },
    shafts = { { 0, 0, 40, y0 = 0, y1 = 280 }, { -150, 150, 26, y0 = 0, y1 = 260 }, { 180, -120, 28, y0 = 0, y1 = 260 } },
  },
  look = { cam = { dist = 265, pitch = 0.94 } },
  deep = {
    clams = { { id = "v1", x = 326, z = 20, f = 300, item = 107, n = 1 } },
    shells = { { id = "v1", x = -204, z = 270 }, { id = "v2", x = 186, z = -224 } },
    clear = { { 0, 0, 60 }, { 0, 160, 34 }, { 0, 240, 34 }, { 0, -140, 40 }, { 0, -200, 40 }, { -160, 0, 30 }, { 160, 0, 30 } },
    grow = {
      { pieces = { U .. "kelp_mid", U .. "kelp_giant" }, n = 14, seed = 7, edge = { 0, 18 }, scale = { 0.7, 1.0 }, keep = 30, tall = true },
      { pieces = { U .. "kelp_short", "original.seaweed", "original.seaweed" }, n = 20, seed = 27, edge = { 0, 18 }, scale = { 0.7, 1.1 }, keep = 24 },
      { pieces = { U .. "amphorae", U .. "column_sunk", U .. "coral_brain" }, n = 13, seed = 13, edge = { 24, 72 }, scale = { 0.7, 1.0 }, keep = 44 },
      { pieces = { U .. "sea_fan", U .. "anemone", U .. "coral_stag", U .. "tube_sponge" }, n = 22, seed = 9, edge = { 4, 60 }, scale = { 0.5, 0.95 }, keep = 32 },
    },
  },
  doors = {
    { id = "vill_out", x = 0, y = 0, z = 334, r = 16, to = { room = "plus:sea_s1_deep", entry = 9 } },
    { id = "vill_hall", x = 0, y = 0, z = -276, r = 14, to = { room = "plus:dp_hall", entry = 1 }, when = DONE },
  },
  obstacles = {
    { id = "vil_s1", kind = "statue", trial = "wells", order = 3, of = 4, x = -104, y = 0, z = -96, f = 45, flag = "dp1.trial", look = "dp1.guard1", doneLine = "dp1.trial_done" }, -- the one who carries a net
    { id = "vil_s2", kind = "statue", trial = "wells", order = 1, of = 4, x = 104, y = 0, z = -96, f = 315, flag = "dp1.trial", look = "dp1.guard2", doneLine = "dp1.trial_done" },  -- a jar
    { id = "vil_s3", kind = "statue", trial = "wells", order = 4, of = 4, x = 104, y = 0, z = 112, f = 225, flag = "dp1.trial", look = "dp1.guard3", doneLine = "dp1.trial_done" },  -- a lamp
    { id = "vil_s4", kind = "statue", trial = "wells", order = 2, of = 4, x = -104, y = 0, z = 112, f = 135, flag = "dp1.trial", look = "dp1.guard4", doneLine = "dp1.trial_done" }, -- a seed
    { id = "vil_gate", kind = "gate", x = 0, y = 0, z = -254, w = 64, d = 10, when = DONE, look = "dp1.hall_gate" },
    { id = "vil_t1", kind = "sign", x = -60, y = 0, z = 236, f = 0, look = "dp1.tablet1", piece = "deep1.sea_tablet" }, { id = "vil_t2", kind = "sign", x = 220, y = 0, z = 44, f = 330, look = "dp1.tablet2", piece = "deep1.sea_tablet" },
    { id = "vil_t3", kind = "sign", x = -220, y = 0, z = -46, f = 30, look = "dp1.tablet3", piece = "deep1.sea_tablet" }, { id = "vil_t4", kind = "sign", x = 58, y = 0, z = -170, f = 0, look = "dp1.tablet4", piece = "deep1.sea_tablet" },
  },
  npcs = {
    { id = "dp_dorran", char = 41, x = 150, y = 0, z = 40, f = 200, trainer = "dp1.thief1", sight = 60, name = "dp1.thief1_name" }, { id = "dp_viola", char = 42, x = -70, y = 0, z = -200, f = 40, trainer = "dp1.thief2", sight = 60, name = "dp1.thief2_name" },
  },
  triggers = {
    { id = "vill_marker", x = 0, y = 0, z = 60, w = 34, d = 30, h = 30, script = "dp1.mark_vill", when = { all = { { flag = "dp1.asked" }, { flag = "dp1.m_vill", is = false } } }, uxHint = "clue" },
    { id = "vill_well", x = 0, y = 0, z = 34, w = 30, d = 14, h = 30, script = "dp1.well", uxHint = "clue", when = { any = { { flag = "dp1.m_vill" }, { flag = "dp1.asked", is = false } } } },
  },
  zones = { { id = "vill_a", x = 0, y = 0, z = 20, w = 270, d = 230, h = 30, table = "dp1.village", rate = 0.03 } },
  props = {
    { id = "vil_well", piece = "deep1.tide_well", x = 0, y = 0, z = 0, f = 0 }, { id = "vil_hall", piece = "deep1.tide_hall", x = 0, y = 0, z = -334, f = 0, scale = 1.0 },
    { id = "vil_h1", piece = "deep1.drowned_house_a", x = -180, y = 0, z = 84, f = 20 }, { id = "vil_h2", piece = "deep1.drowned_house_b", x = 178, y = 0, z = 96, f = 340 }, { id = "vil_h3", piece = "deep1.drowned_house_b", x = -196, y = 0, z = -110, f = 20 },
    { id = "vil_h4", piece = "deep1.drowned_house_a", x = 196, y = 0, z = -84, f = 340 }, { id = "vil_h5", piece = "deep1.drowned_house_b", x = 116, y = 0, z = 214, f = 350, scale = 0.95 },
    { id = "vil_arch", piece = U .. "orre_gate", x = 0, y = 0, z = 190, f = 0, solid = false, keep = 30 }, { id = "vil_am1", piece = U .. "amphorae", x = -130, y = 0, z = 122, f = 40, solid = false }, { id = "vil_am2", piece = U .. "amphorae", x = 240, y = 0, z = -50, f = 200, solid = false },
    { id = "vil_mk", piece = "deep1.survey_marker", x = 0, y = 0, z = 62, f = 0, solid = false, when = { flag = "dp1.m_vill" } },
  },
  finds = { { id = "dp_va", x = -306, z = 6, item = 109, n = 1, hidden = true }, { id = "dp_vb", x = -130, z = -170, item = 111, n = 1, hidden = true }, { id = "dp_vc", x = 240, z = 100, item = 106, n = 2 }, { id = "dp_vd", x = -60, z = 170, item = 107, n = 1, hidden = true } }, -- STAR PIECE, HEART SCALE, PEARL x2, BIG PEARL
}
