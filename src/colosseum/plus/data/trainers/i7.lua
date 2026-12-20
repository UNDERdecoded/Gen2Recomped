-- COLOSSEUM+ LEGENDS round 11: the trainers of chapter I7 "Freight Line" (the Ironhollow freight platform, its signal box,
-- the Under B4 siding, the freight cars; new characters). Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn =
-- the GBA internal order: 322 SABLEYE, 355 MAWILE). Levels: the plan's I7 band (10.4: ironhollow 38-44; trainers 35-40 after round 11's playtest - two whiteouts on the 1101 party at 37-42)
-- against the party after I6 (STORY r32 d32b_s02 + LEGENDS r10's play: UMBREON 47 / ESPEON 41 / MEGANIUM 35 / MAKUHITA 32
-- / SWABLU 30 / PLUSLE 15).
--   DREW   the platform's loader: Shadow SWALOT (sh74; roster r1: was GRIMER = I2's sh04)
--   TESS   the signal box's signalwoman: Shadow SABLEYE (sh75)
--   COLT   the yard hand in the engine shed (no Shadow)
--   PIKE   the guard in the first freight car (no Shadow)
--   VESK   the Cipher officer at the engine end: Shadow MAWILE (sh76) - and a 3.7 RE-ISSUE holder (the + Shadows Wes knocked
--          out in EARLIER chapters come back in front of his team once, 5 levels up, one slot); a single battle (spread moves)
return {
  kind = "trainers",
  ns = "i7",
  list = {
    { id = "drew", name = "drew_name", model = "pkx_agent_m_a1", stage = "M2_out_bf", prize = 1600, lose = "whiteout",
      intro = "drew_intro", after = "drew_after", beaten = "drew_beaten",
      mons = { { species = 368, level = 36, shadow = "sh74" }, { species = 109, level = 35 } } },
    { id = "tess", name = "tess_name", model = "pkx_agent_f_a1", stage = "M2_out_bf", prize = 1800, lose = "whiteout",
      intro = "tess_intro", after = "tess_after", beaten = "tess_beaten",
      mons = { { species = 322, level = 38, shadow = "sh75" }, { species = 81, level = 36 } } },
    { id = "colt", name = "colt_name", model = "pkx_worker_m_a1", stage = "M2_out_bf", prize = 1500, lose = "whiteout",
      intro = "colt_intro", after = "colt_after", beaten = "colt_beaten",
      mons = { { species = 75, level = 36 }, { species = 67, level = 36 } } },
    { id = "pike", name = "pike_name", model = "pkx_agent_m_a2", stage = "M2_out_bf", prize = 1600, lose = "whiteout",
      intro = "pike_intro", after = "pike_after", beaten = "pike_beaten",
      mons = { { species = 24, level = 36 }, { species = 20, level = 36 } } },
    { id = "vesk", name = "vesk_name", model = "pkx_agent_m_a4", stage = "M2_out_bf", prize = 4000, lose = "whiteout", double = false,
      after = "vesk_after",
      reissue = { slots = 1, chapter = "I7", levels = 5 },
      mons = { { species = 355, level = 40, shadow = "sh76" }, { species = 110, level = 38 }, { species = 82, level = 38 } } },
  },
}
