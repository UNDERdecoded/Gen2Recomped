-- COLOSSEUM+ DISC HUNT round 1: The Under (disc room M4_out, by reference) - TALLO's FREIGHT DOCK on the street lane,
-- the start of the side quest "The Annex Line" (quests/dh1.lua). TALLO (a disc worker row) by his freight UFO (the
-- disc's own UFO platform, set 8 of M4_out, stood here BY REFERENCE through plus/dischunt/DiscSets - the quest's
-- `discSets`), the CIPHER COURIER further along the lane, the deck's boarding trigger.
-- Gate: the Under's lab chain (disc flag 1101, read only) + three circuit badges (the LQ02 / LQ03 point).
local GATE = { all = { { discFlag = 1101 }, { badges = 3 } } }
return {
  kind = "overlay",
  room = "M4_out",
  npcs = {
    { id = "dh1_tallo", char = 43, x = -34, y = 0, z = -40, f = 270, talk = "dh1.talk_tallo", name = "dh1.tallo_name", when = GATE },
    { id = "dh1_courier", char = 30, x = 34, y = 0, z = -44, f = 270, trainer = "dh1.courier", sight = 40, name = "dh1.courier_name",
      when = { all = { GATE, { flag = "dh1.asked" } } } },
  },
  triggers = {
    -- the UFO's deck: stepping onto it with the disk asks to fly
    { id = "dh1_deck", x = -61, y = 0, z = -58, w = 12, d = 18, script = "dh1.board_under", when = { all = { GATE, { flag = "dh1.key" } } } },
  },
}
