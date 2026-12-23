-- COLOSSEUM+ POSTGAME round 1: chapter E2 RECOVERY SQUAD, cell 8's entrance in D1_out (disc room, by reference; COLOSSEUM_PLUS.md
-- 3.5 E2 / 9 #11). BRASK'S PIT: a concrete pit-house on the mesa's north apron behind the old lab. A real building (assets/BuildKit shell in the town's own kit), its door facing the camera,
-- the door opening once the intel names the cell; before that the door's line.
--   + SABLE at the end of E2 (e2.done: the leads to E17 / E3 / E4), outside the pit.
local OPEN = { flag = "e2.c7" }
return {
  kind = "overlay",
  room = "D1_out",
  buildings = {
    { id = "e2_c8_pit", style = "under", kit = "shell_hut", x = -150, y = 0, z = -82, f = 0, w = 40, d = 24, windows = 1,
      sign = { w = 22, h = 6, y = 22 },
      door = { stepIn = true, at = 0, to = { room = "plus:e2_pit", entry = 1 }, when = OPEN },
      parts = {
        { piece = "cipher_lab.steel_cylinders", x = -28, z = 14, f = 0, scale = 0.60 },
        { piece = "cipher_lab.generator", x = 30, z = 6, f = 270, scale = 0.50 },
        { piece = "lights.barrel_lantern", x = -12, z = 16, f = 0, scale = 1.00 },
      } },
  },
  npcs = {
    { id = "e2_sable_end", char = 113, x = -106, y = 0, z = -46, f = 270, talk = "e2.talk_sable_end", name = "e2.sable_name", when = { flag = "e2.c8" } },
  },
  triggers = {
    { id = "e2_c8_locked", x = -150, y = 0, z = -64, w = 10, d = 8, script = "e2.locked", when = { all = { { flag = "e1.done" }, { flag = "e2.c7", is = false } } } },
  },
}
