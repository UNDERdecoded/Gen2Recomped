-- COLOSSEUM+ LEGENDS round 5: the trainer of the KEY QUEST "The Lineworkers' Key" (LQ02's area key; a WEATHER UNIT signal
-- runner, new character). Species by the disc's index (81 Magnemite, 125 Electabuzz); model / stage by reference. Levels:
-- the 1101 point (the real party at STORY d32b is Lv 15-46).
return {
  kind = "trainers",
  ns = "lq02k",
  list = {
    { id = "runner", name = "runner_name", model = "pkx_agent_m_a3", stage = "S1_out_bf", prize = 1500, lose = "whiteout",
      intro = "runner_intro", after = "runner_after", beaten = "runner_beaten",
      mons = { { species = 81, level = 34 }, { species = 125, level = 35 } } },
  },
}
