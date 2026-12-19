-- COLOSSEUM+ LIGHT round 2 room "plus:i4_stair": THE RELIC HOLLOW, room 1 of 4 - THE HOLLOW STAIR (chapter I4 "The First
-- Glow", COLOSSEUM_PLUS.md 3.4 I4 / 9 #7 "shrine + Agate cave kit; new carvings"). Down from the RELIC STONE's sanctuary
-- (overlays/M3_shrine_1F_i4.lua). A NEW layout (hm/HmGround "hall") ASSEMBLED BY REFERENCE in the Agate cave's own laid
-- stone, moss and carved blocks (M3_cave_1F_1's atlas) and the sanctuary's paving (M3_shrine_1F); Agate's roots and the
-- sanctuary's forest pieces (catalog agate / relic_forest); ORIGINAL carvings (plus/light/LightHollow).
--   * the stair's landing (south): the elders' basket (a rest), the sign, the first carvings (sun, the stone, an eye, cupped
--     hands, waves, rings) that wake gold once SEFA has spoken;
--   * the long flight north between root-gripped walls, paving underfoot;
--   * SEFA's VERSE on a new board beside the old marks: reading it wakes the INNER SLAB's sun -> it slides aside ->
--     the ROOT GALLERY. SQ28's first lost page lies by the west wall.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }        -- the Agate cave's moss floor
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }    -- its laid-stone walls
local MOSSWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 322, 256, 316 }, tile = 70 }    -- the walls with their moss
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }    -- the cave's own carved block
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }      -- pale stone
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }     -- cracked earth
local STEP = { room = "M3_cave_1F_1", mat = 2, px = { 268, 912, 232, 92 }, tile = 40 } -- (light3: pulled in off the sheet's black edge)      -- the pale step stone
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }          -- the sanctuary's mossy paving
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }        -- its plain paving
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 } -- light3: the Agate cave's rock face (roots in the stone)
local ASKED = { flag = "i4.asked" }
local VERSE = { flag = "i4.verse" }
return {
  kind = "room",
  id = "plus:i4_stair",
  base = "M1_houseA_1F",
  title = "HOLLOW STAIR",
  -- 1 = down from the sanctuary (south doorway); 2 = back from the root gallery (north)
  entries = { { 0, 0, 168, 180 }, { 0, 0, -222, 0 } },
  ground = {
    -- light3: a CAVE stair (the sculpted rock is plus/light/LightCave's look.cave; the box walls are collision only)
    kind = "cave", x0 = -110, z0 = -260, x1 = 110, z1 = 190,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = PAVE, wall = ROCK, trim = ROCK, plate = SLAB },
    blocks = {
      -- the flight's rock shoulders (the stair narrows north of the landing) and the inner slab's niche
      { -110, -200, -64, 40 }, { 64, -200, 110, 40 },
      { -110, -260, -40, -240 }, { 40, -260, 110, -240 }, { -110, -240, -48, -200 }, { 48, -240, 110, -200 },
    },
    plates = { { -40, 110, 40, 170, 0.5 }, { -46, -230, 46, -200, 0.5 } },
    clear = { 0.03, 0.04, 0.03 },
    light = { amb = { 0.36, 0.4, 0.34 }, inf = { { 0.25, 0.85, 0.45, 0.62, 0.6, 0.48 } },
      pts = { { 0, 40, 150, 0.95, 0.78, 0.5 }, { -80, 30, 80, 0.8, 0.72, 0.45 }, { 80, 30, 80, 0.8, 0.72, 0.45 }, { 0, 30, -80, 0.7, 0.66, 0.42 },
        { 0, 34, -200, 0.95, 0.8, 0.45 } } },
    terrain = {
      surfaces = { moss = MOSS, earth = EARTH, step = STEP },
      lumps = {
        { x = -100, z = 170, r = 10, h = 14, n = 7, s = "moss" }, { x = 100, z = 160, r = 10, h = 12, n = 7, s = "moss" },
      },
    },
    polish = {
      faces = false,
      surfaces = { moss = MOSS, earth = EARTH },
      patches = {
        { x = -60, z = 140, r = 24, s = "moss", tint = { 190, 200, 170 } }, { x = 50, z = 60, r = 20, s = "earth", tint = { 200, 190, 170 } },
        { x = -20, z = -60, r = 18, s = "moss", tint = { 180, 196, 160 } }, { x = 24, z = -170, r = 20, s = "moss", tint = { 180, 196, 160 } },
        { x = 80, z = 170, r = 18, s = "moss", tint = { 180, 196, 160 } }, { x = -40, z = -130, r = 14, s = "earth", tint = { 190, 180, 160 } },
      },
      relief = { seed = 31, noise = { amp = 0.8, scale = 36 }, mounds = { { -96, 176, 16, 14, 3 }, { 96, 170, 16, 14, 3 }, { -80, 90, 18, 16, 2.5 }, { 86, 80, 18, 16, 2.5 } },
        flat = { { 0, 170, 24 }, { 0, -226, 40 } }, shade = { k = 0.25 } },
    },
  },
  look = {
    cam = { dist = 190, pitch = 0.58 }, -- the framing camera (legends/LegendLook): wide enough for the walls, their carvings and the way on
    -- light3: the stair's rock (plus/light/LightCave): the landing's walls, the narrow flight between rock shoulders, the
    -- inner slab's niche; the ROOF leans in over the flight, roots hanging
    cave = {
      pts = { { -110, 212 }, { -110, 150 }, { -110, 52 }, { -96, 40 }, { -64, 34 }, { -64, -60 }, { -64, -196 }, { -50, -226 }, { -40, -240 },
        { -38, -264 }, { 38, -264 }, { 40, -240 }, { 50, -226 }, { 64, -196 }, { 64, -60 }, { 64, 34 }, { 96, 40 }, { 110, 52 }, { 110, 150 }, { 110, 212 } },
      h = 108, over = 40, amp = 9, scale = 24, foot = 3, tile = 60, seed = 2, drips = 24,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 226, 226, 214 }, topDark = 0.85,
      lip = { pts = { { -120, -26 }, { 26, 120 } }, z = 194, h = 6, r = 8 },
      apron = { z = 192, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = PAVE }, -- (the floor running on into the dark: no void)
    },
    -- the ORIGINAL carvings (plus/light/LightHollow): cut into the landing's walls and the inner slab; gold once SEFA spoke
    carvings = {
      { x = -109.4, y = 46, z = 120, f = 90, s = 15, g = "sun", lit = ASKED, frame = true },
      { x = 109.4, y = 46, z = 120, f = 270, s = 15, g = "stone", lit = ASKED, frame = true },
      { x = -109.4, y = 46, z = 70, f = 90, s = 13, g = "eye", lit = ASKED },
      { x = 109.4, y = 46, z = 70, f = 270, s = 13, g = "hands", lit = ASKED },
      { x = -63.4, y = 22, z = 0, f = 90, s = 11, g = "wave", lit = ASKED, glow = 0.6 },
      { x = 63.4, y = 22, z = -80, f = 270, s = 11, g = "rings", lit = ASKED, glow = 0.6 },
      { x = -63.4, y = 22, z = -160, f = 90, s = 11, g = "spiral", lit = ASKED, glow = 0.6 },
      { x = 0, y = 26, z = -232.6, f = 0, s = 12, g = "sun", lit = VERSE, frame = true },
    },
    glows = {
      { -80, 30, 80, 9, c = { 1.0, 0.82, 0.45 }, a = 0.35, pulse = 2 }, { 80, 30, 80, 9, c = { 1.0, 0.82, 0.45 }, a = 0.35, pulse = 2.4 },
      { -90, 8, 70, 6, c = { 1.0, 0.9, 0.6 }, a = 0.5, pulse = 3, when = { all = { { flag = "sq28.asked" }, { flag = "sq28.page1", is = false } } } },
      { 46, 22, -170, 8, c = { 1.0, 0.85, 0.5 }, a = 0.3, pulse = 1.5 },
    },
    mist = { { 0, -200, 50, y = 2, c = { 0.6, 0.7, 0.55 }, a = 0.1 }, { -80, 160, 36, y = 2, c = { 0.55, 0.6, 0.45 }, a = 0.1 } },
    motes = { -50, -230, 50, 150, 14, 60, c = { 255, 226, 160 } },
    -- light4 ROOM FULLNESS (plus/light/LightDress4): the landing and the flight laid with worn, heaved FLAGSTONES (the
    -- sanctuary's paving, moss between), fallen stone at the shoulders' feet, roots creeping out of the rock, moths
    flags = {
      { x0 = -106, z0 = 44, x1 = 106, z1 = 188, size = 18, gap = 0.9, h = 0.55, tilt = 0.04, crack = 0.25, missing = 0.09, tex = SLAB, cell = 0.34,
        tint = { 222, 222, 210 }, seed = 3, moss = 0.1, mossTint = { 196, 214, 176 }, keep = { { 92, 160, 8 } } },
      { x0 = -60, z0 = -234, x1 = 60, z1 = 44, size = 16, gap = 0.9, h = 0.5, tilt = 0.035, crack = 0.3, missing = 0.06, tex = SLAB, cell = 0.34,
        tint = { 214, 214, 202 }, seed = 9, moss = 0.12, mossTint = { 196, 214, 176 } },
    },
    rubbleTex = ROCK,
    rubble = { { -100, 182, 10, 7, s = 3.5 }, { 100, 182, 10, 6, s = 3.5 }, { -98, 50, 10, 7, s = 3.5 }, { 98, 52, 10, 7, s = 3.5 },
      { -56, -40, 6, 5, s = 2.6 }, { 56, -120, 6, 5, s = 2.6 }, { -56, -200, 7, 5, s = 3 }, { 58, -10, 5, 4, s = 2.4 }, { -102, 120, 6, 4, s = 2.6 } },
    rootTex = MOSSWALL,
    roots = {
      { pts = { { -110, 100 }, { -92, 92 }, { -78, 98 } }, r0 = 5, r1 = 1.2, sink = 0.5, tint = { 190, 176, 150 } },
      { pts = { { 110, 132 }, { 94, 126 }, { 84, 134 } }, r0 = 5, r1 = 1.2, sink = 0.5, seed = 4, tint = { 190, 176, 150 } },
      { pts = { { -64, -90 }, { -52, -100 }, { -46, -96 } }, r0 = 4, r1 = 1, sink = 0.5, seed = 6, tint = { 190, 176, 150 } },
      { pts = { { 64, -150 }, { 52, -142 }, { 46, -148 } }, r0 = 4, r1 = 1, sink = 0.5, seed = 7, tint = { 190, 176, 150 } },
    },
    flies = { { -90, -220, 90, 180, 12, 6, 24, c = { 255, 226, 150 } } },
  },
  obstacles = {
    -- the INNER SLAB: its sun wakes when Wes reads SEFA's verse (sinks)
    { id = "inner_slab", kind = "gate", x = 0, y = 0, z = -236, w = 80, d = 6, look = "i4.inner_slab", when = VERSE },
    { id = "stair_sign", kind = "sign", x = -40, y = 0, z = 150, f = 0, look = "i4.stair_sign", piece = "original3.village_sign" },
  },
  npcs = {},
  triggers = {
    { id = "sq25_p2", x = 70, y = 0, z = 170, w = 8, d = 8, script = "sq25.plank2", when = { all = { { flag = "sq25.asked" }, { flag = "sq25.plank2", is = false } } } }, -- light3
    { id = "i4_stair_in", x = 0, y = 0, z = 150, w = 40, d = 14, script = "i4.stair" },
    { id = "i4_verse", x = 46, y = 0, z = -156, w = 12, d = 8, script = "i4.verse", when = ASKED },
    { id = "i4_aid_stair", x = 80, y = 0, z = 150, w = 12, d = 10, script = "i4.first_aid" },
    { id = "sq28_p1", x = -90, y = 0, z = 70, w = 10, d = 10, script = "sq28.page1", when = { flag = "sq28.asked" } },
  },
  props = {
    { id = "sq25_plank2", piece = "relic_forest.plank_mossy", x = 70, y = 0, z = 170, f = 300, solid = false, when = { all = { { flag = "sq25.asked" }, { flag = "sq25.plank2", is = false } } } }, -- light3: SQ25
    -- the landing: the elders' basket and lanterns; roots through the ceiling, moss on the floor
    { id = "aid_basket", piece = "outskirt.crate_weathered_a", x = 92, y = 0, z = 160, f = 0, scale = 0.45 },
    { id = "lamp_l1", piece = "lights.barrel_lantern", x = -30, y = 0, z = 178, f = 0, solid = false },
    { id = "lamp_l2", piece = "lights.barrel_lantern", x = 30, y = 0, z = 178, f = 0, solid = false },
    { id = "root_hang_w", piece = "agate.root_hanging", x = -70, y = 50, z = 110, f = 0, solid = false },
    { id = "root_hang_e", piece = "agate.root_hanging", x = 74, y = 50, z = 30, f = 0, solid = false },
    { id = "root_knot", piece = "agate.root_knot", x = -98, y = 0, z = 110, f = 0, scale = 0.5 },
    { id = "roots_e", piece = "relic_forest.root_curl", x = 90, y = 0, z = 100, f = 0, scale = 0.6, solid = false },
    { id = "plants_w", piece = "relic_forest.tall_plants", x = -60, y = 0, z = 176, f = 0, solid = false },
    { id = "plants_e", piece = "relic_forest.tall_plants", x = 60, y = 0, z = 176, f = 0, solid = false },
    { id = "moss_rock", piece = "relic_forest.rock_moss_b", x = 96, y = 0, z = 60, f = 0, scale = 0.7 },
    -- the flight: columns at the niche, SEFA's verse board with a lantern
    { id = "col_w", piece = "original3.ruin_column", x = -46, y = 0, z = -238, f = 0, scale = 1.2 },
    { id = "col_e", piece = "original3.ruin_column", x = 46, y = 0, z = -238, f = 0, scale = 1.2 },
    { id = "verse_board", piece = "original3.village_sign", x = 46, y = 0, z = -170, f = 0 },
    { id = "lamp_v", piece = "lights.barrel_lantern", x = 28, y = 0, z = -172, f = 0, solid = false },
    { id = "roots_n", piece = "relic_forest.root_snake", x = -40, y = 0, z = -120, f = 0, scale = 0.6, solid = false },
    -- light4: ferns and plants where the lamps reach, mossy stones at the landing's corners, more roots from the roof
    { id = "l4_fern1", piece = "mt_battle.fern_cluster_a", x = -96, y = 0, z = 150, f = 0, solid = false },
    { id = "l4_fern2", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = 110, f = 0, solid = false },
    { id = "l4_fern3", piece = "mt_battle.fern_cluster_a", x = -54, y = 0, z = -80, f = 0, solid = false },
    { id = "l4_fern4", piece = "mt_battle.fern_cluster_b", x = 54, y = 0, z = -40, f = 0, solid = false },
    { id = "l4_fern5", piece = "mt_battle.fern_cluster_a", x = -52, y = 0, z = -190, f = 0, solid = false },
    { id = "l4_rock1", piece = "relic_forest.rock_moss_a", x = -100, y = 0, z = 60, f = 0, scale = 0.6 },
    { id = "l4_rock2", piece = "relic_forest.rock_moss_b", x = 54, y = 0, z = -170, f = 0, scale = 0.5 },
    { id = "l4_hang1", piece = "agate.root_hanging", x = -30, y = 60, z = -40, f = 0, solid = false },
    { id = "l4_hang2", piece = "agate.root_hanging", x = 34, y = 60, z = -130, f = 0, solid = false },
    { id = "l4_flow", piece = "mt_battle.flower_pink", x = -84, y = 0, z = 176, f = 0, solid = false },
  },
  doors = {
    { id = "to_shrine", x = 0, y = 0, z = 212, r = 10, to = { room = "M3_shrine_1F", entry = 1, at = { 0, -32, 0 } } },
    { id = "to_roots", x = 0, y = 0, z = -256, r = 10, to = { room = "plus:i4_roots", entry = 1 }, when = VERSE },
  },
}
