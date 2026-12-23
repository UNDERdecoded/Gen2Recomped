-- COLOSSEUM+ LIGHT round 2 room "plus:i4_roots": THE RELIC HOLLOW, room 2 of 4 - THE ROOT GALLERY (chapter I4 "The First
-- Glow", COLOSSEUM_PLUS.md 9 #7). A wide cave where the Agate forest's roots have broken through: the Agate cave's moss and
-- laid stone (M3_cave_1F_1, by reference), Agate's own roots and the sanctuary's hollow log / mossy rocks (catalog agate /
-- relic_forest), three POOLS (water: blocks unless surfing). The elders' dry-stone path winds north between them.
--   * the CLEAR SPRING (east): SQ24's water; GLOWCAP moss in three places (SQ26); SQ28's second page between two roots;
--   * RUIN MANIAC DOLAN sketching by the west roots; CIPHER PEON VANTE at the far end (the 3.7 RE-ISSUE holder);
--   * the Hollow's own wild POKeMON (DEX's relic_hollow table: Unown, Abra, Ralts, Baltoy) in the root-thick middle.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 8, 136, 240, 120 }, tile = 64 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local MOSSWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 322, 256, 316 }, tile = 70 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local STEP = { room = "M3_cave_1F_1", mat = 2, px = { 268, 912, 232, 92 }, tile = 40 } -- (light3: pulled in off the sheet's black edge)
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 } -- light3: the Agate cave's rock face (roots in the stone)
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }       -- light3: the elders' path (the sanctuary's mossy paving)
local BARK = { room = "M3_cave_1F_1", mat = 2, px = { 386, 130, 60, 310 }, tile = 16 }
return {
  kind = "room",
  id = "plus:i4_roots",
  base = "M1_houseA_1F",
  title = "ROOT GALLERY",
  -- 1 = in from the stair (south); 2 = back from the echo hall (north)
  entries = { { 0, 0, 182, 180 }, { 0, 0, -232, 0 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    -- light3: a CAVE (the sculpted rock is plus/light/LightCave's look.cave; the box walls are collision only)
    kind = "cave", x0 = -170, z0 = -270, x1 = 170, z1 = 206,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = MOSS, wall = ROCK, trim = ROCK, plate = STEP },
    blocks = {
      { -170, -270, -50, -246 }, { 50, -270, 170, -246 },  -- the north passage's shoulders
      { -170, 150, -126, 206 }, { 126, 156, 170, 206 },    -- the south corners
      { -170, 110, -150, 150 }, { 150, 116, 170, 156 }, { -170, -246, -146, -214 }, { 146, -246, 170, -214 },
    },
    clear = { 0.02, 0.035, 0.025 },
    light = { amb = { 0.34, 0.4, 0.32 }, inf = { { 0.25, 0.9, 0.35, 0.55, 0.62, 0.45 } },
      pts = { { 0, 40, 160, 0.9, 0.8, 0.5 }, { 110, 30, 40, 0.55, 0.85, 0.75 }, { -60, 30, -40, 0.6, 0.75, 0.5 }, { 0, 34, -200, 0.9, 0.78, 0.45 },
        { -120, 24, 120, 0.7, 0.8, 0.45 } } },
    terrain = {
      surfaces = { moss = MOSS, earth = EARTH, stone = STEP },
      lumps = {
        { x = -156, z = 60, r = 12, h = 16, n = 8, s = "moss" }, { x = 156, z = 110, r = 12, h = 14, n = 8, s = "moss" },
        { x = -156, z = -120, r = 12, h = 18, n = 8, s = "moss" }, { x = 158, z = -150, r = 10, h = 16, n = 8, s = "moss" },
      },
    },
    polish = {
      doorways = { { x = 0, z = -270, f = 0, kind = "rock", w = 26, h = 30, depth = 10, s = "wall" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = false,
      surfaces = { earth = EARTH, stone = PAVE },
      patches = {
        { x = 0, z = 140, r = 26, s = "stone", tint = { 210, 210, 196 } }, { x = 10, z = 60, r = 22, s = "earth", tint = { 196, 186, 166 } },
        { x = -20, z = -20, r = 22, s = "earth", tint = { 196, 186, 166 } }, { x = 20, z = -110, r = 22, s = "earth", tint = { 196, 186, 166 } },
        { x = 0, z = -200, r = 24, s = "stone", tint = { 210, 210, 196 } },
        { x = -110, z = 140, r = 30, s = "earth", tint = { 170, 180, 150 } }, { x = 120, z = -80, r = 26, s = "earth", tint = { 170, 180, 150 } },
        { x = -60, z = 100, r = 18, s = "stone", tint = { 190, 196, 180 } }, { x = 40, z = -40, r = 16, s = "stone", tint = { 190, 196, 180 } },
        { x = -30, z = -170, r = 18, s = "stone", tint = { 190, 196, 180 } }, { x = 70, z = 120, r = 20, s = "earth", tint = { 170, 180, 150 } },
        -- light4: leaf litter and dark wet moss so the floor is never one flat green
        { x = -100, z = 120, r = 26, s = "earth", tint = { 140, 130, 100 } }, { x = 80, z = 150, r = 24, s = "earth", tint = { 150, 140, 110 } },
        { x = -120, z = 30, r = 20, s = "earth", tint = { 120, 120, 90 } }, { x = 60, z = 90, r = 16, s = "earth", tint = { 150, 140, 110 } },
        { x = -110, z = -230, r = 26, s = "earth", tint = { 130, 125, 95 } }, { x = 120, z = -110, r = 22, s = "earth", tint = { 130, 125, 95 } },
        { x = -60, z = 170, r = 18, s = "earth", tint = { 140, 130, 100 } }, { x = 40, z = -170, r = 18, s = "earth", tint = { 140, 130, 100 } },
      },
      -- the pools sit in their own banks (polish/PolishRelief): the moss falls to a dark wet bed, a wandering waterline
      relief = {
        seed = 47,
        noise = { amp = 0.8, scale = 50 }, -- (light4: 1.2 -> 0.8, the spring's basin below)
        mounds = { { -120, 150, 30, 24, 5 }, { 130, 110, 26, 22, 4 }, { -130, -110, 30, 26, 5 }, { 120, -190, 26, 20, 4 },
          { 110, 40, 30, 30, -12 }, { 66, 120, 22, 16, 2.4 }, { -110, 60, 22, 30, 2.2 }, { 52, -80, 16, 14, 1.8 }, { -40, -110, 14, 20, 1.6 } }, -- light4: the CLEAR SPRING's bed - a hollow under its cut-stone basin (POLISH r9 HIGH: the shore's bank poked through the water)
        shore = {
          { water = "mud_pool", band = 16, rise = 0.6, depth = 6, wav = 5, slope = 0.55, edge = 1, foam = false },
          { water = "deep_pool", band = 14, rise = 0.6, depth = 9, wav = 3, slope = 0.55, edge = 1, foam = false },
        },
        flat = { { 0, 170, 26 }, { 0, -226, 26 }, { 78, 40, 8 } },
        shade = { k = 0.3 },
      },
    },
  },
  look = {
    cam = { dist = 210, pitch = 0.6 }, -- the framing camera (legends/LegendLook): wide enough for the walls, their carvings and the way on
    -- light3: the gallery's rock (plus/light/LightCave): bays where the roots came through, the ROOF leaning in, roots hanging
    cave = {
      pts = { { -126, 226 }, { -128, 154 }, { -150, 140 }, { -170, 104 }, { -170, 0 }, { -170, -120 }, { -160, -200 }, { -140, -236 },
        { -60, -248 }, { -48, -276 }, { 48, -276 }, { 60, -248 }, { 140, -236 }, { 160, -200 }, { 170, -120 }, { 170, 0 }, { 170, 110 },
        { 150, 146 }, { 128, 158 }, { 126, 226 } },
      h = 116, over = 52, amp = 12, scale = 28, foot = 3, tile = 60, seed = 5, drips = 34,
      tex = ROCK, crownTex = ROCK, crown = 150, tint = { 222, 230, 214 }, topDark = 0.85,
      lip = { pts = { { -136, -26 }, { 26, 136 } }, z = 210, h = 6, r = 8 },
      apron = { z = 208, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = MOSS }, -- (the floor running on into the dark: no void)
    },
    rimTex = ROCK,
    rims = { { water = "mud_pool", s = 4.5 }, { water = "deep_pool", s = 4 } },
    -- light4: the CLEAR SPRING in a CUT-STONE BASIN (plus/light/LightDress4): the coping stands over the ground, its inner
    -- face goes down under the waterline - the water sits below the rim and above the bed (the relief hollow above)
    basinTex = PAVE, basins = { { water = "spring", w = 5, h = 1.6, inner = 5 } },
    -- light4 ROOM FULLNESS (plus/light/LightDress4): the forest's ROOTS creeping across the floor from the walls and the
    -- great trunks, the elders' STEPPING-STONE path winding between the pools, fallen stone at the walls' feet, fireflies
    rootTex = MOSSWALL,
    roots = {
      { pts = { { -170, 24 }, { -140, 30 }, { -118, 14 }, { -100, -6 } }, r0 = 7, r1 = 1.6, sink = 0.45, tint = { 190, 176, 150 } },
      { pts = { { -170, 0 }, { -150, -16 }, { -136, -10 } }, r0 = 4, r1 = 1.2, sink = 0.5, seed = 3 },
      { pts = { { 170, -56 }, { 146, -72 }, { 124, -88 }, { 106, -92 } }, r0 = 6, r1 = 1.4, sink = 0.5, seed = 4 },
      { pts = { { -158, -232 }, { -128, -206 }, { -96, -208 } }, r0 = 6, r1 = 1.5, sink = 0.45, seed = 5 },
      { pts = { { 156, -238 }, { 126, -232 }, { 104, -216 } }, r0 = 5, r1 = 1.4, sink = 0.45, seed = 6 },
      { pts = { { 168, 136 }, { 146, 132 }, { 126, 146 } }, r0 = 5, r1 = 1.3, sink = 0.5, seed = 7 },
      { pts = { { -170, -150 }, { -142, -152 }, { -124, -136 } }, r0 = 5, r1 = 1.3, sink = 0.5, seed = 8 },
      { pts = { { 150, 80 }, { 130, 66 }, { 116, 70 } }, r0 = 5, r1 = 1.2, sink = 0.45, seed = 9 },
      { pts = { { 150, 80 }, { 140, 100 }, { 126, 106 } }, r0 = 4, r1 = 1.1, sink = 0.45, seed = 10 },
      { pts = { { -156, -60 }, { -140, -44 }, { -128, -46 } }, r0 = 4.5, r1 = 1.2, sink = 0.45, seed = 11 },
      { pts = { { -156, -60 }, { -136, -76 }, { -126, -96 } }, r0 = 4, r1 = 1.1, sink = 0.45, seed = 12 },
      { pts = { { -126, 226 }, { -112, 196 }, { -92, 188 } }, r0 = 5, r1 = 1.3, sink = 0.5, seed = 13 },
    },
    stepTex = PAVE,
    steps = { { pts = { { 0, 176 }, { 0, 140 }, { -36, 104 }, { -12, 46 }, { 20, -4 }, { 28, -48 }, { 8, -104 }, { -26, -164 }, { 0, -222 } }, every = 12, size = 10, h = 0.6, wide = 3 } },
    rubbleTex = ROCK,
    rubble = { { -150, 176, 14, 8, s = 4 }, { 150, 176, 12, 7, s = 4 }, { -150, -236, 12, 8, s = 4 }, { 150, -236, 12, 7, s = 4 },
      { -160, 70, 8, 5, s = 3 }, { 160, -10, 8, 5, s = 3 }, { 160, -170, 8, 5, s = 3 }, { -160, -180, 8, 5, s = 3 }, { -56, -250, 8, 5, s = 3 }, { 56, -250, 8, 5, s = 3 },
      { 64, 118, 9, 6, s = 3.2 }, { 56, -82, 7, 5, s = 2.6 }, { -112, -118, 8, 5, s = 3 }, { -96, 60, 6, 4, s = 2.4 } },
    flies = { { -150, -230, 150, 170, 18, 5, 24, c = { 200, 255, 140 } } },
    carvings = {
      { x = -169.4, y = 50, z = 0, f = 90, s = 16, g = "bird", lit = { flag = "i4.asked" }, glow = 0.7 },
      { x = 169.4, y = 50, z = -60, f = 270, s = 16, g = "wave", lit = { flag = "i4.asked" }, glow = 0.7 },
    },
    glows = {
      { 132, 6, -10, 9, c = { 1.0, 0.85, 0.4 }, a = 0.6, pulse = 1.8, when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom3", is = false }, { flag = "light.night" } } } }, -- light3: a NIGHTBLOOM
      -- the clear spring's cold light; the GLOWCAP patches (green-gold) while SQ26 wants them; the second page
      { 110, 4, 40, 20, c = { 0.6, 0.95, 1.0 }, a = 0.22, pulse = 0.8 },
      { -130, 4, 120, 7, c = { 0.75, 1.0, 0.5 }, a = 0.55, pulse = 2.2, when = { all = { { flag = "sq26.asked" }, { flag = "sq26.moss1", is = false } } } },
      { 140, 4, -60, 7, c = { 0.75, 1.0, 0.5 }, a = 0.55, pulse = 2.6, when = { all = { { flag = "sq26.asked" }, { flag = "sq26.moss2", is = false } } } },
      { -120, 4, -170, 7, c = { 0.75, 1.0, 0.5 }, a = 0.55, pulse = 2.0, when = { all = { { flag = "sq26.asked" }, { flag = "sq26.moss3", is = false } } } },
      { 60, 8, -190, 6, c = { 1.0, 0.9, 0.6 }, a = 0.5, pulse = 3, when = { all = { { flag = "sq28.asked" }, { flag = "sq28.page2", is = false } } } },
      { 0, 34, -200, 10, c = { 1.0, 0.8, 0.45 }, a = 0.3, pulse = 1.4 },
    },
    shafts = { { -40, 60, 10, 110, a = 0.07, c = { 230, 255, 210 } }, { 70, -120, 8, 110, a = 0.06, c = { 230, 255, 210 } } },
    mist = { { 110, 40, 40, y = 2, c = { 0.7, 0.85, 0.9 }, a = 0.12 }, { -70, -40, 40, y = 2, c = { 0.55, 0.6, 0.45 }, a = 0.12 } },
  },
  obstacles = {
    { id = "spring", kind = "water", x = 110, y = 0, z = 40, r = 24 },
    { id = "mud_pool", kind = "water", x = -70, y = 0, z = -40, r = 26 },
    { id = "deep_pool", kind = "water", x = 76, y = 0, z = -130, r = 18 },
    { id = "roots_sign", kind = "sign", x = 40, y = 0, z = 160, f = 0, look = "i4.roots_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i4_dolan", char = 20, x = 40, y = 0, z = 74, f = 270, trainer = "i4.dolan", sight = 56, name = "i4.dolan_name" },
    { id = "i4_vante", char = 30, x = -50, y = 0, z = -196, f = 90, trainer = "i4.vante", sight = 64, name = "i4.vante_name" },
  },
  triggers = {
    { id = "sq25_p3", x = -106, y = 0, z = 70, w = 10, d = 10, script = "sq25.plank3", when = { all = { { flag = "sq25.asked" }, { flag = "sq25.plank3", is = false } } } }, -- light3
    { id = "sq29_b3", x = 130, y = 0, z = -14, w = 10, d = 10, script = "sq29.bloom3", when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom3", is = false }, { flag = "light.night" } } } }, -- light3
    { id = "i4_roots_in", x = 0, y = 0, z = 166, w = 40, d = 14, script = "i4.roots" },
    { id = "i4_roots_end", x = 0, y = 0, z = -226, w = 40, d = 12, script = "i4.roots_end" },
    { id = "sq24_spring", x = 78, y = 0, z = 40, w = 8, d = 14, script = "sq24.spring" },
    { id = "sq26_m1", x = -130, y = 0, z = 120, w = 10, d = 10, script = "sq26.moss1", when = { flag = "sq26.asked" } },
    { id = "sq26_m2", x = 140, y = 0, z = -60, w = 10, d = 10, script = "sq26.moss2", when = { flag = "sq26.asked" } },
    { id = "sq26_m3", x = -120, y = 0, z = -170, w = 10, d = 10, script = "sq26.moss3", when = { flag = "sq26.asked" } },
    { id = "sq28_p2", x = 60, y = 0, z = -190, w = 10, d = 10, script = "sq28.page2", when = { flag = "sq28.asked" } },
    { id = "i4_aid_roots", x = 120, y = 0, z = -214, w = 12, d = 10, script = "i4.first_aid" },
  },
  zones = { { id = "i4_roots_wild", x = 0, y = 0, z = -30, w = 150, d = 120, h = 30, table = "dex_areas.relic_hollow_day", night = "dex_areas.relic_hollow_night", rate = 0.035 } },
  props = {
    { id = "sq25_plank3", piece = "relic_forest.plank_mossy", x = -104, y = 0, z = 70, f = 80, solid = false, when = { all = { { flag = "sq25.asked" }, { flag = "sq25.plank3", is = false } } } }, -- light3: SQ25
    { id = "sq29_bloom3", piece = "relic_forest.tall_plants", x = 132, y = 0, z = -10, f = 0, solid = false, when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom3", is = false }, { flag = "light.night" } } } }, -- light3: SQ29
    -- the roots that broke through: tall roots at the walls, knots, hanging roots, a fallen hollow log
    -- (agate.root_tall_* hang from the village's ledges: here they read as stubs - the sanctuary's trunks stand in as the
    -- roots that came down through the rock, by reference)
    { id = "root_t2", piece = "relic_forest.trunk_thick", x = 150, y = 0, z = 80, f = 0, scale = 0.8 },
    { id = "root_t3", piece = "relic_forest.trunk_tall", x = -156, y = 0, z = -60, f = 0, scale = 0.9 },
    { id = "root_t4", piece = "relic_forest.trunk_thick", x = 154, y = 0, z = -200, f = 0, scale = 0.8 },
    { id = "root_t5", piece = "relic_forest.trunk_tall", x = 156, y = 0, z = -110, f = 0, scale = 0.8 },
    { id = "root_t6", piece = "relic_forest.trunk_tall", x = -150, y = 0, z = -210, f = 0, scale = 0.8 },
    { id = "root_knot1", piece = "agate.root_knot", x = -84, y = 0, z = 112, f = 0, scale = 0.45 },
    { id = "root_knot2", piece = "agate.root_knot", x = 120, y = 0, z = -40, f = 0, scale = 0.45 },
    { id = "root_hang1", piece = "agate.root_hanging", x = -20, y = 60, z = 40, f = 0, solid = false },
    { id = "root_hang2", piece = "agate.root_hanging", x = 40, y = 60, z = -60, f = 0, solid = false },
    { id = "root_hang3", piece = "agate.root_hanging", x = -90, y = 60, z = -140, f = 0, solid = false },
    { id = "hollow_log", piece = "relic_forest.hollow_log", x = -126, y = 0, z = 70, f = 0, scale = 0.6 },
    { id = "ferns1", piece = "mt_battle.fern_cluster_a", x = -140, y = 0, z = 100, f = 0, solid = false },
    { id = "ferns2", piece = "mt_battle.fern_cluster_a", x = 130, y = 0, z = -20, f = 0, solid = false },
    { id = "ferns3", piece = "mt_battle.fern_cluster_a", x = -40, y = 0, z = -130, f = 0, solid = false },
    { id = "mossrock4", piece = "relic_forest.rock_moss_b", x = -150, y = 0, z = 10, f = 0, scale = 1.0 },
    { id = "mossrock5", piece = "relic_forest.rock_moss_a", x = 40, y = 0, z = 150, f = 0, scale = 0.7 },
    { id = "plants3", piece = "relic_forest.tall_plants", x = 90, y = 0, z = 14, f = 0, solid = false },
    { id = "plants4", piece = "relic_forest.tall_plants", x = -46, y = 0, z = -60, f = 0, solid = false },
    { id = "mossrock1", piece = "relic_forest.rock_moss_a", x = 100, y = 0, z = 84, f = 0, scale = 0.8 },
    { id = "mossrock2", piece = "relic_forest.rock_moss_b", x = -96, y = 0, z = -84, f = 0, scale = 0.9 },
    { id = "mossrock3", piece = "relic_forest.rock_moss_a", x = 106, y = 0, z = -162, f = 0, scale = 0.8 },
    { id = "reeds1", piece = "relic_forest.tall_plants", x = 134, y = 0, z = 20, f = 0, solid = false },
    { id = "reeds2", piece = "relic_forest.tall_plants", x = -100, y = 0, z = -20, f = 0, solid = false },
    { id = "curl1", piece = "relic_forest.root_curl", x = 44, y = 0, z = 110, f = 0, scale = 0.6, solid = false },
    { id = "snake1", piece = "relic_forest.root_snake", x = -60, y = 0, z = -160, f = 0, scale = 0.6, solid = false },
    { id = "thorn", piece = "relic_forest.thorn_plant", x = 150, y = 0, z = -100, f = 0, scale = 1.0 },
    { id = "lamp_n", piece = "lights.barrel_lantern", x = 30, y = 0, z = -226, f = 0, solid = false },
    { id = "lamp_s", piece = "lights.barrel_lantern", x = -30, y = 0, z = 190, f = 0, solid = false },
    -- light4: more life along the walls (ferns, flowering plants, mossy stones clustered at the roots' feet)
    { id = "l4_fern1", piece = "mt_battle.fern_cluster_b", x = -152, y = 0, z = 36, f = 0, solid = false },
    { id = "l4_fern2", piece = "mt_battle.fern_cluster_a", x = 154, y = 0, z = -40, f = 0, solid = false },
    { id = "l4_fern3", piece = "mt_battle.fern_cluster_b", x = -140, y = 0, z = -228, f = 0, solid = false },
    { id = "l4_fern4", piece = "mt_battle.fern_cluster_a", x = 140, y = 0, z = 150, f = 0, solid = false },
    { id = "l4_fern5", piece = "mt_battle.fern_cluster_b", x = -96, y = 0, z = -70, f = 0, solid = false },
    { id = "l4_fern6", piece = "mt_battle.fern_cluster_a", x = 94, y = 0, z = -150, f = 0, solid = false },
    { id = "l4_flow1", piece = "mt_battle.flower_pink", x = -146, y = 0, z = 20, f = 0, solid = false },
    { id = "l4_flow2", piece = "mt_battle.flower_orange", x = 146, y = 0, z = -86, f = 0, solid = false },
    { id = "l4_leaf1", piece = "mt_battle.leaf_plant", x = 82, y = 0, z = 70, f = 0, solid = false },
    { id = "l4_leaf2", piece = "mt_battle.leaf_plant", x = -100, y = 0, z = -10, f = 0, solid = false },
    { id = "l4_mound1", piece = "relic_forest.mound_moss", x = -152, y = 0, z = -100, f = 0, scale = 0.6, solid = false },
    { id = "l4_mound2", piece = "relic_forest.mound_moss", x = 152, y = 0, z = 40, f = 0, scale = 0.55, solid = false },
    { id = "l4_stump", piece = "agate.stump", x = -150, y = 0, z = 130, f = 0, scale = 0.5 },
    { id = "l4_hang4", piece = "agate.root_hanging", x = 110, y = 66, z = 100, f = 0, solid = false },
    { id = "l4_hang5", piece = "agate.root_hanging", x = -120, y = 66, z = -40, f = 0, solid = false },
    { id = "l4_reeds1", piece = "original.reeds", x = -96, y = 0, z = -70, f = 0, solid = false },
    { id = "l4_reeds2", piece = "original.reeds", x = 136, y = 0, z = 66, f = 0, solid = false },
    { id = "l4_rock6", piece = "relic_forest.rock_moss_b", x = -110, y = 0, z = 150, f = 40, scale = 0.7 },
    { id = "l4_rock7", piece = "relic_forest.rock_moss_a", x = 96, y = 0, z = 170, f = 0, scale = 0.6 },
    { id = "l4_fern7", piece = "mt_battle.fern_cluster_a", x = -80, y = 0, z = 150, f = 0, solid = false },
    { id = "l4_fern8", piece = "mt_battle.fern_cluster_b", x = 70, y = 0, z = 184, f = 0, solid = false },
    { id = "l4_fern9", piece = "mt_battle.fern_cluster_a", x = 70, y = 0, z = 112, f = 0, solid = false },
    { id = "l4_fern10", piece = "mt_battle.fern_cluster_b", x = 50, y = 0, z = -88, f = 0, solid = false },
    { id = "aid_basket", piece = "outskirt.crate_weathered_a", x = 136, y = 0, z = -226, f = 0, scale = 0.45 },
  },
  doors = {
    { id = "to_stair", x = 0, y = 0, z = 228, r = 10, to = { room = "plus:i4_stair", entry = 2 } },
    { id = "to_echo", x = 0, y = 0, z = -266, r = 10, to = { room = "plus:i4_echo", entry = 1 } },
  },
}
