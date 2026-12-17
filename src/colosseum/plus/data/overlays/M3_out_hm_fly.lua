-- COLOSSEUM+ round 11: Agate Village (disc room M3_out, by reference) - the OLD WEAVER of SABLE's relay letters (HM08
-- quest "Wings over Orre", 16.3a), a disc character by reference (D-G7), by the village's road entrance.
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "fly_weaver", char = 17, x = -104, y = 0, z = 156, f = 90, talk = "hm_fly.talk_agate", name = "hm_fly.agate_name", when = { credits = true } },
  },
}
