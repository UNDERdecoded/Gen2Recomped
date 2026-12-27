-- COLOSSEUM+ CREDITS round 1 (cpcred1): REALGAM's plaza (D4_out, disc room by reference) - the new story order's gate.
-- With the tower open (disc flag 1117) but MEWTWO's LQ18 not done, RUI stops Wes as he arrives and they turn back down the
-- Tower Road (quests/cpcred1.lua). Never a soft-lock: R8 and the world map stay open; nothing here fires once LQ18 AND THE
-- BRIGHTVEIN (i9.done, cpmine4) are done (cpmine5: the comment said LQ18 only; cpcred1.realgam_gate checks the same pair),
-- after the credits, or for a save already in the tower's rounds (1135..1140 / 2497 - the old order, kept).
local CLOSED = { all = {
  { discFlag = 1117 }, { credits = false }, { any = { { flag = "lq18.done", is = false }, { flag = "i9.done", is = false } } }, -- cpmine4: + THE BRIGHTVEIN (i9.done) before the tower
  { discFlag = 1135, is = false }, { discFlag = 1136, is = false }, { discFlag = 1137, is = false }, { discFlag = 1138, is = false },
  { discFlag = 1139, is = false }, { discFlag = 1140, is = false }, { discFlag = 2497, is = false },
} }
return {
  kind = "overlay",
  room = "D4_out",
  triggers = {
    -- the whole plaza (Wes is inside it on arrival: the first idle frame fires it)
    { id = "cpcred1_realgam_gate", x = 0, y = 0, z = 0, w = 6000, d = 6000, h = 3000, script = "cpcred1.realgam_gate", when = CLOSED },
  },
}
