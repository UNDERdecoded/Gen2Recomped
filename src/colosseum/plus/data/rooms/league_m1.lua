-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_m1": THE TIDE HALL, the first ELITE FOUR room (WATER;
-- MARISOL VANTE, a tide-pilot of the Saltwind coast; COLOSSEUM_PLUS.md 50.5). In from the first hall (south; that door
-- locks behind while `league.e4_in` stands); MARISOL waits before the far door (north), which opens on her defeat
-- (`league.beat_e1_marisol`) onto the second hall. The GREAT TIDE POOL on the runner (the room's landmark) and two small
-- pools by the quay piers, mooring bollards and coral round them, Phenac's palms in their planters, Realgam's glass pillars
-- sunk under the REFLECTIVE floor (their baked halves = the reflection, as the lobby).
-- ASSEMBLED BY REFERENCE (Phenac's sandstone / plaster, Realgam's carpet and glass pillars, the disc's door panels).
-- (br5a density: 200 u wide read empty from the middle - now 160 u with the pool as the middle's landmark)
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local TEAL = { 120, 190, 200 }
local BACK = { flag = "league.e4_in", is = false }
local WON = { flag = "league.beat_e1_marisol" }
local CURB = { w = 3, h = 1.6, s = "trim", inner = true }
return {
  kind = "room",
  id = "plus:league_m1",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE TIDE HALL",
  -- 1 = in from the first hall (south); 2 = back from the second hall (by the far door; only once the run was cleared)
  entries = { { 0, 0, 110, 180 }, { 0, 0, -116, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -80, z0 = -140, x1 = 80, z1 = 140,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 120, 150, 160 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.55, depth = 72, under = { 22, 40, 52 } }, -- the E4 building's REFLECTIVE floor (as the lobby), sea-dark under it
    -- the outline: two quay piers into the room from the side walls and the far corners stepped in (not a box)
    walls = { { -80, -30, -62, 30, 96 }, { 62, -30, 80, 30, 96 }, { -80, -140, -58, -114, 96 }, { 58, -140, 80, -114, 96 } },
    light = { amb = { 0.4, 0.46, 0.52 }, pts = { { 0, 60, -100, 0.6, 0.85, 1.0 }, { 0, 30, 20, 0.5, 0.9, 1.0 }, { 0, 40, 100, 0.8, 0.9, 1.0 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -140, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the far door (north)
      hall = {
        surfaces = { carpet = CARPET },
        pilasters = { every = 56, w = 10, d = 5, s = "trim", base = { h = 6, d = 2, s = "band" }, cap = { h = 5, d = 3, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        ledges = { { y = 64, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 14, a = 0.45 },
          inlays = {
            { -14, 44, 14, 130, s = "carpet", tint = { 60, 110, 170 } },                                       -- the runner, sea blue (to the pool)
            { -14, -130, 14, -4, s = "carpet", tint = { 60, 110, 170 } },                                      -- ... on from the pool to the deck
            { -18, -134, 18, -130, s = "plate", tint = { 220, 186, 90 } },                                     -- the far door's gold sill
            { -22, -112, 22, -80, s = "plate", tint = TEAL, frame = { w = 2.5, h = 0.8, s = "band" } },        -- MARISOL's deck
          },
          -- the pools' stone curbs (the water sunk inside: the pools are `water` obstacles below)
          medallions = { { 0, 20, 27, s = "band", disc = false, ring = CURB }, -- (br5b: the pool r 24)
            { -46, 76, 15, s = "band", disc = false, ring = CURB }, { 46, 76, 15, s = "band", disc = false, ring = CURB } } },
        rim = { w = 60, s = "band", face = "wall", tint = { 190, 196, 190 } },
        apron = { depth = 100, s = "floor", tint = { 170, 180, 180 } },
      },
    },
  },
  look = {
    glows = { { 0, 40, -136, 14, c = { 0.6, 0.85, 1.0 }, a = 0.35, pulse = 2 }, { 0, 6, 20, 22, c = { 0.4, 0.8, 1.0 }, a = 0.3, pulse = 3 } },
    mist = { { 0, 20, 30, y = 1, c = { 0.85, 0.95, 1.0 }, a = 0.1, rise = 2, top = 14 } },
  },
  obstacles = {
    -- the TIDE POOLS (animated water, round: built basins; they block on foot)
    { id = "m1_pool", kind = "water", x = 0, y = 0, z = 20, r = 24 }, -- (br5b: r 22 -> 24, walk 0.65)
    { id = "m1_pool_w", kind = "water", x = -46, y = 0, z = 76, r = 12 },
    { id = "m1_pool_e", kind = "water", x = 46, y = 0, z = 76, r = 12 },
  },
  npcs = {
    { id = "m1_marisol", char = 19, x = 0, y = 0, z = -96, f = 0, talk = "league.e1_marisol", name = "league.e1_marisol_name" },
  },
  triggers = {
    { id = "m1_back", x = 0, y = 0, z = 126, w = 34, d = 10, script = "league.room_back", uxHint = { icon = "hand" } },
    { id = "m1_ahead", x = 0, y = 0, z = -128, w = 26, d = 10, script = "league.m1_ahead", uxHint = { icon = "hand" } },
    { id = "m1_look", x = 0, y = 0, z = 20, w = 60, d = 60, script = "league.m1_look", uxHint = { icon = "look" } },
  },
  props = {
    -- the glass pillars along the runner (sunk: the cut's baked reflection under the floor, as the lobby / hall1)
    { id = "m1_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -34, y = -33, z = -62, f = 0 },
    { id = "m1_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 34, y = -33, z = -62, f = 0 },
    { id = "m1_col5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -26, y = -33, z = 104, f = 0 },
    { id = "m1_col6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 26, y = -33, z = 104, f = 0 },
    -- the great pool's quay: mooring bollards and barnacle rocks round its curb
    { id = "m1_bol1", piece = "original2.bollard", coll = { "cyl", r = 3.4 }, x = -30, y = 0, z = 40, f = 0 },
    { id = "m1_bol2", piece = "original2.bollard", coll = { "cyl", r = 3.4 }, x = 30, y = 0, z = 40, f = 0 },
    { id = "m1_bol3", piece = "original2.bollard", coll = { "cyl", r = 3.4 }, x = -30, y = 0, z = 0, f = 0 },
    { id = "m1_bol4", piece = "original2.bollard", coll = { "cyl", r = 3.4 }, x = 30, y = 0, z = 0, f = 0 },
    { id = "m1_barn1", piece = "original3.barnacle_rock", x = -54, y = 0, z = 20, f = 80, scale = 0.8 }, -- (p5c: out by the pier - the way round the pool stays 15 u wide)
    { id = "m1_barn2", piece = "original3.barnacle_rock", x = 54, y = 0, z = 20, f = 260, scale = 0.8 },
    -- the small pools by the piers: coral
    { id = "m1_coral1", piece = "original.coral_rock", x = -66, y = 0, z = 92, f = 30 },
    { id = "m1_coral2", piece = "original.coral_rock", x = 66, y = 0, z = 92, f = 200 },
    { id = "m1_coral3", piece = "original.coral_rock", x = -64, y = 0, z = 56, f = 120, scale = 0.8 },
    { id = "m1_coral4", piece = "original.coral_rock", x = 64, y = 0, z = 56, f = 300, scale = 0.8 },
    -- br5b density (walk 0.65): palms on the piers' north corners (br5c: coral by the quay shut the way round the pool - gone)
    { id = "m1_palm7", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -50, y = 0, z = -16, f = 0, scale = 0.7 },
    { id = "m1_palm8", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 50, y = 0, z = -16, f = 0, scale = 0.7 },
    { id = "m1_barn3", piece = "original3.barnacle_rock", x = -24, y = 0, z = -34, f = 140, scale = 0.8 }, -- br5d (walk 0.63)
    { id = "m1_barn4", piece = "original3.barnacle_rock", x = 24, y = 0, z = -34, f = 320, scale = 0.8 },
    -- MARISOL's deck: crystal beacons either side, lamps by the far door, Phenac's palms in their planters
    { id = "m1_node_w", piece = "glasslab.node_lit", x = -36, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "m1_node_e", piece = "glasslab.node_lit", x = 36, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "m1_lamp_w", piece = "lights.lamp_stand", x = -24, y = 0, z = -130, f = 0 },
    { id = "m1_lamp_e", piece = "lights.lamp_stand", x = 24, y = 0, z = -130, f = 0 },
    { id = "m1_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -58, y = 0, z = -96, f = 0, scale = 0.8 },
    { id = "m1_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 58, y = 0, z = -96, f = 0, scale = 0.8 },
    { id = "m1_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -60, y = 0, z = 122, f = 0, scale = 0.7 },
    { id = "m1_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 60, y = 0, z = 122, f = 0, scale = 0.7 },
    { id = "m1_palm5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -54, y = 0, z = -48, f = 0, scale = 0.7 },
    { id = "m1_palm6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 54, y = 0, z = -48, f = 0, scale = 0.7 },
    -- the coast's charts in cases on the piers' north faces, lamps at the way in
    { id = "m1_case1", piece = "furnish.mart_case_pyrite", x = -68, y = 0, z = -72, f = 90, scale = 0.7 },
    { id = "m1_case2", piece = "furnish.mart_case_pyrite", x = 68, y = 0, z = -72, f = 270, scale = 0.7 },
    { id = "m1_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 124, f = 0 },
    { id = "m1_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 124, f = 0 },
  },
  doors = {
    -- the door behind (locked while the run lasts)
    { id = "m1_in", x = 0, y = 0, z = 136, r = 5, to = { room = "plus:league_hall1", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 140.8, f = 180 } },
    -- the far door: open once MARISOL is beaten
    { id = "m1_on", x = 0, y = 0, z = -136, r = 5, to = { room = "plus:league_hall2", entry = 1 }, when = WON,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -140.8, f = 0 } },
  },
}
