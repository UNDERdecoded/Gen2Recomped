-- COLOSSEUM+ DISC HUNT round 1: the trainers of "The Annex Line" (THE GLASS ANNEX; Cipher's research annex - new
-- characters). Species by the disc's index (198 Murkrow, 109 Koffing, 228 Houndour, 42 Golbat, 100 Voltorb, 81 Magnemite,
-- 137 Porygon, 97 Hypno, 101 Electrode, 233 Porygon2, 82 Magneton, 178 Xatu, 125 Electabuzz); models / stages by
-- reference. Levels: the 1101 point (as LQ02 / LQ03's people, a little lower: a side quest).
return {
  kind = "trainers",
  ns = "dh1",
  list = {
    { id = "courier", name = "courier_name", model = "pkx_agent_m_a2", stage = "M4_out_bf", prize = 1400, lose = "whiteout",
      intro = "courier_intro", after = "courier_after", beaten = "courier_beaten",
      mons = { { species = 198, level = 33 }, { species = 109, level = 34 } } },
    { id = "guard", name = "guard_name", model = "pkx_agent_m_a3", stage = "D4_dome_2_bf", prize = 1500, lose = "whiteout",
      intro = "guard_intro", after = "guard_after", beaten = "guard_beaten",
      mons = { { species = 228, level = 34 }, { species = 42, level = 34 } } },
    { id = "researcher", name = "researcher_name", model = "pkx_kenkyuin_a1", stage = "D4_dome_2_bf", prize = 1600, lose = "whiteout",
      intro = "researcher_intro", after = "researcher_after", beaten = "researcher_beaten",
      mons = { { species = 100, level = 34 }, { species = 81, level = 35 }, { species = 137, level = 35 } } },
    { id = "analyst", name = "analyst_name", model = "pkx_agent_f_a1", stage = "D4_dome_2_bf", prize = 1700, lose = "whiteout",
      intro = "analyst_intro", after = "analyst_after", beaten = "analyst_beaten",
      mons = { { species = 97, level = 36 }, { species = 101, level = 36 } } },
    { id = "director", name = "ormand_name", model = "pkx_kenkyuin_a1", stage = "D4_dome_2_bf", prize = 3800, lose = "whiteout",
      after = "director_after",
      mons = { { species = 233, level = 38 }, { species = 82, level = 37 }, { species = 178, level = 37 }, { species = 125, level = 38 } } },
  },
}
