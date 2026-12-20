-- COLOSSEUM+ POSTGAME round 2: Realgam's plaza (D4_out, disc room by reference) - SQ45's LADDER CLERK (COLOSSEUM_PLUS.md 4).
return {
  kind = "overlay",
  room = "D4_out",
  npcs = {
    { id = "sq45_clerk", char = 55, x = -50, y = -14, z = 140, f = 0, talk = "sq45.talk_clerk", name = "sq45.clerk_name", when = { flag = "e2.asked" } },
  },
}
