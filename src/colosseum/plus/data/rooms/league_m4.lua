-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_m4": THE RINGS, the fourth ELITE FOUR room (FIGHTING;
-- KAELA DRUMMOND, a former MT. BATTLE champion; COLOSSEUM_PLUS.md 50.5). A training dojo: the GREAT RING - a raised stone
-- bout platform with a standing stone at each corner (the landmark) - in the middle, practice rings set into the
-- REFLECTIVE floor, running pillars and granite blocks in the training bays, timber lantern posts. In from the fourth hall
-- (south; locked behind while `league.e4_in` stands); KAELA in the far ring before the last door (north), which opens on
-- `league.beat_e4_kaela` onto the CHAMPION's chamber.
-- ASSEMBLED BY REFERENCE (Phenac's sandstone / plaster and bands, the Under's plank timber, Realgam's carpet, the disc's doors).
-- (br5a density: 200 u wide read empty from the middle - now 160 u with the great ring as the middle's landmark)
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local STONE = { 200, 190, 170 }
local BACK = { flag = "league.e4_in", is = false }
local WON = { flag = "league.beat_e4_kaela" }
local R = 10 -- the great ring's height (br5b: over the audits' 9 u step - a level nobody walks onto)
return {
  kind = "room",
  id = "plus:league_m4",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE RINGS",
  -- 1 = in from the fourth hall (south); 2 = back from the CHAMPION's chamber (only once the run was cleared)
  entries = { { 0, 0, 110, 180 }, { 0, 0, -116, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -80, z0 = -140, x1 = 80, z1 = 140,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 130, 110 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.55, depth = 72, under = { 44, 32, 24 } }, -- the E4 building's REFLECTIVE floor
    -- the outline: the side training bays' walls and the far corners stepped in (not a box)
    -- (br5c walk 0.70: + the practice bays' piers either side of the great ring, and a bigger ring)
    walls = { { -80, 40, -64, 70, 96 }, { 64, 40, 80, 70, 96 }, { -80, -140, -56, -114, 96 }, { 56, -140, 80, -114, 96 },
      { -80, -64, -66, -14, 96 }, { 66, -64, 80, -14, 96 } },
    levels = { { -28, -22, 28, 36, R } }, -- the GREAT RING
    light = { amb = { 0.5, 0.44, 0.4 }, pts = { { 0, 60, -96, 1.0, 0.8, 0.55 }, { 0, 50, 8, 1.0, 0.86, 0.66 }, { 0, 40, 100, 0.8, 0.8, 0.9 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -140, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the last door (north)
      hall = {
        surfaces = { carpet = CARPET, timber = TIMBER },
        pilasters = { every = 50, w = 10, d = 5, s = "timber", base = { h = 6, d = 2, s = "band" }, cap = { h = 5, d = 3, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 14, a = 0.45 },
          inlays = {
            { -14, 40, 14, 130, s = "carpet", tint = { 190, 60, 56 } },                                       -- the runner (to the great ring)
            { -18, -134, 18, -130, s = "plate", tint = { 220, 186, 90 } },                                     -- the last door's gold sill
            -- (p5a: "trim", not the plate crop - its arrows read as spin tiles on a mat this big)
            { -24, -18, 24, 32, s = "trim", y = R, tint = { 214, 200, 170 }, frame = { w = 3, h = 1.2, s = "trim", tint = STONE } }, -- the great ring's mat
          },
          -- the STONE RINGS: KAELA's ring before the door, two practice rings
          medallions = { { 0, -96, 24, s = "floor", tint = { 220, 150, 110 }, ring = { w = 3, h = 1.2, s = "trim", tint = STONE } }, -- (floor, not the arrowed plate)
            { -48, -60, 14, s = "floor", tint = { 200, 190, 170 }, ring = { w = 2.5, h = 1, s = "trim", tint = STONE } },
            { 48, -60, 14, s = "floor", tint = { 200, 190, 170 }, ring = { w = 2.5, h = 1, s = "trim", tint = STONE } } },
          nosing = { s = "trim", h = 2, d = 3, tint = STONE } },
        rim = { w = 60, s = "band", face = "wall", tint = { 204, 190, 160 } },
        apron = { depth = 100, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = { glows = { { 0, 40, -136, 14, c = { 1.0, 0.8, 0.5 }, a = 0.35, pulse = 2 }, { 0, 10, 8, 30, c = { 1.0, 0.85, 0.6 }, a = 0.18, pulse = 5 } } },
  npcs = {
    { id = "m4_kaela", char = 18, x = 0, y = 0, z = -96, f = 0, talk = "league.e4_kaela", name = "league.e4_kaela_name" },
  },
  triggers = {
    { id = "m4_back", x = 0, y = 0, z = 126, w = 34, d = 10, script = "league.room_back", uxHint = { icon = "hand" } },
    { id = "m4_ahead", x = 0, y = 0, z = -128, w = 26, d = 10, script = "league.m4_ahead", uxHint = { icon = "hand" } },
    { id = "m4_look", x = 0, y = 0, z = 8, w = 64, d = 64, script = "league.m4_look", uxHint = { icon = "look" } },
  },
  props = {
    -- the standing stones at the great ring's corners (y = R)
    { id = "m4_stone1", piece = "legends.standing_stone", x = -22, y = R, z = -16, f = 45, scale = 0.7 },
    { id = "m4_stone2", piece = "legends.standing_stone", x = 22, y = R, z = -16, f = 315, scale = 0.7 },
    { id = "m4_stone3", piece = "legends.standing_stone", x = -22, y = R, z = 30, f = 135, scale = 0.7 },
    { id = "m4_stone4", piece = "legends.standing_stone", x = 22, y = R, z = 30, f = 225, scale = 0.7 },
    -- the training bays: running pillars (south of the bay walls), granite blocks and a boulder (north of them)
    { id = "m4_pil1", piece = "jump1.pillar_18", coll = { "cyl", r = 12 }, x = -62, y = 0, z = 86, f = 0, scale = 0.7 },
    { id = "m4_pil2", piece = "jump1.pillar_36", coll = { "cyl", r = 12 }, x = -62, y = 0, z = 112, f = 0, scale = 0.7 },
    { id = "m4_pil3", piece = "jump1.pillar_18", coll = { "cyl", r = 12 }, x = 62, y = 0, z = 86, f = 0, scale = 0.7 },
    { id = "m4_pil4", piece = "jump1.pillar_36", coll = { "cyl", r = 12 }, x = 62, y = 0, z = 112, f = 0, scale = 0.7 },
    { id = "m4_blocks", piece = "desert.rock_blocks", x = -62, y = 0, z = 18, f = 90, scale = 0.45 }, -- (the catalog's { "box" }: the cut's footprint)
    { id = "m4_boulder", piece = "outbuild17.boulder_big", coll = { "cyl", r = 14 }, x = 62, y = 0, z = 18, f = 30, scale = 0.6 }, -- (coll in the piece's units, scaled)
    -- round the great ring: lantern posts on the runner's sides
    { id = "m4_post_sw", piece = "original3.lantern_post", coll = { "cyl", r = 2 }, x = -30, y = 0, z = 44, f = 90 },
    { id = "m4_post_se", piece = "original3.lantern_post", coll = { "cyl", r = 2 }, x = 30, y = 0, z = 44, f = 270 },
    -- KAELA's ring: lantern posts and Phenac's palms in their planters
    { id = "m4_post_w", piece = "original3.lantern_post", coll = { "cyl", r = 2 }, x = -30, y = 0, z = -100, f = 90 },
    { id = "m4_post_e", piece = "original3.lantern_post", coll = { "cyl", r = 2 }, x = 30, y = 0, z = -100, f = 270 },
    { id = "m4_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -44, y = 0, z = -100, f = 0, scale = 0.7 },
    { id = "m4_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 44, y = 0, z = -100, f = 0, scale = 0.7 },
    { id = "m4_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -36, y = 0, z = 120, f = 0, scale = 0.7 },
    { id = "m4_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 36, y = 0, z = 120, f = 0, scale = 0.7 },
    -- the practice rings' belts in cases and plinths, benches, the lamps
    { id = "m4_case1", piece = "furnish.mart_case_pyrite", x = -70, y = 0, z = -76, f = 90, scale = 0.7 },
    { id = "m4_case2", piece = "furnish.mart_case_pyrite", x = 70, y = 0, z = -76, f = 270, scale = 0.7 },
    { id = "m4_plinth1", piece = "original.badge_plinth", x = -48, y = 0, z = -34, f = 0 },
    { id = "m4_plinth2", piece = "original.badge_plinth", x = 48, y = 0, z = -34, f = 0 },
    -- br5d (walk 0.69): granite lifting blocks on the two practice rings
    { id = "m4_blocks_w", piece = "desert.rock_blocks", x = -48, y = 0, z = -60, f = 0, scale = 0.4 },
    { id = "m4_blocks_e", piece = "desert.rock_blocks", x = 48, y = 0, z = -60, f = 180, scale = 0.4 },
    { id = "m4_bench1", piece = "original2.stone_bench", x = -47, y = 0, z = -16, f = 90 }, -- (p5c/br5f: 13 u off the great ring - the way round stays open, the middle reads furnished)
    { id = "m4_bench2", piece = "original2.stone_bench", x = 47, y = 0, z = -16, f = 270 },
    { id = "m4_lamp_w", piece = "lights.lamp_stand", x = -24, y = 0, z = -130, f = 0 },
    { id = "m4_lamp_e", piece = "lights.lamp_stand", x = 24, y = 0, z = -130, f = 0 },
    { id = "m4_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 124, f = 0 },
    { id = "m4_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 124, f = 0 },
  },
  doors = {
    { id = "m4_in", x = 0, y = 0, z = 136, r = 5, to = { room = "plus:league_hall4", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 140.8, f = 180 } },
    { id = "m4_on", x = 0, y = 0, z = -136, r = 5, to = { room = "plus:league_champ", entry = 1 }, when = WON,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -140.8, f = 0 } },
  },
}
