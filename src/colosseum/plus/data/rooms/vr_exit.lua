-- COLOSSEUM+ CPLUS-LEAGUE-4 (tag "-- league4") room "plus:vr_exit": VICTORY ROAD's EXIT - THE LAST CLIMB (COLOSSEUM_PLUS.md
-- 50.3 / 50.8 round 3). The rangers' rope line (rigged by TAMSIN once HOLLIS is beaten: `league.vr_part3`) comes up the GREAT
-- FACE from THE WELLSPRING's head onto the ROPE LEDGE (south, the line's stakes and lantern); the cave climbs on in two
-- ramps - the ledge (0) -> the SCREE GALLERY (20) -> the HIGH WAY (40) - to the CAVE MOUTH in the north wall, where the
-- daylight comes in. ACE TRAINER CORWIN keeps the high way (the last trainer of the road). Out of the mouth: THE LEAGUE
-- PLAZA (plus:league_plaza) on the mesa's crown. No FLY point (FLY never lands in caves).
-- A NEW layout (plus/ocean/OceanShape: three tiers joined by two ramps) ASSEMBLED BY REFERENCE (the Kyogre caves' rock,
-- Phenac's sand, the library's cave mouth, lanterns, rope, crates, desert rocks). Original data only.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local LOW, MID, TOP = 0, 20, 40
local LEDGE = { { -200, 280 }, { -120, 300 }, { 40, 296 }, { 170, 270 }, { 210, 190 }, { 180, 124 }, { 60, 118 }, { -80, 128 }, { -190, 160 } }
local SCREE = { { -214, 104 }, { -60, 96 }, { 40, 88 }, { 120, 60 }, { 204, 40 }, { 214, -40 }, { 150, -84 }, { 20, -72 }, { -120, -60 }, { -222, -10 } }
local HIGH = { { -206, -112 }, { -80, -102 }, { 40, -112 }, { 124, -130 }, { 146, -200 }, { 96, -252 }, { 30, -268 }, { -30, -268 }, { -120, -240 }, { -212, -180 } }
return {
  kind = "room",
  id = "plus:vr_exit",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - THE LAST CLIMB",
  densityClass = "cave",
  -- 1 = up the rope line from THE WELLSPRING (the rope ledge); 2 = back in from THE LEAGUE PLAZA (the mouth)
  entries = { { 0, LOW, 262, 180 }, { 0, TOP, -286, 0 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -250, z0 = -350, x1 = 250, z1 = 320,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.03, 0.03, 0.035 },
    light = { amb = { 0.4, 0.38, 0.38 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.48, 0.46 } },
      pts = { { 0, 30, 270, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } }, { 140, 40, 40, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } },
        { -150, 60, -100, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } },
        { 0, 110, -280, 1.0, 0.96, 0.86, k = { 1, 0.0016, 0.00002 } } } }, -- the daylight through the mouth
  },
  ocean = {
    shape = {
      cell = 8, simplify = 5, smoothTops = true,
      areas = {
        { "poly", h = LOW, pts = LEDGE },                                  -- THE ROPE LEDGE (the line's top)
        { "poly", h = MID, pts = SCREE },                                  -- THE SCREE GALLERY
        { "poly", h = TOP, pts = HIGH },                                   -- THE HIGH WAY
        { "path", h = TOP, w = 46, pts = { { 0, -250 }, { 0, -322 } } },   -- the way out to the CAVE MOUTH
        { "path", h = LOW, w = 40, pts = { { 0, 280 }, { 0, 312 } } },     -- the rope line's head (the way back down)
        -- alcoves and nooks (the shape standard)
        { "disc", -190, 230, 22, h = LOW }, { "disc", 196, 230, 18, h = LOW }, { "disc", 100, 300, 14, h = LOW },
        { "disc", -214, 50, 20, h = MID }, { "disc", 210, -20, 18, h = MID }, { "disc", 90, -60, 16, h = MID },
        { "disc", -200, -150, 20, h = TOP }, { "disc", 130, -180, 18, h = TOP }, { "disc", -90, -250, 14, h = TOP },
      },
      ramps = {
        { 112, 44, 164, 132, MID, LOW, axis = "z" },     -- ledge -> scree (east; overlaps both tiers' edges)
        { -160, -120, -116, -28, TOP, MID, axis = "z" }, -- scree -> high way (west)
      },
      -- league4 p4b: the ramps' flanks drawn low (tall faces either side of a ramp stood over it as dark wedges)
      lowIn = { { 96, 24, 180, 150 }, { -176, -140, -100, -10 } },
      face = { crown = 22, h = 120, over = 20, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 170, 158, 146 }, drips = 24, topDark = 0.7, seed = 507,
        strata = { period = 26, amp = 0.8, seam = 0.4, wave = 5 } },
      ledge = { amp = 6, tex = ROCK, tint = { 180, 168, 154 } },
    },
    boulders = {
      { -196, 180, 12, 8, y = LOW }, { 186, 200, 10, 7, y = LOW }, { -200, 60, 12, 8, y = MID }, { 196, 0, 12, 8, y = MID },
      { -190, -200, 12, 8, y = TOP }, { 120, -220, 10, 7, y = TOP },
    },
    glows = {
      { 0, 6, 270, 10, c = { 1.0, 0.78, 0.45 } }, { 140, 26, 40, 9, c = { 1.0, 0.78, 0.45 } }, { -150, 46, -100, 9, c = { 1.0, 0.78, 0.45 } },
      { 0, 60, -300, 30, c = { 1.0, 0.95, 0.82 }, a = 0.45, pulse = 0.3 },  -- the mouth's daylight
    },
  },
  look = { cam = { dist = 250, pitch = 0.82 },
    mist = { { x = 0, z = -290, r = 50, y = 46, c = { 1.0, 0.96, 0.86 }, a = 0.22 } },
    dust = { rate = 6, x0 = -240, z0 = -340, x1 = 240, z1 = 300, h = 120, c = { 1.0, 0.92, 0.8 }, a = 0.24, wind = 0.5 } },
  zones = { { id = "vr_exit_wild", x = 0, y = MID, z = 20, w = 200, d = 80, h = 30, table = "league.vr6", rate = 0.05 } },
  obstacles = {
    { id = "ve_sign", kind = "sign", x = 60, y = LOW, z = 240, f = 0, look = "league.ve_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "ve_ace", char = 7, x = 50, y = TOP, z = -214, f = 270, trainer = "league.vr_ace_corwin", sight = 70, name = "league.vr_ace_corwin_name" },
  },
  triggers = {
    { id = "ve_rope", x = -30, y = LOW, z = 296, w = 16, d = 10, h = 30, script = "league.ve_rope", uxHint = { icon = "look" } },
  },
  props = {
    -- THE ROPE LEDGE: the line's stakes, a coil, lanterns, the rangers' cache
    { id = "ve_ladder", piece = "ship_k11.rope_ladder", x = 0, y = LOW, z = 316, f = 0, solid = false },
    { id = "ve_coil", piece = "original2.rope_coil", x = -30, y = LOW, z = 290, f = 20, solid = false },
    { id = "ve_lan1", piece = "original3.lantern_post", x = -26, y = LOW, z = 300, f = 0, solid = false },
    { id = "ve_lan2", piece = "original3.lantern_post", x = 26, y = LOW, z = 300, f = 0, solid = false },
    { id = "ve_cache", piece = "pyrite.crate_pair", x = 130, y = LOW, z = 250, f = 200, scale = 0.7 },
    { id = "ve_lan3", piece = "lights.barrel_lantern", x = 150, y = LOW, z = 150, f = 0, solid = false },
    { id = "ve_rk1", piece = "desert.rock_cluster", x = -100, y = LOW, z = 200, f = 30, scale = 0.8 },
    { id = "ve_rk2", piece = "desert.boulder_d", x = 60, y = LOW, z = 170, f = 120, scale = 0.9 },
    { id = "ve_rk3", piece = "relic_forest.rock_moss_a", x = -160, y = LOW, z = 250, f = 200, scale = 0.8 },
    { id = "ve_rk4", piece = "desert.rock_pair_low", x = 100, y = LOW, z = 280, f = 10, scale = 0.7 },
    { id = "ve_fern1", piece = "mt_battle.fern_cluster_a", x = -60, y = LOW, z = 270, f = 0, solid = false },
    -- THE SCREE GALLERY: rubble, a ruin column, a lantern by the ramp up
    { id = "ve_col1", piece = "original3.ruin_column", x = -180, y = MID, z = 80, f = 10, scale = 1.0 },
    { id = "ve_shard1", piece = "desert.rock_shards", x = 40, y = MID, z = 40, f = 60, scale = 0.7, solid = false },
    { id = "ve_shard2", piece = "desert.rock_shards", x = -60, y = MID, z = -20, f = 200, scale = 0.6, solid = false },
    { id = "ve_rk5", piece = "desert.rock_cluster", x = 150, y = MID, z = -40, f = 200, scale = 0.8 },
    { id = "ve_rk6", piece = "desert.boulder_g", x = -100, y = MID, z = 50, f = 160, scale = 0.8 },
    { id = "ve_rk7", piece = "desert.rock_pair_low", x = 60, y = MID, z = -40, f = 60, scale = 0.7 },
    { id = "ve_rk8", piece = "relic_forest.rock_moss_b", x = -20, y = MID, z = 70, f = 0, scale = 0.7 },
    { id = "ve_lan4", piece = "original3.lantern_post", x = -110, y = MID, z = -40, f = 0, solid = false },
    -- br4a (walk 0.96, no landmark in the gallery's middle): a fallen slab outcrop and rubble round it
    { id = "ve_slab", piece = "desert.rock_blocks", x = 30, y = MID, z = 60, f = 20, scale = 1.0 },
    { id = "ve_rk12", piece = "desert.boulder_g", x = -50, y = MID, z = 20, f = 70, scale = 0.9 },
    { id = "ve_slab2", piece = "desert.rock_blocks", x = -26, y = MID, z = 48, f = 200, scale = 0.9 }, -- br4b: a landmark in the zoom frame
    { id = "ve_rk13", piece = "desert.rock_cluster", x = 90, y = MID, z = 10, f = 140, scale = 0.7 },
    { id = "ve_col2", piece = "original3.ruin_column", x = -60, y = MID, z = 80, f = 40, scale = 1.5, coll = { "cyl", r = 7 } }, -- league4 br4d (zoom landmarks 0 at -42,88): the column up to x1.5, a landmark
    { id = "ve_hang1", piece = "agate.root_hanging", x = 40, y = 86, z = 20, f = 0, scale = 1.4, solid = false },
    -- THE HIGH WAY: the cave mouth, the daylight, dry grass blown in
    { id = "ve_mouth", piece = "road_pola.cave_mouth_sand", x = 0, y = TOP, z = -326, f = 0, scale = 1.3, solid = false },
    { id = "ve_grass1", piece = "original3.dry_grass", x = -40, y = TOP, z = -250, f = 0, solid = false },
    { id = "ve_grass2", piece = "original3.dry_grass", x = 50, y = TOP, z = -262, f = 90, solid = false },
    { id = "ve_shrub", piece = "original.desert_shrub", x = 70, y = TOP, z = -240, f = 0, solid = false },
    { id = "ve_rk9", piece = "desert.boulder_d", x = -150, y = TOP, z = -150, f = 80, scale = 0.9 },
    { id = "ve_rk10", piece = "desert.rock_cluster", x = 90, y = TOP, z = -150, f = 0, scale = 0.8 },
    { id = "ve_rk11", piece = "desert.rock_pair_low", x = -60, y = TOP, z = -200, f = 40, scale = 0.8 },
    { id = "ve_lan5", piece = "original3.lantern_post", x = -30, y = TOP, z = -280, f = 0, solid = false },
  },
  finds = {
    { id = "ve_f1", x = -206, z = 44, item = 19, n = 1 },                   -- FULL RESTORE (the gallery's west alcove)
    { id = "ve_f2", x = 132, z = -184, item = 37, n = 1, hidden = true },   -- MAX ELIXIR (the high way's east nook, hidden)
  },
  doors = {
    { id = "ve_down", x = 0, y = LOW, z = 306, r = 12, to = { room = "plus:vr_spring", entry = 2 } },
    { id = "ve_out", x = 0, y = TOP, z = -314, r = 12, to = { room = "plus:league_plaza", entry = 1 } },
  },
}
