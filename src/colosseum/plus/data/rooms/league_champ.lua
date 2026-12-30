-- COLOSSEUM+ CPLUS-LEAGUE-5 (tag "-- league5") room "plus:league_champ": THE CHAMPION'S CHAMBER (COLOSSEUM_PLUS.md 50.4 /
-- 50.5). A sunlit hall under the League's glass dome: light falling in shafts onto the CHAMPION's gold ring, Realgam's
-- dome panels, glass pillars sunk under the REFLECTIVE floor, the great statue fountain in the middle (the landmark), the
-- challengers' glass statues, Phenac's palms in their planters, the League's emblem over the HALL OF FAME door. In from the
-- RINGS (south; locked behind while `league.e4_in` stands); CHAMPION SERAPHINE ODELL on her ring before the HALL OF FAME
-- door (north). The HALL OF FAME is the next round (`league.fame_open` never set yet): after the win her staff walk the
-- new CHAMPION down to the lobby.
-- ASSEMBLED BY REFERENCE (Realgam's dome floor / wall / bands, Phenac's bands, Realgam's carpet, glass pillars and
-- statue fountains, the disc's door panels).
-- (br5a density: 240 u wide read empty from the middle - now 180 u with the fountain as the middle's landmark)
local FLOOR = { room = "D4_dome_1", mat = 12, px = { 0, 0, 512, 512 }, tile = 64 }
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_dome_1", mat = 33, px = { 0, 0, 128, 128 }, tile = 60 }
local PBAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local GOLD = { 230, 196, 100 }
local BACK = { flag = "league.e4_in", is = false }
local FAME = { flag = "league.fame_open" }
return {
  kind = "room",
  id = "plus:league_champ",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE CHAMPION'S CHAMBER",
  -- 1 = in from the RINGS (south); 2 = back from the HALL OF FAME (league6: plus:league_fame)
  entries = { { 0, 0, 120, 180 }, { 0, 0, -146, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -90, z0 = -170, x1 = 90, z1 = 150,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 180, 170, 150 } },
    dress = { floor = FLOOR, wall = WALL, band = PBAND, trim = BAND, plate = PLATE },
    gloss = { a = 0.6, depth = 80, under = { 46, 40, 30 } }, -- the E4 building's REFLECTIVE floor
    -- the outline: the apse round the CHAMPION's ring (the far corners stepped twice) and two side bays
    walls = { { -90, -170, -60, -144, 110 }, { 60, -170, 90, -144, 110 }, { -90, -144, -76, -116, 110 }, { 76, -144, 90, -116, 110 },
      { -90, -20, -72, 30, 110 }, { 72, -20, 90, 30, 110 } },
    light = { amb = { 0.58, 0.54, 0.48 }, pts = { { 0, 80, -120, 1.0, 0.92, 0.72 }, { 0, 50, 10, 1.0, 0.9, 0.75 }, { 0, 50, 100, 0.8, 0.85, 1.0 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -170, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- the HALL OF FAME door (north)
      hall = {
        surfaces = { carpet = CARPET },
        -- (zfight1: base h 9, not 7 - its top sat flush with the skirting's top, same band surface = 44 coplanar overlaps)
        pilasters = { every = 48, w = 12, d = 6, s = "plate", base = { h = 9, d = 2, s = "band" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "band" },
        ledges = { { y = 72, h = 4, d = 5, s = "band" }, { y = 92, h = 3, d = 3, s = "trim" } },
        floor = { ao = { w = 16, a = 0.45 },
          inlays = {
            { -14, 40, 14, 140, s = "carpet", tint = { 190, 60, 56 } },                                       -- the runner to the fountain
            { -14, -100, 14, -20, s = "carpet", tint = { 190, 60, 56 } },                                     -- ... on to the CHAMPION's ring
            { -18, -164, 18, -160, s = "plate", tint = GOLD },                                                 -- the HALL OF FAME door's gold sill
          },
          medallions = { { 0, -126, 28, s = "plate", tint = GOLD, ring = { w = 3, h = 1, s = "band", tint = { 240, 220, 150 } } },  -- the CHAMPION's gold ring
            { 0, 10, 30, s = "plate", tint = { 200, 210, 220 }, ring = { w = 2.5, h = 0.8, s = "band", tint = GOLD } } } },
        rim = { w = 70, s = "wall", face = "wall", tint = { 200, 190, 170 } },
        apron = { depth = 110, s = "floor", tint = { 190, 180, 160 } },
      },
    },
  },
  look = {
    shafts = { { 0, -126, 24, 150, a = 0.16, c = { 255, 240, 200 } }, { 0, 10, 20, 150, a = 0.1, c = { 255, 240, 200 } } }, -- the dome's sunlight
    dust = { rate = 3, x0 = -90, z0 = -170, x1 = 90, z1 = 150, h = 60, c = { 1.0, 0.95, 0.8 }, a = 0.25, wind = 0.6 },
    glows = { { 0, 56, -166, 18, c = { 1.0, 0.88, 0.55 }, a = 0.4, pulse = 3 } },
  },
  npcs = {
    { id = "ch_seraphine", char = 75, x = 0, y = 0, z = -122, f = 0, talk = "league.champ_seraphine", name = "league.champ_seraphine_name" },
  },
  triggers = {
    { id = "ch_back", x = 0, y = 0, z = 136, w = 34, d = 10, script = "league.champ_back", uxHint = { icon = "hand" } },
    { id = "ch_fame_shut", x = 0, y = 0, z = -158, w = 26, d = 10, script = "league.champ_fame", uxHint = { icon = "hand" }, when = { flag = "league.fame_open", is = false } },
    { id = "ch_look", x = 0, y = 0, z = 10, w = 60, d = 60, script = "league.champ_look", uxHint = { icon = "look" } },
  },
  props = {
    -- the great statue fountain in the middle (not sunk: its lower half is the basin; coll = the basin's rim)
    { id = "ch_fount", piece = "realgam2.statue_fountain", x = 0, y = 0, z = 10, f = 180, scale = 1.7, coll = { "cyl", r = 19 } }, -- (coll scales with the prop: r 19 = the basin's rim, as the lobby)
    -- the glass pillars down the hall (sunk: the baked reflection under the floor), a pair flanking the ring
    { id = "ch_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = -40, y = -39, z = 100, f = 0 },
    { id = "ch_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = 40, y = -39, z = 100, f = 0 },
    { id = "ch_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = -44, y = -39, z = 50, f = 0 },
    { id = "ch_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = 44, y = -39, z = 50, f = 0 },
    { id = "ch_col5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = -44, y = -39, z = -40, f = 0 },
    { id = "ch_col6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = 44, y = -39, z = -40, f = 0 },
    { id = "ch_col7", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = -42, y = -39, z = -110, f = 0 },
    { id = "ch_col8", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.4, x = 42, y = -39, z = -110, f = 0 },
    -- the challengers' glass statues in the side bays' mouths and flanking the ring, Phenac's palms in their planters
    { id = "ch_statue1", piece = "glasslab.statue", x = -62, y = 0, z = 40, f = 90, scale = 0.8 },
    { id = "ch_statue2", piece = "glasslab.statue", x = 62, y = 0, z = 40, f = 270, scale = 0.8 },
    { id = "ch_statue3", piece = "glasslab.statue", x = -62, y = 0, z = -30, f = 90, scale = 0.8 },
    { id = "ch_statue4", piece = "glasslab.statue", x = 62, y = 0, z = -30, f = 270, scale = 0.8 },
    { id = "ch_statue5", piece = "glasslab.statue", x = -26, y = 0, z = -94, f = 0, scale = 0.6 },
    { id = "ch_statue6", piece = "glasslab.statue", x = 26, y = 0, z = -94, f = 0, scale = 0.6 },
    { id = "ch_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -60, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "ch_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 60, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "ch_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -72, y = 0, z = 128, f = 0 },
    { id = "ch_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 72, y = 0, z = 128, f = 0 },
    { id = "ch_palm5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -66, y = 0, z = 80, f = 0, scale = 0.8 },
    { id = "ch_palm6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 66, y = 0, z = 80, f = 0, scale = 0.8 },
    { id = "ch_palm7", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -24, y = 0, z = 74, f = 0, scale = 0.6 },
    { id = "ch_palm8", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 24, y = 0, z = 74, f = 0, scale = 0.6 },
    { id = "ch_palm9", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -30, y = 0, z = -50, f = 0, scale = 0.6 },
    { id = "ch_palm10", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 30, y = 0, z = -50, f = 0, scale = 0.6 },
    -- the League's emblem and lit panels over the HALL OF FAME door, its lamps; benches along the hall
    { id = "ch_emblem", piece = "original2.gym_emblem", x = 0, y = 56, z = -168, f = 0, solid = false },
    { id = "ch_banner_w", piece = "signage.lit_panel", x = -40, y = 40, z = -168, f = 0, solid = false },
    { id = "ch_banner_e", piece = "signage.lit_panel", x = 40, y = 40, z = -168, f = 0, solid = false },
    { id = "ch_lamp_w", piece = "lights.lamp_stand", x = -28, y = 0, z = -160, f = 0 },
    { id = "ch_lamp_e", piece = "lights.lamp_stand", x = 28, y = 0, z = -160, f = 0 },
    { id = "ch_bench1", piece = "original2.stone_bench", x = -56, y = 0, z = 110, f = 90 },
    { id = "ch_bench2", piece = "original2.stone_bench", x = 56, y = 0, z = 110, f = 270 },
    { id = "ch_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 134, f = 0 },
    { id = "ch_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 134, f = 0 },
  },
  doors = {
    { id = "ch_in", x = 0, y = 0, z = 146, r = 5, to = { room = "plus:league_m4", entry = 2 }, when = BACK,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 150.8, f = 180 } },
    -- the HALL OF FAME door; shut until `league.fame_open` (the CHAMPION's win sets it, the fame scene clears it) -- league6: -> plus:league_fame
    { id = "ch_fame", x = 0, y = 0, z = -166, r = 5, to = { room = "plus:league_fame", entry = 1 }, when = FAME, -- league6
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -170.8, f = 0 } },
  },
}
