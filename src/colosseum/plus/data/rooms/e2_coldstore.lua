-- COLOSSEUM+ POSTGAME round 1 room (floor: round 2) "plus:e2_coldstore": E2 RECOVERY SQUAD, cell 2 of 8 - THE COLD STORE (chapter E2, COLOSSEUM_PLUS.md
-- 3.5 / 9 #11). Pyrite's old ICE HOUSE (overlays/M2_out_e2.lua): the chillers run again; a wall of ice across the cage aisle (P2: a FIRE POKeMON melts it).
-- A compact hall ASSEMBLED BY REFERENCE (hm/HmGround "hall": the disc's own materials and pieces, the cell's people as disc
-- character rows, the caged POKeMON as its disc model); dressed DENSE by plus/postgame/CellKit (wall clusters, lamps, light
-- pools, wear, dust). Layout (every cell): the door + FIRST-AID KIT (south), the cell hand (sight), the PUZZLE in the gap of
-- the low cage-block rail, the CELL BOSS, the cage + the LEDGER desk (north). Fixed north camera, south open.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CONCRETE = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
-- postgame2: the dug floor (the cell is a cave: no tiled sheets) - cracked earth / packed dirt by reference, a worn path
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DONE = { flag = "e2.c2" }
-- the dug rock (plus/light/LightCave look.cave): the foot line round W -> N -> E, the face leaning in (a low roof lip)
local LOOK_CAVE = { pts = { { -118, 200 }, { -118, 190 }, { -134, 150 }, { -136, 110 }, { -120, 70 }, { -114, 30 }, { -126, -10 }, { -136, -50 }, { -126, -90 }, { -110, -130 }, { -118, -170 }, { -126, -200 }, { -110, -204 }, { -60, -214 }, { 0, -206 }, { 60, -214 }, { 110, -200 }, { 130, -200 }, { 126, -170 }, { 110, -130 }, { 134, -90 }, { 136, -50 }, { 120, -10 }, { 114, 30 }, { 116, 70 }, { 136, 110 }, { 126, 150 }, { 126, 190 }, { 126, 200 } }, h = 96, over = 34, amp = 12, scale = 24, foot = 3, tile = 60, seed = 23, drips = 18,
  tex = ROCK, crownTex = ROCK, crown = 120, tint = { 200, 196, 192 }, topDark = 0.9,
  lip = { pts = { { -140, -26 }, { 26, 140 } }, z = 194, h = 6, r = 8 },
  apron = { z = 192, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK } }
return {
  kind = "room",
  id = "plus:e2_coldstore",
  base = "M1_houseA_1F",
  title = "THE COLD STORE",
  -- 1 = in from outside (south door)
  entries = { { 0, 0, 160, 180 } },
  ground = {
    kind = "cave", x0 = -140, z0 = -210, x1 = 140, z1 = 190,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = DIRT }, -- postgame2: the dug floor and a trodden landing (were the sheet FLOOR / PLATE)
    -- collision follows the rock foot line (strips), the cage block rail (the puzzle stands in its gap)
    blocks = {
      { -140, 150, -118, 190 }, { 126, 150, 140, 190 }, { -140, 110, -134, 150 }, { 126, 110, 140, 150 }, { -140, 70, -120, 110 }, { 116, 70, 140, 110 }, { -140, 30, -114, 70 }, { 114, 30, 140, 70 }, { -140, -10, -114, 30 }, { 114, -10, 140, 30 }, { -140, -50, -126, -10 }, { 120, -50, 140, -10 }, { -140, -90, -126, -50 }, { 134, -90, 140, -50 }, { -140, -130, -110, -90 }, { 110, -130, 140, -90 }, { -140, -170, -110, -130 }, { 110, -170, 140, -130 }, { -140, -200, -118, -170 }, { 126, -200, 140, -170 }, { -140, -210, -110, -196 }, { 110, -210, 140, -196 },
      { -140, -16, -24, -4 }, { 24, -16, 140, -4 },
    },
    plates = { { -36, 130, 36, 186, 0.6 } },
    clear = { 0.02, 0.03, 0.04 },
    light = { amb = { 0.26, 0.30, 0.36 }, inf = { { 0.3, 0.85, 0.4, 0.28, 0.38, 0.50 } },
      pts = { { 0, 44, 150, 0.55, 0.75, 1.00 }, { 0, 44, -180, 0.95, 0.42, 0.32 }, { -90, 40, 40, 0.55, 0.75, 1.00 }, { 90, 40, -80, 0.55, 0.75, 1.00 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME, rock = ROCK, conc = CONCRETE, worn = DIRT },
      -- postgame2: the WORN PATH the squad walks (door -> the rail gap -> the boss -> the ledger desk; a spur to the aid kit)
      trails = { { pts = { { 0, 196 }, { 0, 150 }, { -8, 90 }, { 4, 40 }, { 0, -10 }, { -4, -60 }, { 0, -110 }, { 36, -140 }, { 72, -158 } }, w = 30, s = "worn" },
        { pts = { { 2, 160 }, { 50, 152 }, { 92, 148 } }, w = 18, s = "worn" } },
      patches = { { x = -60, z = 90, r = 24, s = "grime", tint = { 110, 100, 90 } }, { x = 70, z = -100, r = 22, s = "grime", tint = { 110, 100, 90 } },
        { x = -96, z = -20, r = 20, s = "rock", tint = { 150, 140, 130 } }, { x = 96, z = 60, r = 18, s = "rock", tint = { 150, 140, 130 } }, { x = 60, z = 110, r = 16, s = "rock", tint = { 140, 130, 120 } } },
      relief = { seed = 23, noise = { amp = 1.4, scale = 26 }, trails = 1.2,
        plazas = { { -100, -200, 100, -150, 9, steps = 2, s = "conc", curb = 2 }, { -104, 84, -58, 140, 12, steps = 3, s = "rock", curb = 2 }, { 64, -140, 104, -60, 7, steps = 2, s = "rock", curb = 2 } },
        mounds = { { -112, -40, 14, 30, 3 }, { 112, 10, 14, 26, 3 }, { -110, 170, 16, 14, 2.5 }, { 112, -170, 12, 12, 3 } },
        flat = { { 0, -9, 34 }, { 0, 160, 30 }, { 76, -166, 18 }, { -54, -186, 18 } } },
    },
  },
  cellKit = { theme = "pyrite", seed = 23, keep = { { -40, -30, 40, 20 }, { -30, 120, 30, 200 }, { -40, -150, 40, -40 } },
    runs = { { -118, 150, -118, 190, 1, 0 }, { 126, 150, 126, 190, -1, 0 }, { -134, 110, -134, 150, 1, 0 }, { 126, 110, 126, 150, -1, 0 }, { -120, 70, -120, 110, 1, 0 }, { 116, 70, 116, 110, -1, 0 }, { -114, 30, -114, 70, 1, 0 }, { 114, 30, 114, 70, -1, 0 }, { -114, -10, -114, 30, 1, 0 }, { 114, -10, 114, 30, -1, 0 }, { -126, -50, -126, -10, 1, 0 }, { 120, -50, 120, -10, -1, 0 }, { -126, -90, -126, -50, 1, 0 }, { 134, -90, 134, -50, -1, 0 }, { -110, -130, -110, -90, 1, 0 }, { 110, -130, 110, -90, -1, 0 }, { -110, -170, -110, -130, 1, 0 }, { 110, -170, 110, -130, -1, 0 }, { -118, -200, -118, -170, 1, 0 }, { 126, -200, 126, -170, -1, 0 }, { -100, -200, 100, -200, 0, 1 } } },
  look = {
    cave = LOOK_CAVE,
    glows = {
      { 0, 40, -196, 12, c = { 1.0, 0.3, 0.2 }, a = 0.45, pulse = 2, when = { flag = "e2.c2", is = false } },  -- the cage block's red lamp
      { 0, 40, -196, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = DONE },
    },
    mist = { { 0, 0, 0, y = 2, c = { 0.45, 0.45, 0.5 }, a = 0.10 } },
  },
  -- the cage's POKeMON (a disc model by reference) until the cell is cracked
  -- polishC: the melted ice wall's water stands in the rail gap (an animated sheet over the puzzle's still meltwater)
  ocean = { lake = { water = {}, when = { flag = "e2.p2" }, y = 0.9, minY = 0.4, dim = 0.55, sheets = { { { -30, -20 }, { 0, -24 }, { 30, -19 }, { 32, 2 }, { 0, 6 }, { -31, 1 } } } } },
  legendShow = { species = 86, x = -54, y = 0, z = -186, f = 0, h = 8, when = { flag = "e2.c2", is = false } },
  obstacles = {
    { id = "e2_p2_ice", kind = "type", thing = "ice_wall", x = 0, y = 0, z = -9, f = 0, w = 48, d = 12, h = 30, flag = "e2.p2", look = "e2.p2_look", hint = "e2.p2_hint", solvedLine = "e2.p2_solved", doneLook = "e2.p2_done" },
    { id = "e2_c2_sign", kind = "sign", x = -70, y = 0, z = 170, f = 0, look = "e2.sign_2", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "e2_nola", char = 29, x = -66, y = 0, z = 60, f = 90, trainer = "e2.nola", sight = 70, name = "e2.nola_name" },
    { id = "e2_voss", char = 29, x = 0, y = 0, z = -110, f = 0, talk = "e2.talk_voss", name = "e2.voss_name" },
  },
  triggers = {
    { id = "e2_in2", x = 0, y = 0, z = 140, w = 40, d = 14, script = "e2.in2" },
    { id = "e2_aid2", x = 94, y = 0, z = 146, w = 14, d = 12, script = "e2.first_aid" },
    { id = "e2_ledger2", x = 76, y = 0, z = -166, w = 16, d = 12, script = "e2.ledger2" },
  },
  props = {
    -- the cage block: bars along the alcove, the ledger desk, the first-aid kit, the lamps
    { id = "cage_1", piece = "bk_pyrite.fence", x = -54, y = 0, z = -170, f = 0, scale = 1.6 },
    { id = "cage_2", piece = "bk_pyrite.fence", x = 40, y = 0, z = -150, f = 0, scale = 1.6 },
    { id = "bars", piece = "snagem.scrap_bars", x = -90, y = 0, z = -196, f = 0, solid = false },
    { id = "desk", piece = "interiors.desk", x = 80, y = 0, z = -182, f = 0 },
    { id = "desk_lamp", piece = "lights.lamp_stand", x = 104, y = 0, z = -186, f = 0, solid = false },
    { id = "aid_box", piece = "pyrite.crate_pair", x = 106, y = 0, z = 158, f = 270, scale = 0.45, solid = false },
    { id = "rail_bars_w", piece = "bk_pyrite.fence", x = -82, y = 0, z = -10, f = 0, scale = 1.2, solid = false },
    { id = "rail_bars_e", piece = "bk_pyrite.fence", x = 82, y = 0, z = -10, f = 0, scale = 1.2, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 52, z = -206, f = 0, solid = false },
    { id = "lamp_door_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_door_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 176, f = 0, solid = false },
    { id = "tube_n", piece = "lights.tube_light", x = -60, y = 56, z = -208, f = 0, solid = false },
    { id = "chiller_w", piece = "cipher_lab.machine_pipes", x = -120, y = 0, z = -120, f = 90, scale = 0.60 },
    { id = "chiller_e", piece = "cipher_lab.generator", x = 120, y = 0, z = -120, f = 270, scale = 0.60 },
    { id = "ice_crates", piece = "pyrite.crates_red_teal", x = -116, y = 0, z = 110, f = 90, scale = 0.80 },
    { id = "hooks", piece = "cipher_lab.steel_cylinders", x = 116, y = 0, z = 90, f = 270, scale = 0.80 }, -- polishC: the chillers' gas cylinders (the hooked pipe drew as a floating black bar)
  },
  doors = {
    { id = "to_out", x = 0, y = 0, z = 212, r = 10, to = { room = "M2_out", entry = 1, building = "e2_c2_icehouse" } },
  },
}
