-- COLOSSEUM+ POSTGAME round 2: Phenac (M1_out, disc room by reference) - SQ44's MASON ODA by the canal and SQ46's master
-- ESKER (the post-game's rematch board, COLOSSEUM_PLUS.md 4). Original people on the disc's own floor.
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "sq44_oda", char = 43, x = 44, y = 0, z = 280, f = 0, talk = "sq44.talk_oda", name = "sq44.oda_name", when = { flag = "e1.done" } }, -- townfit2: -10,300 f180 -> 44,280 f0 (he stood on the ferry landing's path with JOSS / ESKER: a wall of people at the arrival)
    { id = "sq46_esker", char = 30, x = 84, y = 0, z = 304, f = 225, -- phwall1: 96,318 f0 -> 84,304 f225 (he stood 8 u INSIDE the east ring wall; now on the walk, facing in)
 talk = "sq46.talk_esker", name = "sq46.esker_name", when = { flag = "sq46.asked" } }, -- townfit2: 14,316 f180 -> 96,318 f0 (same: the landing's east side; 64,306 crowded the I2 gate hut's door)
  },
}
