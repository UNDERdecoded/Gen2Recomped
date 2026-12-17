-- COLOSSEUM+ round 11: Pyrite Town (disc room M2_out, by reference) - the MECHANIC of SABLE's relay letters (HM08
-- quest "Wings over Orre", 16.3a), a disc character by reference (D-G7), on the north plaza near the Ore Hall.
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    { id = "fly_mechanic", char = 12, x = -70, y = 0, z = 100, f = 0, talk = "hm_fly.talk_pyrite", name = "hm_fly.pyrite_name", when = { credits = true } },
  },
}
