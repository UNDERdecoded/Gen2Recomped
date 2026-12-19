-- COLOSSEUM+ LIGHT round 2: the trainers of chapter I4 "The First Glow" (the RELIC HOLLOW under Agate; new characters).
-- Species by the disc's index (Gen 1-2 = their dex numbers). Levels: DEX's Relic Hollow band 32-36 (COLOSSEUM_PLUS.md
-- 10.4 / 10.5) against a Lv 31-44 party at the chapter's point (STORY r29's d29j save: UMBREON 44 / ESPEON 38 / BAYLEEF 34 /
-- MAKUHITA 31 / PLUSLE 15). Shadows: the + roster (10.6) has no I4 rows; the chapter's Shadow content is the 3.7 RE-ISSUE
-- (PlusShadow.reissueExpand): VANTE, the Cipher peon who followed the elders' news down, fields up to two + Shadows that were
-- knocked out instead of snagged in EARLIER chapters (I1-I3), 5 levels higher, once each, in front of his own pair.
return {
  kind = "trainers",
  ns = "i4",
  list = {
    -- the ROOT GALLERY: a ruin maniac sketching the carvings; Cipher's peon at the gallery's far end
    { id = "dolan", name = "dolan_name", model = "pkx_mania_a1", stage = "M3_out_bf", prize = 1600, lose = "whiteout",
      intro = "dolan_intro", after = "dolan_after", beaten = "dolan_beaten",
      mons = { { species = 42, level = 33 }, { species = 28, level = 33 } } },
    { id = "vante", name = "vante_name", model = "pkx_agent_m_a1", stage = "M3_out_bf", prize = 1800, lose = "whiteout",
      intro = "vante_intro", after = "vante_after", beaten = "vante_beaten",
      reissue = { slots = 2, chapter = "I4", levels = 5 },
      mons = { { species = 228, level = 33 }, { species = 198, level = 34 } } },
    -- the ECHO HALL: a scholar of the old letters; a relic hunter after the Circle
    { id = "mave", name = "mave_name", model = "pkx_sensei_a1", stage = "M3_out_bf", prize = 1800, lose = "whiteout",
      intro = "mave_intro", after = "mave_after", beaten = "mave_beaten",
      mons = { { species = 203, level = 35 }, { species = 64, level = 34 } } },
    { id = "renna", name = "renna_name", model = "pkx_hunter_f_a1", stage = "M3_out_bf", prize = 2000, lose = "whiteout",
      intro = "renna_intro", after = "renna_after", beaten = "renna_beaten",
      mons = { { species = 51, level = 34 }, { species = 38, level = 35 } } },
  },
}
