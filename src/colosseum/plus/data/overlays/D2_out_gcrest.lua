-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): MT. BATTLE's plaza (disc room D2_out, by reference) - SEFA waits here once the
-- HEART OF ORRE CREST is Wes's (quest gcrest, plus/legends/GemCrafts2): with her he climbs to THE CROWN for the true ending
-- and MEWTWO / MEW's last challenge. In the open middle of the plaza, clear of the trailheads (E12 west of the stair, I5
-- north-east, LQ01 the west lawn) and of the E16 bench / photo spots.
local CREST = { flag = "gshrine.crest" }
return {
  kind = "overlay",
  room = "D2_out",
  npcs = {
    { id = "gcrest_sefa", char = 17, x = -20, y = 0, z = 40, f = 180, talk = "gcrest.talk_sefa", name = "i4.sefa_name", when = CREST },
  },
}
