-- COLOSSEUM+ POSTGAME round 1: chapter E2 RECOVERY SQUAD, cell 5's entrance in M2_out (disc room, by reference; COLOSSEUM_PLUS.md
-- 3.5 E2 / 9 #11). THE PUMP ROOM: the pump house over the old sump of Pyrite (the drains of the Under run below it), in the north yard. A real building (assets/BuildKit shell in the town's own kit), its door facing the camera,
-- the door opening once the intel names the cell; before that the door's line.
local OPEN = { flag = "e2.c4" }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    { id = "e2_c5_sump", style = "pyrite", kit = "shell_hut", x = -110, y = 0, z = -253, f = 0, w = 28, d = 18, windows = 1, -- townfit3: -100,-236 (34 x 22) hid Wes behind it and stood on a townsman -> against the north wall
      sign = { w = 22, h = 6, y = 22 },
      door = { stepIn = true, at = 0, to = { room = "plus:e2_pumproom", entry = 1 }, when = OPEN, hole = 10 }, -- townfit4: hole (the slanting town wall showed inside the doorway)
      parts = {
        { piece = "under.pipe_bent", x = -18, z = 2, f = 90, scale = 1.00 }, -- townfit3: tight to the smaller shell
        { piece = "lights.barrel_lantern", x = -12, z = 12, f = 0, scale = 1.00, solid = false }, -- townfit3 (the barrels are gone: they stood in the street)
      } },
  },
  npcs = {
  },
  triggers = {
    { id = "e2_c5_locked", x = -110, y = 0, z = -238, w = 10, d = 8, -- townfit3: follows the sump door (was -100,-219)
 script = "e2.locked", when = { all = { { flag = "e1.done" }, { flag = "e2.c4", is = false } } } },
  },
}
