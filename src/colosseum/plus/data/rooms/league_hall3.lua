-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_hall3": THE THIRD HALL of the ORRE LEAGUE's run
-- (COLOSSEUM_PLUS.md 50.4): from the DUST CHAMBER (south; locked behind while `league.e4_in` stands) to the STAR ROOM
-- (north; open). No healing - items only. Phenac's palms in their planters, the second member's plaque by a ruin column,
-- the REFLECTIVE floor with Realgam's glass pillars sunk through it (as hall1).
-- ASSEMBLED BY REFERENCE (Phenac's sandstone / plaster, Realgam's carpet and glass pillars, the disc's door panels).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local IN = { flag = "league.e4_in" }
local BACK = { flag = "league.e4_in", is = false }
return {
  kind = "room",
  id = "plus:league_hall3",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE THIRD HALL",
  -- 1 = in from the DUST CHAMBER (south); 2 = back from the STAR ROOM (north; only once the run was cleared)
  entries = { { 0, 0, 120, 180 }, { 0, 0, -120, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -58, z0 = -150, x1 = 58, z1 = 150,
    openWalls = true, -- im1 (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles"): im1.league_mid is the four walls, in the outside's marble, leaded windows and frieze
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.6, depth = 72, under = { 40, 34, 30 } }, -- the E4 building's REFLECTIVE floor (as hall1)
    light = { amb = { 0.44, 0.42, 0.42 }, pts = { { 0, 60, -110, 0.75, 0.7, 1.0 }, { 0, 50, 60, 1.0, 0.78, 0.55 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -150, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the door ahead (north)
      hall = {
        surfaces = { carpet = CARPET },
        floor = { ao = { w = 14, a = 0.45 },
          inlays = { { -14, -140, 14, 140, s = "carpet", tint = { 190, 60, 56 } },
            { -22, -22, 22, 22, s = "plate", tint = { 200, 120, 80 }, frame = { w = 2.5, h = 0.8, s = "band" } } } }, -- the canyon-red square behind
        apron = { depth = 100, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = { cam = { dist = 225, pitch = 0.72 },
    pools = { { -58, -129, 40, a = 0.30, glass = { 1, 0 } }, { 58, -129, 40, a = 0.16, glass = { -1, 0 } }, { -58, -86, 40, a = 0.30, glass = { 1, 0 } }, { 58, -86, 40, a = 0.16, glass = { -1, 0 } }, { -58, -43, 40, a = 0.30, glass = { 1, 0 } }, { 58, -43, 40, a = 0.16, glass = { -1, 0 } }, { -58, 0, 40, a = 0.30, glass = { 1, 0 } }, { 58, 0, 40, a = 0.16, glass = { -1, 0 } }, { -58, 43, 40, a = 0.30, glass = { 1, 0 } }, { 58, 43, 40, a = 0.16, glass = { -1, 0 } }, { -58, 86, 40, a = 0.30, glass = { 1, 0 } }, { 58, 86, 40, a = 0.16, glass = { -1, 0 } }, { -58, 129, 40, a = 0.30, glass = { 1, 0 } }, { 58, 129, 40, a = 0.16, glass = { -1, 0 } } }, -- im1: the sun through the leaded windows
    glows = { { 0, 40, -146, 14, c = { 0.75, 0.65, 1.0 }, a = 0.35, pulse = 2 } } },
  npcs = {},
  triggers = {
    { id = "h3_back", x = 0, y = 0, z = 136, w = 34, d = 10, script = "league.hall_back", uxHint = { icon = "hand" } },
    { id = "h3_ahead", x = 0, y = 0, z = -138, w = 26, d = 10, script = "league.hall_ahead", uxHint = { icon = "hand" } },
    { id = "h3_plaque", x = 36, y = 0, z = 0, w = 30, d = 30, script = "league.hall_plaque_3", uxHint = { icon = "look" } },
  },
  props = {
    { id = "league_walls", piece = "im1.league_mid", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "h3_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -44, y = -33, z = -90, f = 0 }, -- (sunk: the baked reflection under the floor)
    { id = "h3_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 44, y = -33, z = -90, f = 0 },
    { id = "h3_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -44, y = -33, z = 90, f = 0 },
    { id = "h3_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 44, y = -33, z = 90, f = 0 },
    { id = "h3_lamp_w", piece = "lights.lamp_stand", x = -30, y = 0, z = -140, f = 0 },
    { id = "h3_lamp_e", piece = "lights.lamp_stand", x = 30, y = 0, z = -140, f = 0 },
    -- the planters between the rooms: Phenac's palm in its round planter
    { id = "h3_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -44, y = 0, z = -50, f = 0, scale = 0.7 },
    { id = "h3_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 44, y = 0, z = -50, f = 0, scale = 0.7 },
    { id = "h3_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -44, y = 0, z = 50, f = 0, scale = 0.7 },
    { id = "h3_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 44, y = 0, z = 50, f = 0, scale = 0.7 },
    { id = "h3_palm5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -26, y = 0, z = -110, f = 0, scale = 0.6 },
    { id = "h3_palm6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 26, y = 0, z = -110, f = 0, scale = 0.6 },
    { id = "h3_palm7", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -14, y = 0, z = 90, f = 0, scale = 0.6 }, -- br5b (near 19): an avenue pair on the runner's edges
    { id = "h3_palm8", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 14, y = 0, z = 90, f = 0, scale = 0.6 },
    -- the second member's plaque (A) by a ruin column, the challengers' statue, cases and benches
    { id = "h3_plinth", piece = "original.badge_plinth", x = 40, y = 0, z = 0, f = 270 },
    { id = "h3_column", piece = "original3.ruin_column", x = 42, y = 0, z = -22, f = 0, scale = 0.8 },
    { id = "h3_statue", piece = "glasslab.statue", x = -40, y = 0, z = 0, f = 90, scale = 0.8 },
    { id = "h3_case1", piece = "furnish.mart_case_pyrite", x = -48, y = 0, z = 24, f = 90, scale = 0.7 },
    { id = "h3_case2", piece = "furnish.mart_case_pyrite", x = 48, y = 0, z = 24, f = 270, scale = 0.7 },
    { id = "h3_bench1", piece = "original2.stone_bench", x = -46, y = 0, z = 122, f = 90 },
    { id = "h3_bench2", piece = "original2.stone_bench", x = 46, y = 0, z = 122, f = 270 },
    { id = "h3_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 136, f = 0 },
    { id = "h3_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 136, f = 0 },
    -- br5a density (the middle read empty): the hall's statue fountain on the runner, as hall1 (faces the way in; coll = its rim, scaled)
    { id = "h3_fount", piece = "realgam2.statue_fountain", x = 0, y = 0, z = 6, f = 180, scale = 1.2, coll = { "cyl", r = 19 } },
  },
  doors = {
    { id = "h3_in", x = 0, y = 0, z = 146, r = 5, to = { room = "plus:league_m2", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 150.8, f = 180 } },
    { id = "h3_on", x = 0, y = 0, z = -146, r = 5, to = { room = "plus:league_m3", entry = 1 }, when = IN,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -150.8, f = 0 } },
  },
}
