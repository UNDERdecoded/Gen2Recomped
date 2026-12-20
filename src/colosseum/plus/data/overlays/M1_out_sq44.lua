-- COLOSSEUM+ POSTGAME round 2: Phenac (M1_out, disc room by reference) - SQ44's MASON ODA by the canal and SQ46's master
-- ESKER (the post-game's rematch board, COLOSSEUM_PLUS.md 4). Original people on the disc's own floor.
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "sq44_oda", char = 43, x = -10, y = 0, z = 300, f = 180, talk = "sq44.talk_oda", name = "sq44.oda_name", when = { flag = "e1.done" } },
    { id = "sq46_esker", char = 30, x = 14, y = 0, z = 316, f = 180, talk = "sq46.talk_esker", name = "sq46.esker_name", when = { flag = "sq46.asked" } },
  },
}
