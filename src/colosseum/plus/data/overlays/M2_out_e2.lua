-- COLOSSEUM+ POSTGAME round 1: chapter E2 RECOVERY SQUAD, cell 2's entrance in M2_out (disc room, by reference; COLOSSEUM_PLUS.md
-- 3.5 E2 / 9 #11). THE COLD STORE: Pyrite's old ICE HOUSE in the north yard, its chiller hum back on. A real building (assets/BuildKit shell in the town's own kit), its door facing the camera,
-- the door opening once the intel names the cell; before that the door's line.
local OPEN = { flag = "e2.c1" }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    { id = "e2_c2_icehouse", style = "pyrite", kit = "shell_hut", x = 60, y = 0, z = -294, f = 0, w = 36, d = 22, windows = 1,
      sign = { w = 22, h = 6, y = 22 },
      door = { stepIn = true, at = 0, to = { room = "plus:e2_coldstore", entry = 1 }, when = OPEN },
      parts = {
        { piece = "cipher_lab.machine_pipes", x = -26, z = 8, f = 0, scale = 0.40 },
        { piece = "pyrite.crates_red_teal", x = 26, z = 14, f = 0, scale = 0.70 },
        { piece = "lights.barrel_lantern", x = -12, z = 14, f = 0, scale = 1.00 },
      } },
  },
  npcs = {
    { id = "sq44_beman", char = 43, x = 20, y = 0, z = -250, f = 180, talk = "sq44.talk_beman", name = "sq44.beman_name", when = { flag = "e1.done" } }, -- postgame2: SQ44
    { id = "sq46_voss", char = 29, x = 40, y = 0, z = -240, f = 180, talk = "sq46.talk_voss", name = "sq46.voss_name", when = { flag = "sq46.asked" } }, -- postgame2: SQ46
  },
  triggers = {
    { id = "e2_c2_locked", x = 60, y = 0, z = -277, w = 10, d = 8, script = "e2.locked", when = { all = { { flag = "e1.done" }, { flag = "e2.c1", is = false } } } },
  },
}
