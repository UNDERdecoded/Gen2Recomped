-- COLOSSEUM+ KYOGRE round 3 room "plus:choir_heart": THE CHOIR, the heart of the cave behind HOLLOWMERE's north fall ("The
-- Drowned Choir", ns "choir"). A round hall that climbs round THE CHOIR POOL (a pit; the lake over it) on four levels
-- (plus/ocean/OceanShape, not a box):
--   * THE HALL (12): in from the CHOIR CAVE (south); the CHOIR STONE (the song's rule), two ECHO BASINS;
--   * THE WEST TERRACE (28): the founders' MURALS, an ECHO BASIN, SKY CREWMAN TOLLY;
--   * THE NORTH-EAST TERRACE (44): the last ECHO BASIN; the CHOIR DOOR - shut until the song is sung (PUZZLE 3, the ECHO
--     BASINS: each basin answers with a number of echoes; sing them as the water falls - from the most echoes to the fewest);
--   * THE FOUNDERS' CHAMBER (60): the founders' altar and their SKY CHART; PILOT QUILLON of the Collector's sky crew
--     (+ Shadow PELIPPER) prying at it - the quest's boss and its scenes (plus/scene/SceneCam shots on subjects).
-- Water-lit: the pool's glow, the basins', the founders' lamps. Pieces by reference.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local STONE = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 24 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local SONG = { flag = "choir.song" }
local POOL = { { -84, 196 }, { 0, 206 }, { 64, 200 }, { 112, 132 }, { 84, 62 }, { 10, 44 }, { -70, 66 }, { -112, 132 } }
return {
  kind = "room",
  id = "plus:choir_heart",
  base = "M1_houseA_1F",
  title = "THE CHOIR",
  -- 1 = in from the CHOIR CAVE (south); 2 = the founders' chamber
  entries = { { 0, 12, 262, 180 }, { 90, 60, -240, 0 } },
  ground = {
    seamFree = true, -- polishwrap1: the tiers drawn seam-free (polish/LevelSeamW: world-tiled tops, outline-only sides)
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -280, z0 = -340, x1 = 280, z1 = 460,
    wallH = -2,
    dress = { floor = PAVE, wall = ROCK, trim = STONE, plate = PAVE },
    clear = { 0.02, 0.05, 0.07 },
    light = { amb = { 0.44, 0.5, 0.56 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.62, 0.7 } },
      pts = { { 0, 60, 130, 0.45, 0.85, 1.0, k = { 1, 0.002, 0.00005 } }, { -190, 70, -60, 0.6, 0.85, 1.0, k = { 1, 0.003, 0.00008 } },
        { 120, 90, -120, 0.6, 0.85, 1.0, k = { 1, 0.003, 0.00008 } }, { 90, 110, -270, 1.0, 0.82, 0.55, k = { 1, 0.003, 0.00008 } },
        { 0, 60, 250, 0.9, 0.8, 0.6, k = { 1, 0.003, 0.00008 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        -- THE HALL (12) and its porch
        { "poly", h = 12, pts = { { -150, 252 }, { 150, 252 }, { 212, 170 }, { 222, 60 }, { 150, 8 }, { 60, -10 }, { -60, -10 }, { -164, 22 }, { -222, 120 }, { -202, 214 } } },
        { "poly", h = 12, pts = { { -60, 246 }, { 60, 246 }, { 28, 300 }, { -28, 300 } } },
        -- THE CHOIR POOL (0, a pit)
        { "poly", h = 0, pts = POOL },
        -- THE WEST TERRACE (28)
        { "poly", h = 28, pts = { { -232, 30 }, { -168, 4 }, { -112, -50 }, { -94, -132 }, { -150, -154 }, { -238, -140 }, { -264, -40 } } },
        -- THE NORTH-EAST TERRACE (44)
        { "poly", h = 44, pts = { { -70, -86 }, { 40, -64 }, { 140, -52 }, { 222, -92 }, { 232, -172 }, { 150, -204 }, { 40, -196 }, { -70, -160 } } },
        -- THE FOUNDERS' CHAMBER (60)
        { "disc", 90, -270, 56, h = 60 }, { "disc", 30, -282, 30, h = 60 }, { "disc", 150, -282, 30, h = 60 },
      },
      ramps = {
        { -214, 4, -170, 48, 28, 12, axis = "z" },     -- the hall -> the west terrace
        { -104, -132, -66, -92, 28, 44, axis = "x" },  -- the west terrace -> the north-east terrace
        { 70, -236, 110, -196, 60, 44, axis = "z" },   -- the north-east terrace -> the founders' chamber (the CHOIR DOOR at its foot)
      },
      face = { h = 80, over = 12, open = false, --[[ polishwrap1: 130 -> 80 (the 250 u look.cam still lost Wes behind the rock on the terraces / the gallery) ]] --[[ polishB r2: 220 -> 130 (the 220 u walls rose past the field camera: their leaning tops crossed the view as long dark slivers) ]] back = 30, amp = 14, scale = 30, low = 16, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK,
        tint = { 182, 208, 214 }, drips = 22, topDark = 0.55, seed = 137, strata = { period = 24, amp = 0.8, seam = 0.4, wave = 5 } },
      ledge = { amp = 3, tex = STONE, tint = { 214, 222, 224 } },
    },
    lake = { water = {}, sheets = { POOL }, y = 7, minY = 0.4 },
    locks = {
      { id = "choir_door", x0 = 66, z0 = -200, x1 = 114, z1 = -186, open = SONG, line = "choir.door_shut" },
    },
    falls = {
      { -40, 40, 220, 200, 0, reach = 10, dir = -1, when = { flag = "choir.song" } },   -- the pool's fall, running again when the song is sung
      { 180, 214, -60, 170, 44, axis = "z", dir = -1, reach = 6 },                         -- a spring off the north-east wall
    },
    shafts = { { x = 0, z = 130, r = 46, y0 = 2, y1 = 300, a = 0.55 } },
    boulders = {
      { -200, 200, 12, 8, y = 12 }, { 200, 200, 12, 9, y = 12 }, { 190, 30, 10, 7, y = 12 },
      { 210, -170, 12, 8, y = 44 }, { -50, -170, 10, 7, y = 44 },
    },
    glows = {
      { 0, 4, 130, 22, c = { 0.3, 0.85, 1.0 }, pulse = 0.5 },
      { -150, 22, 176, 7, c = { 0.4, 0.95, 1.0 }, pulse = 1.1 }, { 170, 22, 116, 7, c = { 0.4, 0.95, 1.0 }, pulse = 1.3 },
      { -232, 38, -98, 7, c = { 0.4, 0.95, 1.0 }, pulse = 0.9 }, { 180, 54, -134, 7, c = { 0.4, 0.95, 1.0 }, pulse = 1.5 },
      { 90, 76, -300, 12, c = { 1.0, 0.85, 0.55 }, pulse = 0.7 }, { 90, 52, -190, 6, c = { 0.5, 0.9, 1.0 } },
    },
  },
  look = { cam = { dist = 250, pitch = 0.82 } },
  obstacles = {
    { id = "choir_stone", kind = "sign", x = -40, y = 12, z = 232, f = 180, look = "choir.choir_stone", piece = "desert.shrine_tablet" },
    { id = "choir_mural1", kind = "sign", x = -246, y = 28, z = -20, f = 90, look = "choir.mural_pact", piece = "signage.chalkboard" },
    { id = "choir_mural2", kind = "sign", x = -200, y = 28, z = -140, f = 20, look = "choir.mural_sky", piece = "signage.chalkboard" },
    { id = "choir_altar", kind = "sign", x = 90, y = 60, z = -306, f = 0, look = "choir.altar", piece = "desert.shrine_tablet" },
  },
  npcs = {
    { id = "choir_tolly", char = 27, x = -170, y = 28, z = -40, f = 90, trainer = "choir.tolly", sight = 60, name = "choir.tolly_name" },
    { id = "choir_quillon", char = 30, x = 60, y = 60, z = -286, f = 0, talk = "choir.talk_quillon", name = "choir.quillon_name", when = { flag = "choir.quillon_gone", is = false } },
    { id = "choir_odalia", char = 39, x = 30, y = 60, z = -250, f = 180, talk = "choir.talk_odalia", name = "choir.odalia_name", when = { flag = "choir.odalia_came" } },
  },
  triggers = {
    { id = "choir_in", x = 0, y = 12, z = 240, w = 60, d = 14, h = 30, script = "choir.arrive_heart", when = { flag = "choir.seen_heart", is = false } },
    { id = "choir_basin_a", x = -150, y = 12, z = 200, w = 20, d = 14, h = 30, script = "choir.basin_a" },
    { id = "choir_basin_b", x = -230, y = 28, z = -80, w = 16, d = 12, h = 30, script = "choir.basin_b" },
    { id = "choir_basin_c", x = 180, y = 44, z = -110, w = 20, d = 14, h = 30, script = "choir.basin_c" },
    { id = "choir_basin_d", x = 170, y = 12, z = 140, w = 20, d = 14, h = 30, script = "choir.basin_d" },
    { id = "choir_chamber", x = 90, y = 60, z = -228, w = 50, d = 14, h = 30, script = "choir.chamber", when = { flag = "choir.beat_quillon", is = false } },
    { id = "choir_chart", x = 90, y = 60, z = -288, w = 24, d = 12, h = 30, script = "choir.chart" },
  },
  props = {
    -- the echo basins (small founders' fountains)
    { id = "b_a", piece = "phenac.fountain", x = -150, y = 12, z = 178, f = 0, scale = 0.32 },
    { id = "b_b", piece = "phenac.fountain", x = -232, y = 28, z = -98, f = 0, scale = 0.32 },
    { id = "b_c", piece = "phenac.fountain", x = 180, y = 44, z = -134, f = 0, scale = 0.32 },
    { id = "b_d", piece = "phenac.fountain", x = 170, y = 12, z = 116, f = 0, scale = 0.32 },
    -- the hall: the founders' columns round the pool, lamps, reeds at the pit's rim
    { id = "h_col1", piece = "original3.ruin_column", x = -130, y = 12, z = 60, f = 0, scale = 0.9 },
    { id = "h_col2", piece = "original3.ruin_column", x = 140, y = 12, z = 60, f = 0, scale = 0.9 },
    { id = "h_col3", piece = "original3.ruin_column", x = -170, y = 12, z = 230, f = 0, scale = 0.8 },
    { id = "h_col4", piece = "original3.ruin_column", x = 170, y = 12, z = 230, f = 0, scale = 0.8 },
    { id = "h_lamp1", piece = "realgam2.urn_lamp", x = -50, y = 12, z = 280, f = 0, solid = false },
    { id = "h_lamp2", piece = "realgam2.urn_lamp", x = 50, y = 12, z = 280, f = 0, solid = false },
    { id = "h_reeds1", piece = "original.reeds", x = -110, y = 12, z = 180, f = 0, solid = false },
    { id = "h_reeds2", piece = "original.reeds", x = 120, y = 12, z = 160, f = 0, solid = false },
    { id = "h_crys1", piece = "legends.crystal_cluster", x = 200, y = 12, z = 70, f = 0 }, -- cpmap1: real crystals (were Realgam's marble pillars, dark halves showing)
    { id = "h_crys2", piece = "legends.crystal_cluster", x = -200, y = 12, z = 120, f = 120, scale = 0.9 }, -- cpmap1
    { id = "h_coral", piece = "original.coral_rock", x = 40, y = 12, z = 20, f = 0, scale = 0.7 },
    -- the west terrace: the crew's camp
    { id = "w_crates", piece = "pyrite.crate_pair", x = -226, y = 28, z = -46, f = 60, scale = 0.7 }, -- polishwrap1: off the MURAL sign (its colliders held the sign; was -230, 0 by the stair head)
    { id = "w_lamp", piece = "lights.barrel_lantern", x = -140, y = 28, z = -10, f = 0, solid = false },
    { id = "w_rope", piece = "original2.rope_coil", x = -130, y = 28, z = -120, f = 0, solid = false },
    { id = "w_col", piece = "original3.ruin_column", x = -170, y = 28, z = -140, f = 0, scale = 0.8 },
    -- the north-east terrace
    { id = "e_col1", piece = "original3.ruin_column", x = 60, y = 44, z = -200, f = 0, scale = 0.8 },
    { id = "e_col2", piece = "original3.ruin_column", x = 120, y = 44, z = -200, f = 0, scale = 0.8 },
    { id = "e_crys", piece = "legends.crystal_cluster", x = -40, y = 44, z = -140, f = 200 }, -- cpmap1
    { id = "e_reeds", piece = "original.reeds", x = 210, y = 44, z = -120, f = 0, solid = false },
    { id = "e_lamp", piece = "lights.barrel_lantern", x = 0, y = 44, z = -100, f = 0, solid = false },
    -- the founders' chamber
    { id = "c_lamp1", piece = "realgam2.urn_lamp", x = 50, y = 60, z = -310, f = 0, solid = false },
    { id = "c_lamp2", piece = "realgam2.urn_lamp", x = 130, y = 60, z = -310, f = 0, solid = false },
    { id = "c_col1", piece = "original3.ruin_column", x = 10, y = 60, z = -290, f = 0, scale = 0.7 },
    { id = "c_col2", piece = "original3.ruin_column", x = 170, y = 60, z = -290, f = 0, scale = 0.7 },
    { id = "c_crate", piece = "pyrite.crates_low", x = 150, y = 60, z = -250, f = 300, scale = 0.6 },
  },
  finds = {
    { id = "choir_f4", x = 196, z = -166, item = 25, n = 1 },                 -- MAX REVIVE (the north-east terrace's end) -- polishwrap1: off the terrace's rim (was 210, -180 = on its edge, in the rock)
    { id = "choir_f5", x = -210, z = -80, item = 69, n = 1, hidden = true },  -- PP UP (behind the crew's crates) -- polishwrap1: was -250, 20 = in the rock outside the terrace (no free cell to reach it)
  },
  doors = {
    { id = "to_cave", x = 0, y = 12, z = 296, r = 12, to = { room = "plus:choir_cave", entry = 2 } },
  },
}
