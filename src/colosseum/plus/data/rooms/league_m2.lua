-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_m2": THE DUST CHAMBER, the second ELITE FOUR room
-- (GROUND; GRIER HOLT, a dust-storm prospector; COLOSSEUM_PLUS.md 50.5). A canyon-red chamber of raked SAND TERRACES
-- (raised `levels` in the corners and the HOODOO MOUND in the middle - the landmark; nobody walks onto them) with hoodoos,
-- a broken arch, old bones and a prospector's sieve on them, ruin columns round the mound; the walkable floor keeps the E4
-- building's REFLECTIVE floor. In from the second hall (south; locked behind while `league.e4_in` stands); GRIER before
-- the far door (north), open on `league.beat_e2_grier`.
-- ASSEMBLED BY REFERENCE (Pyrite's red cliff rock and packed dirt, Phenac's bands, Realgam's carpet, the disc's doors).
-- (br5a density: 200 u wide read empty from the middle - now 160 u with the mound as the middle's landmark)
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }   -- Pyrite's red cliff rock (the walls)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }   -- Pyrite's packed dirt (the floor, the terraces)
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local BACK = { flag = "league.e4_in", is = false }
local WON = { flag = "league.beat_e2_grier" }
local T = 10 -- the terraces' height (br5b: over the 9 u step the reach / density audits treat as walkable - nobody walks onto them in game either)
return {
  kind = "room",
  id = "plus:league_m2",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE DUST CHAMBER",
  -- 1 = in from the second hall (south); 2 = back from the third hall (by the far door; only once the run was cleared)
  entries = { { 0, 0, 110, 180 }, { 0, 0, -116, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -80, z0 = -140, x1 = 80, z1 = 140,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = ROCK, capTint = { 170, 110, 80 } },
    dress = { floor = DIRT, wall = ROCK, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.5, depth = 72, under = { 52, 30, 22 } }, -- the E4 building's REFLECTIVE floor, rust-dark under it
    -- the SAND TERRACES in the four corners and the HOODOO MOUND in the middle (the outline reads stepped, not a box)
    levels = { { -80, 44, -48, 140, T }, { 48, 44, 80, 140, T }, { -80, -140, -50, -56, T }, { 50, -140, 80, -56, T },
      { -26, -20, 26, 36, T } }, -- (br5c walk 0.66: a bigger mound, and the canyon spurs below)
    walls = { { -80, -50, -68, -10, 96 }, { 68, -50, 80, -10, 96 } },
    light = { amb = { 0.5, 0.42, 0.36 }, pts = { { 0, 60, -100, 1.0, 0.72, 0.45 }, { 0, 50, 10, 1.0, 0.65, 0.42 }, { 0, 40, 100, 1.0, 0.6, 0.4 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -140, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the far door (north)
      hall = {
        surfaces = { carpet = CARPET, sand = SAND },
        pilasters = { every = 60, w = 12, d = 5, s = "wall", base = { h = 8, d = 2, s = "trim" } --[[ league5: over the skirting's top (zfight) ]], cap = { h = 5, d = 3, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        ledges = { { y = 60, h = 4, d = 5, s = "band" } },
        floor = { ao = { w = 16, a = 0.5 },
          inlays = {
            { -14, 40, 14, 130, s = "carpet", tint = { 170, 70, 40 } },                                       -- the runner, rust (to the mound)
            { -14, -130, 14, -24, s = "carpet", tint = { 170, 70, 40 } },                                     -- ... on from the mound
            { -18, -134, 18, -130, s = "plate", tint = { 220, 186, 90 } },                                    -- the far door's gold sill
            { -24, -114, 24, -78, s = "sand", tint = { 230, 180, 120 }, frame = { w = 2.5, h = 0.8, s = "band" } }, -- GRIER's raked square
          },
          nosing = { s = "trim", h = 2, d = 3, tint = { 210, 170, 120 } } }, -- the terraces' edges read as steps
        rim = { w = 60, s = "wall", face = "wall", tint = { 170, 110, 80 } },
        apron = { depth = 100, s = "floor", tint = { 170, 120, 90 } },
      },
    },
  },
  look = {
    dust = { rate = 8, x0 = -80, z0 = -140, x1 = 80, z1 = 140, h = 40, c = { 1.0, 0.8, 0.55 }, a = 0.3, wind = 1.4 },
    glows = { { 0, 40, -136, 14, c = { 1.0, 0.75, 0.45 }, a = 0.35, pulse = 2 } },
  },
  npcs = {
    { id = "m2_grier", char = 12, x = 0, y = 0, z = -96, f = 0, talk = "league.e2_grier", name = "league.e2_grier_name" },
  },
  triggers = {
    { id = "m2_back", x = 0, y = 0, z = 126, w = 34, d = 10, script = "league.room_back", uxHint = { icon = "hand" } },
    { id = "m2_ahead", x = 0, y = 0, z = -128, w = 26, d = 10, script = "league.m2_ahead", uxHint = { icon = "hand" } },
    { id = "m2_look", x = 0, y = 0, z = 10, w = 64, d = 64, script = "league.m2_look", uxHint = { icon = "look" } },
  },
  props = {
    -- the HOODOO MOUND (y = T): two hoodoos and a rock stack
    -- (league5 colliders: a prop's coll is in the PIECE's units and scales with it - the catalog's own where it has one)
    { id = "m2_hoodoo_c", piece = "desert.hoodoo_a", x = -6, y = T, z = 14, f = 60, scale = 0.5 },
    { id = "m2_hoodoo_d", piece = "desert.hoodoo_b", x = 10, y = T, z = 4, f = 220, scale = 0.4 },
    { id = "m2_stack_c", piece = "desert.rock_stack", coll = { "cyl", r = 22 }, x = 8, y = T, z = 22, f = 30, scale = 0.4 },
    -- the corner terraces (y = T): hoodoos, the broken arch, bones, the sieve, a rock stack
    { id = "m2_hoodoo1", piece = "desert.hoodoo_a", x = -66, y = T, z = 120, f = 20, scale = 0.5 },
    { id = "m2_hoodoo2", piece = "desert.hoodoo_b", x = 66, y = T, z = 118, f = 200, scale = 0.5 },
    { id = "m2_hoodoo3", piece = "desert.hoodoo_a", x = 66, y = T, z = -120, f = 120, scale = 0.45 },
    { id = "m2_arch", piece = "offroad1.ruin_arch", x = -66, y = T, z = -98, f = 90, scale = 0.5 },
    { id = "m2_bones", piece = "original3.bones", x = 64, y = T, z = 70, f = 30, scale = 0.7 },
    { id = "m2_sift", piece = "outbuild1.sand_sift", coll = { "cyl", r = 9 }, x = -64, y = T, z = 70, f = 0, scale = 0.8 },
    { id = "m2_stack", piece = "desert.rock_stack", coll = { "cyl", r = 22 }, x = 64, y = T, z = -82, f = 0, scale = 0.5 },
    -- the floor: ruin columns round the mound, boulders, cactus, Phenac's palms in their planters, cases of finds
    { id = "m2_col1", piece = "original3.ruin_column", x = -50, y = 0, z = -30, f = 0 }, -- (p5c: +-50 and the catalog's coll - the way round the mound stays wide)
    { id = "m2_col2", piece = "original3.ruin_column", x = 50, y = 0, z = -30, f = 90 },
    { id = "m2_col3", piece = "original3.ruin_column", x = -50, y = 0, z = 30, f = 180 },
    { id = "m2_col4", piece = "original3.ruin_column", x = 50, y = 0, z = 30, f = 270 },
    { id = "m2_col5", piece = "original3.ruin_column", coll = { "cyl", r = 6 }, x = -30, y = 0, z = 100, f = 45 },
    { id = "m2_col6", piece = "original3.ruin_column", coll = { "cyl", r = 6 }, x = 30, y = 0, z = 100, f = 135 },
    { id = "m2_boulder1", piece = "desert.boulder_c", coll = { "cyl", r = 8 }, x = -60, y = 0, z = 0, f = 0, scale = 0.9 },
    { id = "m2_boulder2", piece = "desert.boulder_c", coll = { "cyl", r = 8 }, x = 60, y = 0, z = 6, f = 140, scale = 0.9 },
    { id = "m2_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -36, y = 0, z = -104, f = 0, scale = 0.8 },
    { id = "m2_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 36, y = 0, z = -104, f = 0, scale = 0.8 },
    { id = "m2_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -34, y = 0, z = 126, f = 0, scale = 0.7 },
    { id = "m2_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 34, y = 0, z = 126, f = 0, scale = 0.7 },
    { id = "m2_cactus1", piece = "original3.cactus_saguaro", x = -60, y = 0, z = -36, f = 0, scale = 0.8 },
    { id = "m2_cactus2", piece = "original3.cactus_saguaro", x = 62, y = 0, z = -30, f = 90, scale = 0.7 },
    { id = "m2_case1", piece = "furnish.mart_case_pyrite", x = -72, y = 0, z = 26, f = 90, scale = 0.7 },
    { id = "m2_case2", piece = "furnish.mart_case_pyrite", x = 72, y = 0, z = 30, f = 270, scale = 0.7 },
    { id = "m2_lamp_w", piece = "lights.lamp_stand", x = -24, y = 0, z = -130, f = 0 },
    { id = "m2_lamp_e", piece = "lights.lamp_stand", x = 24, y = 0, z = -130, f = 0 },
    { id = "m2_bench1", piece = "original2.stone_bench", x = -38, y = 0, z = 66, f = 90 },
    { id = "m2_bench2", piece = "original2.stone_bench", x = 38, y = 0, z = 66, f = 270 },
  },
  doors = {
    { id = "m2_in", x = 0, y = 0, z = 136, r = 5, to = { room = "plus:league_hall2", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 140.8, f = 180 } },
    { id = "m2_on", x = 0, y = 0, z = -136, r = 5, to = { room = "plus:league_hall3", entry = 1 }, when = WON,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -140.8, f = 0 } },
  },
}
