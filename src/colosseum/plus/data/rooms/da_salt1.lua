-- COLOSSEUM+ room "plus:da_salt1" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE SALT NAVE under the SALTGLARE DEEP - a cathedral the water built, with three old bells.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local SALT = { room = "M1_out", mat = 1, px = { 346, 826, 156, 160 }, tile = 70 }   -- Phenac's white plaster: a floor of trodden salt
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 260, 388, 120, 118 }, tile = 46 } -- the white cliff face of Agate's cave
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:da_salt1",
  base = "M1_houseA_1F",
  title = "THE SALT NAVE",
  densityClass = "cave",
  entries = { { 0, 0, 262, 180 }, { 0, 0, -296, 0 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -250, z0 = -370, x1 = 250, z1 = 330,
    wallH = -2,
    dress = { floor = SALT, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.05, 0.045, 0.055 },
    light = { amb = { 0.58, 0.55, 0.58 }, inf = { { 0.2, 0.9, 0.3, 0.62, 0.58, 0.60 } },
      pts = { { 0, 60, 220, 1.0, 0.82, 0.6, k = { 1, 0.004, 0.0001 } }, { -170, 50, 60, 0.95, 0.7, 0.8, k = { 1, 0.004, 0.0001 } }, { 170, 50, -20, 0.95, 0.7, 0.8, k = { 1, 0.004, 0.0001 } },
        { 0, 70, -120, 0.7, 0.85, 1.0, k = { 1, 0.003, 0.00006 } }, { 0, 60, -300, 0.6, 0.85, 1.0, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, simplify = 5, smoothTops = true,
      areas = {
        { "poly", h = 0, pts = { { -44, 326 }, { 44, 326 }, { 60, 270 }, { 90, 236 }, { -90, 236 }, { -60, 270 } } },   -- the mouth
        { "poly", h = 0, pts = { { -96, 250 }, { 96, 250 }, { 112, 120 }, { 104, -40 }, { 110, -190 }, { 60, -240 }, { -60, -240 }, { -110, -190 }, { -104, -40 }, { -112, 120 } } }, -- the nave
        { "path", h = 0, w = 52, pts = { { -90, 60 }, { -160, 64 } } }, { "disc", -184, 64, 46, h = 0 },   -- the west chapel
        { "path", h = 0, w = 52, pts = { { 90, -24 }, { 160, -28 } } }, { "disc", 184, -30, 46, h = 0 },    -- the east chapel
        { "path", h = 0, w = 46, pts = { { -90, -140 }, { -150, -170 } } }, { "disc", -178, -186, 40, h = 0 }, -- the cutters' nook
        { "path", h = 0, w = 60, pts = { { 0, -230 }, { 0, -366 } } },                                 -- the way to the lake
      },
      face = { crown = 24, capDepth = 44, capDark = 16, h = 86, over = 6, amp = 9, scale = 20, low = 14, lowCrown = 30, tile = 19, tex = ROCK, crownTex = ROCK, tint = { 240, 226, 228 }, drips = 0, topDark = 0.8, seed = 811,
        strata = { period = 26, amp = 0.5, seam = 0.15, wave = 3 } },
      ledge = { amp = 5, tex = ROCK, tint = { 250, 240, 240 } },
      lowIn = { { -130, 226, 130, 340 } },
    },
    glows = {
      { -196, 8, 30, 8, c = { 1.0, 0.65, 0.8 }, pulse = 0.8 }, { 200, 8, -60, 8, c = { 1.0, 0.65, 0.8 }, pulse = 0.9 }, { -90, 8, -210, 7, c = { 0.65, 0.85, 1.0 }, pulse = 0.7 },
      { 90, 8, 200, 7, c = { 0.65, 0.85, 1.0 }, pulse = 0.7 }, { 0, 12, -330, 16, c = { 0.5, 0.8, 1.0 }, pulse = 0.6 },
    },
    shafts = { { x = 0, z = -60, r = 34, y0 = 0, y1 = 260, a = 0.5 } },
  },
  look = { cam = { dist = 250, pitch = 0.8 }, mist = { { x = 0, z = -300, r = 70, y = 4, c = { 0.7, 0.85, 1.0 }, a = 0.18 } },
    dust = { rate = 7, x0 = -220, z0 = -340, x1 = 220, z1 = 300, h = 100, c = { 1.0, 0.95, 0.95 }, a = 0.3, wind = 0.3 } },
  doors = {
    { id = "nave_out", x = 0, y = 0, z = 316, r = 14, to = { room = "plus:road_r6", entry = 1 } },
    { id = "nave_lake", x = 0, y = 0, z = -352, r = 14, to = { room = "plus:da_salt2", entry = 1 } },
  },
  npcs = {
    { id = "da_pell", char = 18, x = 44, y = 0, z = 190, f = 270, talk = "da2.talk_pell", name = "da2.pell_name" },
    { id = "da_cutter1", char = 30, x = -150, y = 0, z = -164, f = 90, trainer = "da2.cutter1", sight = 60, name = "da2.cutter1_name" },
    { id = "da_cutter2", char = 43, x = 80, y = 0, z = 70, f = 270, trainer = "da2.cutter2", sight = 60, name = "da2.cutter2_name" },
  },
  zones = { { id = "da_nave_wild", x = 0, y = 0, z = 0, w = 480, d = 600, h = 40, table = "da2.nave", rate = 0.03 } },
  obstacles = {
    { id = "nave_gate", kind = "gate", x = 0, y = 0, z = -262, w = 78, d = 10, when = { flag = "da2.rung" }, look = "da2.gate_look" },
  },
  triggers = {
    { id = "nave_bell_w", x = -184, y = 0, z = 50, w = 56, d = 34, h = 40, script = "da2.bell_w", uxHint = "clue" },
    { id = "nave_bell_e", x = 184, y = 0, z = -44, w = 56, d = 34, h = 40, script = "da2.bell_e", uxHint = "clue" },
    { id = "nave_bell_n", x = -66, y = 0, z = -198, w = 56, d = 34, h = 40, script = "da2.bell_n", uxHint = "clue" },
    { id = "nave_verse", x = 62, y = 0, z = -214, w = 40, d = 26, h = 40, script = "da2.verse", uxHint = "clue" },
  },
  props = {
    { id = "nave_b_w", piece = "desert2.salt_bell", x = -184, y = 0, z = 32, f = 0, scale = 1 },
    { id = "nave_b_e", piece = "desert2.salt_bell", x = 184, y = 0, z = -62, f = 0, scale = 1 },
    { id = "nave_b_n", piece = "desert2.salt_bell", x = -66, y = 0, z = -218, f = 0, scale = 1 },
    { id = "nave_verse_p", piece = "original2.stone_bench", x = 62, y = 0, z = -228, f = 0, scale = 1 },
    { id = "nave_c0", piece = "desert2.salt_column", x = -74, y = 0, z = 206, f = 0, scale = 1.1 },
    { id = "nave_c1", piece = "desert2.salt_column", x = 76, y = 0, z = 232, f = 90, scale = 1.0 },
    { id = "nave_c2", piece = "desert2.salt_column", x = -78, y = 0, z = 118, f = 40, scale = 1.25 },
    { id = "nave_c3", piece = "desert2.salt_column", x = 78, y = 0, z = 130, f = 200, scale = 1.15 },
    { id = "nave_c4", piece = "desert2.salt_column", x = -76, y = 0, z = 0, f = 120, scale = 1.2 },
    { id = "nave_c5", piece = "desert2.salt_column", x = 74, y = 0, z = 36, f = 10, scale = 1.05 },
    { id = "nave_c6", piece = "desert2.salt_column", x = -74, y = 0, z = -84, f = 250, scale = 1.15 },
    { id = "nave_c7", piece = "desert2.salt_column", x = 76, y = 0, z = -96, f = 70, scale = 1.25 },
    { id = "nave_c8", piece = "desert2.salt_column", x = 82, y = 0, z = -178, f = 140, scale = 1.0 },
    { id = "nave_c9", piece = "desert2.salt_column", x = -104, y = 0, z = -150, f = 30, scale = 0.8 },
    { id = "nave_c10", piece = "desert2.salt_column", x = -216, y = 0, z = 84, f = 60, scale = 0.8 },
    { id = "nave_c11", piece = "desert2.salt_column", x = 214, y = 0, z = -8, f = 300, scale = 0.8 },
    { id = "nave_org1", piece = "desert2.salt_organ", x = 0, y = 0, z = -52, f = 0, scale = 0.32, solid = false },
    { id = "nave_cart", piece = "camp1.cargo", x = -196, y = 0, z = -206, f = 90, scale = 0.6 },
    { id = "nave_cr", piece = "interiors.crate_pair_dark", x = -206, y = 0, z = -170, f = 0, scale = 1 },
    { id = "nave_l1", piece = "lights.barrel_lantern", x = 28, y = 0, z = 232, f = 0, scale = 1 },
    { id = "nave_l2", piece = "lights.barrel_lantern", x = -150, y = 0, z = -190, f = 0, scale = 1 },
    { id = "nave_l3", piece = "lights.barrel_lantern", x = -28, y = 0, z = 284, f = 0, scale = 1 },
    { id = "nave_l4", piece = "lights.barrel_lantern", x = 28, y = 0, z = 284, f = 0, scale = 1 },
    { id = "nave_s1", piece = "desert.rock_shards", x = 40, y = 0, z = 60, f = 0, scale = 0.9, solid = false },
    { id = "nave_s2", piece = "desert.stone_c", x = -30, y = 0, z = 140, f = 0, scale = 1, solid = false },
  },
  finds = {
    { id = "da_nave_a", x = 206, z = -10, item = 107, n = 1 },
    { id = "da_nave_b", x = -184, z = -214, item = 22, n = 3 },
    { id = "da_nave_c", x = -214, z = 56, item = 94, n = 1, hidden = true },
  },
}
