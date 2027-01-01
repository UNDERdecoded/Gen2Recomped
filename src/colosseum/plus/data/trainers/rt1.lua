-- COLOSSEUM+ RT1 (2026-12-30): the trainers of ORRE RADIO on R8 THE TOWER ROAD (rooms/rt_f1 .. rt_f4). Levels as R8's own (roads2).
-- MAJOR STATIC's EXPLOUD is a Shadow POKeMON (shadow/roster.lua sh187): the voice he plays over the air.
return {
  kind = "trainers",
  ns = "rt1",
  list = {
    { id = "guard", name = "guard_name", model = "pkx_agent_m_a1", stage = "D1_labo_bf", prize = 1700, lose = "whiteout",
      intro = "guard_intro", after = "guard_after", beaten = "guard_beaten",
      mons = { { species = 228, level = 29 }, { species = 88, level = 29 }, { species = 24, level = 30 } } },
    { id = "roadie", name = "roadie_name", model = "pkx_akami_m_a1", stage = "D1_labo_bf", prize = 1700, lose = "whiteout",
      intro = "roadie_intro", after = "roadie_after", beaten = "roadie_beaten",
      mons = { { species = 371, level = 30 }, { species = 101, level = 30 } } },
    { id = "singer", name = "singer_name", model = "pkx_akami_f_a1", stage = "D1_labo_bf", prize = 1760, lose = "whiteout",
      intro = "singer_intro", after = "singer_after", beaten = "singer_beaten",
      mons = { { species = 39, level = 29 }, { species = 124, level = 30 }, { species = 113, level = 29 } } },
    { id = "tech1", name = "tech1_name", model = "pkx_worker_m_a1", stage = "D1_labo_bf", prize = 1760, lose = "whiteout",
      intro = "tech1_intro", after = "tech1_after", beaten = "tech1_beaten",
      mons = { { species = 82, level = 31 }, { species = 101, level = 30 } } },
    { id = "tech2", name = "tech2_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_bf", prize = 1760, lose = "whiteout",
      intro = "tech2_intro", after = "tech2_after", beaten = "tech2_beaten",
      mons = { { species = 125, level = 31 }, { species = 100, level = 30 }, { species = 137, level = 31 } } },
    { id = "peon", name = "peon_name", model = "pkx_agent_m_a1", stage = "D1_labo_bf", prize = 1800, lose = "whiteout",
      intro = "peon_intro", after = "peon_after", beaten = "peon_beaten",
      mons = { { species = 42, level = 31 }, { species = 229, level = 31 }, { species = 110, level = 31 } } },
    { id = "static", name = "static_name", model = "pkx_agent_m_a6", stage = "D1_labo_bf", prize = 4200, lose = "whiteout",
      after = "static_after", beaten = "static_beaten",
      mons = { { species = 82, level = 32 }, { species = 372, level = 34, shadow = "sh187" }, { species = 181, level = 33 } } },
  },
}
