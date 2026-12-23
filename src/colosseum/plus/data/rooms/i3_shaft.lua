-- COLOSSEUM+ LEGENDS round 22 room "plus:i3_shaft": THE RUSTGATE MINE, room 7 of 7 - THE OLD SHAFT BOTTOM (side quest SQ17
-- "Miner's Lament", chapter I3; COLOSSEUM_PLUS.md 9 #5). The foot of the mine's first shaft, closed since the sump flooded:
-- a tall rock chamber (legends/LegendShape) under the shaft's timber collar, the fallen CAGE in its sump of rubble, the
-- miners' BOARD of tally tags, the old lamp room's bench. ASSEMBLED BY REFERENCE as the gallery; the Under's girder tower as
-- the shaft's headgear legs, the crawler's cable drum as the winding gear.
--   * the arrival scene (SceneCam: the cage, the ONIX lifting its head);
--   * AMOS's ONIX (a disc model by reference, legends/LegendField legendShow) coiled by the wall until the tag is taken;
--   * the miners' BOARD (A: AMOS's tally tag), a first-aid locker, a find.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local CONC = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
return {
  kind = "room",
  id = "plus:i3_shaft",
  base = "M2_houseA_1F",
  title = "THE OLD SHAFT BOTTOM",
  -- 1 = in from the flooded sump (the drift, south)
  entries = { { 0, 0, 132, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -150, z0 = -170, x1 = 150, z1 = 160,
    wallH = 120,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    camCut = { h = 10 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    -- the shaft's landing (the cage sump's rim, 6 u) and the lamp room's bench step
    levels = { { -40, -166, 40, -110, 6 }, { 90, -150, 146, -100, 6 } },
    clear = { 0.03, 0.026, 0.024 },
    light = { amb = { 0.3, 0.27, 0.25 }, inf = { { 0.25, 0.85, 0.45, 0.7, 0.58, 0.44 } },
      pts = { { 0, 40, 120, 0.95, 0.62, 0.3 }, { 0, 90, -136, 0.75, 0.82, 1.0 }, { 70, 30, -110, 0.95, 0.66, 0.32 }, { -70, 30, -90, 0.7, 0.6, 0.5 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = { { x = -120, z = 100, r = 12, h = 26, n = 7 }, { x = 120, z = 80, r = 12, h = 22, n = 7 }, { x = -120, y = 20, z = -40, r = 14, h = 24, n = 7 } },
    },
    polish = {
      faces = { inset = 5, peaks = 24, tint = { 196, 172, 152 } },
      scree = { n = 1.6, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = { { x = 0, z = -100, r = 50, s = "gravel", tint = { 120, 104, 92 } }, { x = 110, z = -124, r = 34, s = "conc", tint = { 160, 150, 140 } },
        { x = -70, z = -96, r = 36, s = "gravel", tint = { 140, 120, 100 } } },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        ledges = { { y = 96, h = 6, d = 14, s = "wood" } },
        posts = {
          { x = -26, z = 110, w = 6, h = 44, s = "wood" }, { x = 26, z = 110, w = 6, h = 44, s = "wood" },
          { x = -44, z = -108, w = 7, h = 70, s = "wood" }, { x = 44, z = -108, w = 7, h = 70, s = "wood" },
        },
        beams = { { -30, 110, 30, 110, 44, 6, 5, s = "wood" }, { -48, -108, 48, -108, 70, 7, 6, s = "wood" } },
        floor = {
          grates = { { -8, -110, -6, 150, s = "rail", tint = { 170, 150, 140 } }, { 6, -110, 8, 150, s = "rail", tint = { 170, 150, 140 } } },
          inlays = { { -44, -110, 44, -104, s = "conc", tint = { 210, 180, 80 } } },
          ao = { w = 18, a = 0.6 },
        },
        rim = { w = 130, s = "rock", face = "rock", tint = { 170, 144, 124 } },
        apron = { depth = 160, s = "floor", tint = { 150, 132, 116 } },
      },
    },
  },
  look = {
    -- a shaft of grey daylight down the old shaft onto the cage
    pools = { { 0, -136, 40, c = { 0.75, 0.85, 1.0 }, a = 0.35 }, { 0, 110, 24, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { 110, -120, 26, c = { 1.0, 0.75, 0.45 }, a = 0.3 } },
    dust = { rate = 10, x0 = -60, z0 = -170, x1 = 60, z1 = -80, h = 90, c = { 0.85, 0.9, 1.0 }, a = 0.42, wind = 1 },
    glows = { { 110, 26, -136, 8, c = { 1.0, 0.8, 0.45 }, a = 0.45, pulse = 3 }, { -30, 26, 90, 8, c = { 1.0, 0.8, 0.45 }, a = 0.42, pulse = 4 } },
  },
  -- AMOS's ONIX, coiled against the west wall (a disc model by reference) until Wes takes the tag (then it follows him up)
  legendShow = { species = 95, x = -66, y = 0, z = -96, f = 60, h = 44, when = { flag = "sq17.tag", is = false } },
  obstacles = {
    { id = "sq17_onix_block", kind = "sign", x = -66, y = 0, z = -96, f = 60, look = "sq17.shaft_onix", r = 26, when = { flag = "sq17.tag", is = false } },
    { id = "sq17_sign_shaft", kind = "sign", x = 46, y = 0, z = 120, f = 0, look = "sq17.sign_shaft", piece = "original3.village_sign" },
  },
  triggers = {
    { id = "sq17_shaft_in", x = 0, y = 0, z = 80, w = 50, d = 14, script = "sq17.shaft_in", walkIn = true },
    { id = "sq17_board", x = 70, y = 0, z = -86, w = 12, d = 10, script = "sq17.board", uxHint = { icon = "clue", spent = { flag = "sq17.tag" } } },
    { id = "sq17_aid_shaft", x = -22, y = 0, z = 136, w = 12, d = 10, script = "sq17.first_aid", uxHint = "heal", walkIn = true },
  },
  finds = {
    { id = "sq17_find_shaft", x = 84, y = 0, z = 40, item = 3, n = 2 },   -- GREAT BALL x2 in the old lamp room's corner
  },
  props = {
    -- the shaft: the fallen CAGE on its landing, the headgear legs and the winding drum, slack cables
    { id = "sq17_cage", piece = "crawler.case", x = 0, y = 6, z = -140, f = 10, scale = 2.4 },
    { id = "sq17_headgear", piece = "under.girder_tower", x = 0, y = 6, z = -150, f = 0, scale = 0.7, solid = false },
    { id = "sq17_drum", piece = "crawler.cable", x = -28, y = 6, z = -124, f = 0, scale = 0.9 },
    { id = "sq17_cable_rail", piece = "crawler.deck_rail", x = 28, y = 6, z = -124, f = 0 },
    -- the miners' BOARD (tally tags), the lamp room's bench and lockers
    { id = "sq17_board_piece", piece = "signage.wall_terminal", x = 70, y = 0, z = -98, f = 0 },
    { id = "sq17_bench", piece = "original2.stone_bench", x = 116, y = 6, z = -126, f = 270, scale = 0.8 },
    { id = "sq17_locker", piece = "interiors.locker", x = 138, y = 6, z = -140, f = 270 },
    { id = "sq17_lamprack", piece = "lights.barrel_lantern", x = 110, y = 6, z = -144, f = 0 },
    -- rubble, an ore cart, timber, lanterns; the chamber's middle: a spoil heap and the fallen headframe timbers (density 22)
    { id = "sq17_heap", piece = "desert.rock_blocks", x = 18, y = 0, z = -18, f = 30, scale = 0.6 },
    { id = "sq17_heap2", piece = "desert.rock_pair_low", x = -18, y = 0, z = -40, f = 110, scale = 1.2 },
    { id = "sq17_fallen", piece = "relic_forest.plank_mossy", x = 40, y = 0, z = -46, f = 60, scale = 1.4 },
    { id = "sq17_ore_crates", piece = "under.crate_pair", x = -36, y = 0, z = 0, f = 20, scale = 0.8 },
    { id = "sq17_heap3", piece = "desert.rock_blocks", x = -40, y = 0, z = -60, f = 200, scale = 0.5 },
    { id = "sq17_heap4", piece = "desert.boulder_b", x = 30, y = 0, z = 60, f = 30, scale = 1.4 },
    { id = "sq17_props_stack", piece = "relic_forest.plank_mossy", x = -50, y = 0, z = 30, f = 100, scale = 1.2 },
    { id = "sq17_heap5", piece = "desert.rock_blocks", x = -10, y = 0, z = 24, f = 300, scale = 0.42 },
    { id = "sq17_drum2", piece = "crawler.cable", x = 60, y = 0, z = 4, f = 0, scale = 0.7 },
    { id = "sq17_rubble_1", piece = "desert.rock_shards", x = -100, y = 0, z = -130, f = 40, scale = 1.2 },
    { id = "sq17_rubble_2", piece = "desert.boulder_b", x = -120, y = 0, z = 20, f = 160, scale = 1.3 },
    { id = "sq17_rubble_3", piece = "desert.rock_pair_low", x = 96, y = 0, z = 66, f = 70 },
    { id = "sq17_cart2", piece = "pol_b.handcar", x = 30, y = 0, z = 20, f = 10, scale = 0.8 },
    { id = "sq17_timber2", piece = "relic_forest.plank_mossy", x = -60, y = 0, z = 50, f = 20, solid = false },
    { id = "sq17_aid_box2", piece = "cipher_lab.metal_crate", x = -34, y = 0, z = 146, f = 90, scale = 0.6 },
    { id = "sq17_lamp_3", piece = "lights.barrel_lantern", x = -30, y = 0, z = 100, f = 0 },
  },
  doors = {
    { id = "shaft_out", x = 0, y = 0, z = 156, r = 10, to = { room = "plus:i3_sump", entry = 2 } },
  },
}
