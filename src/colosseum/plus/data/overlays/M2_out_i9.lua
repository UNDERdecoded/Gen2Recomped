-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2): Pyrite Town (disc room M2_out, by reference) - chapter I9 "THE BRIGHTVEIN" is told here:
-- once Realgam's doors stand open (disc flag 1117, READ ONLY) the first idle frame in town brings ASSAYER DELL's letter by
-- courier and RUI's aura beat (quests/i9.lua `told`; the same trigger stands in Phenac and Agate - whichever town comes first).
local TELL = { all = { { discFlag = 1117 }, { flag = "i9.told", is = false } } }
return {
  kind = "overlay",
  room = "M2_out",
  triggers = {
    { id = "i9_told_pyrite", x = 0, y = 0, z = 0, w = 6000, d = 6000, h = 3000, script = "i9.told", when = TELL, walkIn = true },
  },
}
