-- COLOSSEUM+ room "plus:da_ship1" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): the hold of THE LONG MERCY, a sailing ship that crossed this desert when it was a sea.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local WOOD = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 12 }
return {
  kind = "room",
  id = "plus:da_ship1",
  base = "M1_houseA_1F",
  title = "THE LONG MERCY - HOLD",
  densityClass = "interior",
  entries = { { 0, 0, 150, 180 }, { 0, 0, -128, 0 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -156, z0 = -260, x1 = 156, z1 = 360,
    wallH = -2,
    dress = { floor = WOOD, wall = WOOD, trim = WOOD, plate = WOOD },
    clear = { 0.05, 0.04, 0.03 },
    polish = { doorways = { { x = 0, z = 203, y = 0, f = 180, kind = "door", w = 28, h = 32, depth = 4, s = "wall", s2 = "floor" }, { x = 0, z = -170, y = 0, f = 0, kind = "door", w = 26, h = 30, depth = 9, s = "wall", s2 = "floor" } } },
    light = { amb = { 0.50, 0.45, 0.40 }, inf = { { 0.2, 0.9, 0.3, 0.56, 0.50, 0.42 } },
      pts = { { 0, 50, 150, 1.0, 0.78, 0.48, k = { 1, 0.004, 0.0001 } }, { 0, 50, -15, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } }, { 0, 40, -180, 1.0, 0.70, 0.40, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {},
      face = { h = 1, over = 0, open = true, noLip = true, back = 4, amp = 0, scale = 30, low = 1, lowCrown = 1, tile = 36, tex = WOOD, crownTex = WOOD, tint = { 110, 86, 62 }, topDark = 0.6, seed = 97 },
      ledge = { amp = 0, tex = WOOD, tint = { 120, 90, 60 } },
    },
    hull = {
      ship = { 0, -240, 210, 122, { n = 22, bow = 0.42, teeth = 1, bite = 0 } },
      list = { -122, 0, 122, 0 }, off = 0.3, plank = 9, seam = 58,
      walk = { inset = 5, rise = 99 },
      inner = { h = 64, rib = 30 },
      crates = { { -52, 124, 14, 14, 12, 20 }, { 96, 30, 14, 14, 12, -10 } },
    },
  },
  look = { cam = { dist = 230, pitch = 0.84 }, pools = { { 0, 150, 44, c = { 1.0, 0.86, 0.6 }, a = 0.3 } },
    dust = { rate = 8, x0 = -110, z0 = -200, x1 = 110, z1 = 200, h = 50, c = { 1.0, 0.92, 0.8 }, a = 0.3, wind = 3 } },
  doors = {
    { id = "ship_out", x = 0, y = 0, z = 194, r = 11, to = { room = "plus:road_r6", entry = 1 } },
    { id = "ship_cabin", x = 0, y = 0, z = -160, r = 10, to = { room = "plus:da_ship2", entry = 1 } },
  },
  npcs = {
    { id = "da_wenda", char = 13, x = 52, y = 0, z = 142, f = 270, talk = "da3.talk_wenda", name = "da3.wenda_name" },
    { id = "da_scav1", char = 108, x = -44, y = 0, z = 74, f = 90, trainer = "da3.scav1", sight = 60, name = "da3.scav1_name" },
    { id = "da_scav2", char = 31, x = 62, y = 0, z = 4, f = 270, trainer = "da3.scav2", sight = 60, name = "da3.scav2_name" },
    { id = "da_scav3", char = 108, x = -30, y = 0, z = -96, f = 90, trainer = "da3.scav3", sight = 50, name = "da3.scav3_name" },
  },
  zones = { { id = "da_ship_wild", x = 0, y = 0, z = 0, w = 220, d = 380, h = 40, table = "da3.hold", rate = 0.03 } },
  obstacles = {
    { id = "ship_cargo", kind = "type", thing = "heavy_crate", x = 0, y = 0, z = -46, f = 0, w = 226, d = 18, h = 26, flag = "da3.cargo", look = "da3.cargo_look" },
    { id = "ship_gate", kind = "gate", x = 0, y = 0, z = -136, w = 200, d = 8, when = { flag = "da3.unseen" }, look = "da3.unseen_look" },
  },
  triggers = {
    { id = "ship_page1", x = -86, y = 0, z = 34, w = 34, d = 30, h = 30, script = "da3.page1", when = { flag = "da3.page1", is = false }, uxHint = "clue" },
    { id = "ship_page2", x = 72, y = 0, z = -82, w = 34, d = 30, h = 30, script = "da3.page2", when = { flag = "da3.page2", is = false }, uxHint = "clue" },
    { id = "ship_unseen", x = 0, y = 0, z = -120, w = 60, d = 22, h = 30, script = "da3.unseen", when = { any = { { flag = "da3.unseen", is = false }, { all = { { flag = "da3.kecleon", is = false }, { flag = "da3.kec_rest", is = false } } } } }, uxHint = "clue" },
    { id = "ship_leave", x = 0, y = 0, z = 170, w = 50, d = 12, h = 30, script = "da3.ship_leave", walkIn = true, when = { flag = "da3.kec_rest" } },
  },
  props = {
    { id = "ship_chest", piece = "interiors.barrels_crate", x = -96, y = 0, z = 14, f = 0, scale = 1 },
    { id = "ship_ham", piece = "original2.net_rack", x = 84, y = 0, z = -100, f = 270, scale = 0.8, solid = false },
    { id = "ship_barr", piece = "pyrite.barrel_group", x = 92, y = 0, z = 60, f = 0, scale = 1 },
    { id = "ship_cr1", piece = "pyrite.crate_stack_a", x = -90, y = 0, z = 110, f = 20, scale = 0.8 },
    { id = "ship_cr2", piece = "interiors.crate_pair_dark", x = -72, y = 0, z = -90, f = 0, scale = 1 },
    { id = "ship_mast", piece = "ship_k11.mast_foot", x = 0, y = 0, z = 20, f = 0, scale = 1 },
    { id = "ship_rope", piece = "original2.rope_coil", x = 40, y = 0, z = 60, f = 0, scale = 1, solid = false },
    { id = "ship_rope2", piece = "original2.rope_coil", x = -60, y = 0, z = -20, f = 0, scale = 1, solid = false },
    { id = "ship_anc", piece = "original2.anchor", x = 92, y = 0, z = -14, f = 300, scale = 0.7 },
    { id = "ship_sand", piece = "pyrite.barrel_lying", x = -64, y = 0, z = 156, f = 40, scale = 1 },
    { id = "ship_l1", piece = "lights.barrel_lantern", x = -30, y = 0, z = 176, f = 0, scale = 1 },
    { id = "ship_l2", piece = "lights.barrel_lantern", x = 34, y = 0, z = 176, f = 0, scale = 1 },
    { id = "ship_l3", piece = "lights.barrel_lantern", x = -96, y = 0, z = -20, f = 0, scale = 1 },
    { id = "ship_l4", piece = "lights.barrel_lantern", x = 50, y = 0, z = -126, f = 0, scale = 1 },
  },
  finds = {
    { id = "da_ship_a", x = 96, z = 96, item = 196, n = 1 },
    { id = "da_ship_b", x = -78, z = -64, item = 23, n = 2 },
  },
}
