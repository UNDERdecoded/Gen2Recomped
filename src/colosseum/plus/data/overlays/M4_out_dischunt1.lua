-- COLOSSEUM+ DISC HUNT round 1: The Under (disc room M4_out, by reference) - the start of the side quest "The Annex Line"
-- (quests/dh1.lua). TALLO (a disc worker row) by the UFO's disk reader, the CIPHER COURIER along the lane. Polish6 (user
-- 2026-12-18): the round-1 freight platform (a second copy of M4_out set 8 on the lane) is gone - the A-DISK goes into
-- the disc's own reader and the Under's own saucer flies the route (plus/dischunt/DiskUfo, DiscSets `own`).
-- Gate: the Under's lab chain (disc flag 1101, read only) + three circuit badges (the LQ02 / LQ03 point).
local GATE = { all = { { discFlag = 1101 }, { badges = 3 } } }
return {
  kind = "overlay",
  room = "M4_out",
  npcs = {
    -- polish6: TALLO waits by the UFO's DISK READER (the plaza's west alcove, the console at -47, -107), not by a platform
    { id = "dh1_tallo", char = 43, x = -62, y = 0, z = -98, f = 90, talk = "dh1.talk_tallo", name = "dh1.tallo_name", when = GATE },
    -- town1: z -44 -> -40: inside the dead lamp's collider (spawn-guard scan, 2026-12-23)
    { id = "dh1_courier", char = 30, x = 34, y = 0, z = -40, f = 270, trainer = "dh1.courier", sight = 40, name = "dh1.courier_name",
      when = { all = { GATE, { flag = "dh1.asked" } } } },
  },
  triggers = {
    -- polish6 (user 2026-12-18): the freight deck is gone - the A-DISK rides the Under's own saucer. Its CENTRE STATION (the
    -- saucer's deck, the disc's plane 11 at -15, 25, -197): walking in with the A-DISK in the reader asks to fly to the Annex
    -- (dh1.board_under says nothing otherwise - the station stays the disc's for the story disks)
    { id = "dh1_station", x = -15, y = 25, z = -207, w = 8, d = 8, script = "dh1.board_under", when = { all = { GATE, { flag = "dh1.key" } } } },
  },
}
