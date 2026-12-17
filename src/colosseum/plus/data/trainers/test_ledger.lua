-- TEST TRAINER for COLOSSEUM+ foundation round 2 (placeholder, not story content).
-- Proves + trainers as real battles: party, levels and AI from + data; the
-- stage, the battle model and the AI profile are disc assets BY REFERENCE.
return {
  kind = "trainers",
  ns = "test_ledger",
  list = {
    {
      id = "corwin",
      name = "corwin_name",
      model = "pkx_traner_m_a1",   -- a disc trainer battle model, by name
      stage = "M1_out_bf",         -- the disc's Phenac battle stage, by name
      double = true,
      prize = 480,
      lose = "continue",           -- a test trainer: a loss heals and goes on
      intro = "corwin_intro",
      after = "corwin_after",
      beaten = "corwin_beaten",
      mons = {
        { species = 27, level = 7 },  -- moves: the species' own level-up moves (disc learnsets)
        { species = 21, level = 7 },
      },
      -- round 3: once beaten he fights again once a day, 3 levels stronger each time (at most 5)
      rematch = { daily = true, levels = 3, max = 5, prize = 600, intro = "corwin_rematch", after = "corwin_rematch_after" },
    },
    {
      -- round 3 TEST: a loss here is a real whiteout (money halved, healed, the restart place)
      id = "brask",
      name = "brask_name",
      model = "pkx_traner_m_a1",
      stage = "M1_out_bf",
      double = false,
      prize = 900,
      lose = "whiteout",
      intro = "brask_intro",
      after = "brask_after",
      beaten = "brask_beaten",
      mons = {
        { species = 27, level = 70 },
        { species = 21, level = 70 },
      },
    },
  },
}
