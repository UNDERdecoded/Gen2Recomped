-- COLOSSEUM+ LEGENDS round 13: the trainers of chapter I8 "Eve of the Tower" (the old ore line under Rustgate and its
-- railhead vault; new characters but VESK, I7's officer). Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn =
-- the GBA internal order: 338 MANECTRIC). Levels: the plan's I8 band (10.4: 40-50; trainers 40-44 after round 13's playtest - a wipe at VESK 47) against the party at
-- Realgam's opening (STORY r40 d40j: the lab chain done, 1117 set).
--   GRUSK  the line's loader: Shadow MANECTRIC (sh110)
--   NIBB   the lamp man at the collapsed stretch (no Shadow)
--   VESK   the Cipher officer at the railhead: Shadow MACHAMP (sh111) - and a 3.7 RE-ISSUE holder (the + Shadows Wes
--          knocked out in EARLIER chapters come back in front of his team once, 5 levels up, one slot); a single battle
-- One Shadow per species (COLOSSEUM_PLUS.md 3.7): MANECTRIC and MACHAMP are not a Shadow anywhere else (roster /
-- legendaries / starters grepped, the disc's 48 checked in the kit's cache).
return {
  kind = "trainers",
  ns = "i8",
  list = {
    { id = "grusk", name = "grusk_name", model = "pkx_worker_m_a1", stage = "M2_out_bf", prize = 2200, lose = "whiteout",
      intro = "grusk_intro", after = "grusk_after", beaten = "grusk_beaten",
      mons = { { species = 338, level = 42, shadow = "sh110" }, { species = 75, level = 40 } } },
    { id = "nibb", name = "nibb_name", model = "pkx_agent_m_a1", stage = "M2_out_bf", prize = 2000, lose = "whiteout",
      intro = "nibb_intro", after = "nibb_after", beaten = "nibb_beaten",
      mons = { { species = 93, level = 40 }, { species = 42, level = 40 } } },
    { id = "vesk", name = "vesk_name", model = "pkx_agent_m_a4", stage = "M2_out_bf", prize = 5000, lose = "whiteout", double = false,
      after = "vesk_after",
      reissue = { slots = 1, chapter = "I8", levels = 5 },
      mons = { { species = 68, level = 44, shadow = "sh111" }, { species = 82, level = 42 }, { species = 110, level = 42 } } },
  },
}
