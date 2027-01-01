-- COLOSSEUM+ room "plus:da_inn1" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE LANTERN REST in the SABLE DEEP - a caravan inn the storm has swallowed; people wait out the wind here.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local M1 = function(px, tile, h) return { room = "M1_out", mat = 1, px = px, tile = tile, h = h } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
return {
  kind = "room",
  id = "plus:da_inn1",
  base = "M1_houseA_1F",
  title = "THE LANTERN REST",
  entries = { { 0, 0, 92, 180 }, { 108, 0, -26, 0 } },
  ground = {
    seatProps = false,
    drawn = "own", -- the hall model below is the floor and the walls; the blocks keep Wes inside its curve
    kind = "hall", x0 = -160, z0 = -136, x1 = 160, z1 = 136,
    wallH = 14,
    south = { h = 9, gaps = { { -17, 17 } }, porch = 30 },
    exitMark = true,
    blocks = { { -160, -136, 160, -120 }, { -160, -120, -124, -112 }, { -104, -120, 104, -112 }, { 124, -120, 160, -112 }, { -160, -112, -136, -104 }, { -92, -112, 92, -104 }, { 136, -112, 160, -104 }, { -160, -104, -144, -72 }, { -84, -104, 84, -96 }, { 144, -104, 160, -72 }, { -160, -72, -136, -64 }, { 136, -72, 160, -64 }, { -160, -64, -128, 64 }, { 128, -64, 160, 64 }, { -160, 64, -136, 72 }, { 136, 64, 160, 72 }, { -160, 72, -144, 104 }, { 144, 72, 160, 104 }, { -84, 96, -16, 104 }, { 20, 96, 84, 104 }, { -160, 104, -136, 112 }, { -92, 104, -16, 112 }, { 20, 104, 92, 112 }, { 136, 104, 160, 112 }, { -160, 112, -124, 120 }, { -104, 112, -16, 120 }, { 20, 112, 104, 120 }, { 124, 112, 160, 120 }, { -160, 120, -16, 136 }, { 20, 120, 160, 136 } },
    clear = { 0.05, 0.035, 0.022 },
    light = { amb = { 0.62, 0.54, 0.44 }, inf = { { 0.3, 0.9, 0.4, 0.62, 0.54, 0.42 } }, pts = { { 0, 40, -80, 1.0, 0.72, 0.36 }, { -100, 50, 60, 1.0, 0.78, 0.46 }, { 100, 50, 50, 1.0, 0.78, 0.46 } } },
  },
  look = {
    cam = { dist = 225, pitch = 0.86 },
    dust = { rate = 7, x0 = -130, z0 = -110, x1 = 130, z1 = 110, h = 44, c = { 1.0, 0.86, 0.62 }, a = 0.3, wind = 2 },
    pools = { { 0, -60, 40, c = { 1.0, 0.76, 0.42 }, a = 0.3 }, { -100, 70, 40, c = { 1.0, 0.66, 0.36 }, a = 0.26 }, { 90, 50, 44, c = { 1.0, 0.72, 0.42 }, a = 0.24 } },
    -- the three lanterns over the hearth: one is lit for every traveller who comes home
    glows = {
      { -30, 50, -104, 9, c = { 1.0, 0.78, 0.4 }, a = 0.7, pulse = 2.2, when = { flag = "da1.bram" } },
      { 0, 58, -104, 9, c = { 1.0, 0.78, 0.4 }, a = 0.7, pulse = 2.6, when = { flag = "da1.ivy" } },
      { 30, 50, -104, 9, c = { 1.0, 0.78, 0.4 }, a = 0.7, pulse = 2.4, when = { flag = "da1.tarn" } },
    },
  },
  doors = {
    { id = "inn_out", x = 0, y = 0, z = 144, r = 12, to = { room = "plus:road_r1", entry = 1 } },
    { id = "inn_down", x = 110, y = 0, z = -46, r = 10, to = { room = "plus:da_inn2", entry = 1 } },
  },
  npcs = {
    { id = "da_mirren", char = 14, x = 0, y = 0, z = -76, f = 0, talk = "da1.talk_mirren", name = "da1.mirren_name" },
    { id = "da_guest1", char = 43, x = -88, y = 0, z = -8, f = 90, talk = "da1.talk_guest1", name = "da1.guest1_name" },
    { id = "da_guest2", char = 13, x = 78, y = 0, z = 24, f = 270, talk = "da1.talk_guest2", name = "da1.guest2_name" },
    { id = "da_bram_home", char = 11, x = -34, y = 0, z = 74, f = 180, talk = "da1.talk_bram_home", name = "da1.bram_name", when = { flag = "da1.bram" } },
    { id = "da_ivy_home", char = 20, x = 38, y = 0, z = 78, f = 180, talk = "da1.talk_ivy_home", name = "da1.ivy_name", when = { flag = "da1.ivy" } },
    { id = "da_tarn_home", char = 12, x = -84, y = 0, z = 92, f = 90, talk = "da1.talk_tarn_home", name = "da1.tarn_name", when = { flag = "da1.tarn" } },
  },
  triggers = {
    { id = "inn_well", x = -108, y = 0, z = -62, w = 40, d = 26, h = 30, script = "da1.well", uxHint = "clue" },
  },
  props = {
    { id = "inn_stairwell", piece = "fossil1.stone_well", x = 112, y = 0, z = -86, f = 0, scale = 1 },
    { id = "inn_hall", piece = "desert2.inn_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "inn_well_p", piece = "pyrite.water_tank", x = -118, y = 0, z = -94, f = 0, scale = 0.7 },
    { id = "inn_counter", piece = "interiors.bar_counter", x = -46, y = 0, z = -84, f = 0, scale = 1 },
    { id = "inn_shelf1", piece = "interiors.bottle_shelf", x = -40, y = 0, z = -102, f = 0, scale = 1 },
    { id = "inn_shelf2", piece = "interiors.dish_shelf", x = 40, y = 0, z = -102, f = 0, scale = 1 },
    { id = "inn_rug", piece = "interiors.low_table_rug", x = 0, y = 0, z = 14, f = 0, scale = 1 },
    { id = "inn_t1", piece = "interiors.table_stools", x = 112, y = 0, z = 86, f = 0, scale = 1 },
    { id = "inn_t2", piece = "furnish.agate_table_cloth", x = 100, y = 0, z = 24, f = 0, scale = 1 },
    { id = "inn_ch", piece = "furnish.agate_chair", x = 100, y = 0, z = 46, f = 180, scale = 1 },
    { id = "inn_bed1", piece = "furnish.agate_bed", x = -116, y = 0, z = 34, f = 90, scale = 1 },
    { id = "inn_bed2", piece = "furnish.agate_bed", x = -126, y = 0, z = 88, f = 90, scale = 1 },
    { id = "inn_side", piece = "furnish.agate_side_table", x = -126, y = 0, z = 2, f = 90, scale = 1 },
    { id = "inn_book", piece = "furnish.agate_bookcase", x = -124, y = 0, z = -24, f = 90, scale = 1 },
    { id = "inn_sacks", piece = "original2.produce_crates", x = 124, y = 0, z = -4, f = 270, scale = 1 },
    { id = "inn_jars", piece = "interiors.barrels_crate", x = -54, y = 0, z = 96, f = 180, scale = 1 },
    { id = "inn_cr1", piece = "interiors.crate_pair_dark", x = 136, y = 0, z = 96, f = 0, scale = 1 },
    { id = "inn_vase1", piece = "interiors.vase_red", x = 60, y = 0, z = -98, f = 0, scale = 1 },
    { id = "inn_vase2", piece = "interiors.vase_green", x = 22, y = 0, z = -100, f = 0, scale = 1 },
    { id = "inn_vase3", piece = "interiors.vase_red", x = 140, y = 0, z = 70, f = 0, scale = 1 },
    { id = "inn_rack", piece = "original2.net_rack", x = 60, y = 0, z = 98, f = 180, scale = 0.7 },
    { id = "inn_plant", piece = "original.palm_short", x = 72, y = 0, z = -30, f = 0, scale = 0.55 },
    { id = "inn_plant2", piece = "furnish.potted_plant", x = -78, y = 0, z = 34, f = 0, scale = 1 },
    { id = "inn_l1", piece = "lights.barrel_lantern", x = -70, y = 0, z = -100, f = 0, scale = 1 },
    { id = "inn_l2", piece = "lights.barrel_lantern", x = 76, y = 0, z = -100, f = 0, scale = 1 },
    { id = "inn_l3", piece = "lights.barrel_lantern", x = 126, y = 0, z = 34, f = 0, scale = 1 },
    { id = "inn_l4", piece = "lights.barrel_lantern", x = -88, y = 0, z = 60, f = 0, scale = 1 },
    { id = "inn_l5", piece = "lights.barrel_lantern", x = -26, y = 0, z = 98, f = 0, scale = 1 },
    { id = "inn_l6", piece = "lights.barrel_lantern", x = 26, y = 0, z = 98, f = 0, scale = 1 },
  },
  finds = {
    { id = "da_inn_a", x = 138, z = 62, item = 26, n = 3 },
  },
}
