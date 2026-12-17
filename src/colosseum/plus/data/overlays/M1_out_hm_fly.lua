-- COLOSSEUM+ round 11: Phenac City (disc room M1_out, by reference) - the COOK of SABLE's relay letters (HM08 quest
-- "Wings over Orre", 16.3a), a disc character by reference (D-G7), on the south plaza by the arrival.
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "fly_cook", char = 26, x = -30, y = 0, z = 318, f = 0, talk = "hm_fly.talk_phenac", name = "hm_fly.phenac_name", when = { credits = true } },
  },
}
