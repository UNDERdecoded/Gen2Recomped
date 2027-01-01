-- COLOSSEUM+ room "plus:da_salt2" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE STILL LAKE below the SALT NAVE - still water, the salt organ, and the lady of the lake.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local SALT = { room = "M1_out", mat = 1, px = { 346, 826, 156, 160 }, tile = 70 }   -- Phenac's white plaster: a floor of trodden salt
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 260, 388, 120, 118 }, tile = 46 } -- the white cliff face of Agate's cave
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local LAKE = { { 162, -16 }, { 157, 22 }, { 142, 57 }, { 119, 87 }, { 89, 110 }, { 54, 125 }, { 16, 130 }, { -22, 125 }, { -57, 110 }, { -87, 87 }, { -110, 57 }, { -125, 22 }, { -130, -16 }, { -125, -54 }, { -110, -89 }, { -87, -119 }, { -57, -142 }, { -22, -157 }, { 16, -162 }, { 54, -157 }, { 111, -181 }, { 150, -150 }, { 181, -111 }, { 200, -65 } }
local SHORE = { { 216, -65 }, { 222, -23 }, { 219, 19 }, { 207, 60 }, { 186, 98 }, { 157, 131 }, { 122, 157 }, { 83, 176 }, { 40, 186 }, { -5, 188 }, { -48, 180 }, { -90, 164 }, { -126, 140 }, { -157, 110 }, { -181, 73 }, { -196, 33 }, { -202, -9 }, { -199, -51 }, { -187, -92 }, { -166, -130 }, { -137, -163 }, { -102, -189 }, { -63, -208 }, { -20, -218 }, { 25, -220 }, { 68, -212 }, { 54, -145 }, { 26, -150 }, { -3, -149 }, { -31, -142 }, { -57, -130 }, { -80, -112 }, { -98, -91 }, { -112, -66 }, { -120, -39 }, { -122, -11 }, { -118, 16 }, { -108, 43 }, { -93, 66 }, { -73, 87 }, { -49, 102 }, { -22, 113 }, { 6, 118 }, { 35, 117 }, { 63, 110 }, { 89, 98 }, { 112, 80 }, { 130, 59 }, { 144, 34 }, { 152, 7 }, { 154, -21 }, { 150, -48 } }
local STEP = { { -34, -230 }, { 54, -230 }, { 44, -138 }, { -24, -138 } } -- the salt step into the lake
return {
  kind = "room",
  id = "plus:da_salt2",
  base = "M1_houseA_1F",
  title = "THE STILL LAKE",
  densityClass = "cave",
  entries = { { 0, 4, 246, 180 } },
  legendShow = { species = 329, x = 10, y = 0, z = -96, f = 0, h = 34, bob = 2, when = { all = { { flag = "da2.asked" }, { flag = "da2.milotic", is = false }, { flag = "da2.milo_rest", is = false } } } }, -- the lady of the lake (disc model by reference)
  ground = {
    kind = "cave", seatProps = true, x0 = -290, z0 = -340, x1 = 290, z1 = 320,
    wallH = -2,
    dress = { floor = SALT, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.03, 0.04, 0.06 },
    light = { amb = { 0.52, 0.52, 0.60 }, inf = { { 0.2, 0.9, 0.3, 0.52, 0.56, 0.66 } },
      pts = { { 0, 50, 230, 1.0, 0.8, 0.6, k = { 1, 0.004, 0.0001 } }, { 20, 60, -20, 1.0, 0.62, 0.8, k = { 1, 0.002, 0.00004 } }, { 10, 70, -200, 0.6, 0.85, 1.0, k = { 1, 0.003, 0.00006 } }, { -200, 40, 0, 0.7, 0.8, 1.0, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, simplify = 5, smoothTops = true,
      areas = {
        { "poly", h = 0, pts = LAKE },                                   -- the bed first: the shore is laid over its edge
        { "poly", h = 4, pts = { { -46, 316 }, { 46, 316 }, { 80, 240 }, { 120, 180 }, { -120, 180 }, { -80, 240 } } },   -- the way in
        { "poly", h = 4, pts = SHORE },                                  -- the salt shore all round
        { "disc", 10, -250, 76, h = 4 }, -- the organ's stage
        { "poly", h = 4, pts = STEP },   -- the salt step into the lake
      },
      face = { crown = 24, capDepth = 44, capDark = 16, h = 86, over = 6, amp = 9, scale = 20, low = 14, lowCrown = 30, tile = 19, tex = ROCK, crownTex = ROCK, tint = { 226, 220, 240 }, drips = 0, topDark = 0.8, seed = 823,
        strata = { period = 26, amp = 0.5, seam = 0.15, wave = 3 } },
      ledge = { amp = 5, tex = ROCK, tint = { 244, 238, 250 } },
      lowIn = { { -150, 176, 150, 330 } },
    },
    lake = { water = { "still_lake" }, y = 3, minY = 0.4 },
    glows = {
      { -180, 8, 100, 8, c = { 1.0, 0.65, 0.8 }, pulse = 0.8 }, { 200, 8, 100, 8, c = { 1.0, 0.65, 0.8 }, pulse = 0.9 }, { -150, 8, -210, 8, c = { 0.65, 0.85, 1.0 }, pulse = 0.7 },
      { 120, 8, -230, 8, c = { 1.0, 0.7, 0.85 }, pulse = 0.7 }, { 10, 4, -60, 22, c = { 0.7, 0.8, 1.0 }, pulse = 0.5 },
    },
    shafts = { { x = 10, z = -70, r = 40, y0 = 2, y1 = 280, a = 0.6 } },
  },
  look = { cam = { dist = 260, pitch = 0.8 }, mist = { { x = 20, z = -20, r = 150, y = 4, c = { 0.95, 0.75, 0.88 }, a = 0.16 } },
    dust = { rate = 6, x0 = -260, z0 = -320, x1 = 260, z1 = 300, h = 110, c = { 1.0, 0.92, 0.98 }, a = 0.3, wind = 0.15 } },
  doors = {
    { id = "lake_out", x = 0, y = 4, z = 304, r = 14, to = { room = "plus:da_salt1", entry = 2 } },
  },
  npcs = {
    { id = "da_diver", char = 6, x = -120, y = 4, z = 150, f = 90, trainer = "da2.diver", sight = 50, name = "da2.diver_name" },
  },
  zones = { { id = "da_lake_wild", x = 0, y = 4, z = 0, w = 560, d = 620, h = 40, table = "da2.lake_shore", rate = 0.03 } },
  obstacles = {
    { id = "still_lake", kind = "water", x = 20, y = 0, z = -20, r = 170, poly = LAKE, holes = { STEP }, wild = "da2.lake_water", rate = 0.07 },
  },
  triggers = {
    { id = "lake_call", x = 10, y = 4, z = -152, w = 60, d = 26, h = 40, script = "da2.milotic", when = { flag = "da2.milotic", is = false }, uxHint = "clue" },
    { id = "lake_leave", x = 0, y = 4, z = 276, w = 60, d = 14, h = 40, script = "da2.lake_leave", walkIn = true, when = { flag = "da2.milo_rest" } },
  },
  props = {
    { id = "lake_organ", piece = "desert2.salt_organ", x = 10, y = 4, z = -280, f = 0, scale = 1.0 },
    { id = "lake_c0", piece = "desert2.salt_column", x = -104, y = 4, z = 206, f = 0, scale = 1.0 },
    { id = "lake_c1", piece = "desert2.salt_column", x = 104, y = 4, z = 204, f = 80, scale = 1.1 },
    { id = "lake_c2", piece = "desert2.salt_column", x = -186, y = 4, z = 96, f = 40, scale = 1.1 },
    { id = "lake_c3", piece = "desert2.salt_column", x = -198, y = 4, z = -40, f = 200, scale = 1.25 },
    { id = "lake_c4", piece = "desert2.salt_column", x = -160, y = 4, z = -140, f = 120, scale = 1.1 },
    { id = "lake_c5", piece = "desert2.salt_column", x = -76, y = 4, z = -256, f = 10, scale = 1.1 },
    { id = "lake_c6", piece = "desert2.salt_column", x = 94, y = 4, z = -256, f = 250, scale = 1.0 },
    { id = "lake_c7", piece = "desert2.salt_column", x = 150, y = 4, z = 136, f = 140, scale = 0.8 },
    { id = "lake_c8", piece = "desert2.salt_column", x = 186, y = 4, z = -90, f = 300, scale = 1.1 },
    { id = "lake_c9", piece = "desert2.salt_column", x = 150, y = 4, z = -160, f = 20, scale = 0.9 },
    { id = "lake_boat", piece = "original2.rowboat", x = -152, y = 4, z = 120, f = 300, scale = 0.9 },
    { id = "lake_l1", piece = "lights.barrel_lantern", x = -34, y = 4, z = 262, f = 0, scale = 1 },
    { id = "lake_l2", piece = "lights.barrel_lantern", x = 34, y = 4, z = 262, f = 0, scale = 1 },
    { id = "lake_l3", piece = "lights.barrel_lantern", x = -128, y = 4, z = 150, f = 0, scale = 1 },
    { id = "lake_s1", piece = "desert.rock_shards", x = -186, y = 4, z = 20, f = 0, scale = 0.8, solid = false },
  },
  finds = {
    { id = "da_lake_a", y = 4, x = 184, z = 62, item = 209, n = 1 },
    { id = "da_lake_b", y = 4, x = 78, z = -214, item = 97, n = 1 },
  },
}
