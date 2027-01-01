-- COLOSSEUM+ DEEP1 room "plus:dp_hall": THE TIDE HALL of the drowned village - the old council room: a paved nave between two rows of columns, side aisles
-- the rock has broken into, a round apse at the far end. A whirlpool has turned before the apse for as long as anyone can say; behind it stands what
-- the village could not carry. The last tablets are still legible. Original layout, surfaces by reference.
local U = "reef1."
local M1 = function(px, tile) return { room = "M1_out", mat = 1, px = px, tile = tile } end
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local WALL, PAVE, TRIM = M1({ 0, 596, 176, 220 }, 46), M1({ 196, 260, 248, 152 }, 40), M1({ 192, 128, 256, 128 }, 44)
local T = function(id, x, z, f) return { id = id, piece = "deep1.tide_column", x = x, y = 0, z = z, f = f or 0, scale = 1.1 } end
local C = function(id, x, z, s, f) return { id = id, piece = U .. "column_sunk", x = x, y = 0, z = z, f = f or 0, scale = s or 2.2 } end
return {
  kind = "room", id = "plus:dp_hall", base = "M1_houseA_1F", title = "THE TIDE HALL", underwater = true, underBack = false, underLook = { "ruin", caus = 0.30, amb = { 0.30, 0.40, 0.45 }, key = { 0.40, 0.54, 0.58 } },
  entries = { { 0, 0, 168, 180 } },
  ground = { kind = "cave", seatProps = true, x0 = -260, z0 = -330, x1 = 260, z1 = 270, wallH = -2, dress = { floor = PAVE, wall = WALL, trim = TRIM, plate = TRIM }, clear = { 0.02, 0.07, 0.11 },
    plates = { { -40, -120, 40, 226, 0.6 }, { -66, -262, 66, -150, 0.8 } } },
  ocean = {
    amb = { 0.40, 0.56, 0.62 }, fog = { 300, 1300, 0.03, 0.15, 0.24 },
    shape = {
      cell = 8, simplify = 4,
      areas = {
        { "poly", h = 0, pts = { { -72, 236 }, { 72, 236 }, { 72, 190 }, { 176, 184 }, { 190, 60 }, { 166, -20 }, { 184, -84 }, { 48, -92 }, { 48, -140 }, { 96, -160 }, { 112, -216 }, { 70, -268 }, { 0, -284 }, { -70, -268 }, { -112, -216 }, { -96, -160 }, { -48, -140 }, { -48, -92 }, { -178, -86 }, { -160, 0 }, { -196, 70 }, { -170, 186 }, { -72, 190 } } },
        { "cut", 178, 128, 20 }, { "cut", -186, -20, 24 },
      },
      ramps = {},
      face = { h = 84, crown = 3, capDepth = 44, over = 2, amp = 13, scale = 30, low = 14, lowCrown = 30, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 176, 196, 184 }, drips = 14, topDark = 0.3, seed = 291 },
      lowIn = { { -100, 180, 100, 270 }, { 138, 88, 218, 168 }, { -230, -64, -142, 24 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 4, tex = ROCK, tint = { 120, 138, 130 } },
    },
    glows = { { -80, 10, -220, 10, c = { 0.4, 1.0, 0.85 } }, { 80, 10, -220, 10, c = { 0.4, 1.0, 0.85 } }, { -150, 8, 100, 8, c = { 0.5, 0.85, 1.0 } }, { 150, 8, 20, 8, c = { 0.95, 0.65, 0.9 } }, { 0, 16, -246, 14, c = { 0.55, 0.95, 1.0 }, pulse = 0.5 } },
    jellies = { { -90, 60, 70, 6 }, { 100, -20, 66, 5, c = { 0.95, 0.65, 0.85 } } }, shafts = { { 90, 90, 28, y0 = 0, y1 = 260 }, { 0, -230, 34, y0 = 0, y1 = 260 }, { -110, -40, 22, y0 = 0, y1 = 240 } },
  },
  look = { cam = { dist = 235, pitch = 0.96 } },
  deep = {
    chests = { { id = "hall", x = 0, y = 0.8, z = -240, f = 0, item = 303, n = 1 } }, -- TM15 HYPER BEAM
    clear = { { 0, 120, 44 }, { 0, 60, 44 }, { 0, 0, 44 }, { 0, -50, 44 } },
    grow = {
      { pieces = { "original.seaweed", U .. "kelp_short", U .. "glow_whips" }, n = 16, seed = 4, edge = { 0, 14 }, scale = { 0.6, 1.0 }, keep = 24 },
      { pieces = { U .. "sea_fan", U .. "coral_brain", U .. "anemone", U .. "coral_stag", U .. "tube_sponge", U .. "amphorae" }, n = 18, seed = 15, edge = { 4, 60 }, scale = { 0.5, 0.95 }, keep = 32 },
    },
  },
  doors = { { id = "hall_out", x = 0, y = 0, z = 226, r = 14, to = { room = "plus:dp_vill", entry = 2 } } },
  obstacles = {
    { id = "hall_whirl", kind = "type", thing = "whirl", x = 0, y = 0, z = -114, f = 0, w = 104, d = 24, knows = 250, flag = "dp1.whirl_hall", look = "dp1.whirl_hall_look", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" },
    { id = "hall_t5", kind = "sign", x = 76, y = 0, z = -190, f = 330, look = "dp1.tablet5", piece = "deep1.sea_tablet" }, { id = "hall_t6", kind = "sign", x = -110, y = 0, z = 80, f = 30, look = "dp1.tablet6", piece = "deep1.sea_tablet" },
  },
  props = {
    T("hd1", -72, -178, 20), T("hd2", 72, -178, 60),
    T("hc1", -66, 150), C("hc2", 66, 150, 1.5), T("hc3", -66, 70, 90), C("hc4", 66, 70, 2.4, 40), C("hc5", -66, -10, 1.4, 200), T("hc6", 66, -10, 120), T("hc7", -66, -66, 300), C("hc8", 66, -66, 1.9, 20),
    { id = "hg1", piece = U .. "orre_guardian", x = -78, y = 0, z = -236, f = 30, scale = 1.1 }, { id = "hg2", piece = U .. "orre_guardian", x = 78, y = 0, z = -236, f = 330, scale = 1.1 },
    { id = "ha1", piece = U .. "amphorae", x = -140, y = 0, z = -56, f = 20 }, { id = "ha2", piece = U .. "amphorae", x = 140, y = 0, z = 150, f = 200 },
  },
  finds = { { id = "dp_ha", x = -80, z = -196, item = 110, n = 1, hidden = true }, { id = "dp_hb", x = 150, z = 60, item = 68, n = 1 } }, -- NUGGET (past the whirl), RARE CANDY
}
