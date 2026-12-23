-- COLOSSEUM+ LEGENDS round 19: SQ69's trainers in BLOOMVALE BASIN (E6 tier, Lv 58-64). + Shadow BELLOSSOM sh150. Battles on
-- Agate's field floor (M3_out_bf, by reference). Species = internal rows (BRELOOM 307, LUDICOLO 297, NINJASK 315).
local AI = 8
return {
  kind = "trainers",
  ns = "sq69",
  list = {
    { id = "brin", name = "brin_name", model = "pkx_worker_m_a1", stage = "M3_out_bf", prize = 4200, lose = "whiteout", ai = AI,
      intro = "brin_intro", after = "brin_after", beaten = "brin_beaten",
      mons = { { species = 307, level = 60 }, { species = 76, level = 60 } } },          -- Breloom, Golem
    { id = "ora", name = "ora_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 4200, lose = "whiteout", ai = AI,
      intro = "ora_intro", after = "ora_after", beaten = "ora_beaten",
      mons = { { species = 12, level = 60 }, { species = 189, level = 60 }, { species = 297, level = 61 } } },   -- Butterfree, Jumpluff, Ludicolo
    { id = "thessaly", name = "thessaly_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "thessaly_intro", after = "thessaly_after", beaten = "thessaly_beaten",
      mons = { { species = 182, level = 62, shadow = "sh150" }, { species = 71, level = 61 }, { species = 103, level = 61 } } },  -- Bellossom, Victreebel, Exeggutor
  },
}
