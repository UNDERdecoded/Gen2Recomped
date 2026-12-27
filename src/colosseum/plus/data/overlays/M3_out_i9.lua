-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2): Agate Village (disc room M3_out, by reference) - chapter I9's letter + RUI's aura beat
-- (quests/i9.lua `told`), the twin of overlays/M2_out_i9.lua: the first town Wes stands in after disc flag 1117.
local TELL = { all = { { discFlag = 1117 }, { flag = "i9.told", is = false } } }
return {
  kind = "overlay",
  room = "M3_out",
  triggers = {
    { id = "i9_told_agate", x = 0, y = 0, z = 0, w = 6000, d = 6000, h = 3000, script = "i9.told", when = TELL, walkIn = true },
  },
}
