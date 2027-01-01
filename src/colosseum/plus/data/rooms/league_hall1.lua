-- COLOSSEUM+ CPLUS-LEAGUE-4 (tag "-- league4") room "plus:league_hall1": THE FIRST HALL past the LEAGUE's great door
-- (COLOSSEUM_PLUS.md 50.4). A long marble hall: the great door behind Wes (south) is locked (`league.e4_in`), the first
-- member's door ahead (north) opens onto the TIDE HALL (plus:league_m1). -- league5: (was a round-3 stub with an aide)
-- ASSEMBLED BY REFERENCE (Phenac's sandstone / plaster, Realgam's carpet and glass pillars, the disc's door panels).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local IN = { flag = "league.e4_in" } -- league5: the first member's door is open during the run (the stub's aide is gone)
return {
  kind = "room",
  id = "plus:league_hall1",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE FIRST HALL",
  -- 1 = in through the great door (south)
  entries = { { 0, 0, 150, 180 }, { 0, 0, -160, 0 } }, -- league5: 2 = back from the TIDE HALL (only if the run was cleared)
  ground = {
    seatProps = true,
    kind = "hall", x0 = -58, z0 = -190, x1 = 58, z1 = 190, -- league4 br4b: narrowed from +-70 (def walk 0.79)
    openWalls = true, -- im1 (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles"): im1.league_long is the four walls, in the outside's marble, leaded windows and frieze
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.6, depth = 72, under = { 40, 34, 30 } }, -- league4 (user: the E4 building's REFLECTIVE floor, as the lobby)
    light = { amb = { 0.44, 0.42, 0.42 }, pts = { { 0, 60, -150, 0.7, 0.8, 1.0 }, { 0, 50, 60, 1.0, 0.86, 0.66 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -190, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the first member's door (north)
      hall = {
        surfaces = { carpet = CARPET },
        floor = { ao = { w = 14, a = 0.45 },
          inlays = { { -14, -180, 14, 180, s = "carpet", tint = { 190, 60, 56 } } } },
        apron = { depth = 100, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = { cam = { dist = 225, pitch = 0.72 },
    pools = { { -58, -169, 40, a = 0.30, glass = { 1, 0 } }, { 58, -169, 40, a = 0.16, glass = { -1, 0 } }, { -58, -127, 40, a = 0.30, glass = { 1, 0 } }, { 58, -127, 40, a = 0.16, glass = { -1, 0 } }, { -58, -84, 40, a = 0.30, glass = { 1, 0 } }, { 58, -84, 40, a = 0.16, glass = { -1, 0 } }, { -58, -42, 40, a = 0.30, glass = { 1, 0 } }, { 58, -42, 40, a = 0.16, glass = { -1, 0 } }, { -58, 0, 40, a = 0.30, glass = { 1, 0 } }, { 58, 0, 40, a = 0.16, glass = { -1, 0 } }, { -58, 42, 40, a = 0.30, glass = { 1, 0 } }, { 58, 42, 40, a = 0.16, glass = { -1, 0 } }, { -58, 84, 40, a = 0.30, glass = { 1, 0 } }, { 58, 84, 40, a = 0.16, glass = { -1, 0 } }, { -58, 127, 40, a = 0.30, glass = { 1, 0 } }, { 58, 127, 40, a = 0.16, glass = { -1, 0 } }, { -58, 169, 40, a = 0.30, glass = { 1, 0 } }, { 58, 169, 40, a = 0.16, glass = { -1, 0 } } }, -- im1: the sun through the leaded windows
    glows = { { 0, 40, -186, 14, c = { 0.6, 0.8, 1.0 }, a = 0.35, pulse = 2 } } },
  npcs = {}, -- league5: (the round-3 stub's LEAGUE AIDE is gone: the run goes on to the TIDE HALL)
  triggers = {
    { id = "h1_back", x = 0, y = 0, z = 176, w = 34, d = 10, script = "league.h1_back", uxHint = { icon = "hand" } },
    { id = "h1_ahead", x = 0, y = 0, z = -178, w = 26, d = 10, script = "league.h1_ahead", uxHint = { icon = "hand" } },
  },
  props = {
    { id = "league_walls", piece = "im1.league_long", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "h1_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -44, y = -33, z = -110, f = 0 }, -- (the cut's baked reflection, 27.5 x 1.2, below the floor)
    { id = "h1_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 44, y = -33, z = -110, f = 0 },
    { id = "h1_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -44, y = -33, z = 0, f = 0 },
    { id = "h1_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 44, y = -33, z = 0, f = 0 },
    { id = "h1_col5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -44, y = -33, z = 110, f = 0 },
    { id = "h1_col6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 44, y = -33, z = 110, f = 0 },
    { id = "h1_lamp_w", piece = "lights.lamp_stand", x = -30, y = 0, z = -176, f = 0 },
    { id = "h1_lamp_e", piece = "lights.lamp_stand", x = 30, y = 0, z = -176, f = 0 },
    { id = "h1_plant1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -46, y = 0, z = 60, f = 0, scale = 0.7 },
    { id = "h1_plant2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 46, y = 0, z = -60, f = 0, scale = 0.7 },
    -- br4a density (the hall read empty): the challengers' statues on plinths flanking the runner, cases, benches
    { id = "h1_statue_w", piece = "glasslab.statue", x = -36, y = 0, z = 30, f = 90, scale = 0.8 },
    { id = "h1_statue_e", piece = "glasslab.statue", x = 36, y = 0, z = -30, f = 270, scale = 0.8 },
    { id = "h1_plinth_w", piece = "original.badge_plinth", x = -36, y = 0, z = -30, f = 90 },
    { id = "h1_plinth_e", piece = "original.badge_plinth", x = 36, y = 0, z = 30, f = 270 },
    { id = "h1_case1", piece = "furnish.mart_case_pyrite", x = -48, y = 0, z = -55, f = 90, scale = 0.7 },
    { id = "h1_case2", piece = "furnish.mart_case_pyrite", x = 48, y = 0, z = 55, f = 270, scale = 0.7 },
    { id = "h1_bench1", piece = "original2.stone_bench", x = -46, y = 0, z = 150, f = 90 },
    { id = "h1_bench2", piece = "original2.stone_bench", x = 46, y = 0, z = 150, f = 270 },
    { id = "h1_plant3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -24, y = 0, z = 70, f = 0, scale = 0.6 },
    { id = "h1_plant4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 24, y = 0, z = -70, f = 0, scale = 0.6 },
    { id = "h1_plant5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 24, y = 0, z = 70, f = 0, scale = 0.6 },   -- br4c (def walk 0.62)
    { id = "h1_plant6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -24, y = 0, z = -70, f = 0, scale = 0.6 },
    { id = "h1_case3", piece = "furnish.mart_case_pyrite", x = -48, y = 0, z = 40, f = 90, scale = 0.7 },
    { id = "h1_case4", piece = "furnish.mart_case_pyrite", x = 48, y = 0, z = -40, f = 270, scale = 0.7 },
    { id = "h1_fount", piece = "realgam2.statue_fountain", x = 0, y = 0, z = 6, f = 180, scale = 1.2, coll = { "cyl", r = 19 } }, -- (league4 br4d: not sunk - the basin) -- (faces the great door, south; coll = the basin's rim)
  },
  doors = {
    -- the great door behind (locked: no `to` is ever open while league.e4_in stands; the aide takes Wes back for now)
    { id = "h1_great", x = 0, y = 0, z = 186, r = 5, to = { room = "plus:league_lobby", entry = 2 }, when = { flag = "league.e4_in", is = false },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 190.8, f = 180 } },
    -- the first member's door ahead -- league5: into the TIDE HALL (plus:league_m1)
    { id = "h1_on", x = 0, y = 0, z = -186, r = 5, to = { room = "plus:league_m1", entry = 1 }, when = IN,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -190.8, f = 0 } },
  },
}
