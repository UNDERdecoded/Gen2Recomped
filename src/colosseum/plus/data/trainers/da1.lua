-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the sand raiders of the SABLE DEEP (rooms/da_inn2, da_wind1, da_wind2).
-- Levels: three badges and the DUST GOGGLES (a party of 34-40, as encounters/desert.lua notes).
return {
  kind = "trainers",
  ns = "da1",
  list = {
    { id = "raider1", name = "raider1_name", model = "pkx_thief_m_a1", stage = "M2_cave_3F_1_bf", prize = 1500, lose = "whiteout",
      intro = "raider1_intro", after = "raider1_after", beaten = "raider1_beaten",
      mons = { { species = 27, level = 35 }, { species = 344, level = 35 } } },
    { id = "raider2", name = "raider2_name", model = "pkx_thief_f_a1", stage = "M2_cave_3F_1_bf", prize = 1500, lose = "whiteout",
      intro = "raider2_intro", after = "raider2_after", beaten = "raider2_beaten",
      mons = { { species = 24, level = 35 }, { species = 207, level = 36 } } },
    { id = "raider3", name = "raider3_name", model = "pkx_thief_m_a1", stage = "M2_cave_3F_1_bf", prize = 1600, lose = "whiteout",
      intro = "raider3_intro", after = "raider3_after", beaten = "raider3_beaten",
      mons = { { species = 28, level = 36 }, { species = 51, level = 36 }, { species = 332, level = 35 } } },
    { id = "raider4", name = "raider4_name", model = "pkx_thief_m_a1", stage = "M2_cave_3F_1_bf", prize = 1600, lose = "whiteout",
      intro = "raider4_intro", after = "raider4_after", beaten = "raider4_beaten",
      mons = { { species = 345, level = 37 }, { species = 28, level = 36 } } },
    { id = "varga", name = "varga_name", model = "pkx_hunter_f_a1", stage = "S1_out_bf", prize = 4200, lose = "whiteout",
      after = "varga_after", beaten = "varga_beaten",
      mons = { { species = 28, level = 38 }, { species = 345, level = 39 }, { species = 319, level = 39 }, { species = 333, level = 40 } } },
  },
}
