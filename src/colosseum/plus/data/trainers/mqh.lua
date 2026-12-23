-- COLOSSEUM+ LEGENDS round 21: MQH's trainers - Cipher's BROOD UNIT in THE BROOD WORKS (chapter I5, Lv 33-38; COLOSSEUM_PLUS.md
-- 10.6a). Shadows: TREECKO sh42 (ISKA), TORCHIC sh43 (DORNE), MUDKIP sh44 (ADMIN THESSALY) - the roster's own rows.
-- Peons field Shadow-free POKeMON (POOCHYENA / MIGHTYENA, SPINARAK / ARIADOS). THESSALY's phase: at half HP the lamp flares -
-- her MUDKIP's attack stats rise for two turns (legends/LegendPhase `boost` + `turns`). Battles in the gully (Mt. Battle's
-- floor M2_out_bf) and in the works (the Cipher lab's D1_labo_B1_bf). Species = internal rows (POOCHYENA 286, MIGHTYENA 287,
-- TREECKO 277, TORCHIC 280, MUDKIP 283, ZIGZAGOON 288, TAILLOW 304).
local AI = 8
return {
  kind = "trainers",
  ns = "mqh",
  list = {
    { id = "rudd", name = "rudd_name", model = "pkx_agent_m_a1", stage = "M2_out_bf", prize = 1320, lose = "whiteout", ai = AI,
      intro = "rudd_intro", after = "rudd_after", beaten = "rudd_beaten",
      mons = { { species = 286, level = 33 }, { species = 287, level = 34 } } },
    { id = "skel", name = "skel_name", model = "pkx_agent_m_a2", stage = "M2_out_bf", prize = 1360, lose = "whiteout", ai = AI,
      intro = "skel_intro", after = "skel_after", beaten = "skel_beaten",
      mons = { { species = 167, level = 33 }, { species = 168, level = 35 } } },
    { id = "iska", name = "iska_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 2160, lose = "whiteout", ai = AI,
      intro = "iska_intro", after = "iska_after", beaten = "iska_beaten",
      mons = { { species = 288, level = 35 }, { species = 277, level = 36, shadow = "sh42" } } },
    { id = "dorne", name = "dorne_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 2160, lose = "whiteout", ai = AI,
      intro = "dorne_intro", after = "dorne_after", beaten = "dorne_beaten",
      mons = { { species = 304, level = 35 }, { species = 280, level = 36, shadow = "sh43" } } },
    { id = "thessaly", name = "thessaly_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 4560, lose = "whiteout", ai = AI,
      intro = "thessaly_intro", after = "thessaly_after", beaten = "thessaly_beaten",
      phase = { { at = "hp", species = 283, below = 0.5, boost = { atk = 1, spa = 1 }, turns = 2, line = "thessaly_phase" } },
      mons = { { species = 42, level = 37 }, { species = 287, level = 37 }, { species = 168, level = 38 }, { species = 283, level = 38, shadow = "sh44" } } },
  },
}
