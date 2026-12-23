-- COLOSSEUM+ LIGHT round 4 room "plus:e9_shift": THE RELIC DEPTHS, upper room 3 - THE SHIFTING HALL (chapter E9,
-- COLOSSEUM_PLUS.md 3.5 "the upper Depths hold shifting rooms", 7.12). A low carved screen crosses the hall with three
-- ARCHES; walking into one shifts the hall (plus/light/LightDepths: the right arch per stage, rolled from the + var
-- e9.shift_seed): the right one three times in a row opens the middle arch for good (e9.shifted), a wrong one turns the
-- hall back to its start. A RADIANT lead SEES the right arch (its eye lights: + flags e9.see_<w|c|e>, kept by
-- LightDepths.tick), a LIGHT lead feels it (a faint warmth: e9.feel_<..>), without Light the hall is walked by guess.
-- Beyond the screen: the TIME GROVE's great door (a leaf in a ring of hours) - E10's way in, closed: the chapter's end.
-- SCHOLAR OMA, eleven times back at the start; the floor's carved rule; DEX's depths table.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local MOSSWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 322, 256, 316 }, tile = 70 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local SHIFTED = { flag = "e9.shifted" }
local NOT_SHIFTED = { flag = "e9.shifted", is = false }
local function eye(x, a) return { x = x, y = 40, z = -63.2, f = 0, s = 6, g = "eye", lit = { any = { { flag = "e9.see_" .. a }, { flag = "e9.feel_" .. a } } }, glow = 1, frame = true } end
return {
  kind = "room",
  id = "plus:e9_shift",
  base = "M1_houseA_1F",
  title = "SHIFTING HALL",
  -- 1 = in from the beam hall (south; also where a shift lands); 2 = beyond the screen (the third right arch)
  entries = { { 0, 0, 160, 180 }, { 0, 0, -104, 180 } },
  ground = {
    kind = "cave", x0 = -140, z0 = -250, x1 = 140, z1 = 190,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = PAVE },
    blocks = {
      { -140, 160, -110, 190 }, { 110, 160, 140, 190 },
      -- the carved SCREEN and its three arches (W -102..-78, C -12..12, E 78..102)
      { -140, -80, -102, -64 }, { -78, -80, -12, -64 }, { 12, -80, 78, -64 }, { 102, -80, 140, -64 },
      -- the great door's buttresses
      { -140, -250, -40, -236 }, { 40, -250, 140, -236 },
    },
    clear = { 0.012, 0.014, 0.02 },
    light = { amb = { 0.22, 0.23, 0.28 }, inf = { { 0.2, 0.95, 0.3, 0.45, 0.48, 0.56 } },
      pts = { { 0, 50, 150, 0.85, 0.75, 0.55 }, { -90, 30, -40, 0.6, 0.62, 0.8 }, { 0, 30, -40, 0.6, 0.62, 0.8 }, { 90, 30, -40, 0.6, 0.62, 0.8 },
        { 0, 50, -200, 0.6, 1.0, 0.65 }, { -120, 22, 60, 0.75, 0.56, 0.32 }, { 120, 22, 60, 0.75, 0.56, 0.32 } } },
    polish = { doorways = { { x = 0, z = -250, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 10 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = false,
      surfaces = { moss = MOSS, pave = PAVE },
      patches = { { x = 0, z = -190, r = 40, s = "moss", tint = { 150, 190, 130 } }, { x = -110, z = 140, r = 22, s = "moss", tint = { 160, 176, 140 } } },
      relief = { seed = 97, noise = { amp = 1.2, scale = 34 },
        mounds = { { -126, 176, 16, 14, 3 }, { 126, 176, 16, 14, 3 }, { -126, -230, 18, 14, 3 }, { 126, -230, 18, 14, 3 }, { -126, 40, 12, 50, 3 }, { 126, 40, 12, 50, 3 } },
        flat = { { 0, 160, 26 }, { -90, -64, 18 }, { 0, -64, 18 }, { 90, -64, 18 }, { 0, -104, 22 }, { 0, -226, 30 } }, shade = { k = 0.35 } },
    },
  },
  look = {
    cam = { dist = 210, pitch = 0.62 },
    cave = {
      pts = { { -140, 210 }, { -140, 100 }, { -140, -60 }, { -138, -180 }, { -126, -226 }, { -60, -238 }, { 60, -238 }, { 126, -226 }, { 138, -180 },
        { 140, -60 }, { 140, 100 }, { 140, 210 } },
      h = 120, over = 48, amp = 11, scale = 26, foot = 3, tile = 60, seed = 41, drips = 30,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 206, 210, 220 }, topDark = 0.88,
      lip = { pts = { { -150, -26 }, { 26, 150 } }, z = 194, h = 6, r = 8 },
      apron = { z = 192, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = SLAB },
    },
    -- the SCREEN (low: the camera sees over it) and its three ARCHES (the middle one open once the hall is walked)
    wallTex = CARVED,
    walls = { { -140, -80, -105, -64, 14 }, { -75, -80, -15, -64, 14 }, { 15, -80, 75, -64, 14 }, { 105, -80, 140, -64, 14 } },
    alcoveTex = CARVED,
    alcoves = {
      { x = -90, z = -64, f = 0, w = 22, h = 30, sill = 0, d = 4, dark = 0.08 }, { x = 0, z = -64, f = 0, w = 22, h = 30, sill = 0, d = 4, open = true },
      { x = 90, z = -64, f = 0, w = 22, h = 30, sill = 0, d = 4, dark = 0.08 },
      -- the TIME GROVE's great door: a deep carved frame in the north wall
      { x = 0, z = -237, f = 0, w = 44, h = 56, sill = 0, d = 8, dark = 0.3 },
      { x = -139, z = 40, f = 90, w = 14, h = 20, sill = 8 }, { x = 139, z = 40, f = 270, w = 14, h = 20, sill = 8 },
    },
    flags = {
      { x0 = -136, z0 = -60, x1 = 136, z1 = 186, size = 18, gap = 0.9, h = 0.55, tilt = 0.04, crack = 0.3, missing = 0.08,
        tex = SLAB, cell = 0.34, tint = { 206, 208, 206 }, seed = 51, moss = 0.08, mossTint = { 190, 206, 176 } },
      { x0 = -126, z0 = -234, x1 = 126, z1 = -84, size = 16, gap = 1.1, h = 0.45, tilt = 0.03, crack = 0.2, missing = 0.22,
        tex = SLAB, cell = 0.34, tint = { 200, 214, 196 }, seed = 53, moss = 0.35, mossTint = { 170, 210, 150 } },
    },
    -- the floor's carved rule: a ring before the arches
    ring = { x = 0, z = 40, r = 60, w = 8, h = 0.6, tex = CARVED, kerb = STONEWALL, gaps = { { 80, 100 }, { 260, 280 } }, tint = { 230, 226, 214 } },
    rubbleTex = ROCK,
    rubble = { { -124, 176, 12, 8, s = 4 }, { 124, 176, 12, 8, s = 4 }, { -120, -96, 10, 6, s = 3 }, { 120, -96, 10, 6, s = 3 },
      { -126, -200, 10, 7, s = 3.5 }, { 126, -200, 10, 7, s = 3.5 }, { -130, 100, 7, 5, s = 2.6 }, { 130, -10, 7, 5, s = 2.6 } },
    rootTex = MOSSWALL,
    -- the Grove's roots have come through to this side of the door
    roots = {
      { pts = { { -40, -238 }, { -60, -214 }, { -86, -206 }, { -104, -180 } }, r0 = 6, r1 = 1.4, sink = 0.5, tint = { 160, 180, 130 } },
      { pts = { { 40, -238 }, { 62, -216 }, { 90, -210 }, { 108, -186 } }, r0 = 6, r1 = 1.4, sink = 0.5, seed = 5, tint = { 160, 180, 130 } },
      { pts = { { -24, -238 }, { -30, -212 }, { -20, -196 } }, r0 = 4, r1 = 1, sink = 0.5, seed = 7, tint = { 160, 180, 130 } },
    },
    carvings = {
      eye(-90, "w"), eye(0, "c"), eye(90, "e"),
      { x = 0, y = 34, z = -233, f = 0, s = 18, g = "leaf", glow = 0.6, col = { 170, 255, 150 }, frame = true },
      { x = -139.4, y = 56, z = 120, f = 90, s = 18, g = "spiral", glow = 0.3 },
      { x = 139.4, y = 56, z = 120, f = 270, s = 18, g = "spiral", glow = 0.3 },
    },
    glows = {
      { -90, 16, -70, 12, c = { 1.0, 0.86, 0.5 }, a = 0.4, pulse = 1.6, when = { flag = "e9.see_w" } },
      { 0, 16, -70, 12, c = { 1.0, 0.86, 0.5 }, a = 0.4, pulse = 1.6, when = { flag = "e9.see_c" } },
      { 90, 16, -70, 12, c = { 1.0, 0.86, 0.5 }, a = 0.4, pulse = 1.6, when = { flag = "e9.see_e" } },
      { -90, 12, -70, 8, c = { 1.0, 0.8, 0.5 }, a = 0.14, pulse = 0.9, when = { flag = "e9.feel_w" } },
      { 0, 12, -70, 8, c = { 1.0, 0.8, 0.5 }, a = 0.14, pulse = 0.9, when = { flag = "e9.feel_c" } },
      { 90, 12, -70, 8, c = { 1.0, 0.8, 0.5 }, a = 0.14, pulse = 0.9, when = { flag = "e9.feel_e" } },
      { 0, 30, -230, 30, c = { 0.6, 1.0, 0.6 }, a = 0.2, pulse = 0.7 },
      { -134, 14, 40, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.4 }, { 134, 14, 40, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.7 },
    },
    shafts = { { 0, -200, 14, 140, a = 0.08, c = { 210, 255, 200 } } },
    flies = { { -120, -230, 120, -100, 16, 6, 34, c = { 190, 255, 150 } }, { -120, -40, 120, 170, 10, 6, 26, c = { 220, 220, 255 } } },
    mist = { { 0, -70, 90, y = 2, c = { 0.55, 0.55, 0.7 }, a = 0.12 }, { 0, -200, 70, y = 2, c = { 0.5, 0.65, 0.5 }, a = 0.1 } },
  },
  obstacles = {
    -- the arches' veils: the side ones never open (they only turn the hall); the middle one once the hall is walked
    { id = "e9_veil_w", kind = "gate", x = -90, y = 0, z = -74, w = 24, d = 4, look = "e9.arch_wrong", when = { flag = "e9.never" } },
    { id = "e9_veil_c", kind = "gate", x = 0, y = 0, z = -74, w = 24, d = 4, look = "e9.arch_wrong", when = SHIFTED },
    { id = "e9_veil_e", kind = "gate", x = 90, y = 0, z = -74, w = 24, d = 4, look = "e9.arch_wrong", when = { flag = "e9.never" } },
    { id = "e9_shift_sign", kind = "sign", x = -40, y = 0, z = 120, f = 0, look = "e9.sign_shift", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e9_oma", char = 27, x = 70, y = 0, z = 70, f = 270, trainer = "e9.oma", sight = 60, name = "e9.oma_name" },
  },
  triggers = {
    { id = "e9_shift_in", x = 0, y = 0, z = 140, w = 40, d = 10, script = "e9.shift" },
    { id = "e9_arch_w", x = -90, y = 0, z = -60, w = 9, d = 5, script = "e9.arch_w", when = NOT_SHIFTED },
    { id = "e9_arch_c", x = 0, y = 0, z = -60, w = 9, d = 5, script = "e9.arch_c", when = NOT_SHIFTED },
    { id = "e9_arch_e", x = 90, y = 0, z = -60, w = 9, d = 5, script = "e9.arch_e", when = NOT_SHIFTED },
    { id = "e9_grove", x = 0, y = 0, z = -220, w = 18, d = 8, script = "e9.grove_door" },
    { id = "e9_aid_shift", x = -110, y = 0, z = 150, w = 12, d = 10, script = "e9.first_aid" },
  },
  zones = { { id = "e9_shift_wild", x = 0, y = 0, z = 40, w = 110, d = 70, h = 30, table = "dex_post.depths_up_floor", rate = 0.02 } },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = 109, y = 1, z = 145, f = 180, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = 111, y = 0, z = 105, f = 300, scale = 0.90, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = 98, y = 0, z = 63, f = 120, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = 134, y = 0.6, z = 126, f = 15, scale = 0.98, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = -134, y = 0.7, z = 126, f = 210, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "lamp_1", piece = "lights.barrel_lantern", x = -36, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 176, f = 0, solid = false },
    { id = "aid_basket", piece = "interiors.crate_stack_small", x = -124, y = 0, z = 160, f = 0, scale = 0.59 }, -- polishD
    { id = "oma_bench", piece = "original2.stone_bench", x = 100, y = 0, z = 90, f = 270, scale = 0.8 },
    { id = "col_1", piece = "original3.ruin_column", x = -50, y = 0, z = -228, f = 0, scale = 1.4 },
    { id = "col_2", piece = "original3.ruin_column", x = 50, y = 0, z = -228, f = 0, scale = 1.4 },
    { id = "grove_fern1", piece = "mt_battle.fern_cluster_a", x = -70, y = 0, z = -224, f = 0, solid = false },
    { id = "grove_fern2", piece = "mt_battle.fern_cluster_b", x = 70, y = 0, z = -224, f = 0, solid = false },
    { id = "grove_flow1", piece = "mt_battle.flower_pink", x = -36, y = 0, z = -206, f = 0, solid = false },
    { id = "grove_flow2", piece = "mt_battle.flower_orange", x = 40, y = 0, z = -208, f = 0, solid = false },
    { id = "grove_plants1", piece = "relic_forest.tall_plants", x = -100, y = 0, z = -150, f = 0, solid = false },
    { id = "grove_plants2", piece = "relic_forest.tall_plants", x = 104, y = 0, z = -140, f = 0, solid = false },
    { id = "grove_leaf", piece = "mt_battle.leaf_plant", x = 20, y = 0, z = -170, f = 0, solid = false },
    { id = "root_h1", piece = "agate.root_hanging", x = -60, y = 80, z = 40, f = 0, solid = false },
    { id = "root_h2", piece = "agate.root_hanging", x = 60, y = 80, z = -160, f = 0, solid = false },
    { id = "fern_1", piece = "mt_battle.fern_cluster_a", x = -126, y = 0, z = 70, f = 0, solid = false },
    { id = "fern_2", piece = "mt_battle.fern_cluster_b", x = 126, y = 0, z = 0, f = 0, solid = false },
    { id = "moss_1", piece = "relic_forest.rock_moss_b", x = -128, y = 0, z = -20, f = 0, scale = 0.6 },
  },
  doors = {
    { id = "to_beams", x = 0, y = 0, z = 208, r = 10, to = { room = "plus:e9_beams", entry = 2 } },
  },
}
