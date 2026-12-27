-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_m3": THE STAR ROOM, the third ELITE FOUR room (PSYCHIC;
-- SOREN AVELINE, an astronomer from the Star Trail; COLOSSEUM_PLUS.md 50.5). An observatory hall under Realgam's dome
-- panels: the GREAT TELESCOPE on its pier in the middle of the zodiac ring (the landmark), field scopes and survey sighting
-- stones in the side apses, a fallen meteorite, violet crystal spines and glass spires flanking SOREN, motes of starlight
-- drifting over the REFLECTIVE floor. In from the third hall (south; locked behind while `league.e4_in` stands); SOREN
-- before the far door (north), open on `league.beat_e3_soren`.
-- ASSEMBLED BY REFERENCE (Realgam's dome floor / wall / bands, Realgam's carpet and glass pillars, the disc's doors).
-- (br5a density: 200 u wide read empty from the middle - now 160 u with the telescope dais as the middle's landmark)
local FLOOR = { room = "D4_dome_1", mat = 12, px = { 0, 0, 512, 512 }, tile = 64 }
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_dome_1", mat = 33, px = { 0, 0, 128, 128 }, tile = 60 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local VIOLET = { 150, 130, 220 }
local GOLDRING = { w = 2.5, h = 0.8, s = "band", tint = { 220, 200, 120 } }
local BACK = { flag = "league.e4_in", is = false }
local WON = { flag = "league.beat_e3_soren" }
local D = 10 -- the telescope dais' height (br5b: over the audits' 9 u step - a level nobody walks onto)
return {
  kind = "room",
  id = "plus:league_m3",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE STAR ROOM",
  -- 1 = in from the third hall (south); 2 = back from the fourth hall (by the far door; only once the run was cleared)
  entries = { { 0, 0, 110, 180 }, { 0, 0, -116, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -80, z0 = -140, x1 = 80, z1 = 140,
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 110, 100, 150 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    gloss = { a = 0.6, depth = 80, under = { 18, 16, 40 } }, -- the E4 building's REFLECTIVE floor, night-dark under it
    -- the outline: an apse each side (the scopes' bays) and the far corners cut (not a box)
    -- (br5c walk 0.67: the apse walls run on to z -2 and the dais is bigger)
    walls = { { -80, -70, -64, -2, 100 }, { 64, -70, 80, -2, 100 }, { -80, -140, -56, -114, 100 }, { 56, -140, 80, -114, 100 } },
    levels = { { -24, -10, 24, 42, D } }, -- the TELESCOPE DAIS on the zodiac ring
    light = { amb = { 0.36, 0.34, 0.5 }, pts = { { 0, 70, -100, 0.7, 0.6, 1.0 }, { 0, 50, 16, 0.6, 0.55, 1.0 }, { 0, 40, 100, 0.8, 0.6, 1.0 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -140, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the far door (north)
      hall = {
        surfaces = { carpet = CARPET },
        pilasters = { every = 50, w = 10, d = 5, s = "plate", base = { h = 8, d = 2, s = "band" } --[[ league5: over the skirting's top (zfight) ]], cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "band" },
        ledges = { { y = 70, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 14, a = 0.5 },
          inlays = {
            { -14, 52, 14, 130, s = "carpet", tint = { 90, 70, 160 } },                                     -- the runner, night violet
            { -14, -130, 14, -20, s = "carpet", tint = { 90, 70, 160 } },
            { -18, -134, 18, -130, s = "plate", tint = { 220, 186, 90 } },                                   -- the far door's gold sill
          },
          -- the ZODIAC rings: round the telescope dais, SOREN's ring before the door, the apses' small rings
          medallions = { { 0, 16, 40, s = "plate", tint = { 110, 100, 170 }, ring = GOLDRING }, -- (r 40: round the bigger dais)
            { 0, -96, 20, s = "plate", tint = VIOLET, ring = GOLDRING },
            { -50, 80, 12, s = "plate", tint = VIOLET, ring = { w = 2, h = 0.8, s = "band" } },
            { 50, 80, 12, s = "plate", tint = VIOLET, ring = { w = 2, h = 0.8, s = "band" } } },
          nosing = { s = "band", h = 2, d = 3, tint = { 200, 190, 230 } } },
        rim = { w = 60, s = "wall", face = "wall", tint = { 120, 110, 160 } },
        apron = { depth = 100, s = "floor", tint = { 120, 110, 160 } },
      },
    },
  },
  look = {
    dust = { rate = 4, x0 = -80, z0 = -140, x1 = 80, z1 = 140, h = 80, c = { 0.85, 0.85, 1.0 }, a = 0.35, wind = 0.3 }, -- motes of starlight
    glows = { { 0, 40, -136, 14, c = { 0.7, 0.6, 1.0 }, a = 0.35, pulse = 2 }, { 0, 30, 16, 20, c = { 0.6, 0.5, 1.0 }, a = 0.3, pulse = 4 },
      { -62, 30, -50, 12, c = { 0.8, 0.6, 1.0 }, a = 0.3, pulse = 3 }, { 62, 30, -50, 12, c = { 0.8, 0.6, 1.0 }, a = 0.3, pulse = 3 } },
  },
  npcs = {
    { id = "m3_soren", char = 29, x = 0, y = 0, z = -96, f = 0, talk = "league.e3_soren", name = "league.e3_soren_name" },
  },
  triggers = {
    { id = "m3_back", x = 0, y = 0, z = 126, w = 34, d = 10, script = "league.room_back", uxHint = { icon = "hand" } },
    { id = "m3_ahead", x = 0, y = 0, z = -128, w = 26, d = 10, script = "league.m3_ahead", uxHint = { icon = "hand" } },
    { id = "m3_look", x = 0, y = 0, z = 16, w = 60, d = 60, script = "league.m3_look", uxHint = { icon = "look" } },
  },
  props = {
    -- the GREAT TELESCOPE on its dais (y = D), aimed up at the dome
    { id = "m3_scope", piece = "legends.telescope", x = 0, y = D, z = 16, f = 200, scale = 0.8 },
    -- the apses: a field scope and a sighting stone each side, the meteorite
    { id = "m3_scope2", piece = "legends.scope_small", coll = { "cyl", r = 5 }, x = 52, y = 0, z = -48, f = 300 },
    { id = "m3_sight1", piece = "legends.sighting_stone", x = 54, y = 0, z = -14, f = 270, scale = 0.9 },
    { id = "m3_sight2", piece = "legends.sighting_stone", x = -54, y = 0, z = -14, f = 90, scale = 0.9 },
    { id = "m3_meteor", piece = "legends.meteorite", x = -50, y = 0, z = -48, f = 0, scale = 0.9 },
    -- violet crystal spines and glass spires flanking SOREN; crystal clusters on the small rings
    { id = "m3_spine_w", piece = "legends.crystal_spine", x = -34, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "m3_spine_e", piece = "legends.crystal_spine", x = 34, y = 0, z = -100, f = 180, scale = 0.9 },
    { id = "m3_spire_w", piece = "glasslab.spire", x = -60, y = 0, z = -96, f = 0, scale = 0.7 },
    { id = "m3_spire_e", piece = "glasslab.spire", x = 60, y = 0, z = -96, f = 0, scale = 0.7 },
    { id = "m3_cl1", piece = "legends.crystal_cluster", x = -50, y = 0, z = 80, f = 0 },
    { id = "m3_cl2", piece = "legends.crystal_cluster", x = 50, y = 0, z = 80, f = 120 },
    { id = "m3_node_w", piece = "glasslab.node_lit", x = -62, y = 0, z = 120, f = 0, scale = 0.8 },
    { id = "m3_node_e", piece = "glasslab.node_lit", x = 62, y = 0, z = 120, f = 0, scale = 0.8 },
    -- the glass pillars along the runner (sunk: the baked reflection under the floor)
    { id = "m3_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -30, y = -33, z = -56, f = 0 },
    { id = "m3_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 30, y = -33, z = -56, f = 0 },
    { id = "m3_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -30, y = -33, z = 96, f = 0 },
    { id = "m3_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 30, y = -33, z = 96, f = 0 },
    -- the star charts in cases, benches, lamps by both doors
    { id = "m3_case1", piece = "furnish.mart_case_pyrite", x = -70, y = 0, z = 30, f = 90, scale = 0.7 },
    { id = "m3_case2", piece = "furnish.mart_case_pyrite", x = 70, y = 0, z = 30, f = 270, scale = 0.7 },
    { id = "m3_bench1", piece = "original2.stone_bench", x = -60, y = 0, z = 100, f = 90 },
    { id = "m3_bench2", piece = "original2.stone_bench", x = 60, y = 0, z = 100, f = 270 },
    { id = "m3_lamp_w", piece = "lights.lamp_stand", x = -24, y = 0, z = -130, f = 0 },
    { id = "m3_lamp_e", piece = "lights.lamp_stand", x = 24, y = 0, z = -130, f = 0 },
    { id = "m3_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 124, f = 0 },
    { id = "m3_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 124, f = 0 },
  },
  doors = {
    { id = "m3_in", x = 0, y = 0, z = 136, r = 5, to = { room = "plus:league_hall3", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 140.8, f = 180 } },
    { id = "m3_on", x = 0, y = 0, z = -136, r = 5, to = { room = "plus:league_hall4", entry = 1 }, when = WON,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -140.8, f = 0 } },
  },
}
