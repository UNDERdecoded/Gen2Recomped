-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the scavengers aboard THE LONG MERCY (rooms/da_ship1, da_ship2).
-- Levels: three badges and the DUST GOGGLES (a party of 34-40, as encounters/desert.lua notes).
return {
  kind = "trainers",
  ns = "da3",
  list = {
    { id = "scav1", name = "scav1_name", model = "pkx_snach_zako_a1", stage = "S2_building_1F_2_bf", prize = 1650, lose = "whiteout",
      intro = "scav1_intro", after = "scav1_after", beaten = "scav1_beaten",
      mons = { { species = 20, level = 36 }, { species = 100, level = 36 }, { species = 89, level = 37 } } },
    { id = "scav2", name = "scav2_name", model = "pkx_agent_f_a1", stage = "S2_building_1F_2_bf", prize = 1700, lose = "whiteout",
      intro = "scav2_intro", after = "scav2_after", beaten = "scav2_beaten",
      mons = { { species = 200, level = 37 }, { species = 198, level = 37 } } },
    { id = "scav3", name = "scav3_name", model = "pkx_snach_zako_a1", stage = "S2_building_1F_2_bf", prize = 1700, lose = "whiteout",
      intro = "scav3_intro", after = "scav3_after", beaten = "scav3_beaten",
      mons = { { species = 101, level = 37 }, { species = 82, level = 38 } } },
    { id = "grist", name = "grist_name", model = "pkx_agent_m_a3", stage = "S2_building_1F_2_bf", prize = 4400, lose = "whiteout",
      after = "grist_after", beaten = "grist_beaten",
      mons = { { species = 110, level = 38 }, { species = 68, level = 39 }, { species = 208, level = 39 }, { species = 362, level = 40 } } },
  },
}
