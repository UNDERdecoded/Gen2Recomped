-- COLOSSEUM+ LEGENDS round 10: the trainers of chapter I6 "Signal at the Mesa" (the WATCHTOWER RELAY STATION at the mesa's
-- foot; new characters). Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn = the GBA internal order).
-- Levels: the plan's I6 band (wild 30-44, trainers ~36-41) against the 1101-point party (STORY r32 d32b_s02: UMBREON 46 /
-- ESPEON 39 / MEGANIUM 35 / MAKUHITA 31 / PLUSLE 15).
--   HOLT   the yard's signals tech: Shadow MAREEP (sh64, the roster's holder)
--   ROWE   the hall's night operator (no Shadow)
--   VANCE  the mast tower's lineman (no Shadow)
--   SABLE  the signals officer on the roof: Shadow ELEKID (sh65) - and a 3.7 RE-ISSUE holder (the + Shadows Wes knocked
--          out in EARLIER chapters come back in front of his team once, 5 levels up, up to two)
return {
  kind = "trainers",
  ns = "i6",
  list = {
    { id = "holt", name = "holt_name", model = "pkx_agent_m_a3", stage = "S1_out_bf", prize = 1600, lose = "whiteout",
      intro = "holt_intro", after = "holt_after", beaten = "holt_beaten",
      mons = { { species = 179, level = 38, shadow = "sh64" }, { species = 81, level = 36 } } },
    { id = "rowe", name = "rowe_name", model = "pkx_kenkyuin_a1", stage = "S1_out_bf", prize = 1500, lose = "whiteout",
      intro = "rowe_intro", after = "rowe_after", beaten = "rowe_beaten",
      mons = { { species = 100, level = 37 }, { species = 82, level = 38 } } },
    { id = "vance", name = "vance_name", model = "pkx_worker_m_a1", stage = "S1_out_bf", prize = 1600, lose = "whiteout",
      intro = "vance_intro", after = "vance_after", beaten = "vance_beaten",
      mons = { { species = 75, level = 38 }, { species = 125, level = 38 } } },
    { id = "sable", name = "sable_name", model = "pkx_agent_m_a4", stage = "S1_out_bf", prize = 3600, lose = "whiteout", double = false, -- (a single battle: in the double two spread moves knocked his Shadow out in one turn, round 10 play)
      after = "sable_after",
      reissue = { slots = 2, chapter = "I6", levels = 5 },
      -- (round 10 play: an ELECTRODE beside the Shadow EXPLODED in the double and knocked SABLE's own Shadow ELEKID out before a
      -- snag ball could land - twice; a MAGNETON stands beside it now)
      mons = { { species = 239, level = 41, shadow = "sh65" }, { species = 82, level = 39 }, { species = 26, level = 40 } } },
  },
}
