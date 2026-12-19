-- COLOSSEUM+ LEGENDS round 9: the trainers of chapter I5 "Valley Echoes" (the old valley trail over Echo Ridge to the
-- Highmesa Overlook; new characters). Species by the disc's index (Gen 1-2 = their dex numbers). Levels: DEX's
-- mtb_trails band 34-40, against the Dakim-point party (STORY r29 d29j_s02: UMBREON 44 / ESPEON 38 / BAYLEEF 34 /
-- MAKUHITA 31 / PLUSLE 15).
-- THE THREE TRAIL BATTLES of the plan (3.4 I5): HIKER WALT at the ridge's foot, CLIMBER ODA past the cleft, and CIPHER
-- SURVEYOR KETT at the overlook - KETT is a 3.7 RE-ISSUE holder (plus/PlusShadow: the + Shadows knocked out in earlier
-- chapters and not yet re-issued come back in front of his team once, 5 levels up, up to two of them).
return {
  kind = "trainers",
  ns = "i5",
  list = {
    { id = "hiker", name = "hiker_name", model = "pkx_battleyama_a1", stage = "D2_valley_1_bf", prize = 1400, lose = "whiteout",
      intro = "hiker_intro", after = "hiker_after", beaten = "hiker_beaten",
      mons = { { species = 74, level = 34 }, { species = 75, level = 35 }, { species = 67, level = 35 } } },
    { id = "climber", name = "climber_name", model = "pkx_sport_m_a1", stage = "D2_valley_1_bf", prize = 1440, lose = "whiteout",
      intro = "climber_intro", after = "climber_after", beaten = "climber_beaten",
      mons = { { species = 57, level = 36 }, { species = 42, level = 35 } } },
    { id = "kett", name = "kett_name", model = "pkx_agent_m_a2", stage = "D2_valley_1_bf", prize = 2000, lose = "whiteout",
      intro = "kett_intro", after = "kett_after",
      reissue = { slots = 2, chapter = "I5", levels = 5 },
      mons = { { species = 110, level = 35 }, { species = 82, level = 36 } } }, -- (round 9 play: three of his own after two re-issued Shadows whited out the Dakim-point party)
  },
}
