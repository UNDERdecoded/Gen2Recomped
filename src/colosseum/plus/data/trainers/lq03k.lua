-- COLOSSEUM+ LEGENDS round 5: the trainer of the KEY QUEST "The Yard Key" (LQ03's area key; one of KILNER's Snagem
-- lookouts, new character). Species by the disc's index (198 Murkrow, 228 Houndour); model / stage by reference. Levels:
-- the 1101 point.
return {
  kind = "trainers",
  ns = "lq03k",
  list = {
    { id = "lookout", name = "lookout_name", model = "pkx_snach_zako_a1", stage = "M2_out_bf", prize = 1500, lose = "whiteout",
      intro = "lookout_intro", after = "lookout_after", beaten = "lookout_beaten",
      mons = { { species = 198, level = 34 }, { species = 228, level = 35 } } },
  },
}
