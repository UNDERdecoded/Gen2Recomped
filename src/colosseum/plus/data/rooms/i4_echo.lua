-- COLOSSEUM+ LIGHT round 2 room "plus:i4_echo": THE RELIC HOLLOW, room 3 of 4 - THE ECHO HALL (chapter I4 "The First
-- Glow", COLOSSEUM_PLUS.md 9 #7). The Hollow's oldest hall, every wall carved: the Agate cave's laid stone and carved blocks
-- (M3_cave_1F_1, by reference), the sanctuary's paving (M3_shrine_1F), ORIGINAL carvings (plus/light/LightHollow).
--   * THREE STONES (pillars carved with a SUN, an open HEART, a round BIRD): touched in SEFA's verse's order they wake;
--     a wrong touch puts every glow out (never a soft-lock: touch them again). All three -> the north slab slides away;
--   * the PAIR PANEL on the west wall: a traveller in a long coat and a girl under a star (the archive's old story; E10);
--   * SQ28's third page behind a panel; SCHOLAR MAVE and RELIC HUNTER RENNA.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local STEP = { room = "M3_cave_1F_1", mat = 2, px = { 268, 912, 232, 92 }, tile = 40 } -- (light3: pulled in off the sheet's black edge)
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 } -- light3: the Agate cave's rock face (roots in the stone)
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 } -- light4: the earth between the flags
local SUN, HEART, BIRD = { flag = "i4.s_sun" }, { flag = "i4.s_heart" }, { flag = "i4.s_bird" }
local OPEN = { flag = "i4.echo_open" }
return {
  kind = "room",
  id = "plus:i4_echo",
  base = "M1_houseA_1F",
  title = "ECHO HALL",
  -- 1 = in from the root gallery (south); 2 = back from the Circle (north)
  entries = { { 0, 0, 170, 180 }, { 0, 0, -212, 0 } },
  ground = {
    -- light3: a CAVE hall - the sculpted rock is plus/light/LightCave's (look.cave); the box walls are collision only
    kind = "cave", x0 = -140, z0 = -250, x1 = 140, z1 = 192,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = MOSS, wall = ROCK, trim = ROCK, plate = PAVE }, -- light4: earth / moss under the flagstones (LightDress4 look.flags)
    blocks = {
      { -140, -250, -36, -232 }, { 36, -250, 140, -232 }, { -140, -232, -122, -196 }, { 122, -232, 140, -196 },
      -- the three stones (solid)
      { -77, -75, -63, -65 }, { -7, -125, 7, -115 }, { 63, -75, 77, -65 },
    },
    clear = { 0.02, 0.02, 0.02 },
    light = { amb = { 0.34, 0.36, 0.34 }, inf = { { 0.2, 0.9, 0.4, 0.6, 0.58, 0.5 } },
      pts = { { 0, 50, 150, 0.95, 0.8, 0.5 }, { -100, 40, 40, 0.85, 0.72, 0.45 }, { 100, 40, 40, 0.85, 0.72, 0.45 }, { 0, 40, -80, 0.9, 0.78, 0.5 },
        { 0, 40, -210, 1.0, 0.82, 0.5 },
        -- light4: the alcoves' lamps pool warm light on the wall feet
        { -126, 18, -30, 0.8, 0.55, 0.3 }, { 126, 18, -30, 0.8, 0.55, 0.3 }, { -126, 18, -162, 0.7, 0.5, 0.28 }, { 126, 18, -162, 0.7, 0.5, 0.28 } } },
    polish = {
      faces = false,
      surfaces = { moss = MOSS },
      patches = { { x = -90, z = 140, r = 22, s = "moss", tint = { 190, 200, 170 } }, { x = 100, z = -200, r = 20, s = "moss", tint = { 190, 200, 170 } },
        { x = 120, z = 60, r = 18, s = "moss", tint = { 190, 200, 170 } }, { x = -120, z = -120, r = 18, s = "moss", tint = { 190, 200, 170 } } },
      -- light4: the old floor has settled - heaved along the walls, a low swell under the ring, worn down along the walk
      relief = { seed = 23, noise = { amp = 1.3, scale = 34 },
        mounds = { { -128, 170, 16, 14, 3 }, { 128, 166, 16, 14, 3 }, { -126, -190, 18, 16, 4 }, { 126, -186, 18, 16, 4 },
          { -124, 60, 18, 40, 3.5 }, { 124, -10, 18, 44, 3.5 }, { -122, -90, 16, 30, 3 }, { 124, 110, 16, 26, 2.5 }, { 0, -88, 70, 50, 1.6 } },
        ridges = { { pts = { { 0, 180 }, { 0, 20 }, { 0, -200 } }, w = 16, h = -0.8 } },
        flat = { { 0, -232, 44 }, { 0, 170, 26 } }, shade = { k = 0.35 } },
    },
  },
  look = {
    cam = { dist = 200, pitch = 0.58 }, -- the framing camera (legends/LegendLook): wide enough for the walls, their carvings and the way on
    -- light3: the hall's rock (plus/light/LightCave): carved panels kept flat where the old story is cut, the ROOF leaning in
    cave = {
      pts = { { -140, 214 }, { -140, 150 }, { -140, 40 }, { -140, -150 }, { -132, -200 }, { -110, -228 }, { -40, -234 }, { -37, -256 },
        { 37, -256 }, { 40, -234 }, { 110, -228 }, { 132, -200 }, { 140, -150 }, { 140, 40 }, { 140, 150 }, { 140, 214 } },
      h = 112, over = 46, amp = 10, scale = 26, foot = 3, tile = 60, seed = 11, drips = 26,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 226, 222, 210 }, topDark = 0.85,
      lip = { pts = { { -150, -26 }, { 26, 150 } }, z = 196, h = 6, r = 8 },
      apron = { z = 194, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = SLAB }, -- (the floor running on into the dark: no void)
    },
    stoneTex = PALE,
    -- light4 (plus/light/LightDress4): the hall is NOT a flat tiled box any more - worn, heaved, cracked FLAGSTONES with
    -- earth and moss between them, a CARVED RING laid round the three stones, round plinths under them, ALCOVES cut into
    -- both walls with a lamp in each, fallen stone along the walls' feet, glow-moths low over the floor
    flags = { x0 = -136, z0 = -230, x1 = 136, z1 = 192, size = 19, gap = 0.9, h = 0.6, tilt = 0.04, crack = 0.28, missing = 0.07,
      tex = SLAB, cell = 0.34, tint = { 226, 224, 212 }, seed = 7, moss = 0.12, mossTint = { 170, 200, 140 }, annulus = { 0, -88, 96, 12 },
      keep = { { -70, -70, 10 }, { 0, -120, 10 }, { 70, -70, 10 } } },
    ring = { x = 0, z = -88, r = 96, w = 12, h = 0.8, tex = CARVED, kerb = STONEWALL, gaps = { { 80, 100 }, { 262, 278 } }, tint = { 250, 240, 214 } },
    plinthTex = PALE, plinths = { { x = -70, z = -70, r = 10, h = 1.2 }, { x = 0, z = -120, r = 10, h = 1.2 }, { x = 70, z = -70, r = 10, h = 1.2 } },
    alcoveTex = CARVED,
    alcoves = { { x = -139, z = -30, f = 90, w = 16, h = 24, sill = 8 }, { x = 139, z = -30, f = 270, w = 16, h = 24, sill = 8 },
      { x = -138.3, z = -162, f = 90, w = 14, h = 22, sill = 8 }, { x = 138.3, z = -162, f = 270, w = 14, h = 22, sill = 8 },
      { x = -139, z = 86, f = 90, w = 12, h = 18, sill = 10 }, { x = 139, z = 86, f = 270, w = 12, h = 18, sill = 10 } },
    rubbleTex = ROCK,
    rubble = { { -120, 176, 14, 9, s = 4 }, { 122, 172, 14, 8, s = 4 }, { -124, -196, 16, 10, s = 4.5 }, { 124, -200, 16, 10, s = 4.5 },
      { -128, 40, 9, 6, s = 3 }, { 128, -100, 9, 6, s = 3 }, { 128, 120, 8, 5, s = 3 }, { -128, -120, 8, 5, s = 3 },
      { -66, -224, 10, 6, s = 3 }, { 66, -226, 10, 6, s = 3 }, { -94, -36, 5, 3, s = 2.2 }, { 98, 30, 5, 3, s = 2.2 } },
    flies = { { -120, -200, 120, 160, 14, 6, 26, c = { 255, 226, 150 } } },
    shafts = { { -40, -88, 9, 120, a = 0.08, c = { 255, 236, 190 } }, { 46, 40, 7, 120, a = 0.06, c = { 255, 236, 190 } } },
    mist = { { 0, -88, 60, y = 2, c = { 0.75, 0.7, 0.55 }, a = 0.08 }, { -100, 150, 40, y = 2, c = { 0.5, 0.55, 0.45 }, a = 0.1 } },
    -- light3: the THREE STONES, tapered and weathered (collision = ground.blocks), each gold while woken
    stones = {
      { x = -70, z = -70, w = 6.5, d = 4.5, h = 40, f = 0, g = "sun", lit = { any = { SUN, OPEN } }, gy = 21, gs = 4.6, moss = { 168, 184, 140 } },
      { x = 0, z = -120, w = 6.5, d = 4.5, h = 44, f = 0, g = "heart", lit = { any = { HEART, OPEN } }, gy = 23, gs = 4.6, moss = { 168, 184, 140 } },
      { x = 70, z = -70, w = 6.5, d = 4.5, h = 40, f = 0, g = "bird", lit = { any = { BIRD, OPEN } }, gy = 21, gs = 4.6, moss = { 168, 184, 140 } },
    },
    carvings = {
      -- the hall's walls: the oldest story, always faintly warm
      { x = -139.4, y = 56, z = 40, f = 90, s = 26, g = "pair", frame = true, glow = 0.55 },
      { x = 139.4, y = 56, z = 40, f = 270, s = 24, g = "stone", frame = true, glow = 0.45 },
      { x = -139.4, y = 56, z = -110, f = 90, s = 22, g = "heart", glow = 0.4 },
      { x = 139.4, y = 56, z = -110, f = 270, s = 22, g = "rings", glow = 0.4 },
      { x = -139.4, y = 56, z = 130, f = 90, s = 16, g = "wave", glow = 0.3 },
      { x = 139.4, y = 56, z = 130, f = 270, s = 16, g = "spiral", glow = 0.3 },
      -- the north slab's bird
      { x = 0, y = 30, z = -228.6, f = 0, s = 14, g = "bird", lit = OPEN, frame = true },
    },
    glows = {
      { -100, 40, 40, 9, c = { 1.0, 0.82, 0.45 }, a = 0.3, pulse = 2 }, { 100, 40, 40, 9, c = { 1.0, 0.82, 0.45 }, a = 0.3, pulse = 2.2 },
      { -110, 10, -60, 6, c = { 1.0, 0.9, 0.6 }, a = 0.5, pulse = 3, when = { all = { { flag = "sq28.asked" }, { flag = "sq28.page3", is = false } } } },
      { 0, 30, -210, 16, c = { 1.0, 0.82, 0.45 }, a = 0.35, pulse = 1.2, when = OPEN },
      -- light4: a lamp burning in each alcove
      { -134, 14, -30, 7, c = { 1.0, 0.75, 0.4 }, a = 0.55, pulse = 2.6 }, { 134, 14, -30, 7, c = { 1.0, 0.75, 0.4 }, a = 0.55, pulse = 2.3 },
      { -133, 14, -162, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.9 }, { 133, 14, -162, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.1 },
      { -134, 15, 86, 5, c = { 1.0, 0.75, 0.4 }, a = 0.45, pulse = 2.4 }, { 134, 15, 86, 5, c = { 1.0, 0.75, 0.4 }, a = 0.45, pulse = 2.7 },
    },
    motes = { -100, -200, 100, 150, 18, 80, c = { 255, 226, 160 } },
  },
  obstacles = {
    { id = "echo_slab", kind = "gate", x = 0, y = 0, z = -232, w = 72, d = 6, look = "i4.echo_slab", when = OPEN },
  },
  npcs = {
    -- light3: MAVE and RENNA stand beside the hall's walk (the route north meets them: sight battles)
    { id = "i4_mave", char = 27, x = 40, y = 0, z = 96, f = 270, trainer = "i4.mave", sight = 56, name = "i4.mave_name" },
    { id = "i4_renna", char = 19, x = -40, y = 0, z = -160, f = 90, trainer = "i4.renna", sight = 56, name = "i4.renna_name" },
  },
  triggers = {
    { id = "i4_echo_in", x = 0, y = 0, z = 156, w = 40, d = 14, script = "i4.echo" },
    { id = "i4_st_sun", x = -70, y = 0, z = -48, w = 10, d = 7, script = "i4.stone_sun" },
    { id = "i4_st_heart", x = 0, y = 0, z = -98, w = 10, d = 7, script = "i4.stone_heart" },
    { id = "i4_st_bird", x = 70, y = 0, z = -48, w = 10, d = 7, script = "i4.stone_bird" },
    { id = "i4_pair", x = -124, y = 0, z = 40, w = 8, d = 16, script = "i4.pair_panel" },
    { id = "sq28_p3", x = -110, y = 0, z = -60, w = 10, d = 10, script = "sq28.page3", when = { flag = "sq28.asked" } },
  },
  props = {
    { id = "col_nw", piece = "original3.ruin_column", x = -60, y = 0, z = -222, f = 0, scale = 1.4 },
    { id = "col_ne", piece = "original3.ruin_column", x = 60, y = 0, z = -222, f = 0, scale = 1.4 },
    { id = "lamp_1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_3", piece = "lights.barrel_lantern", x = -110, y = 0, z = 100, f = 0, solid = false },
    { id = "lamp_4", piece = "lights.barrel_lantern", x = 110, y = 0, z = -20, f = 0, solid = false },
    { id = "roots_1", piece = "relic_forest.root_curl", x = 110, y = 0, z = 170, f = 0, scale = 0.6, solid = false },
    { id = "roots_2", piece = "agate.root_hanging", x = -80, y = 70, z = 150, f = 0, solid = false },
    { id = "moss_1", piece = "relic_forest.rock_moss_b", x = 120, y = 0, z = -190, f = 0, scale = 0.7 },
    -- light4: roots that came down through the roof, ferns and moss where the lamps and the shafts reach, a broken column
    { id = "l4_root_w1", piece = "agate.root_knot", x = -126, y = 0, z = 150, f = 40, scale = 0.5, solid = false },
    { id = "l4_root_e1", piece = "agate.root_knot", x = 128, y = 0, z = -130, f = 220, scale = 0.5, solid = false },
    { id = "l4_root_w2", piece = "relic_forest.root_snake", x = -122, y = 0, z = -110, f = 90, scale = 0.6, solid = false },
    { id = "l4_root_e2", piece = "relic_forest.root_curl", x = 124, y = 0, z = 20, f = 270, scale = 0.55, solid = false },
    { id = "l4_hang1", piece = "agate.root_hanging", x = 90, y = 74, z = 120, f = 0, solid = false },
    { id = "l4_hang2", piece = "agate.root_hanging", x = -96, y = 74, z = -40, f = 0, solid = false },
    { id = "l4_hang3", piece = "agate.root_hanging", x = 100, y = 74, z = -150, f = 0, solid = false },
    { id = "l4_fern1", piece = "mt_battle.fern_cluster_a", x = -124, y = 0, z = 116, f = 0, solid = false },
    { id = "l4_fern2", piece = "mt_battle.fern_cluster_b", x = 126, y = 0, z = 60, f = 0, solid = false },
    { id = "l4_fern3", piece = "mt_battle.fern_cluster_a", x = -46, y = 0, z = -92, f = 0, solid = false },
    { id = "l4_fern4", piece = "mt_battle.fern_cluster_b", x = 50, y = 0, z = 34, f = 0, solid = false },
    { id = "l4_fern5", piece = "mt_battle.fern_cluster_a", x = -126, y = 0, z = -60, f = 0, solid = false },
    { id = "l4_moss2", piece = "relic_forest.rock_moss_a", x = -122, y = 0, z = 10, f = 0, scale = 0.6 },
    { id = "l4_moss3", piece = "relic_forest.mound_moss", x = 116, y = 0, z = 156, f = 0, scale = 0.6, solid = false },
    { id = "l4_col_fallen", piece = "original3.ruin_column", x = 118, y = 0, z = -60, f = 30, scale = 0.9 },
    { id = "l4_plants", piece = "relic_forest.tall_plants", x = -118, y = 0, z = -150, f = 0, solid = false },
  },
  doors = {
    { id = "to_roots", x = 0, y = 0, z = 214, r = 10, to = { room = "plus:i4_roots", entry = 2 } },
    { id = "to_circle", x = 0, y = 0, z = -246, r = 10, to = { room = "plus:relic_circle", entry = 1 }, when = OPEN },
  },
}
