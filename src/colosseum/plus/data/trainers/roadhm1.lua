-- ROAD-HM round 1 (COLOSSEUM_PLUS.md 41): the HIDDEN TRAINERS of the roads' hidden areas (original design data; the battle
-- model, stage and species are the player's own disc data by reference).
return {
  kind = "trainers",
  ns = "roadhm1",
  list = {
    {
      id = "r3_holt",
      name = "roadhm1.r3_holt_name",
      model = "pkx_hunter_f_a2",
      prize = 1400,
      intro = "r3_holt_intro",
      after = "r3_holt_after",
      beaten = "r3_holt_beaten",
      mons = { { species = 218, level = 30 }, { species = 77, level = 31 }, { species = 219, level = 33 } }, -- Slugma, Ponyta, Magcargo
    },
    {
      id = "r8_roan",
      name = "roadhm1.r8_roan_name",
      model = "pkx_sport_m_a1",
      prize = 2600,
      intro = "r8_roan_intro",
      after = "r8_roan_after",
      beaten = "r8_roan_beaten",
      mons = { { species = 227, level = 42 }, { species = 232, level = 42 }, { species = 214, level = 44 } }, -- Skarmory, Donphan, Heracross
    },
  },
}
