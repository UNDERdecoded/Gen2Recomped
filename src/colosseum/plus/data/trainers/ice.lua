-- COLOSSEUM+ NORTHERN ICE REGION, round 1: the trainers of THE NORTHREACH (all new characters; the disc's trainer battle
-- models by reference). Original design data; species = the disc's species index. Post-credits band (50-56).
return {
  kind = "trainers",
  ns = "ice",
  list = {
    { id = "skier_rolf", name = "ice.skier_rolf_name", model = "pkx_sport_m_a1", stage = "D2_cloud_1_bf", prize = 5200, lose = "whiteout",
      mons = { { species = 215, level = 50 }, { species = 225, level = 51 }, { species = 221, level = 52 } } },   -- Sneasel, Delibird, Piloswine
    { id = "climber_maud", name = "ice.climber_maud_name", model = "pkx_hunter_f_a2", stage = "D2_cloud_1_bf", prize = 5400, lose = "whiteout",
      mons = { { species = 383, level = 51 }, { species = 227, level = 52 }, { species = 347, level = 52 } } },  -- Lairon, Skarmory, Glalie
    { id = "ranger_tove", name = "ice.ranger_tove_name", model = "pkx_hunter_f_a2", stage = "D2_cloud_1_bf", prize = 5300, lose = "whiteout",
      mons = { { species = 87, level = 52 }, { species = 342, level = 52 }, { species = 131, level = 53 } } },   -- Dewgong, Sealeo, Lapras
    { id = "skier_ilse", name = "ice.skier_ilse_name", model = "pkx_traner_f_a1", stage = "D2_cloud_1_bf", prize = 5600, lose = "whiteout",
      mons = { { species = 124, level = 52 }, { species = 91, level = 53 }, { species = 347, level = 53 } } },    -- Jynx, Cloyster, Glalie
    -- the main quest's saboteur (a Cipher remnant peon of the old WEATHER UNIT)
    { id = "peon", name = "ice.peon_name", model = "pkx_agent_m_a1", stage = "D2_valley_1_bf", prize = 6000, lose = "continue",
      mons = { { species = 110, level = 52 }, { species = 215, level = 53 }, { species = 221, level = 54 } } },  -- Weezing, Sneasel, Piloswine
  },
}
