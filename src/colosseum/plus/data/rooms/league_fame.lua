-- COLOSSEUM+ CPLUS-LEAGUE-6 (tag "-- league6") room "plus:league_fame": THE HALL OF FAME (COLOSSEUM_PLUS.md 50.4 / 50.9).
-- Beyond the CHAMPION's chamber: the League's great computer room - a tall marble hall on the E4 building's REFLECTIVE floor,
-- the HALL OF FAME MAINFRAME filling the north apse (its curved server banks, the great record screen, the operator's
-- console), the HEALING MACHINE on the gold ring before it under a shaft of light, data bank columns in the side bays,
-- Realgam's glass pillars sunk under the floor, Phenac's palms in their planters. In from the CHAMPION's chamber (south;
-- `league.fame_open`, set by the CHAMPION's win). Walking up to the machine registers the party (`league.fame_pending`:
-- the walk-in story scene, quests/league.lua fame_register) -> the record -> SAVE -> the credits -> the OUTSKIRT STAND.
-- Afterwards the machine's A shows the saved records (p.fameView). ORIGINAL pieces (library_league6) + the League's disc
-- pieces by reference (Realgam's dome floor / wall / bands, Phenac's bands, the carpet, glass pillars, palms).
local FLOOR = { room = "D4_dome_1", mat = 12, px = { 0, 0, 512, 512 }, tile = 64 }
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_dome_1", mat = 33, px = { 0, 0, 128, 128 }, tile = 60 }
local PBAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local GOLD = { 230, 196, 100 }
local TEAL = { 120, 210, 220 }
local PENDING = { flag = "league.fame_pending" }
local DONE = { flag = "league.fame_pending", is = false }
return {
  kind = "room",
  id = "plus:league_fame",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - THE HALL OF FAME",
  -- 1 = in from the CHAMPION's chamber (south)
  entries = { { 0, 0, 100, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -130, z0 = -200, x1 = 130, z1 = 130,
    wallH = 110, -- (zfight1: at 124 the hall bands' tops met the wall's top - 35 coplanar overlaps; the CHAMPION's 110 is clean)
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 170, 176, 180 } },
    dress = { floor = FLOOR, wall = WALL, band = PBAND, trim = BAND, plate = PLATE },
    gloss = { a = 0.62, depth = 84, under = { 30, 40, 46 } }, -- the E4 building's REFLECTIVE floor (a cooler under-tint: the screens' light)
    -- the outline: the apse round the mainframe (its far corners stepped twice), two side bays between piers, the south
    -- corners cut in by the door
    walls = { { -130, -200, -112, -170, 110 }, { 112, -200, 130, -170, 110 }, { -130, -170, -120, -140, 110 }, { 120, -170, 130, -140, 110 },
      { -130, -34, -110, 16, 110 }, { 110, -34, 130, 16, 110 }, { -130, 100, -104, 130, 110 }, { 104, 100, 130, 130, 110 } },
    -- the mainframe's curved server wings (the piece's own coll is its screen wall + console only)
    blocks = { { -98, -200, -40, -157 }, { 40, -200, 98, -157 }, { -118, -172, -92, -144 }, { 92, -172, 118, -144 } },
    light = { amb = { 0.5, 0.54, 0.58 }, pts = { { 0, 70, -150, 0.7, 0.95, 1.0 }, { 0, 60, -110, 1.0, 0.92, 0.75 }, { -90, 40, 50, 0.7, 0.9, 1.0 }, { 90, 40, 50, 0.7, 0.9, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        surfaces = { carpet = CARPET },
        pilasters = { every = 52, w = 12, d = 6, s = "plate", base = { h = 9, d = 2, s = "band" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "band" },
        ledges = { { y = 72, h = 4, d = 5, s = "band" }, { y = 92, h = 3, d = 3, s = "trim" } },
        floor = { ao = { w = 16, a = 0.45 },
          inlays = {
            { -14, -96, 14, 120, s = "carpet", tint = { 190, 60, 56 } },                                       -- the runner: door -> the machine
            { -60, -150, 60, -146, s = "plate", tint = TEAL },                                                  -- the console's teal sill
          },
          medallions = { { 0, -120, 34, s = "plate", tint = GOLD, ring = { w = 3, h = 1, s = "band", tint = { 240, 220, 150 } } },   -- the machine's gold ring
            { 0, 20, 26, s = "plate", tint = { 200, 214, 222 }, ring = { w = 2.5, h = 0.8, s = "band", tint = GOLD } } } },
        rim = { w = 74, s = "wall", face = "wall", tint = { 196, 196, 196 } },
        apron = { depth = 110, s = "floor", tint = { 184, 184, 180 } },
      },
    },
  },
  look = {
    shafts = { { 0, -120, 26, 160, a = 0.18, c = { 200, 240, 255 } }, { 0, 20, 18, 160, a = 0.08, c = { 255, 240, 200 } } }, -- the light on the machine, the hall's middle
    dust = { rate = 3, x0 = -130, z0 = -200, x1 = 130, z1 = 130, h = 70, c = { 0.8, 0.95, 1.0 }, a = 0.22, wind = 0.4 },
    glows = { { 0, 44, -164, 34, c = { 0.55, 0.95, 1.0 }, a = 0.32, pulse = 2.5 },   -- the great record screen
      { 0, 22, -122, 14, c = { 0.6, 1.0, 0.95 }, a = 0.4, pulse = 1.6 },            -- the machine's tray
      { -118, 40, -86, 10, c = { 0.55, 0.95, 1.0 }, a = 0.25, pulse = 3 }, { 118, 40, -86, 10, c = { 0.55, 0.95, 1.0 }, a = 0.25, pulse = 3.4 } },
  },
  npcs = {
    -- the League's ARCHIVIST keeps the records (always here); the CHAMPION walks the new CHAMPION in (only while pending)
    { id = "fm_archivist", char = 25, x = 40, y = 0, z = -100, f = 315, talk = "league.fm_archivist", name = "league.fm_archivist_name" },
    { id = "fm_seraphine", char = 75, x = -40, y = 0, z = -100, f = 45, talk = "league.fm_seraphine", name = "league.champ_seraphine_name", when = PENDING },
  },
  triggers = {
    -- the walk-in story scene: up the runner to the machine (only while the new CHAMPION's entry is pending)
    { id = "fm_register", x = 0, y = 0, z = -88, w = 60, d = 14, script = "league.fame_register", walkIn = true, when = PENDING },
    { id = "fm_machine", x = 0, y = 0, z = -104, w = 36, d = 10, script = "league.fame_machine", uxHint = { icon = "look" }, when = DONE },
    { id = "fm_console", x = 0, y = 0, z = -150, w = 80, d = 8, script = "league.fame_console", uxHint = { icon = "look" } },
    { id = "fm_look", x = 0, y = 0, z = 20, w = 60, d = 60, script = "league.fame_look", uxHint = { icon = "look" } },
  },
  props = {
    -- THE HALL OF FAME MAINFRAME in the apse (origin at the screen wall's foot; coll = the screen wall + console, the
    -- wings are ground.blocks) and THE HEALING MACHINE on the gold ring before it
    { id = "fm_mainframe", piece = "league6.mainframe", x = 0, y = 0, z = -170, f = 0 },
    { id = "fm_healer", piece = "league6.healer", x = 0, y = 0, z = -120, f = 0 },
    -- the hall's middle (br6a density: it read empty) (br6b-d: a statue fountain on the runner hid Wes from the camera, flanking ones crowded the pillars and palms) - the
    -- middle's landmark is LOW: two rows of badge plinths (the champions' emblems, 16 u, 11 tall) either side of the
    -- runner, 18 u apart (one blob each), under the camera's line; glass lamp posts line the runner (br6e: near 30 > 10)
    { id = "fm_plinth1", piece = "original.badge_plinth", x = -44, y = 0, z = -76, f = 0 },
    { id = "fm_plinth2", piece = "original.badge_plinth", x = -44, y = 0, z = -58, f = 0 },
    { id = "fm_plinth3", piece = "original.badge_plinth", x = -44, y = 0, z = -40, f = 0 },
    { id = "fm_plinth4", piece = "original.badge_plinth", x = -44, y = 0, z = -22, f = 0 },
    { id = "fm_plinth5", piece = "original.badge_plinth", x = 44, y = 0, z = -76, f = 0 },
    { id = "fm_plinth6", piece = "original.badge_plinth", x = 44, y = 0, z = -58, f = 0 },
    { id = "fm_plinth7", piece = "original.badge_plinth", x = 44, y = 0, z = -40, f = 0 },
    { id = "fm_plinth8", piece = "original.badge_plinth", x = 44, y = 0, z = -22, f = 0 },
    { id = "fm_plinth9", piece = "original.badge_plinth", x = -44, y = 0, z = -4, f = 0 },  -- (br6i: a fifth each)
    { id = "fm_plinth10", piece = "original.badge_plinth", x = 44, y = 0, z = -4, f = 0 },
    { id = "fm_post1", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = -13, y = 0, z = 64, f = 0 },
    { id = "fm_post2", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = 13, y = 0, z = 64, f = 0 },
    { id = "fm_post3", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = -13, y = 0, z = 30, f = 0 },
    { id = "fm_post4", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = 13, y = 0, z = 30, f = 0 },
    { id = "fm_post5", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = -13, y = 0, z = -8, f = 0 },  -- (br6f/g: near 18 / 12 - the posts stand on the carpet's edge, 18 u between)
    { id = "fm_post6", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = 13, y = 0, z = -8, f = 0 },
    { id = "fm_post7", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = -13, y = 0, z = -42, f = 0 },
    { id = "fm_post8", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = 13, y = 0, z = -42, f = 0 },
    { id = "fm_seat1", piece = "original2.stone_bench", x = -52, y = 0, z = 40, f = 90 },
    { id = "fm_seat2", piece = "original2.stone_bench", x = 52, y = 0, z = 40, f = 270 },
    -- data bank columns in the side bays (north of the piers and south of them), facing the hall
    { id = "fm_bank1", piece = "league6.databank", x = -120, y = 0, z = -110, f = 90 },
    { id = "fm_bank2", piece = "league6.databank", x = 120, y = 0, z = -110, f = 270 },
    { id = "fm_bank3", piece = "league6.databank", x = -120, y = 0, z = -70, f = 90 },
    { id = "fm_bank4", piece = "league6.databank", x = 120, y = 0, z = -70, f = 270 },
    { id = "fm_bank5", piece = "league6.databank", x = -120, y = 0, z = 40, f = 90 },
    { id = "fm_bank6", piece = "league6.databank", x = 120, y = 0, z = 40, f = 270 },
    { id = "fm_bank7", piece = "league6.databank", x = -120, y = 0, z = 76, f = 90 },
    { id = "fm_bank8", piece = "league6.databank", x = 120, y = 0, z = 76, f = 270 },
    -- Realgam's glass pillars down the hall (sunk: the baked reflection under the floor)
    { id = "fm_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.5, x = -56, y = -42, z = 80, f = 0 },
    { id = "fm_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.5, x = 56, y = -42, z = 80, f = 0 },
    { id = "fm_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.5, x = -60, y = -42, z = 10, f = 0 },
    { id = "fm_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.5, x = 60, y = -42, z = 10, f = 0 },
    -- (league6 p6b: the north pair at +-66,-66 crowded the plinth rows and filled the bay views - dropped; br6i: walk 0.65 -
    -- two benches facing the plinth rows in their place, low)
    { id = "fm_bench3", piece = "original2.stone_bench", x = -78, y = 0, z = -50, f = 90 },
    { id = "fm_bench4", piece = "original2.stone_bench", x = 78, y = 0, z = -50, f = 270 },
    -- Phenac's palms in their planters (coll r 11 = the pot's rim, scaled with the prop)
    { id = "fm_palm1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -84, y = 0, z = 112, f = 0 },
    { id = "fm_palm2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 84, y = 0, z = 112, f = 0 },
    { id = "fm_palm3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -36, y = 0, z = 96, f = 0, scale = 0.7 },
    { id = "fm_palm4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 36, y = 0, z = 96, f = 0, scale = 0.7 },
    { id = "fm_palm5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -80, y = 0, z = -8, f = 0, scale = 0.85 },
    { id = "fm_palm6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 80, y = 0, z = -8, f = 0, scale = 0.85 },
    { id = "fm_palm7", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -30, y = 0, z = 14, f = 0, scale = 0.6 },  -- (league6 br6d: off the cases)
    { id = "fm_palm8", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 30, y = 0, z = 14, f = 0, scale = 0.6 },
    -- the records' lit panels on the piers, benches facing the middle, the glass lamps by the door
    { id = "fm_panel_w", piece = "signage.lit_panel", x = -109, y = 40, z = -9, f = 90, solid = false },
    { id = "fm_panel_e", piece = "signage.lit_panel", x = 109, y = 40, z = -9, f = 270, solid = false },
    { id = "fm_bench1", piece = "original2.stone_bench", x = -90, y = 0, z = 58, f = 90 },
    { id = "fm_bench2", piece = "original2.stone_bench", x = 90, y = 0, z = 58, f = 270 },
    { id = "fm_glass_w", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = -30, y = 0, z = 120, f = 0 }, -- (the catalog's glass lamp has no collider)
    { id = "fm_glass_e", piece = "lights.glass_lamp", coll = { "cyl", r = 4 }, x = 30, y = 0, z = 120, f = 0 },
  },
  doors = {
    { id = "fm_out", x = 0, y = 0, z = 126, r = 5, to = { room = "plus:league_champ", entry = 2 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 130.8, f = 180 } },
  },
}
