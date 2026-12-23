-- COLOSSEUM+ LEGENDS round 19: SQ70's trainers in DRAGONSPINE RIFT (after E14, Lv 68-74). + Shadow DRAGONITE sh151. Battles on
-- the Realgam outskirt field floor (D1_out_bf, by reference). Species = internal rows (SHELGON 396, METANG 399, GARDEVOIR 394,
-- SALAMENCE 397, FLYGON 334, ALTARIA 359).
local AI = 8
return {
  kind = "trainers",
  ns = "sq70",
  list = {
    { id = "varo", name = "varo_name", model = "pkx_worker_m_a1", stage = "D1_out_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "varo_intro", after = "varo_after", beaten = "varo_beaten",
      mons = { { species = 396, level = 70 }, { species = 334, level = 71 }, { species = 76, level = 70 } } },   -- Shelgon, Flygon, Golem
    { id = "ilse", name = "ilse_name", model = "pkx_agent_f_a1", stage = "D1_out_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "ilse_intro", after = "ilse_after", beaten = "ilse_beaten",
      mons = { { species = 359, level = 71 }, { species = 399, level = 70 }, { species = 394, level = 71 } } },   -- Altaria, Metang, Gardevoir
    { id = "graff", name = "graff_name", model = "pkx_worker_m_a1", stage = "D1_out_bf", prize = 8000, lose = "whiteout", ai = AI,
      intro = "graff_intro", after = "graff_after", beaten = "graff_beaten",
      mons = { { species = 130, level = 72 }, { species = 142, level = 72 }, { species = 149, level = 73, shadow = "sh151" } } },  -- Gyarados, Aerodactyl, Dragonite
  },
}
