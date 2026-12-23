-- COLOSSEUM+ POSTGAME round 1: chapter E2 RECOVERY SQUAD, cell 5's entrance in M2_out (disc room, by reference; COLOSSEUM_PLUS.md
-- 3.5 E2 / 9 #11). THE PUMP ROOM: the pump house over the old sump of Pyrite (the drains of the Under run below it), in the north yard. A real building (assets/BuildKit shell in the town's own kit), its door facing the camera,
-- the door opening once the intel names the cell; before that the door's line.
local OPEN = { flag = "e2.c4" }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    { id = "e2_c5_sump", style = "pyrite", kit = "shell_hut", x = -100, y = 0, z = -236, f = 0, w = 34, d = 22, windows = 1,
      sign = { w = 22, h = 6, y = 22 },
      door = { stepIn = true, at = 0, to = { room = "plus:e2_pumproom", entry = 1 }, when = OPEN },
      parts = {
        { piece = "under.pipe_bent", x = -24, z = 4, f = 90, scale = 1.00 },
        { piece = "under.barrels_pair", x = 24, z = 14, f = 0, scale = 0.90 },
        { piece = "lights.barrel_lantern", x = -12, z = 14, f = 0, scale = 1.00 },
      } },
  },
  npcs = {
  },
  triggers = {
    { id = "e2_c5_locked", x = -100, y = 0, z = -219, w = 10, d = 8, script = "e2.locked", when = { all = { { flag = "e1.done" }, { flag = "e2.c4", is = false } } } },
  },
}
