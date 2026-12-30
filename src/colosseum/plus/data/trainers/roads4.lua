-- COLOSSEUM+ OPEN ROAD, ROAD round 4: the trainers of R3 The Dust Road (CIPHER CHECKPOINT #1, two roadside trainers who
-- spot Wes on foot). Original design data; models / stages / species = the player's disc data by reference.
return {
  kind = "trainers",
  ns = "roads4",
  list = {
    {
      id = "r3_grunt",
      name = "roads4.r3_grunt_name",
      model = "pkx_agent_m_a1",
      stage = "S1_out_bf",
      double = false,
      prize = 820,
      lose = "continue",
      mons = { { species = 88, level = 24 }, { species = 109, level = 25 }, { species = 81, level = 25 }, -- Grimer, Koffing, Magnemite
        { species = 84, level = 27, shadow = "sh03" } }, -- cpdex1: + Shadow DODUO (roster sh03, "Checkpoint #1 patrol") - the row had no trainer
    },
    {
      id = "r3_rt1",
      name = "roads4.r3_rt1_name",
      model = "pkx_mania_a1",
      prize = 880,
      intro = "r3_rt1_intro",
      after = "r3_rt1_after",
      beaten = "r3_rt1_beaten",
      mons = { { species = 74, level = 24 }, { species = 66, level = 25 } }, -- Geodude, Machop
    },
    {
      id = "r3_rt2",
      name = "roads4.r3_rt2_name",
      model = "pkx_hunter_f_a2",
      prize = 840,
      intro = "r3_rt2_intro",
      after = "r3_rt2_after",
      beaten = "r3_rt2_beaten",
      mons = { { species = 21, level = 24 }, { species = 84, level = 24 }, { species = 77, level = 25 } }, -- Spearow, Doduo, Ponyta
    },
  },
}
