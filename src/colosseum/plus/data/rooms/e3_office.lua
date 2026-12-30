-- COLOSSEUM+ POSTGAME round 2 room "plus:e3_office": E3 SNAGEM REGROUPS - GONZAP's LOUNGE, FOREMAN DRAYCE's now (COLOSSEUM_PLUS.md
-- 3.5 E3). The opening's intact lounge (S2_bossroom_1: the long orange room, the bar, the boss's desk) BY REFERENCE, its
-- collision from its own render triangles (prologue/DiscColl, as P1's p1_lounge), the stairwell's shaft drawn under the hole
-- (prologue/P1Backdrop `well`). DRAYCE at GONZAP's desk (the PEN KEY), a hand at the bar, the rebuild's plans on the table.
--   entries: 1 at the head of the stairwell (from the halls).
return {
  kind = "room",
  id = "plus:e3_office",
  base = "S2_building_1F_2",
  visual = "S2_bossroom_1",
  discColl = { ceiling = 20, translucentFloors = true, flight = "down" }, -- cpstair1: the flight down from the shaft's open north edge, as p1_lounge (prologue/P1Stairs)
  backdrop = { kind = "well", x0 = 16, z0 = -42, x1 = 40, z1 = -16, top = 0, depth = 30, flight = "down", around = "auto" }, -- cpstair1
  title = "SNAGEM HIDEOUT LOUNGE",
  entries = { { 25.5, 0, -52, 180 } }, -- cpstair1: the head of the flight (was 8, -40)
  doors = {
    { id = "down_e", x = 25.7, y = -17, z = -20, r = 15, h = 15, to = { room = "plus:e3_hall", entry = 2 } }, -- cpstair1: some five steps down (was the whole shaft)
  },
  npcs = {
    { id = "e3_drayce", char = 80, x = 26, y = 0, z = 46, f = 270, talk = "e3.talk_drayce", name = "e3.drayce_name" },
    { id = "e3_barhand", char = 108, x = 24, y = 0, z = 8, f = 270, talk = "e3.office_in", name = "e3.grunt_name" },
  },
  triggers = {
    { id = "e3_office_in", x = 8, y = 0, z = -30, w = 16, d = 6, script = "e3.office_in", when = { flag = "e3.seen_office", is = false } },
  },
  props = {
    { id = "e3_plans", piece = "original3.workbench", x = -16, y = 0, z = 20, f = 90, scale = 0.45 },
    { id = "e3_o_crates", piece = "pyrite.crate_pair", x = -24, y = 0, z = 52, f = 0, scale = 0.45 },
    { id = "e3_o_lamp", piece = "lights.lamp_stand", x = 6, y = 0, z = 54, f = 0, scale = 0.8, solid = false },
  },
}
