-- COLOSSEUM+ CPLUS-LEAGUE-4 (tag "-- league4") room "plus:league_lobby": THE ORRE LEAGUE HALL's LOBBY (COLOSSEUM_PLUS.md 50.4).
-- In from the LEAGUE PLAZA through the portal (south). A marble-and-sandstone hall under a clerestory: the HEALING COUNTER on
-- the LEFT (west: the LEAGUE NURSE, the healing machine - rest + save), the SUPPLY COUNTER on the RIGHT (east: the LEAGUE
-- CLERK, the best stock in Orre), a red runner up the middle between glass columns and past the CHALLENGERS' STATUE to
-- the GREAT DOOR (north): A -> the warning, YES / NO; YES = `league.e4_in` - the door locks behind and Wes goes through to
-- the first hall (plus:league_hall1). NPCs: an old challenger, a fan, a reporter.
-- ASSEMBLED BY REFERENCE in Phenac's sandstone / glyph plaster (M1_out) and Realgam's carpet (D4_tower_2F), the disc's
-- heal / mart counters, Realgam's glass pillars and statue fountain; the hall's corners stepped (hm/HmGround `hall`).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local GOLD = { 220, 186, 90 }
local IN = { flag = "league.e4_in" }
return {
  kind = "room",
  id = "plus:league_lobby",
  base = "M1_houseA_1F",
  title = "ORRE LEAGUE - LOBBY",
  -- 1 = in from the LEAGUE PLAZA (south); 2 = back from the first hall (by the great door)
  entries = { { 0, 0, 132, 180 }, { 0, 0, -96, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -160, z0 = -130, x1 = 160, z1 = 150,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.6, depth = 72, under = { 40, 34, 30 } }, -- league4 (user: Realgam Tower's REFLECTIVE floor): the pillars' / fountain's baked reflections show through
    light = { amb = { 0.54, 0.5, 0.46 }, pts = { { 0, 70, -80, 1.0, 0.92, 0.72 }, { -110, 40, 10, 0.75, 0.9, 1.0 }, { 110, 40, 10, 1.0, 0.85, 0.65 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -130, y = 0, f = 0, kind = "door", w = 24, h = 30, depth = 4 } }, -- THE GREAT DOOR (north wall)
      hall = {
        surfaces = { sand = SAND, carpet = CARPET },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        ledges = { { y = 68, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 16, a = 0.45 },
          inlays = {
            { -14, -120, 14, 140, s = "carpet", tint = { 190, 60, 56 } },                                           -- the runner: portal -> great door
            { -18, -124, 18, -120, s = "plate", tint = GOLD },                                                       -- the door's gold sill
            { -150, -40, -96, 40, s = "plate", tint = { 200, 214, 222 }, frame = { w = 2.5, h = 0.8, s = "band" } },  -- the healing counter's mat (west)
            { 96, -40, 150, 40, s = "plate", tint = { 222, 206, 176 }, frame = { w = 2.5, h = 0.8, s = "band" } },    -- the supply counter's mat (east)
            { -40, -20, 40, 20, s = "plate", tint = GOLD, frame = { w = 2.5, h = 0.8, s = "band" } },                -- the statue's ring
          } },
        rim = { w = 110, s = "band", face = "wall", tint = { 204, 190, 160 } },
        apron = { depth = 140, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = {
    dust = { rate = 3, x0 = -160, z0 = -130, x1 = 160, z1 = 150, h = 30, c = { 1.0, 0.95, 0.8 }, a = 0.2, wind = 1 },
    glows = { { 0, 50, -126, 18, c = { 1.0, 0.85, 0.5 }, a = 0.4, pulse = 3 }, { -130, 30, -6, 12, c = { 0.5, 0.9, 1.0 }, a = 0.35, pulse = 2 } },
  },
  npcs = {
    { id = "lb_nurse", char = 39, x = -132, y = 0, z = 0, f = 90, talk = "league.lb_nurse", name = "league.nurse_name" },
    { id = "lb_clerk", char = 42, x = 146, y = 0, z = 0, f = 270, talk = "league.lb_clerk", name = "league.shop_name" },
    { id = "lb_vet", char = 29, x = -70, y = 0, z = 80, f = 90, talk = "league.lb_vet", name = "league.lb_vet_name" },
    { id = "lb_fan", char = 13, x = 66, y = 0, z = -70, f = 270, talk = "league.lb_fan", name = "league.lb_fan_name" },
    { id = "lb_reporter", char = 23, x = 80, y = 0, z = 90, f = 180, talk = "league.lb_reporter", name = "league.lb_reporter_name" },
  },
  triggers = {
    { id = "lb_in", x = 0, y = 0, z = 120, w = 60, d = 16, script = "league.lobby_in", walkIn = true, when = { flag = "league.lobby", is = false } },
    { id = "lb_great", x = 0, y = 0, z = -118, w = 26, d = 10, script = "league.great_door", uxHint = { icon = "hand" } },
    { id = "lb_statue_look", x = 0, y = 0, z = 0, w = 84, d = 84, script = "league.lb_statue", uxHint = { icon = "look" } }, -- (league4: past the statue's r 30 collider, A reaches it from its rim)
    { id = "lb_pc_fame", x = -130, y = 0, z = -50, w = 16, d = 22, script = "league.fame_terminal", uxHint = { icon = "look" }, when = { flag = "league.champion" } }, -- league6: the PC shows the HALL OF FAME records
  },
  props = {
    -- WEST: the HEALING COUNTER (the nurse behind it, the machine), a terminal, waiting chairs
    { id = "lb_heal", piece = "furnish.pc_counter_white", x = -122, y = 0, z = -27, f = 90, scale = 0.9 },   -- (two wings, the nurse between - br4a: she stood inside one counter)
    { id = "lb_heal_n", piece = "furnish.pc_counter_white", x = -122, y = 0, z = 27, f = 90, scale = 0.9 },
    -- br4a density (def walk 0.75): benches round the statue, cases and planters by the columns
    { id = "lb_seat1", piece = "original2.stone_bench", x = -30, y = 0, z = 40, f = 0 },
    { id = "lb_seat2", piece = "original2.stone_bench", x = 30, y = 0, z = 40, f = 0 },
    { id = "lb_bust3", piece = "glasslab.statue", x = -26, y = 0, z = -34, f = 0, scale = 0.6 },  -- br4b (def walk 0.69)
    { id = "lb_bust4", piece = "glasslab.statue", x = 26, y = 0, z = -34, f = 0, scale = 0.6 },
    { id = "lb_case3", piece = "furnish.mart_case_pyrite", x = -86, y = 0, z = -70, f = 90, scale = 0.7 },
    { id = "lb_case4", piece = "furnish.mart_case_pyrite", x = 104, y = 0, z = 64, f = 270, scale = 0.7 },
    { id = "lb_case1", piece = "furnish.mart_case_pyrite", x = -76, y = 0, z = 10, f = 90, scale = 0.7 },
    { id = "lb_case2", piece = "furnish.mart_case_pyrite", x = 76, y = 0, z = 10, f = 270, scale = 0.7 },
    { id = "lb_plant5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -72, y = 0, z = 58, f = 0, scale = 0.8 }, -- lobby1: from -76,50 (its pot 1 u off the west chair) -- lobby1
    { id = "lb_plant6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 72, y = 0, z = 58, f = 0, scale = 0.8 },  -- lobby1: mirrored -- lobby1
    { id = "lb_plant7", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -76, y = 0, z = -40, f = 0, scale = 0.8 },
    { id = "lb_plant8", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 76, y = 0, z = -40, f = 0, scale = 0.8 },
    { id = "lb_pc", piece = "furnish.pc_terminal", x = -144, y = 0, z = -50, f = 90, scale = 0.9 },
    { id = "lb_chair1", piece = "furnish.pc_chair", x = -90, y = 0, z = 50, f = 0 },
    { id = "lb_chair2", piece = "furnish.pc_chair", x = -110, y = 0, z = 50, f = 0 },
    { id = "lb_table", piece = "furnish.pc_table", x = -100, y = 0, z = 76, f = 0, scale = 0.9 },
    -- EAST: the SUPPLY COUNTER, its stands
    -- user: "fix the mart's placement" - the wings stood out in the room (x 126, 20 u off the wall): now flush with the
    -- east wall (x 140 +- 14 to 154), the disc's own east-side orientation (f 0), the clerk in the gap between them
    { id = "lb_mart", piece = "furnish.mart_counter_white", x = 140, y = 0, z = -27, f = 0, scale = 0.85 },   -- (two wings, the clerk between - p4a: across one deep counter A never reached him)
    { id = "lb_mart_n", piece = "furnish.mart_counter_white", x = 140, y = 0, z = 27, f = 0, scale = 0.85 },
    { id = "lb_goods1", piece = "furnish.mart_stand_white_a", x = 144, y = 0, z = -72, f = 270, scale = 0.75 },
    { id = "lb_goods2", piece = "furnish.mart_stand_white_b", x = 144, y = 0, z = 72, f = 270, scale = 0.75 },
    -- the middle: the CHALLENGERS' STATUE (a fountain on the runner), glass columns down both sides, banners by the door
    { id = "lb_statue", piece = "realgam2.statue_fountain", x = 0, y = 0, z = 0, f = 180, scale = 1.6, coll = { "cyl", r = 19 } }, -- (league4 br4d: NOT sunk - its lower half is the basin, not a reflection) -- (user: the SUDOWOODO faces the entrance, south; user: "walk til I'm inside it" - the catalog's r 13 sat well inside the 38 u basin: r 19 = its rim)
    { id = "lb_col1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = -50, y = -36, z = -80, f = 0 }, -- (user: the dark lower half is the tower's baked REFLECTION - Realgam's floor at the cut's y 41.5: sunk 27.5 x 1.3 below our floor)
    { id = "lb_col2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = 50, y = -36, z = -80, f = 0 },
    { id = "lb_col3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = -50, y = -36, z = -20, f = 0 },
    { id = "lb_col4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = 50, y = -36, z = -20, f = 0 },
    { id = "lb_col5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = -50, y = -36, z = 40, f = 0 },
    { id = "lb_col6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = 50, y = -36, z = 40, f = 0 },
    { id = "lb_col7", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = -50, y = -36, z = 100, f = 0 },
    { id = "lb_col8", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.3, x = 50, y = -36, z = 100, f = 0 },
    { id = "lb_emblem", piece = "original2.gym_emblem", x = 0, y = 52, z = -128, f = 0, solid = false },
    { id = "lb_banner_w", piece = "signage.lit_panel", x = -44, y = 38, z = -128, f = 0, solid = false },
    { id = "lb_banner_e", piece = "signage.lit_panel", x = 44, y = 38, z = -128, f = 0, solid = false },
    { id = "lb_lamp_w", piece = "lights.lamp_stand", x = -30, y = 0, z = -118, f = 0 },
    { id = "lb_lamp_e", piece = "lights.lamp_stand", x = 30, y = 0, z = -118, f = 0 },
    { id = "lb_bust_w", piece = "glasslab.statue", x = -100, y = 0, z = -80, f = 0, scale = 0.7 },
    { id = "lb_bust_e", piece = "glasslab.statue", x = 100, y = 0, z = -80, f = 0, scale = 0.7 },
    { id = "lb_bench1", piece = "original2.stone_bench", x = -90, y = 0, z = 110, f = 0 },
    { id = "lb_bench2", piece = "original2.stone_bench", x = 100, y = 0, z = 110, f = 0 },
    { id = "lb_palm_w", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -132, y = 0, z = 122, f = 0 }, -- lobby1: from -136,126 (fronds into the west wall) -- lobby1
    { id = "lb_palm_e", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 132, y = 0, z = 122, f = 0 },  -- lobby1 -- lobby1
    -- user: "no palm trees" (the corner pair sat out of frame) / "in the planters like Phenac": Phenac's own palm in its
    -- round planter (phenac.palm_planter, the disc piece at its native scale, as gym4's lobby) flanking the runner;
    -- coll r 11 = the pot's rim (c4a: the catalog's r 6 let Wes 4 u into the pot)
    -- league6 (user: planters overlapped the glass pillars' pedestals): the south pair from +-46,108 (9 u from col7/8) and
    -- the north pair from +-40,-96 (19 u from col1/2) moved in line with the other palms at x +-28 - 22 / 28 u clear
    -- lobby1 (user, again: "pedestals overlapping planter boxes"): measured from the DRAWN geometry (kit league1
    -- play_lobby1 `geo`): the pot is r 14.2 (not 11), a glass pillar r 7.8 up to y 33, the palm's fronds r 22 from
    -- y 24 - so at x +-28 every pot stood 2.5-9 u from a pillar / lamp stand and the fronds cut into the pillars.
    -- Moved off the pillar rows to open floor (pot >= 6 u clear of every base, fronds clear of every pillar / bust):
    -- palm_1/2 from +-28,104 (pot 2.5 u off col7/8) to the south bays by the parapet; palm_5/6 from +-28,-98 and
    -- plant1/2 from +-28,-60 (fronds in col1/2, pots by the lamp stands / busts) to flank the side busts in the north bays
    { id = "lb_palm_1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -64, y = 0, z = 130, f = 0 }, -- lobby1
    { id = "lb_palm_2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 64, y = 0, z = 130, f = 0 },  -- lobby1
    { id = "lb_palm_5", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -74, y = 0, z = -102, f = 0 }, -- lobby1
    { id = "lb_palm_6", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 74, y = 0, z = -102, f = 0 },  -- lobby1
    { id = "lb_plant1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -126, y = 0, z = -102, f = 0 }, -- lobby1
    { id = "lb_plant2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 126, y = 0, z = -102, f = 0 },  -- lobby1
    { id = "lb_palm_3", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -28, y = 0, z = 66, f = 0 },   -- (was an empty planter: Phenac's palm in it)
    { id = "lb_palm_4", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 28, y = 0, z = 66, f = 0 },
    { id = "lb_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 134, f = 0 },
    { id = "lb_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 134, f = 0 },
  },
  doors = {
    { id = "lb_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:league_plaza", entry = 2 } },
    -- THE GREAT DOOR: the + store's league.e4_in opens it (the great_door script asks first, sets it and takes Wes through)
    { id = "lb_to_hall1", x = 0, y = 0, z = -126, r = 5, to = { room = "plus:league_hall1", entry = 1 }, when = IN,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -130.8, f = 0 } },
  },
}
