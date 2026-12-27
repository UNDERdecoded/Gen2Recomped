-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2) room "plus:i9_haulage": B1 THE HAULAGE DRIFT (chapter I9, quests/i9.lua). Past the broken
-- barricade the lamp-strings are dead: a black maze of haulage drifts (hm/HmObstacles `dark`: FLASH lights it; without it a
-- small circle round Wes and the junction lamps' pools). mine/MineShapes: the drift in, JUNCTION WEST + the LAMP ROOM, the wide
-- GUARD CAVERN (JUNCTION MIDDLE), JUNCTION EAST and its unshored dead end, the RUBBLE squeeze north to the INCLINE chamber.
-- PUZZLES: (1) THE JUNCTION LAMPS - lit WEST, MIDDLE, EAST (the lamp-man's board); out of order the draught kills them all
-- (light them again) - each lit lamp adds its pool to the dark, the three show the line. (2) THE INCLINE PLATE - STRENGTH pushes
-- the fallen boulder two cells onto the cage lift's weight plate: the lift gate opens. HM gates on the way: the RUBBLE
-- (ROCK SMASH), the boulder (STRENGTH), the dark (FLASH). People: the MINE GUARDS (a double, Shadow GEODUDE) hold the cavern,
-- SCIENTIST CORIN measures the crystals' drain; MINER OLIN chained in the lamp room (freed: the FIRST-AID box). The cage lift
-- down to B2 THE GLOWING GALLERIES waits for MINE-3 (door `when` = i9.b2_open).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local PLATE2 = { flag = "i9.plate2" }
return {
  kind = "room",
  id = "plus:i9_haulage",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B1 HAULAGE DRIFT",
  densityClass = "cave",
  -- 1 = in from the OLD WORKINGS (south); 2 = back up the cage lift from B2 (north; MINE-3)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -316, 0 } },
  dark = { radius = 24, flash = 340, pools = {
    { id = "hl_pool_in", x = 0, z = 262, r = 40 },
    { id = "hl_pool_w", x = -90, z = 118, r = 46, when = { flag = "i9.lamp_w" } },
    { id = "hl_pool_m", x = 60, z = -60, r = 52, when = { flag = "i9.lamp_m" } },
    { id = "hl_pool_e", x = 214, z = -160, r = 46, when = { flag = "i9.lamp_e" } },
    { id = "hl_pool_room", x = -200, z = 140, r = 44, when = { flag = "i9.olin" } },
  } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -280, z0 = -360, x1 = 280, z1 = 300,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.008, 0.007, 0.006 },
    light = { amb = { 0.26, 0.24, 0.23 }, inf = { { 0.2, 0.9, 0.4, 0.45, 0.38, 0.32 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT, rail = RAIL }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 180, 156, 140 } },
      scree = { n = 1.4, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
      hall = {
        surfaces = { wood = TIMBER, rail = RAIL },
        floor = {
          inlays = { { -10, -352, 10, -260, s = "wood", tint = { 130, 104, 84 } } },   -- the incline's plank bed
          grates = { { -6, -352, -4, -260, s = "rail", tint = { 160, 140, 130 } }, { 4, -352, 6, -260, s = "rail", tint = { 160, 140, 130 } } },
          ao = { w = 18, a = 0.55 },
        },
      },
    },
  },
  fx = { haze = { 0.05, 0.045, 0.04, 0.14 } },
  look = {
    dust = { rate = 8, x0 = -280, z0 = -360, x1 = 280, z1 = 300, h = 40, c = { 1.0, 0.85, 0.6 }, a = 0.3, wind = 1.2 },
    mist = { { 240, 0, -20, y = 2, c = { 0.25, 0.24, 0.24 }, a = 0.18 }, { -40, 0, -300, y = 2, c = { 0.3, 0.28, 0.34 }, a = 0.16 } },
    glows = {
      { -90, 22, 118, 8, c = { 1.0, 0.7, 0.3 }, a = 0.5, pulse = 2, when = { flag = "i9.lamp_w" } },
      { 60, 22, -60, 8, c = { 1.0, 0.7, 0.3 }, a = 0.5, pulse = 2, when = { flag = "i9.lamp_m" } },
      { 214, 22, -160, 8, c = { 1.0, 0.7, 0.3 }, a = 0.5, pulse = 2, when = { flag = "i9.lamp_e" } },
      { 0, 10, -340, 22, c = { 1.0, 0.82, 0.42 }, a = 0.32, pulse = 4 },       -- gold light rising up the incline from the galleries
    },
    grade = { 0.98, 0.94, 0.9, 0.05, vignette = 0.5 },
  },
  zones = { { id = "i9_hl_wild", x = 10, y = 0, z = -40, w = 180, d = 160, h = 40, table = "dex_i9.b1_drift", rate = 0.06 } },
  obstacles = {
    { id = "hl_rubble", kind = "crack", x = 130, y = 0, z = -220, f = 60 },                                   -- ROCK SMASH: the rubble squeeze (two rocks across it)
    { id = "hl_rubble2", kind = "crack", x = 130, y = 0, z = -244, f = 20 },
    { id = "hl_boulder", kind = "boulder", x = -64, y = 0, z = -252, piece = "desert.boulder_b", scale = 0.55, free = true, uxHint = "hand" }, -- onto the lift plate (cpmine5: loose on the incline's skids - rolled by hand: the main path needs no HM; was STRENGTH)
    { id = "hl_plate", kind = "switch", x = -64, y = 0, z = -300, flag = "i9.plate2", toast = "The boulder settles on the lift plate. The cage gate shudders open." },
    { id = "hl_lift_gate", kind = "gate", x = 0, y = 0, z = -326, w = 62, d = 8, when = PLATE2, look = "i9.incline_wait", piece = "camp1.gate", scale = 1.0 },
    { id = "hl_sign", kind = "sign", x = 30, y = 0, z = 210, f = 0, look = "i9.sign_haulage", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "hl_guards", char = 30, x = -10, y = 0, z = -70, f = 0, trainer = "i9.guards", sight = 70, name = "i9.guards_name" },
    { id = "hl_corin", char = 23, x = 100, y = 0, z = -100, f = 270, trainer = "i9.corin", sight = 60, name = "i9.corin_name" },
    { id = "hl_voska", char = 19, x = 200, y = 0, z = -110, f = 300, trainer = "i9.voska", sight = 60, name = "i9.voska_name" },      -- the east junction (the ghost team in the dark)
    { id = "hl_aurien", char = 23, x = -40, y = 0, z = -270, f = 90, trainer = "i9.aurien", sight = 60, name = "i9.aurien_name" },  -- the incline chamber (guards the lift plate)
    { id = "i9_olin", char = 43, x = -220, y = 0, z = 170, f = 90, talk = "i9.talk_olin", name = "i9.olin_name", when = { flag = "i9.olin", is = false } }, -- cpmine4: chained until freed
    { id = "sq71_olin", char = 43, x = -220, y = 0, z = 170, f = 90, talk = "sq71.talk_olin", name = "sq71.olin_name", when = { flag = "i9.olin" } }, -- cpmine4: freed, he gives SQ71 when talked to
  },
  triggers = {
    { id = "i9_haulage_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.haulage_in", walkIn = true },
    { id = "i9_lamp_board", x = -160, y = 0, z = 110, w = 12, d = 10, script = "i9.lamp_board", walkIn = false },
    { id = "i9_lamp_w", x = -90, y = 0, z = 130, w = 12, d = 12, script = "i9.lamp_w", walkIn = false },
    { id = "i9_lamp_m", x = 60, y = 0, z = -48, w = 12, d = 12, script = "i9.lamp_m", walkIn = false },
    { id = "i9_lamp_e", x = 214, y = 0, z = -148, w = 12, d = 12, script = "i9.lamp_e", walkIn = false },
    { id = "i9_first_aid", x = -226, y = 0, z = 110, w = 12, d = 10, script = "i9.first_aid", walkIn = false },
    { id = "i9_incline", x = 0, y = 0, z = -316, w = 40, d = 10, script = "i9.incline", walkIn = false },
  },
  props = {
    { id = "hl_lamp_w", piece = "original3.lantern_post", x = -96, y = 0, z = 120, f = 0, solid = false },
    { id = "hl_lamp_m", piece = "original3.lantern_post", x = 66, y = 0, z = -58, f = 0, solid = false },
    { id = "hl_lamp_e", piece = "original3.lantern_post", x = 220, y = 0, z = -158, f = 0, solid = false },
    { id = "hl_aid", piece = "cipher_lab.metal_crate", x = -236, y = 0, z = 100, f = 90, scale = 0.6 },
    { id = "hl_board", piece = "original3.village_sign", x = -166, y = 0, z = 100, f = 0, scale = 0.7 },
    { id = "hl_bench", piece = "original3.workbench", x = -200, y = 0, z = 190, f = 180, scale = 0.8 },
    { id = "hl_shore1", piece = "league3.shoring_frame", x = 10, y = 0, z = 190, f = 0, scale = 0.9, solid = false },
    { id = "hl_shore2", piece = "league3.shoring_frame", x = 160, y = 0, z = -70, f = 90, scale = 0.8, solid = false },
    { id = "hl_shore3", piece = "league3.shoring_frame", x = 0, y = 0, z = -300, f = 0, scale = 1.0, solid = false },
    { id = "hl_unshored", piece = "league3.shoring_boards", x = 240, y = 0, z = -40, f = 90, scale = 0.6, solid = false },
    { id = "hl_lift", piece = "jump1.winch", x = 40, y = 0, z = -316, f = 270, scale = 0.6 },
    { id = "hl_wagon", piece = "brightvein.ore_cart", x = -60, y = 0, z = -10, f = 30, scale = 0.9 }, -- cpmine3: the original ore cart (was legends.wagon, a covered wagon)
    { id = "hl_cart2", piece = "brightvein.ore_cart_empty", x = -84, y = 0, z = 14, f = 40, scale = 0.9 },          -- cpmine3
    { id = "hl_set1", piece = "brightvein.timber_set", x = -40, y = 0, z = 140, f = 70, scale = 1.0, solid = false },  -- cpmine3: more timbering
    { id = "hl_set2", piece = "brightvein.timber_set", x = 120, y = 0, z = -66, f = 85, scale = 0.95, solid = false }, -- cpmine3
    { id = "hl_set3", piece = "brightvein.timber_set", x = -150, y = 0, z = 138, f = 90, scale = 0.95, solid = false }, -- cpmine3
    { id = "hl_glim", piece = "brightvein.crystal_s", x = -20, y = 0, z = -336, f = 20, scale = 0.9, solid = false },  -- cpmine3: gold light rising up the incline
    { id = "hl_drill", piece = "jump1.winch", x = 80, y = 0, z = -130, f = 200, scale = 0.45 },          -- CORIN's sample drill
    { id = "hl_crystal", piece = "brightvein.crystal_m", x = 120, y = 0, z = -130, f = 160, scale = 0.8 }, -- cpmine3 (was legends.crystal_cluster)
  },
  finds = {
    { id = "hl_f1", x = 244, z = 10, item = 25, n = 1, hidden = true },          -- MAX REVIVE (under the unshored roof)
    { id = "hl_f2", x = -236, z = 66, item = 84, n = 1 },                        -- MAX REPEL (the lamp room)
    { id = "hl_f3", x = 104, z = 24, item = 22, n = 2 },                         -- SUPER POTION x2 (a nook off the cavern)
  },
  doors = {
    { id = "to_drifts", x = 0, y = 0, z = 290, r = 12, to = { room = "plus:i9_drifts", entry = 2 } },
    { id = "to_galleries", x = 0, y = 0, z = -346, r = 12, to = { room = "plus:i9_galleries", entry = 1 }, when = { flag = "i9.b2_open" } }, -- cpmine3: the cage lift down to B2
  },
}
