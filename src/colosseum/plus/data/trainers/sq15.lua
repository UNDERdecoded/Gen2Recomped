-- COLOSSEUM+ LEGENDS round 23: SQ15 "Exhibition Night"'s trainers - the exhibition card in PHENAC STADIUM's side wing (chapter
-- I2, Lv 28-33; COLOSSEUM_PLUS.md 4). No Shadows: an exhibition. Battles on Phenac's floor (M1_out_bf). Species = the
-- disc's internal rows (Gen I / II rows = their dex numbers).
local AI = 8
return {
  kind = "trainers",
  ns = "sq15",
  list = {
    { id = "aldo", name = "aldo_name", model = "pkx_traner_m_a1", stage = "M1_out_bf", prize = 1200, lose = "whiteout", ai = AI,
      intro = "aldo_intro", after = "aldo_after", beaten = "aldo_beaten",
      mons = { { species = 162, level = 28 }, { species = 180, level = 29 } } },                       -- FURRET, FLAAFFY
    { id = "perrin", name = "perrin_name", model = "pkx_sport_m_a1", stage = "M1_out_bf", prize = 1300, lose = "whiteout", ai = AI,
      intro = "perrin_intro", after = "perrin_after", beaten = "perrin_beaten",
      mons = { { species = 67, level = 29 }, { species = 123, level = 30 } } },                         -- MACHOKE, SCYTHER
    { id = "solla", name = "solla_name", model = "pkx_traner_f_a1", stage = "M1_out_bf", prize = 1400, lose = "whiteout", ai = AI,
      intro = "solla_intro", after = "solla_after", beaten = "solla_beaten",
      mons = { { species = 184, level = 30 }, { species = 188, level = 30 }, { species = 203, level = 31 } } }, -- AZUMARILL, SKIPLOOM, GIRAFARIG
    { id = "liora", name = "liora_name", model = "pkx_ojo_a1", stage = "M1_out_bf", prize = 3200, lose = "whiteout", ai = AI,
      intro = "liora_intro", after = "liora_after", beaten = "liora_beaten",
      mons = { { species = 121, level = 32 }, { species = 59, level = 32 }, { species = 181, level = 33 } } }, -- STARMIE, ARCANINE, AMPHAROS
  },
}
