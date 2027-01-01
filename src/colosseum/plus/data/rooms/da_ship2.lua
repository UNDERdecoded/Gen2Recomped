-- COLOSSEUM+ room "plus:da_ship2" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): the captain's cabin of THE LONG MERCY, and the scavenger chief who wants what is in it.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local WOOD = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 12 }
return {
  kind = "room",
  id = "plus:da_ship2",
  base = "M1_houseA_1F",
  title = "THE CAPTAIN'S CABIN",
  densityClass = "interior",
  entries = { { 0, 0, 84, 180 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -146, z0 = -210, x1 = 146, z1 = 300,
    wallH = -2,
    dress = { floor = WOOD, wall = WOOD, trim = WOOD, plate = WOOD },
    clear = { 0.05, 0.04, 0.03 },
    polish = { doorways = { { x = 0, z = 137, y = 0, f = 180, kind = "door", w = 26, h = 30, depth = 4, s = "wall", s2 = "floor" } } },
    light = { amb = { 0.50, 0.45, 0.40 }, inf = { { 0.2, 0.9, 0.3, 0.56, 0.50, 0.42 } },
      pts = { { 0, 50, 90, 1.0, 0.78, 0.48, k = { 1, 0.004, 0.0001 } }, { 0, 50, -20, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } }, { 0, 40, -130, 1.0, 0.70, 0.40, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {},
      face = { h = 1, over = 0, open = true, noLip = true, back = 4, amp = 0, scale = 30, low = 1, lowCrown = 1, tile = 36, tex = WOOD, crownTex = WOOD, tint = { 110, 86, 62 }, topDark = 0.6, seed = 97 },
      ledge = { amp = 0, tex = WOOD, tint = { 120, 90, 60 } },
    },
    hull = {
      ship = { 0, -190, 150, 112, { n = 22, bow = 0.42, teeth = 1, bite = 0 } },
      list = { -112, 0, 112, 0 }, off = 0.3, plank = 9, seam = 58,
      walk = { inset = 5, rise = 99 },
      inner = { h = 64, rib = 30 },
      crates = { { -76, -70, 14, 14, 12, 20 } },
    },
  },
  look = { cam = { dist = 220, pitch = 0.86 }, pools = { { 0, -60, 50, c = { 1.0, 0.8, 0.5 }, a = 0.28 } } },
  doors = {
    { id = "cabin_out", x = 0, y = 0, z = 128, r = 10, to = { room = "plus:da_ship1", entry = 2 } },
  },
  npcs = {
    { id = "da_grist", char = 81, x = 0, y = 0, z = -30, f = 0, talk = "da3.talk_grist", name = "da3.grist_name", when = { flag = "da3.beat_grist", is = false } },
  },
  zones = { { id = "da_cabin_wild", x = 0, y = 0, z = 0, w = 200, d = 260, h = 40, table = "da3.hold", rate = 0.03 } },
  triggers = {
    { id = "cabin_desk", x = 0, y = 0, z = -84, w = 60, d = 26, h = 30, script = "da3.page3", when = { flag = "da3.beat_grist" }, uxHint = "clue" },
    { id = "cabin_chart", x = -72, y = 0, z = 16, w = 34, d = 34, h = 30, script = "da3.chart", uxHint = "clue" },
  },
  props = {
    { id = "cab_desk", piece = "interiors.desk", x = 0, y = 0, z = -112, f = 0, scale = 1 },
    { id = "cab_chair", piece = "interiors.armchair", x = 34, y = 0, z = -104, f = 300, scale = 1 },
    { id = "cab_bunk", piece = "interiors.bed_teal", x = 76, y = 0, z = 20, f = 280, scale = 1 },
    { id = "cab_chart_p", piece = "signage.chalkboard", x = -92, y = 0, z = 16, f = 90, scale = 1 },
    { id = "cab_shelf", piece = "furnish.agate_bookcase", x = -52, y = 0, z = -118, f = 20, scale = 1 },
    { id = "cab_ward", piece = "furnish.wardrobe", x = 62, y = 0, z = -104, f = 340, scale = 1 },
    { id = "cab_rug", piece = "furnish.table_rug_gold", x = 0, y = 0, z = 40, f = 0, scale = 1 },
    { id = "cab_barr", piece = "under.barrels_pair", x = -70, y = 0, z = 76, f = 30, scale = 0.8 },
    { id = "cab_cr", piece = "pyrite.crate_stack_a", x = 74, y = 0, z = 74, f = 10, scale = 0.8 },
    { id = "cab_l1", piece = "lights.barrel_lantern", x = -30, y = 0, z = -132, f = 0, scale = 1 },
    { id = "cab_l2", piece = "lights.barrel_lantern", x = 88, y = 0, z = -30, f = 0, scale = 1 },
    { id = "cab_l3", piece = "lights.barrel_lantern", x = -90, y = 0, z = -40, f = 0, scale = 1 },
    { id = "cab_l4", piece = "lights.barrel_lantern", x = 30, y = 0, z = 112, f = 0, scale = 1 },
  },
  finds = {
    { id = "da_cab_a", x = 84, z = 50, item = 69, n = 1 },
  },
}
