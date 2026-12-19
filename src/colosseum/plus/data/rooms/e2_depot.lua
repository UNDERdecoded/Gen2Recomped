-- COLOSSEUM+ POSTGAME round 1 room "plus:e2_depot": E2 RECOVERY SQUAD, cell 6 of 8 - THE ROAD DEPOT (chapter E2, COLOSSEUM_PLUS.md
-- 3.5 / 9 #11). an old road-crew DEPOT dug into the bank of R2 THE WASH ROAD just out of Pyrite (the mouth: quests/e2.lua cellMarks): racks, crates with the tower's stamp; a dead shutter generator (P6: an ELECTRIC POKeMON starts it).
-- A compact hall ASSEMBLED BY REFERENCE (hm/HmGround "hall": the disc's own materials and pieces, the cell's people as disc
-- character rows, the caged POKeMON as its disc model); dressed DENSE by plus/postgame/CellKit (wall clusters, lamps, light
-- pools, wear, dust). Layout (every cell): the door + FIRST-AID KIT (south), the cell hand (sight), the PUZZLE in the gap of
-- the low cage-block rail, the CELL BOSS, the cage + the LEDGER desk (north). Fixed north camera, south open.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local CONCRETE = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DONE = { flag = "e2.c6" }
return {
  kind = "room",
  id = "plus:e2_depot",
  base = "M1_houseA_1F",
  title = "THE ROAD DEPOT",
  -- 1 = in from outside (south door)
  entries = { { 0, 0, 160, 180 } },
  ground = {
    kind = "hall", x0 = -140, z0 = -210, x1 = 140, z1 = 190,
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      -- the cage block's low rail (the puzzle stands in its gap), the cage alcove's side masses
      { -140, -16, -24, -4, 14 }, { 24, -16, 140, -4, 14 },
      { -140, -210, -112, -150, 50 }, { 112, -210, 140, -150, 50 },
    },
    plates = { { -36, 130, 36, 186, 0.6 }, { -50, -200, 50, -168, 0.6 } },
    clear = { 0.03, 0.03, 0.04 },
    light = { amb = { 0.32, 0.32, 0.36 }, inf = { { 0.3, 0.85, 0.4, 0.45, 0.45, 0.50 } },
      pts = { { 0, 44, 150, 0.90, 0.90, 1.00 }, { 0, 44, -180, 0.95, 0.42, 0.32 }, { -90, 40, 40, 0.90, 0.90, 1.00 }, { 90, 40, -80, 0.90, 0.90, 1.00 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME, rock = ROCK },
      patches = { { x = -60, z = 90, r = 24, s = "grime", tint = { 110, 100, 90 } }, { x = 70, z = -100, r = 22, s = "grime", tint = { 110, 100, 90 } } },
      hall = {
        surfaces = { concrete = CONCRETE, grime = GRIME, wood = TIMBER, rock = ROCK },
        pilasters = { every = 60, w = 9, d = 5, s = "band", to = 62, base = { h = 6, d = 2, s = "band" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "band" } },
        cornice = { h = 6, d = 5, s = "band" },
        skirting = { h = 5, d = 1.5, s = "concrete" },
        floor = { grates = { { -18, 60, 18, 72, s = "band", tint = { 140, 140, 146 } } }, ao = { w = 16, a = 0.55 } },
        rim = { w = 100, s = "rock", face = "rock", tint = { 160, 140, 120 } },
        apron = { depth = 140, s = "floor", tint = { 120, 118, 122 } },
      },
    },
  },
  cellKit = { theme = "realgam", seed = 67, keep = { { -40, -30, 40, 20 }, { -30, 120, 30, 200 }, { -40, -150, 40, -40 } } },
  look = {
    glows = {
      { 0, 40, -196, 12, c = { 1.0, 0.3, 0.2 }, a = 0.45, pulse = 2, when = { flag = "e2.c6", is = false } },  -- the cage block's red lamp
      { 0, 40, -196, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = DONE },
    },
    mist = { { 0, 0, 0, y = 2, c = { 0.45, 0.45, 0.5 }, a = 0.10 } },
  },
  -- the cage's POKeMON (a disc model by reference) until the cell is cracked
  legendShow = { species = 177, x = -54, y = 0, z = -186, f = 0, h = 8, when = { flag = "e2.c6", is = false } },
  obstacles = {
    { id = "e2_p6_gen", kind = "type", thing = "generator", x = 70, y = 0, z = 20, f = 0, flag = "e2.p6", opens = "e2_p6_shutter", look = "e2.p6_look", hint = "e2.p6_hint", solvedLine = "e2.p6_solved", doneLook = "e2.p6_done" },
    { id = "e2_p6_shutter", kind = "gate", piece = "interiors.shutter", x = 0, y = 0, z = -9, f = 0, w = 48, d = 8, look = "e2.p6_shutter", when = { flag = "e2.p6" } },
    { id = "e2_c6_sign", kind = "sign", x = -70, y = 0, z = 170, f = 0, look = "e2.sign_6", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "e2_wyn", char = 29, x = -66, y = 0, z = 60, f = 90, trainer = "e2.wyn", sight = 70, name = "e2.wyn_name" },
    { id = "e2_esker", char = 30, x = 0, y = 0, z = -110, f = 0, talk = "e2.talk_esker", name = "e2.esker_name" },
  },
  triggers = {
    { id = "e2_in6", x = 0, y = 0, z = 140, w = 40, d = 14, script = "e2.in6" },
    { id = "e2_aid6", x = 108, y = 0, z = 150, w = 14, d = 12, script = "e2.first_aid" },
    { id = "e2_ledger6", x = 76, y = 0, z = -166, w = 16, d = 12, script = "e2.ledger6" },
  },
  props = {
    -- the cage block: bars along the alcove, the ledger desk, the first-aid kit, the lamps
    { id = "cage_1", piece = "bk_pyrite.fence", x = -54, y = 0, z = -170, f = 0, scale = 1.6 },
    { id = "cage_2", piece = "bk_pyrite.fence", x = 40, y = 0, z = -150, f = 0, scale = 1.6 },
    { id = "bars", piece = "snagem.scrap_bars", x = -90, y = 0, z = -196, f = 0, solid = false },
    { id = "desk", piece = "interiors.desk", x = 80, y = 0, z = -182, f = 0 },
    { id = "desk_lamp", piece = "lights.lamp_stand", x = 104, y = 0, z = -186, f = 0, solid = false },
    { id = "aid_box", piece = "pyrite.crate_pair", x = 122, y = 0, z = 160, f = 270, scale = 0.45 },
    { id = "rail_bars_w", piece = "bk_pyrite.fence", x = -82, y = 0, z = -10, f = 0, scale = 1.2, solid = false },
    { id = "rail_bars_e", piece = "bk_pyrite.fence", x = 82, y = 0, z = -10, f = 0, scale = 1.2, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 52, z = -206, f = 0, solid = false },
    { id = "lamp_door_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_door_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 176, f = 0, solid = false },
    { id = "tube_n", piece = "lights.tube_light", x = -60, y = 56, z = -208, f = 0, solid = false },
    { id = "rack_w", piece = "furnish.mart_shelf_wood", x = -122, y = 0, z = -120, f = 90, scale = 1.00 },
    { id = "rack_e", piece = "furnish.mart_shelf_wood", x = 122, y = 0, z = -120, f = 270, scale = 1.00 },
    { id = "lift", piece = "cipher_lab.duct_block", x = -118, y = 0, z = 100, f = 90, scale = 0.70 },
    { id = "banners", piece = "signage.poster", x = -139, y = 0, z = 60, f = 90, scale = 1.00, solid = false },
    { id = "capsule", piece = "realgam2.capsule_pedestal", x = 118, y = 0, z = 110, f = 270, scale = 0.60 },
  },
  doors = {
    { id = "to_out", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:road_r2", entry = 1 } }, -- the entry number: set by the road mouth (postgame/CellKit.applyMarks -> legends/LegendRoad)
  },
}
