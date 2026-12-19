-- COLOSSEUM+ LEGENDS round 8: side quest SQ10 "Dace Again" (TRN, chapter I1): DACE back at the outskirts trail's foot once
-- the chapter is done, with ordinary POKeMON (a + Shadow never returns in its own chapter - PlusShadow's 3.7 re-issue
-- belongs to LATER holders). Species by the disc's index (109 Koffing, 27 Sandshrew, 23 Ekans).
return {
  kind = "trainers",
  ns = "sq10",
  list = {
    { id = "dace2", name = "dace_name", model = "pkx_agent_m_a1", stage = "M1_out_bf", prize = 2000, lose = "whiteout",
      intro = "dace2_intro", after = "dace2_after",
      mons = { { species = 109, level = 27 }, { species = 27, level = 27 }, { species = 23, level = 28 } } },
  },
}
