-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46): the HIDDEN TRAINERS only a jumper meets - on R5's aqueduct pier and on the
-- STEPPED QUARRY's high terrace (original design data; the battle model, stage and species are the player's own disc data
-- by reference).
return {
  kind = "trainers",
  ns = "jump1",
  list = {
    {
      id = "r5_dasha",
      name = "jump1.r5_dasha_name",
      model = "pkx_sport_m_a1",
      prize = 1800,
      intro = "r5_dasha_intro",
      after = "r5_dasha_after",
      beaten = "r5_dasha_beaten",
      mons = { { species = 193, level = 33 }, { species = 190, level = 33 }, { species = 178, level = 35 } }, -- Yanma, Aipom, Xatu
    },
    {
      id = "quarry_cole",
      name = "jump1.quarry_cole_name",
      model = "pkx_hunter_f_a2",
      prize = 2200,
      intro = "quarry_cole_intro",
      after = "quarry_cole_after",
      beaten = "quarry_cole_beaten",
      mons = { { species = 75, level = 36 }, { species = 207, level = 36 }, { species = 185, level = 38 } }, -- Graveler, Gligar, Sudowoodo
    },
    -- jump2
    {
      id = "r8_pia",
      name = "jump1.r8_pia_name",
      model = "pkx_sport_m_a1",
      prize = 2400,
      intro = "r8_pia_intro",
      after = "r8_pia_after",
      beaten = "r8_pia_beaten",
      mons = { { species = 198, level = 40 }, { species = 164, level = 40 }, { species = 190, level = 42 } }, -- Murkrow, Noctowl, Aipom
    },
    {
      id = "e_rhea",
      name = "jump1.e_rhea_name",
      model = "pkx_hunter_f_a2",
      prize = 2800,
      intro = "e_rhea_intro",
      after = "e_rhea_after",
      beaten = "e_rhea_beaten",
      mons = { { species = 74, level = 44 }, { species = 227, level = 45 }, { species = 76, level = 47 } }, -- Geodude, Skarmory, Golem
    },
  },
}
