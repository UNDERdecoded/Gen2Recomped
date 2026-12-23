-- COLOSSEUM+ LIGHT round 4 room "plus:e9_well": THE RELIC DEPTHS, upper room 1 - THE SEALED STAIR (chapter E9 "Relic
-- Depths", COLOSSEUM_PLUS.md 3.5 / 7.7 / 7.12). Under the RELIC CIRCLE's sun-dais: the spiral from the opened drum ends
-- in a long chamber cut into the rock. The Agate cave's laid stone and rock (M3_cave_1F_1, by reference), the sanctuary's
-- paving (M3_shrine_1F); ORIGINAL carvings (plus/light/LightHollow) and dressing (plus/light/LightDress4):
--   * the THREE SEALED HEARTS on the north wall (GROUDON's burning earth, REGISTEEL's broken bands, DEOXYS's split star),
--     each gold where it was opened (+ flags light.sealed_<key>), the way on cut under the middle one;
--   * the keepers' LATE WARNING on the west wall (7.7's lore: the remnant's machines, hearts too deep for the stone);
--   * REMNANT DELVER ISKAR prising gold out of the cuts (sh72 Shadow XATU); a keepers' cache; DEX's depths table.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local MOSSWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 322, 256, 316 }, tile = 70 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local G, R, D = { flag = "light.sealed_groudon" }, { flag = "light.sealed_registeel" }, { flag = "light.sealed_deoxys" }
return {
  kind = "room",
  id = "plus:e9_well",
  base = "M1_houseA_1F",
  title = "SEALED STAIR",
  -- 1 = down the spiral from the Circle (south); 2 = back from the beam hall (north)
  entries = { { 0, 0, 150, 180 }, { 0, 0, -196, 0 } },
  ground = {
    kind = "cave", x0 = -130, z0 = -252, x1 = 130, z1 = 180,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = PAVE },
    blocks = {
      -- the north wall either side of the way on; the south corners (the spiral comes down behind the camera)
      { -130, -252, -18, -214 }, { 18, -252, 130, -214 },
      { -130, 150, -96, 180 }, { 96, 150, 130, 180 },
      -- the fallen column across the west bay (solid)
      { -118, 30, -96, 44 },
    },
    clear = { 0.015, 0.015, 0.02 },
    light = { amb = { 0.26, 0.27, 0.3 }, inf = { { 0.2, 0.9, 0.4, 0.5, 0.5, 0.56 } },
      pts = { { 0, 50, 140, 0.9, 0.78, 0.55 }, { -80, 40, -190, 1.0, 0.72, 0.4 }, { 0, 50, -190, 0.9, 0.85, 0.6 }, { 80, 40, -190, 0.75, 0.8, 0.95 },
        { -110, 24, -60, 0.8, 0.6, 0.35 }, { 110, 24, 40, 0.8, 0.6, 0.35 }, { 0, 30, 0, 0.45, 0.5, 0.62 } } },
    polish = { doorways = { { x = 0, z = -252, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 14 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = false,
      surfaces = { moss = MOSS, pave = PAVE },
      patches = { { x = -100, z = 120, r = 24, s = "moss", tint = { 160, 176, 140 } }, { x = 104, z = -140, r = 22, s = "moss", tint = { 160, 176, 140 } },
        { x = 0, z = 140, r = 26, s = "pave", tint = { 200, 200, 190 } } },
      relief = { seed = 71, noise = { amp = 1.3, scale = 34 },
        mounds = { { -116, 160, 16, 14, 3 }, { 116, 160, 16, 14, 3 }, { -116, -200, 18, 16, 3.5 }, { 116, -200, 18, 16, 3.5 }, { -120, -60, 14, 40, 3 }, { 120, 0, 14, 44, 3 } },
        ridges = { { pts = { { 0, 150 }, { 0, -200 } }, w = 16, h = -0.7 } },
        flat = { { 0, -206, 26 }, { 0, 150, 26 } }, shade = { k = 0.35 } },
    },
  },
  look = {
    cam = { dist = 200, pitch = 0.6 },
    cave = {
      pts = { { -130, 200 }, { -130, 120 }, { -130, 0 }, { -128, -150 }, { -118, -200 }, { -96, -222 }, { -22, -224 }, { -20, -246 },
        { 20, -246 }, { 22, -224 }, { 96, -222 }, { 118, -200 }, { 128, -150 }, { 130, 0 }, { 130, 120 }, { 130, 200 } },
      h = 116, over = 50, amp = 11, scale = 26, foot = 3, tile = 60, seed = 19, drips = 30,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 210, 212, 220 }, topDark = 0.88,
      lip = { pts = { { -140, -26 }, { 26, 140 } }, z = 184, h = 6, r = 8 },
      apron = { z = 182, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = SLAB },
    },
    -- worn flagstones, the spiral's landing paved round, fallen stone and roots
    flags = { x0 = -126, z0 = -212, x1 = 126, z1 = 176, size = 17, gap = 0.9, h = 0.55, tilt = 0.045, crack = 0.32, missing = 0.1,
      tex = SLAB, cell = 0.34, tint = { 226, 216, 198 }, seed = 21, moss = 0.08, mossTint = { 190, 206, 176 } },
    alcoveTex = CARVED,
    alcoves = { { x = -129, z = 60, f = 90, w = 14, h = 22, sill = 8 }, { x = 129, z = 60, f = 270, w = 14, h = 22, sill = 8 },
      { x = -128, z = -130, f = 90, w = 14, h = 22, sill = 8 }, { x = 128, z = -130, f = 270, w = 14, h = 22, sill = 8 } },
    rubbleTex = ROCK,
    rubble = { { -112, 168, 12, 8, s = 4 }, { 112, 168, 12, 8, s = 4 }, { -112, -206, 12, 8, s = 4 }, { 112, -206, 12, 8, s = 4 },
      { -120, 10, 8, 6, s = 3 }, { 120, -60, 8, 6, s = 3 }, { 44, -206, 6, 4, s = 2.4 }, { -44, -206, 6, 4, s = 2.4 }, { -88, 40, 8, 6, s = 2.6 } },
    rootTex = MOSSWALL,
    roots = { { pts = { { -130, 100 }, { -112, 92 }, { -100, 100 } }, r0 = 4.5, r1 = 1.1, sink = 0.5, tint = { 170, 160, 140 } },
      { pts = { { 130, -100 }, { 114, -110 }, { 104, -104 } }, r0 = 4.5, r1 = 1.1, sink = 0.5, seed = 5, tint = { 170, 160, 140 } } },
    -- the THREE SEALED HEARTS (north wall): the big sign of each, and an opened heart under it - gold where it was opened
    carvings = {
      { x = -70, y = 62, z = -221.6, f = 0, s = 20, g = "sun", lit = G, frame = true, col = { 255, 150, 80 } },
      { x = -70, y = 30, z = -221.6, f = 0, s = 9, g = "heart", lit = G, col = { 255, 160, 90 } },
      { x = 0, y = 70, z = -223.4, f = 0, s = 18, g = "rings", lit = R, frame = true, col = { 200, 210, 230 } },
      { x = 0, y = 44, z = -223.4, f = 0, s = 8, g = "heart", lit = R, col = { 210, 220, 240 } },
      { x = 70, y = 62, z = -221.6, f = 0, s = 20, g = "star", lit = D, frame = true, col = { 150, 210, 255 } },
      { x = 70, y = 30, z = -221.6, f = 0, s = 9, g = "heart", lit = D, col = { 160, 210, 255 } },
      -- the keepers' late warning (west wall) and the old story (east wall)
      { x = -129.4, y = 56, z = -60, f = 90, s = 24, g = "hands", frame = true, glow = 0.45 },
      { x = 129.4, y = 56, z = 120, f = 270, s = 22, g = "pair", frame = true, glow = 0.35 },
      { x = -129.4, y = 56, z = 120, f = 90, s = 16, g = "wave", glow = 0.25 },
      { x = 129.4, y = 56, z = -40, f = 270, s = 16, g = "spiral", glow = 0.25 },
    },
    glows = {
      { -70, 46, -214, 26, c = { 1.0, 0.6, 0.3 }, a = 0.25, pulse = 1.1, when = G },
      { 0, 56, -214, 24, c = { 0.85, 0.9, 1.0 }, a = 0.22, pulse = 1.3, when = R },
      { 70, 46, -214, 26, c = { 0.6, 0.85, 1.0 }, a = 0.25, pulse = 0.9, when = D },
      { -124, 14, 60, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.5 }, { 124, 14, 60, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.2 },
      { -123, 14, -130, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.8 }, { 123, 14, -130, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.0 },
    },
    shafts = { { 0, 176, 12, 140, a = 0.09, c = { 255, 240, 200 } } }, -- (the daylight down the spiral behind the camera)
    flies = { { -110, -200, 110, 150, 14, 6, 28, c = { 200, 220, 255 } } },
    motes = { -100, -200, 100, 140, 16, 80, c = { 255, 226, 160 } },
    mist = { { 0, -190, 60, y = 2, c = { 0.55, 0.55, 0.65 }, a = 0.1 }, { 0, 40, 70, y = 2, c = { 0.5, 0.5, 0.55 }, a = 0.08 } },
  },
  obstacles = {
    { id = "e9_well_sign", kind = "sign", x = 30, y = 0, z = 140, f = 0, look = "e9.hearts_dim", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e9_iskar", char = 30, x = 70, y = 0, z = -100, f = 270, trainer = "e9.iskar", sight = 70, name = "e9.iskar_name" },
  },
  triggers = {
    { id = "e9_stair_in", x = 0, y = 0, z = 120, w = 40, d = 12, script = "e9.stair" },
    { id = "e9_h_groudon", x = -70, y = 0, z = -200, w = 12, d = 8, script = "e9.heart_groudon" },
    { id = "e9_h_registeel", x = 0, y = 0, z = -196, w = 10, d = 6, script = "e9.heart_registeel" },
    { id = "e9_h_deoxys", x = 70, y = 0, z = -200, w = 12, d = 8, script = "e9.heart_deoxys" },
    { id = "e9_hearts_panel", x = -116, y = 0, z = -60, w = 8, d = 18, script = "e9.hearts_panel" },
    { id = "e9_aid_well", x = 100, y = 0, z = 140, w = 12, d = 10, script = "e9.first_aid" },
  },
  zones = { { id = "e9_well_wild", x = 0, y = 0, z = -10, w = 90, d = 110, h = 30, table = "dex_post.depths_up_floor", rate = 0.03 } },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = -82, y = 0, z = 148, f = 0, scale = 0.99, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = -117, y = 0, z = 110, f = 210, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = 122, y = 0, z = 126, f = 0, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = 120, y = 0, z = 82, f = 105, scale = 0.78, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = -98, y = 0.6, z = 53, f = 120, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "mt_battle.sprout", x = -120, y = 0, z = 82, f = 300, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "lamp_1", piece = "lights.barrel_lantern", x = -36, y = 0, z = 168, f = 0, solid = false },
    { id = "lamp_2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 168, f = 0, solid = false },
    { id = "aid_basket", piece = "interiors.crate_stack_small", x = 112, y = 0, z = 150, f = 0, scale = 0.59 }, -- polishD
    { id = "col_w", piece = "original3.ruin_column", x = -30, y = 0, z = -214, f = 0, scale = 1.3 },
    { id = "col_e", piece = "original3.ruin_column", x = 30, y = 0, z = -214, f = 0, scale = 1.3 },
    { id = "col_fallen", piece = "original3.ruin_column", x = -108, y = 0, z = 36, f = 70, scale = 1.1 },
    { id = "iskar_bag", piece = "interiors.crate_stack_small", x = 92, y = 0, z = -150, f = 30, scale = 0.52 }, -- polishD
    { id = "iskar_lamp", piece = "lights.barrel_lantern", x = 100, y = 0, z = -120, f = 0, solid = false },
    { id = "root_h1", piece = "agate.root_hanging", x = -80, y = 74, z = 0, f = 0, solid = false },
    { id = "root_h2", piece = "agate.root_hanging", x = 70, y = 74, z = 90, f = 0, solid = false },
    { id = "fern_1", piece = "mt_battle.fern_cluster_a", x = -118, y = 0, z = 130, f = 0, solid = false },
    { id = "fern_2", piece = "mt_battle.fern_cluster_b", x = 118, y = 0, z = 100, f = 0, solid = false },
    { id = "fern_3", piece = "mt_battle.fern_cluster_a", x = -118, y = 0, z = -170, f = 0, solid = false },
    { id = "moss_1", piece = "relic_forest.rock_moss_b", x = 116, y = 0, z = -30, f = 0, scale = 0.6 },
    { id = "moss_2", piece = "relic_forest.rock_moss_a", x = -116, y = 0, z = -100, f = 0, scale = 0.55 },
    { id = "bones", piece = "original3.bones", x = 104, y = 0, z = 10, f = 40, scale = 0.5, solid = false },
  },
  doors = {
    -- up the spiral to the Circle's dais; on to the beam hall under the middle heart
    { id = "to_circle", x = 0, y = 0, z = 198, r = 10, to = { room = "plus:relic_circle", entry = 2 } },
    { id = "to_beams", x = 0, y = 0, z = -240, r = 10, to = { room = "plus:e9_beams", entry = 1 } },
  },
}
