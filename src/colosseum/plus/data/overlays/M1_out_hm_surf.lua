-- COLOSSEUM+ Phenac City (disc room M1_out, by reference): JOSS's main quest "The Last Ferry" (HM04 SURF, 16.3a).
-- Round 9. JOSS (a disc character, D-G7) stands on the lower plaza once Phenac's story reaches the Under's lab chain
-- (D-G6: disc flag 1101, read only); the whistle lies by the fountain, the reservoir valve is at the plaza's east
-- water edge. (Gym 4's own exterior door is the next step: plus:gym4_pumps is built and entered from its doorway.)
-- round 10 (played on a real post-game save): JOSS and the whistle / valve moved to the south plaza by the ferry
-- landing (Wes's arrival, the gym's door); round 9 had JOSS at (-60, 30) under the town's raised walk (not
-- reachable: Wes passes 33 u above him) and the valve next to the canal arch (its door took Wes away).
local QUEST = { all = { { visited = "M1_out" }, { discFlag = 1101 } } }
local ASKED = { flag = "hm_surf.asked" }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "joss", char = 24, x = 28, y = 0, z = 302, f = 0, talk = "hm_surf.talk_joss", name = "hm_surf.joss_name", when = QUEST }, -- townfit2: 10,300 -> 28,302 (off the landing's path, between it and his whistle / valve)
  },
  triggers = {
    { id = "whistle", x = 40, y = 0, z = 320, w = 8, d = 8, script = "hm_surf.whistle", when = ASKED },
    { id = "valve", x = 50, y = 0, z = 296, w = 8, d = 8, script = "hm_surf.valve", when = ASKED },
  },
}
