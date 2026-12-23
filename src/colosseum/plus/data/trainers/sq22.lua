-- COLOSSEUM+ LEGENDS round 26: SQ22 "Alley Rumble"'s trainers - THE RUMBLE, the back-alley gang in PYRITE's BACK ALLEYS (chapter
-- I3, Lv 30-34; COLOSSEUM_PLUS.md 4). No Shadows: street toughs. Battles on Pyrite's floor (M2_out_bf). Species = the disc's
-- internal rows (Gen I / II rows = their dex numbers).
local AI = 8
return {
  kind = "trainers",
  ns = "sq22",
  list = {
    { id = "crash", name = "crash_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 1200, lose = "whiteout", ai = AI,
      intro = "crash_intro", after = "crash_after", beaten = "crash_beaten",
      mons = { { species = 66, level = 30 }, { species = 56, level = 30 } } },                          -- MACHOP, MANKEY
    { id = "vix", name = "vix_name", model = "pkx_hunter_f_a2", stage = "M2_out_bf", prize = 1260, lose = "whiteout", ai = AI,
      intro = "vix_intro", after = "vix_after", beaten = "vix_beaten",
      mons = { { species = 57, level = 31 }, { species = 215, level = 31 } } },                         -- PRIMEAPE, SNEASEL
    { id = "brick", name = "brick_name", model = "pkx_worker_m_a1", stage = "M2_out_bf", prize = 1260, lose = "whiteout", ai = AI,
      intro = "brick_intro", after = "brick_after", beaten = "brick_beaten",
      mons = { { species = 75, level = 31 }, { species = 237, level = 32 } } },                         -- GRAVELER, HITMONTOP
    { id = "lugg", name = "lugg_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 1320, lose = "whiteout", ai = AI,
      intro = "lugg_intro", after = "lugg_after", beaten = "lugg_beaten",
      mons = { { species = 67, level = 32 }, { species = 217, level = 32 } } },                         -- MACHOKE, URSARING
    { id = "kade", name = "kade_name", model = "pkx_sport_m_a1", stage = "M2_out_bf", prize = 3400, lose = "whiteout", ai = AI,
      intro = "kade_intro", after = "kade_after", beaten = "kade_beaten",
      mons = { { species = 107, level = 33 }, { species = 106, level = 33 }, { species = 214, level = 34 } } }, -- HITMONCHAN, HITMONLEE, HERACROSS
  },
}
