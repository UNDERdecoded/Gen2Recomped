-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the salt cutters and the diver of the SALTGLARE DEEP's caves (rooms/da_salt1, da_salt2).
-- Levels: three badges and the DUST GOGGLES (a party of 34-40, as encounters/desert.lua notes).
return {
  kind = "trainers",
  ns = "da2",
  list = {
    { id = "cutter1", name = "cutter1_name", model = "pkx_agent_m_a1", stage = "M2_cave_3F_1_bf", prize = 1700, lose = "whiteout",
      intro = "cutter1_intro", after = "cutter1_after", beaten = "cutter1_beaten",
      mons = { { species = 75, level = 37 }, { species = 383, level = 37 } } },
    { id = "cutter2", name = "cutter2_name", model = "pkx_worker_m_a1", stage = "M2_cave_3F_1_bf", prize = 1700, lose = "whiteout",
      intro = "cutter2_intro", after = "cutter2_after", beaten = "cutter2_beaten",
      mons = { { species = 95, level = 37 }, { species = 67, level = 37 }, { species = 320, level = 36 } } },
    { id = "diver", name = "diver_name", model = "pkx_sport_f_a1", stage = "M2_cave_3F_1_bf", prize = 1900, lose = "whiteout",
      intro = "diver_intro", after = "diver_after", beaten = "diver_beaten",
      mons = { { species = 121, level = 38 }, { species = 91, level = 38 }, { species = 119, level = 38 } } },
  },
}
