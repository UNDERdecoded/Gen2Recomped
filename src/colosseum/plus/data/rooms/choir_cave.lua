-- COLOSSEUM+ KYOGRE round 3 room "plus:choir_cave": THE CHOIR CAVE, behind HOLLOWMERE's north great fall (user 2026-12-19:
-- "a hidden cave behind the waterfall to the north with a main quest in there"). The MAIN quest "The Drowned Choir" (ns
-- "choir", quests/choir.lua). A winding cave on five levels (plus/ocean/OceanShape; water-lit, not a box):
--   * THE FALL LEDGE (52): in from behind the curtain (the door, south-east) - the roar, the crew's rope;
--   * THE SLUICE GALLERY (32): down west and north along the wall. The founders split the cave's stream at a weir: two
--     SLUICE WHEELS turn two falls (PUZZLE 1, the falls you redirect): the GALLERY WHEEL swings the ARCH FALL aside (the way
--     into the grotto), the GROTTO WHEEL swings the STAIR FALL aside (the west stair down) - each fall pours somewhere else
--     when turned (ocean.falls `when`; OceanField locks);
--   * THE SPRING GROTTO (32): SCOUT HARL (+ Shadow CORSOLA), the GROTTO WHEEL (the arch first, then the stair: the arch's
--     wheel stands on the gallery side, the stair's in the grotto - never a way shut behind Wes);
--   * THE DROWNED FLOOR (12) round THE DROWNED POOL (a pit, 0): the DROWNED CAUSEWAY (12) crosses it - the pool breathes
--     with the mere's tide (PUZZLE 2, a tide-timed passage: lake.sheets + OceanField `tideBelow`): at high water the
--     causeway is under (shut), at low water it walks; the TIDE MARK on the wall says which;
--   * THE NORTH SHELF (12): SCOUT MIRREN (+ Shadow WHISCASH), up to THE CHOIR GATE (40) - the door to THE CHOIR.
-- Water-lit: teal glows on every pool, falls and springs, the sky's crack over the pool. Pieces by reference.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local W1 = { var = "choir.w1", eq = 1 }       -- the grotto wheel turned: the STAIR FALL swung aside
local W1N = { var = "choir.w1", eq = 0, default = 0 }
local W2 = { var = "choir.w2", eq = 1 }       -- the gallery wheel turned: the ARCH FALL swung aside
local W2N = { var = "choir.w2", eq = 0, default = 0 }
-- THE DROWNED POOL's outline (the pit; the lake draws over it and over the causeway when the tide is in)
local POOL = { { -150, -128 }, { -60, -122 }, { 20, -126 }, { 90, -124 }, { 170, -140 }, { 214, -182 }, { 206, -236 }, { 150, -258 }, { 60, -256 },
  { -20, -262 }, { -96, -244 }, { -150, -200 } }
return {
  kind = "room",
  id = "plus:choir_cave",
  base = "M1_houseA_1F",
  title = "THE CHOIR CAVE",
  -- 1 = in from behind HOLLOWMERE's fall; 2 = back from THE CHOIR
  entries = { { 70, 52, 276, 180 }, { 196, 40, -300, 0 } },
  ground = {
    seamFree = true, -- polishwrap1: the tiers drawn seam-free (polish/LevelSeamW: world-tiled tops, outline-only sides)
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -280, z0 = -360, x1 = 280, z1 = 470,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    polish = { faces = false, doorways = { { x = 196, z = -328, y = 40, f = 0, kind = "rock", w = 28, h = 32, depth = 8, s = "wall" } } }, -- polishB: THE CHOIR GATE framed in the north face (the door was a bare spot on the rock; polish/DoorwayB)
    clear = { 0.02, 0.05, 0.07 },
    light = { amb = { 0.42, 0.5, 0.56 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.62, 0.7 } },
      pts = { { 70, 90, 250, 0.7, 0.85, 1.0, k = { 1, 0.003, 0.00008 } }, { -150, 70, 160, 0.55, 0.85, 1.0, k = { 1, 0.003, 0.00008 } },
        { -80, 70, 90, 0.5, 0.95, 0.9, k = { 1, 0.003, 0.00008 } }, { 30, 60, -190, 0.45, 0.85, 1.0, k = { 1, 0.002, 0.00005 } },
        { 190, 80, -290, 1.0, 0.8, 0.5, k = { 1, 0.003, 0.00008 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        -- THE FALL LEDGE (52)
        { "poly", h = 52, pts = { { 30, 318 }, { 110, 318 }, { 150, 252 }, { 138, 186 }, { 72, 160 }, { 14, 176 }, { 0, 248 } } },
        { "disc", 22, 196, 30, h = 52 },
        -- THE SLUICE GALLERY (32): along the west wall
        { "path", h = 32, w = 56, pts = { { -44, 194 }, { -130, 210 }, { -204, 166 }, { -224, 76 }, { -214, -16 } } },
        { "disc", -212, -26, 40, h = 32 }, { "disc", -176, 214, 30, h = 32 },
        -- the ARCH (32) into THE SPRING GROTTO (32)
        { "path", h = 32, w = 32, pts = { { -206, 98 }, { -112, 96 } } },
        { "disc", -76, 98, 46, h = 32 }, { "disc", -36, 66, 28, h = 32 },
        -- THE DROWNED FLOOR (12): from the stair's foot and the grotto's ramp round the pool to THE NORTH SHELF
        { "path", h = 12, w = 60, pts = { { -212, -110 }, { -150, -96 }, { -80, -84 }, { -56, -56 } } },
        { "path", h = 12, w = 44, pts = { { -80, -84 }, { 0, -100 }, { 40, -104 } } },
        { "poly", h = 12, pts = { { -60, -270 }, { 20, -280 }, { 120, -276 }, { 214, -250 }, { 236, -200 }, { 244, -300 }, { 200, -326 }, { 80, -320 }, { -40, -306 } } },
        -- THE DROWNED POOL (0, a pit) and THE DROWNED CAUSEWAY (12) across it
        { "poly", h = 0, pts = POOL },
        { "path", h = 12, w = 28, pts = { { 40, -100 }, { 40, -284 } } },
        -- THE CHOIR GATE (40)
        { "disc", 196, -300, 30, h = 40 },
        -- rock teeth
        { "cut", -150, 40, 22 }, { "cut", -10, 120, 16 }, { "cut", 120, -60, 26 },
      },
      ramps = {
        { -44, 172, 8, 218, 32, 52, axis = "x" },          -- the fall ledge -> the sluice gallery
        { -236, -104, -188, -58, 12, 32, axis = "z" },     -- the west stair: the gallery -> the drowned floor (the STAIR FALL)
        { 128, -320, 176, -280, 12, 40, axis = "x" },      -- the north shelf -> the choir gate
      },
      face = { h = 80, over = 14, open = false, --[[ polishwrap1: 130 -> 80 (the 250 u look.cam still lost Wes behind the rock on the terraces / the gallery) ]] --[[ polishB r2: 220 -> 130 (the 220 u walls rose past the field camera: their leaning tops crossed the view as long dark slivers) ]] back = 30, amp = 16, scale = 30, low = 16, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK,
        tint = { 176, 206, 212 }, drips = 26, topDark = 0.6, seed = 131, strata = { period = 26, amp = 0.8, seam = 0.4, wave = 5 } },
      ledge = { amp = 5, tex = ROCK, tint = { 190, 220, 226 } },
    },
    -- the pool breathes with the mere's tide (the same clock, OceanRules.tide): 4.5 .. 13.5 - the causeway (12) under at
    -- high water; the lake over the pit and the causeway only (sheets: draw-only, nothing to SURF)
    tide = { period = 36, amp = 4.5 },
    lake = { water = {}, sheets = { POOL }, y = 9, minY = 0.4 },
    locks = {
      { id = "arch_fall", x0 = -160, z0 = 80, x1 = -140, z1 = 114, open = W2, line = "choir.arch_fall" },
      { id = "stair_fall", x0 = -244, z0 = -76, x1 = -180, z1 = -44, open = W1, line = "choir.stair_fall" },
      { id = "causeway_s", x0 = 24, z0 = -140, x1 = 56, z1 = -126, tideBelow = 0.6, line = "choir.causeway_under" },
      { id = "causeway_n", x0 = 24, z0 = -262, x1 = 56, z1 = -248, tideBelow = 0.6, line = "choir.causeway_under" },
    },
    falls = {
      { 80, 116, -150, 120, 32, axis = "z", dir = 1, reach = 6, when = W2N },            -- THE ARCH FALL across the arch
      { 60, 100, -256, 140, 32, axis = "z", dir = 1, reach = 8, when = W2 },             -- ... swung aside down the west wall
      { -240, -184, -66, 150, 32, reach = 6, when = W1N },                               -- THE STAIR FALL over the west stair
      { -200, -160, -152, 140, 0, axis = "z", dir = 1, reach = 10, when = W1 },          -- ... swung aside into the pool (its west wall)
      { -172, -146, 186, 150, 0, axis = "z", dir = -1, reach = 10 },                     -- the spring into the pool (its east wall)
    },
    shafts = { { x = 30, z = -190, r = 40, y0 = 2, y1 = 300, a = 0.6 } },               -- the crack over the pool
    boulders = {
      { 140, 270, 12, 9, y = 52 }, { -10, 230, 10, 7, y = 52 }, { -240, 180, 14, 10, y = 32 }, { -240, 10, 12, 8, y = 32 }, { -110, 70, 10, 7, y = 32 },
      { -190, -130, 12, 8, y = 12 }, { -110, -70, 10, 7, y = 12 }, { 230, -230, 12, 9, y = 12 }, { -50, -300, 12, 8, y = 12 }, { 100, -310, 10, 7, y = 12 },
      { -100, -170, 9, 6, y = 0 }, { 150, -200, 10, 7, y = 0 },
    },
    glows = {
      { 100, 60, 300, 12, c = { 0.5, 0.85, 1.0 } }, { -150, 40, 96, 8, c = { 0.4, 0.95, 1.0 }, pulse = 0.9 }, { -212, 40, -48, 8, c = { 0.4, 0.95, 1.0 }, pulse = 0.9 },
      { -76, 38, 100, 9, c = { 0.35, 1.0, 0.85 } }, { -20, 6, -190, 16, c = { 0.3, 0.85, 1.0 }, pulse = 0.6 }, { 120, 6, -200, 14, c = { 0.3, 0.85, 1.0 }, pulse = 0.7 },
      { 150, 18, -262, 9, c = { 0.5, 0.9, 1.0 } }, { 196, 46, -300, 8, c = { 1.0, 0.8, 0.5 } }, { -100, 6, -132, 8, c = { 0.5, 0.9, 1.0 } },
    },
  },
  look = { cam = { dist = 250, pitch = 0.82 } },
  obstacles = {
    { id = "choir_tidemark", kind = "sign", x = -20, y = 12, z = -104, f = 180, look = "choir.tidemark", piece = "desert.stone_a" },
    { id = "choir_weirsign", kind = "sign", x = -196, y = 32, z = 230, f = 160, look = "choir.weir_sign", piece = "desert.shrine_tablet" },
  },
  npcs = {
    { id = "choir_harl", char = 29, x = -60, y = 32, z = 120, f = 250, trainer = "choir.harl", sight = 70, name = "choir.harl_name" },
    { id = "choir_mirren", char = 49, x = 90, y = 12, z = -290, f = 180, trainer = "choir.mirren", sight = 70, name = "choir.mirren_name" },
  },
  triggers = {
    { id = "choir_arrive", x = 70, y = 52, z = 250, w = 70, d = 16, h = 30, script = "choir.arrive", when = { flag = "choir.arrived", is = false } },
    { id = "choir_wheel2", x = -176, y = 32, z = 214, w = 18, d = 18, h = 30, script = "choir.wheel2" },
    { id = "choir_wheel1", x = -92, y = 32, z = 122, w = 18, d = 18, h = 30, script = "choir.wheel1" },
    { id = "choir_floor", x = -150, y = 12, z = -96, w = 60, d = 20, h = 30, script = "choir.floor", when = { flag = "choir.floor", is = false } },
    { id = "choir_tidemark_read", x = -20, y = 12, z = -86, w = 22, d = 10, h = 30, script = "choir.tide_mark" },
    { id = "choir_crossed", x = 40, y = 12, z = -300, w = 60, d = 16, h = 30, script = "choir.crossed", when = { flag = "choir.crossed", is = false } },
    { id = "choir_rest", x = 10, y = 12, z = -300, w = 20, d = 16, h = 30, script = "choir.rest" },
  },
  props = {
    -- the fall ledge: the crew's rope and lanterns, the founders' worn steps
    { id = "l_rope", piece = "original2.rope_coil", x = 120, y = 52, z = 230, f = 30, solid = false },
    { id = "l_lamp1", piece = "lights.barrel_lantern", x = 30, y = 52, z = 290, f = 0, solid = false },
    { id = "l_lamp2", piece = "lights.barrel_lantern", x = 130, y = 52, z = 200, f = 0, solid = false },
    { id = "l_crate", piece = "pyrite.crate_pair", x = 120, y = 52, z = 270, f = 80, scale = 0.7 },
    { id = "l_col", piece = "original3.ruin_column", x = 20, y = 52, z = 210, f = 20, scale = 0.7 },
    { id = "l_reeds", piece = "original.reeds", x = 100, y = 52, z = 300, f = 0, solid = false },
    -- the sluice gallery: the weir's tablets, the GALLERY WHEEL, the crew's planks
    { id = "g_wheel2", piece = "outskirt.wagon_wheel", x = -192, y = 32, z = 228, f = 70, scale = 0.9 },
    { id = "g_col1", piece = "original3.ruin_column", x = -236, y = 32, z = 120, f = 0, scale = 0.8 },
    { id = "g_col2", piece = "original3.ruin_column", x = -238, y = 32, z = 30, f = 0, scale = 0.8 },
    { id = "g_plank", piece = "relic_forest.plank_mossy", x = -120, y = 32, z = 220, f = 70, solid = false },
    { id = "g_lamp", piece = "lights.barrel_lantern", x = -232, y = 32, z = -30, f = 0, solid = false },
    { id = "g_crys1", piece = "legends.crystal_cluster", x = -244, y = 32, z = 70, f = 0 }, -- cpmap1: real crystals (Realgam's marble pillars with their dark baked reflection stood here)
    { id = "g_coral", piece = "original.coral_rock", x = -100, y = 32, z = 190, f = 40, scale = 0.8 },
    { id = "g_reeds", piece = "original.reeds", x = -200, y = 32, z = 0, f = 0, solid = false },
    -- the spring grotto: the GROTTO WHEEL, the spring's crystals and weed
    { id = "s_wheel1", piece = "outskirt.wagon_wheel", x = -106, y = 32, z = 134, f = 20, scale = 0.9 },
    { id = "s_crys1", piece = "legends.crystal_cluster", x = -30, y = 32, z = 82, f = 40, scale = 1.1 }, -- cpmap1
    { id = "s_crys2", piece = "legends.crystal_cluster", x = -60, y = 32, z = 56, f = 150, scale = 0.8 }, -- cpmap1
    { id = "s_barn", piece = "original3.barnacle_rock", x = -110, y = 32, z = 60, f = 0, scale = 0.7 },
    { id = "s_weed", piece = "original.seaweed", x = -40, y = 32, z = 120, f = 0, solid = false },
    { id = "s_crate", piece = "pyrite.crates_low", x = -20, y = 32, z = 96, f = 200, scale = 0.7 },
    -- the drowned floor: the founders' columns at the pool's edge, the crew's lanterns, reeds
    { id = "f_col1", piece = "original3.ruin_column", x = -170, y = 12, z = -140, f = 0, scale = 0.8 },
    { id = "f_col2", piece = "original3.ruin_column", x = 0, y = 12, z = -118, f = 0, scale = 0.7 },
    { id = "f_reeds1", piece = "original.reeds", x = -120, y = 12, z = -108, f = 0, solid = false },
    { id = "f_reeds2", piece = "original.reeds", x = 80, y = 12, z = -112, f = 0, solid = false },
    { id = "f_lamp", piece = "lights.barrel_lantern", x = -60, y = 12, z = -110, f = 0, solid = false },
    { id = "f_coral", piece = "original.coral_rock", x = -210, y = 12, z = -126, f = 90, scale = 0.7 },
    -- the north shelf and the choir gate
    { id = "n_col1", piece = "original3.ruin_column", x = 170, y = 40, z = -326, f = 0, scale = 0.8 },
    { id = "n_col2", piece = "original3.ruin_column", x = 222, y = 40, z = -326, f = 0, scale = 0.8 },
    { id = "n_crates", piece = "pyrite.crate_stack_a", x = -30, y = 12, z = -294, f = 30, scale = 0.7 },
    { id = "n_lamp", piece = "lights.barrel_lantern", x = 60, y = 12, z = -312, f = 0, solid = false },
    { id = "n_reeds", piece = "original.reeds", x = 0, y = 12, z = -278, f = 0, solid = false },
    { id = "n_crys", piece = "legends.crystal_cluster", x = 236, y = 12, z = -270, f = 90 }, -- cpmap1
  },
  finds = {
    { id = "choir_f1", x = -84, z = 76, item = 107, n = 1 },                  -- BIG PEARL (the spring grotto) -- polishwrap1: was -30, 110 = past the grotto's edge against the rock tooth (no free cell to reach it)
    { id = "choir_f2", x = -226, z = -18, item = 33, n = 2, hidden = true },  -- REVIVAL HERB x2 (the gallery's end, hidden) -- polishwrap1: off the rock's edge (was -236, -10)
    { id = "choir_f3", x = 220, z = -240, item = 109, n = 1 },                -- STAR PIECE (the north shelf)
  },
  doors = {
    { id = "to_mere", x = 70, y = 52, z = 310, r = 12, to = { room = "plus:hollowmere", entry = 6 } },
    { id = "to_choir", x = 196, y = 40, z = -326, r = 12, to = { room = "plus:choir_heart", entry = 1 } },
  },
}
