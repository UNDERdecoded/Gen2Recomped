-- COLOSSEUM+ DEEP1 room "plus:dp_air": THE BREATHING ROOM - a pocket of old air under the roof of the PAINTED CAVE. Wes surfaces in its pool, climbs out and
-- stands up again, RUI beside him. The diver COBB camps here: a dry blanket (rest), the DIVERS' RECORD BOARD, and he trades prizes for spiral
-- shells (quests/dp1). DIVE in the pool's dark middle goes back down. Original layout, surfaces by reference.
local U = "reef1."
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local POOL = { { -120, 60 }, { -60, 34 }, { 10, 46 }, { 50, 92 }, { 36, 156 }, { -26, 190 }, { -100, 180 }, { -146, 134 }, { -146, 90 } }
local DEEP = { { -86, 100 }, { -52, 88 }, { -24, 110 }, { -30, 144 }, { -62, 156 }, { -92, 138 } }
return {
  kind = "room", id = "plus:dp_air", base = "M1_houseA_1F", title = "THE BREATHING ROOM",
  entries = { { -58, 0, 118, 0 } }, -- surfaced in the pool, riding
  ground = {
    kind = "cave", seatProps = true, x0 = -240, z0 = -220, x1 = 240, z1 = 270, wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND }, clear = { 0.03, 0.05, 0.07 },
    light = { amb = { 0.40, 0.46, 0.52 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.48, 0.54 } }, pts = { { 110, 40, -40, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } }, { -58, 26, 118, 0.40, 0.80, 1.0, k = { 1, 0.004, 0.0001 } }, { -150, 40, -60, 0.45, 0.95, 0.85, k = { 1, 0.005, 0.00015 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, simplify = 5, smoothTops = true,
      areas = {
        { "poly", h = 4, pts = { { -210, 40 }, { -190, -80 }, { -120, -150 }, { 0, -160 }, { 110, -140 }, { 186, -70 }, { 190, 40 }, { 120, 140 }, { 40, 226 }, { -80, 236 }, { -180, 190 }, { -216, 110 } } },
        { "poly", h = 0, pts = POOL }, { "disc", -176, -104, 34, h = 4 },
        { "cut", 10, -86, 14 }, { "cut", 120, 110, 12 },
      },
      ramps = {},
      face = { h = 104, over = 20, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 176, 190, 200 }, drips = 26, topDark = 0.55, seed = 241 },
      lowIn = { { -24, -120, 44, -52 }, { 88, 78, 152, 142 } }, -- (no thin tall shells beside low rock: the way in and the pillars are drawn low)
      ledge = { amp = 5, tex = ROCK, tint = { 186, 196, 204 } },
    },
    lake = { water = { "air_pool" }, y = 5, minY = 0.4 },
    glows = { { -58, 2, 122, 16, c = { 0.25, 0.65, 0.95 }, pulse = 0.6 }, { 112, 44, -56, 7, c = { 1.0, 0.78, 0.45 } }, { -180, 10, -110, 9, c = { 0.4, 1.0, 0.8 } }, { -196, 12, 60, 8, c = { 0.55, 0.85, 1.0 } } },
  },
  look = { cam = { dist = 225, pitch = 0.82 }, mist = { { x = -58, z = 118, r = 90, y = 4, c = { 0.6, 0.78, 0.85 }, a = 0.18 } } },
  obstacles = {
    { id = "air_pool", kind = "water", x = -58, y = 0, z = 116, r = 100, poly = POOL },
    { id = "air_deep", kind = "deep", x = -58, y = 0, z = 122, r = 30, poly = DEEP, to = { room = "plus:dp_coral", entry = 2 } },
  },
  npcs = {
    { id = "dp_cobb", char = 27, x = 108, y = 4, z = -30, f = 330, talk = "dp1.talk_cobb", name = "dp1.cobb_name" },
    { id = "dp_vern", char = 5, x = -80, y = 4, z = -60, f = 60, trainer = "dp1.swim2", sight = 50, name = "dp1.swim2_name" },
  },
  triggers = {
    { id = "air_rest", x = 90, y = 4, z = -72, w = 44, d = 22, h = 30, script = "dp1.air_rest", uxHint = "clue" },
    { id = "air_board", x = 0, y = 4, z = -118, w = 34, d = 20, h = 30, script = "dp1.board", uxHint = "clue" },
    { id = "air_in", x = -10, y = 4, z = 26, w = 90, d = 20, h = 30, script = "dp1.air_first", walkIn = true, when = { flag = "dp1.air_seen", is = false } },
  },
  deep = {
    clear = { { 90, -100, 40 }, { 20, -110, 34 }, { -10, 26, 40 }, { -58, 60, 40 }, { 60, -40, 60 } },
    grow = {
      { pieces = { U .. "glow_bulbs", "deep1.glow_tree" }, n = 7, seed = 5, edge = { 0, 12 }, scale = { 0.35, 0.6 }, keep = 46, h = 4 },
      { pieces = { U .. "shell_bed" }, n = 6, seed = 9, edge = { 10, 60 }, scale = { 0.7, 1.0 }, keep = 46, h = 4 },
      { pieces = { "original3.barnacle_rock", "original.coral_rock" }, n = 6, seed = 12, edge = { 0, 16 }, scale = { 0.5, 0.8 }, keep = 40, h = 4 },
    },
  },
  props = {
    { id = "air_camp", piece = "deep1.dive_camp", x = 106, y = 4, z = -106, f = 0, solid = true, keep = 60 },
    { id = "air_boardp", piece = "deep1.dive_board", x = 0, y = 4, z = -140, f = 0 }, { id = "air_bell", piece = "deep1.diving_bell", x = -140, y = 4, z = -70, f = 20 },
    { id = "air_lamp", piece = "lights.barrel_lantern", x = 60, y = 4, z = -84, f = 0, solid = false }, { id = "air_lamp2", piece = "lights.barrel_lantern", x = 164, y = 4, z = -20, f = 0, solid = false }, { id = "air_lamp3", piece = "lights.barrel_lantern", x = -36, y = 4, z = -118, f = 0, solid = false },
    { id = "air_crates", piece = "deep1.sea_crate", x = 166, y = 4, z = 16, f = 15 }, { id = "air_crates2", piece = "deep1.sea_crate_open", x = 160, y = 4, z = 46, f = 60 }, { id = "air_crates3", piece = "deep1.sea_crate", x = 142, y = 4, z = 28, f = 40, scale = 0.8 },
    { id = "air_net", piece = "original2.net_rack", x = -170, y = 4, z = 10, f = 60, solid = false }, { id = "air_rope", piece = "original2.rope_coil", x = 74, y = 4, z = 74, f = 0, solid = false }, { id = "air_rope2", piece = "original2.rope_coil", x = 132, y = 4, z = -14, f = 40, solid = false }, { id = "air_boat", piece = "original2.rowboat", x = 96, y = 4, z = 158, f = 40, scale = 0.9 },
    { id = "air_f1", piece = "deep1.foot_trail", x = 26, y = 4, z = -10, f = 30, solid = false }, { id = "air_f2", piece = "deep1.foot_trail", x = 70, y = 4, z = -20, f = 340, solid = false }, { id = "air_f3", piece = "deep1.foot_trail", x = -70, y = 4, z = -90, f = 70, solid = false },
    { id = "air_hoop", piece = "deep1.swim_hoop", x = -100, y = 4, z = -118, f = 20, scale = 0.8, solid = false }, { id = "air_shells", piece = U .. "shell_bed", x = 134, y = 4, z = -44, f = 0, solid = false },
  },
  finds = { { id = "dp_aa", x = -176, z = -96, item = 68, n = 1, hidden = true }, { id = "dp_ab", x = -190, z = 150, item = 24, n = 2 } }, -- RARE CANDY, REVIVE
}
