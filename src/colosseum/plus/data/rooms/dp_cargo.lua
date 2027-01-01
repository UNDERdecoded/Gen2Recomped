-- COLOSSEUM+ DEEP1 room "plus:dp_cargo": THE SPILLED CARGO behind the WRECK FIELD - a freighter broke its back over this hollow and let everything go: rusted
-- containers, crates to open, the middle of the hull lying open like a rib cage. The divers have hung RINGS through it all: the timed swim
-- (deep.swim; the best time stands on the record board in THE BREATHING ROOM). The captain's chest wants the key from the LAMPLESS CAVE.
-- Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local function box(n, x, z, f, p) return { id = "cg_box" .. n, piece = p or "deep1.sea_crate", x = x, y = 0, z = z, f = f or 0, scale = 1.1, when = { flag = "dp1.crate_" .. n, is = false } } end
local function opened(n, x, z, f) return { id = "cg_open" .. n, piece = "deep1.sea_crate_open", x = x, y = 0, z = z, f = f or 0, scale = 1.1, when = { flag = "dp1.crate_" .. n } } end
local function pry(n, x, z) return { id = "cg_pry" .. n, x = x, y = 0, z = z + 14, w = 30, d = 24, h = 30, script = "dp1.crate_" .. n, when = { flag = "dp1.crate_" .. n, is = false }, uxHint = "clue" } end
return {
  kind = "room", id = "plus:dp_cargo", base = "M1_houseA_1F", title = "THE SPILLED CARGO", underwater = true, underBack = false, underLook = "wreck",
  entries = { { -250, 0, 210, 90 } }, -- in from the WRECK FIELD
  ground = { kind = "cave", seatProps = true, x0 = -380, z0 = -330, x1 = 380, z1 = 340, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.02, 0.07, 0.11 } },
  ocean = {
    amb = { 0.42, 0.56, 0.62 }, fog = { 320, 1450, 0.04, 0.16, 0.24 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 62, pts = { { -340, 214 }, { -230, 210 } } },
        { "poly", h = 0, pts = { { -270, 150 }, { -240, 250 }, { -110, 280 }, { 60, 264 }, { 200, 280 }, { 300, 220 }, { 326, 90 }, { 300, -60 }, { 312, -170 }, { 230, -262 }, { 80, -286 }, { -80, -262 }, { -220, -280 }, { -300, -190 }, { -286, -40 }, { -310, 60 } } },
        { "cut", -60, 90, 18 }, { "cut", 210, 60, 20 }, { "cut", -210, -60, 18 }, { "cut", 70, -60, 14 },
        { "disc", 330, -180, 36, h = 0 }, { "disc", -304, -230, 34, h = 0 },
      },
      ramps = {},
      face = { h = 84, crown = 3, capDepth = 44, over = 2, amp = 16, scale = 32, low = 14, lowCrown = 44, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 172, 190, 190 }, drips = 16, topDark = 0.3, seed = 271 },
      lowIn = { { -98, 52, -22, 128 }, { 170, 20, 250, 100 }, { -248, -98, -172, -22 }, { 36, -94, 104, -26 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 6, tex = ROCK, tint = { 190, 214, 220 } },
    },
    boulders = { { -250, 20, 13, 9 }, { 270, 170, 12, 8 }, { 20, 240, 11, 7 } },
    glows = { { 346, 6, -190, 8, c = { 0.95, 0.65, 0.9 } }, { -316, 6, -240, 8, c = { 0.45, 1.0, 0.85 } }, { -40, 8, -170, 9, c = { 0.45, 0.85, 1.0 } }, { 150, 8, -170, 9, c = { 0.45, 0.85, 1.0 } } },
    jellies = { { 0, 0, 100, 7 }, { 180, 160, 80, 6, c = { 0.6, 0.85, 1.0 } } },
    shafts = { { -120, 160, 28, y0 = 0, y1 = 260 }, { 130, 40, 30, y0 = 0, y1 = 260 }, { 60, -170, 26, y0 = 0, y1 = 260 } },
  },
  look = { cam = { dist = 260, pitch = 0.96 } },
  deep = {
    swim = { limit = 75, hoops = { { x = -150, z = 190, f = 90 }, { x = 20, z = 160, f = 80 }, { x = 170, z = 180, f = 110 }, { x = 262, z = 40, f = 20 }, { x = 200, z = -120, f = 60 }, { x = 50, z = -170, f = 90 }, { x = -110, z = -170, f = 90 }, { x = -240, z = -110, f = 160 } } },
    shells = { { id = "k1", x = 340, z = -188 }, { id = "k2", x = -40, z = -240 } },
    chests = { { id = "captain", x = -310, z = -240, f = 60, item = 219, n = 1, key = "dp1.key" } }, -- SHELL BELL
    clear = { { 50, -170, 90 }, { -40, -170, 60 }, { 130, -170, 60 }, { -150, 190, 40 }, { 20, 160, 40 }, { 170, 180, 40 }, { 262, 40, 40 }, { 200, -120, 40 }, { -240, -110, 40 } },
    grow = {
      { pieces = { U .. "kelp_mid", U .. "kelp_giant" }, n = 12, seed = 31, edge = { 0, 18 }, scale = { 0.7, 1.0 }, keep = 30, tall = true },
      { pieces = { "original.seaweed", U .. "kelp_short" }, n = 18, seed = 3, edge = { 0, 18 }, scale = { 0.7, 1.1 }, keep = 24 },
      { pieces = { U .. "sea_fan", U .. "tube_sponge", U .. "coral_brain", U .. "anemone", "original3.barnacle_rock" }, n = 38, seed = 14, edge = { 4, 72 }, scale = { 0.5, 1.05 }, keep = 30 },
      { pieces = { U .. "shell_bed" }, n = 7, seed = 21, edge = { 20, 72 }, scale = { 0.7, 0.9 }, keep = 46 },
    },
  },
  doors = { { id = "cargo_out", x = -326, y = 0, z = 214, r = 15, to = { room = "plus:sea_s1_deep", entry = 8 } } },
  obstacles = { { id = "cargo_sign", kind = "sign", x = -196, y = 0, z = 238, f = 0, look = "dp1.swim_sign", piece = "deep1.dive_sign" }, { id = "cargo_plate", kind = "sign", x = 128, y = 0, z = 104, f = 0, look = "dp1.cargo_plate", piece = "deep1.sea_container" } },
  npcs = { { id = "dp_brack", char = 43, x = 110, y = 0, z = -36, f = 0, trainer = "dp1.salvor", sight = 70, name = "dp1.salvor_name" } },
  triggers = {
    { id = "cargo_marker", x = -10, y = 0, z = 60, w = 34, d = 34, h = 30, script = "dp1.mark_cargo", when = { all = { { flag = "dp1.asked" }, { flag = "dp1.m_cargo", is = false } } }, uxHint = "clue" },
    pry(1, -120, 60), pry(2, 60, 230), pry(3, 290, -60), pry(4, 160, -230), pry(5, -160, -230), pry(6, -230, 100),
  },
  zones = { { id = "cargo_a", x = 0, y = 0, z = 0, w = 280, d = 250, h = 30, table = "dp1.cargo", rate = 0.03 } },
  props = {
    { id = "cg_hull", piece = "deep1.hull_tunnel", x = 50, y = 0, z = -170, f = 0 }, { id = "cg_c2", piece = "deep1.sea_container", x = -170, y = 0, z = 0, f = 60 }, { id = "cg_c3", piece = "deep1.sea_container", x = 240, y = 0, z = 230, f = 200, scale = 0.95 }, { id = "cg_c4", piece = "deep1.sea_container", x = 250, y = 0, z = -210, f = 330 },
    { id = "cg_ribs", piece = U .. "ship_ribs", x = -60, y = 0, z = -30, f = 30, scale = 0.8, solid = false }, { id = "cg_anchor", piece = "original2.anchor", x = 30, y = 0, z = 100, f = 30, scale = 1.2 }, { id = "cg_mast", piece = U .. "mast_broken", x = 60, y = 0, z = 20, f = 70, scale = 0.9 }, { id = "cg_chain", piece = U .. "anchor_chain", x = 0, y = 0, z = 130, f = 40, solid = false },
    box(1, -120, 60, 10), box(2, 60, 230, 40), box(3, 290, -60, 70), box(4, 160, -230, 20), box(5, -160, -230, 55), box(6, -230, 100, 30),
    opened(1, -120, 60, 10), opened(2, 60, 230, 40), opened(3, 290, -60, 70), opened(4, 160, -230, 20), opened(5, -160, -230, 55), opened(6, -230, 100, 30),
    { id = "cg_mk", piece = "deep1.survey_marker", x = -10, y = 0, z = 60, f = 0, solid = false, when = { flag = "dp1.m_cargo" } },
  },
  finds = { { id = "dp_ka", x = -100, z = 250, item = 37, n = 1, hidden = true }, { id = "dp_kb", x = 304, z = 100, item = 24, n = 2 }, { id = "dp_kc", x = 0, z = -270, item = 109, n = 1, hidden = true } }, -- MAX ELIXIR, REVIVE, STAR PIECE
}
