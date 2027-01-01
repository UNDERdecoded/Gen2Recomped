-- COLOSSEUM+ DEEP1 room "plus:dp_glow": THE LAMPLESS CAVE under the KELP FOREST - no sun has ever been in here. A small maze of tunnels in the dark
-- (`dark`: FLASH opens the circle, the glowing plants light their own corners and mark the true way). A shy HUNTAIL hides its tail lamp in the last hollow: it
-- only shows itself at night or to a slow swimmer (deep.shy). A diver's rusted key lies here (the locked chest is in the SPILLED CARGO). Behind the
-- whirlpool: the short cut to the floor of the LONG SPLIT (plus:dp_rav2). Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 34 } -- gravel
return {
  kind = "room", id = "plus:dp_glow", base = "M1_houseA_1F", title = "THE LAMPLESS CAVE", underwater = true, underBack = false, underLook = "glow",
  entries = { { 0, 0, 280, 180 }, { 268, 0, -180, 270 } }, -- 1 = in from the KELP FOREST, 2 = by the short cut from the LONG SPLIT
  ground = { kind = "cave", seatProps = true, x0 = -340, z0 = -360, x1 = 340, z1 = 380, wallH = -2, dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.0, 0.01, 0.03 } },
  dark = { radius = 34, flash = 150, pools = {
    { x = 0, z = 272, r = 56 }, { x = -10, z = 214, r = 34 }, { x = -110, z = 170, r = 36 }, { x = -206, z = 96, r = 40 }, { x = -150, z = -20, r = 38 }, { x = -40, z = -40, r = 42 }, { x = 60, z = -110, r = 36 }, { x = 160, z = -170, r = 40 }, { x = -60, z = -210, r = 46 },
    { x = 150, z = 60, r = 30 }, { x = -250, z = -170, r = 34 }, { x = 280, z = -180, r = 34 } } },
  ocean = {
    amb = { 0.30, 0.44, 0.56 }, fog = { 220, 1000, 0.01, 0.05, 0.10 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        { "path", h = 0, w = 58, pts = { { 0, 340 }, { 0, 280 }, { -10, 214 } } }, { "disc", 4, 272, 52, h = 0 }, { "disc", -6, 226, 48, h = 0 },
        { "path", h = 0, w = 46, pts = { { -10, 214 }, { -110, 170 }, { -206, 96 }, { -196, 10 }, { -150, -20 }, { -40, -40 } } },                    -- the lit way
        { "path", h = 0, w = 44, pts = { { -10, 214 }, { 90, 190 }, { 160, 130 }, { 150, 60 }, { 220, 10 }, { 290, 40 } } },                          -- a blind way east (the key)
        { "path", h = 0, w = 42, pts = { { 150, 60 }, { 70, 40 }, { 56, 100 } } }, { "disc", 52, 108, 30, h = 0 },                                     -- a dead end
        { "path", h = 0, w = 42, pts = { { -206, 96 }, { -290, 120 }, { -300, 200 } } }, { "disc", -296, 206, 34, h = 0 },                              -- another
        { "disc", -40, -44, 54, h = 0 }, { "path", h = 0, w = 46, pts = { { -40, -40 }, { 60, -110 }, { 160, -170 }, { 230, -180 } } },                   -- the heart, on to the east hall
        { "path", h = 0, w = 60, pts = { { 200, -180 }, { 310, -180 } } }, { "path", h = 0, w = 44, pts = { { 160, -170 }, { 150, -260 } } }, { "disc", 150, -276, 38, h = 0 },
        { "path", h = 0, w = 46, pts = { { -40, -60 }, { -60, -150 }, { -60, -210 } } }, { "disc", -60, -238, 62, h = 0 },                            -- the last hollow
        { "path", h = 0, w = 42, pts = { { -150, -20 }, { -230, -70 }, { -250, -170 } } }, { "disc", -252, -190, 40, h = 0 },
        { "disc", 296, 46, 36, h = 0 },
      },
      ramps = {},
      face = { h = 34, crown = 3, capDepth = 44, over = 2, amp = 14, scale = 26, low = 12, lowCrown = 30, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 120, 150, 176 }, drips = 26, topDark = 0.35, seed = 251 },
      lowIn = { { -80, 226, 80, 380 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 6, tex = ROCK, tint = { 150, 190, 206 } },
    },
    glows = {
      { -38, 10, 286, 9, c = { 0.4, 1.0, 0.85 } }, { 26, 10, 220, 9, c = { 0.9, 0.6, 1.0 } }, { -116, 10, 196, 9, c = { 0.4, 0.95, 1.0 } }, { -232, 10, 92, 10, c = { 0.4, 1.0, 0.85 } }, { -160, 10, -46, 9, c = { 0.95, 0.65, 0.9 } }, { -40, 12, -84, 11, c = { 0.45, 1.0, 0.9 } },
      { 66, 10, -84, 9, c = { 0.4, 0.95, 1.0 } }, { 170, 10, -144, 10, c = { 0.9, 0.6, 1.0 } }, { -96, 12, -266, 11, c = { 0.5, 0.95, 1.0 } }, { -20, 12, -270, 11, c = { 0.45, 1.0, 0.85 } }, { 126, 8, 70, 7, c = { 0.4, 0.9, 1.0 } }, { -270, 8, -196, 8, c = { 0.95, 0.65, 0.9 } }, { 300, 8, -204, 8, c = { 0.4, 0.8, 1.0 } },
    },
    jellies = { { -100, 60, 70, 6, c = { 0.45, 1.0, 0.9 } }, { -40, -40, 60, 7, c = { 0.8, 0.6, 1.0 } }, { 110, -140, 60, 5, c = { 0.45, 0.85, 1.0 } }, { -60, -220, 60, 7, c = { 0.45, 1.0, 0.9 } } },
  },
  look = { cam = { dist = 215, pitch = 1.05 } },
  legendShow = { species = 374, x = -60, y = 6, z = -262, f = 0, h = 24, bob = 2, when = { all = { { flag = "dp1.shy_out" }, { flag = "dp1.lamp", is = false }, { flag = "dp1.lamp_rest", is = false } } } }, -- the shy HUNTAIL (disc model by reference)
  deep = {
    shy = { x = -60, z = -232, r = 84, flag = "dp1.shy_out", gone = "dp1.lamp" },
    shells = { { id = "g1", x = -300, z = 216 }, { id = "g2", x = -262, z = -204 } },
    chests = { { id = "lamp", x = 150, z = -290, f = 0, item = 304, n = 1 } }, -- TM16 LIGHT SCREEN
    grow = {
      { pieces = { U .. "glow_bulbs", U .. "glow_whips", "deep1.glow_tree" }, n = 34, seed = 5, edge = { 0, 12 }, scale = { 0.45, 0.85 }, keep = 34 },
      { pieces = { U .. "tube_sponge", U .. "sea_fan", U .. "anemone" }, n = 14, seed = 8, edge = { 0, 14 }, scale = { 0.5, 0.8 }, keep = 26 },
    },
  },
  doors = {
    { id = "glow_out", x = 0, y = 0, z = 334, r = 15, to = { room = "plus:sea_s1_deep", entry = 7 } },
    { id = "glow_rav", x = 304, y = 0, z = -180, r = 13, to = { room = "plus:dp_rav2", entry = 2 } },
  },
  obstacles = {
    { id = "glow_whirl", kind = "type", thing = "whirl", x = 232, y = 0, z = -180, f = 90, w = 76, d = 24, knows = 250, flag = "dp1.whirl_rav3", look = "dp1.whirl_side", hint = "dp1.whirl_hint", solvedLine = "dp1.whirl_solved", doneLook = "dp1.whirl_done" }, -- (the same whirl as the ravine's end of the tunnel)
    { id = "glow_sign", kind = "sign", x = 36, y = 0, z = 250, f = 0, look = "dp1.glow_sign", piece = "deep1.dive_sign" },
  },
  npcs = { { id = "dp_igor", char = 119, x = 100, y = 0, z = -136, f = 300, trainer = "dp1.diver3", sight = 50, name = "dp1.diver3_name" } },
  triggers = {
    { id = "glow_marker", x = -40, y = 0, z = -40, w = 34, d = 34, h = 30, script = "dp1.mark_glow", when = { all = { { flag = "dp1.asked" }, { flag = "dp1.m_glow", is = false } } }, uxHint = "clue" },
    { id = "glow_key", x = 298, y = 0, z = 50, w = 24, d = 24, h = 30, script = "dp1.key", when = { flag = "dp1.key", is = false }, uxHint = "clue" },
    { id = "glow_lamp", x = -60, y = 0, z = -236, w = 50, d = 30, h = 30, script = "dp1.lamp", when = { all = { { flag = "dp1.shy_out" }, { flag = "dp1.lamp", is = false }, { flag = "dp1.lamp_rest", is = false } } }, uxHint = "clue" },
    { id = "glow_leave", x = 0, y = 0, z = 308, w = 50, d = 12, h = 30, script = "dp1.lamp_leave", walkIn = true, when = { flag = "dp1.lamp_rest" } },
  },
  zones = { { id = "glow_a", x = -40, y = 0, z = -20, w = 280, d = 250, h = 30, table = "dp1.glow", rate = 0.035 } },
  props = {
    { id = "glow_t1", piece = "deep1.glow_tree", x = -40, y = 0, z = -92, f = 0, scale = 1.0, solid = false }, { id = "glow_t2", piece = "deep1.glow_tree", x = -106, y = 0, z = -270, f = 60, scale = 0.9, solid = false }, { id = "glow_t3", piece = "deep1.glow_tree", x = -14, y = 0, z = -276, f = 200, scale = 0.8, solid = false }, { id = "glow_t4", piece = "deep1.glow_tree", x = -238, y = 0, z = 90, f = 90, scale = 0.8, solid = false },
    { id = "glow_keyp", piece = "original2.rope_coil", x = 306, y = 0, z = 58, f = 0, solid = false }, { id = "glow_mk", piece = "deep1.survey_marker", x = -40, y = 0, z = -40, f = 0, solid = false, when = { flag = "dp1.m_glow" } },
  },
  finds = { { id = "dp_ga", x = 46, z = 118, item = 107, n = 1, hidden = true }, { id = "dp_gb", x = -286, z = 188, item = 69, n = 1 }, { id = "dp_gc", x = -240, z = -172, item = 193, n = 1, hidden = true }, { id = "dp_gd", x = 232, z = 14, item = 108, n = 2 } }, -- BIG PEARL, PP UP, DEEPSEASCALE, STARDUST
}
