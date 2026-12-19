-- COLOSSEUM+ POSTGAME round 1: chapter E2 RECOVERY SQUAD, cell 1's entrance in S1_out (disc room, by reference; COLOSSEUM_PLUS.md
-- 3.5 E2 / 9 #11). THE FUEL CELLAR: a pump shed over the cellar hatch by the Stand's old fuel tanks (north-east, inside the fence). A real building (assets/BuildKit shell in the town's own kit), its door facing the camera,
-- the door opening once the intel names the cell; before that the door's line.
--   + SABLE (E1's giver, then E2's) by the cellar shed; the diner radio (E1) as Wes walks in.
local OPEN = { flag = "e2.asked" }
return {
  kind = "overlay",
  room = "S1_out",
  buildings = {
    { id = "e2_c1_hatch", style = "outskirt", kit = "shell_hut", x = 190, y = 0, z = 30, f = 0, w = 36, d = 18, windows = 1,
      sign = { w = 22, h = 6, y = 22 },
      door = { at = 0, to = { room = "plus:e2_cellar", entry = 1 }, when = OPEN },
      parts = {
        { piece = "pyrite.water_tank", x = -30, z = -6, f = 0, scale = 0.45 },
        { piece = "pyrite.water_tank", x = 30, z = -6, f = 0, scale = 0.45 },
        { piece = "outskirt.drums_green_trio", x = -26, z = 16, f = 0, scale = 0.80 },
        { piece = "lights.barrel_lantern", x = 14, z = 14, f = 0, scale = 1.00 },
      } },
  },
  npcs = {
    { id = "e1_sable", char = 113, x = 150, y = 0, z = 44, f = 90, talk = "e1.talk_sable", name = "e1.sable_name", when = { all = { { credits = true }, { flag = "e1.done", is = false } } } },
    { id = "e2_sable", char = 113, x = 150, y = 0, z = 44, f = 90, talk = "e2.talk_sable", name = "e2.sable_name", when = { all = { { flag = "e1.done" }, { flag = "e2.c8", is = false } } } },
  },
  triggers = {
    { id = "e2_c1_locked", x = 190, y = 0, z = 45, w = 10, d = 8, script = "e2.locked", when = { all = { { flag = "e1.done" }, { flag = "e2.asked", is = false } } } },
    { id = "e1_radio", x = 50, y = 0, z = 40, w = 120, d = 50, script = "e1.radio", when = { all = { { credits = true }, { flag = "e1.radio", is = false } } } },
  },
}
