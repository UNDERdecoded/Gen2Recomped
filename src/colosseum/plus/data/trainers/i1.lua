-- COLOSSEUM+ LEGENDS round 8: the trainers of chapter I1 "Dust Trail" (the Phenac outskirts trail and DACE's camp; new
-- characters). Species by the disc's index (Gen 1-2 = their dex numbers; 228 Houndour, 332 Trapinch as plus/data/shadow/
-- roster.lua). Shadows: the roster's I1 rows, holder "Peon Dace" - sh01 HOUNDOUR and sh02 TRAPINCH, Lv 24. (ROAD's Wash
-- Depot on R2 fields the same two rows with DACE at its gate and ADMIN SKARN: one Shadow, two places - whichever battle
-- comes first; once snagged it is gone from the other (PlusShadow.injectRows), knocked out it is a Shadow again here.)
-- Levels: the roster's 24 and DEX's I1 band 20-26, against a Lv 26-30 party at the 992-1019 point (STORY r22's
-- d22l_s31 save: ESPEON 26 / UMBREON 27 / MAKUHITA 30 / BAYLEEF 30).
-- SQ10's DACE rematch is trainers/sq10.lua (a quest fights only its own trainers).
return {
  kind = "trainers",
  ns = "i1",
  list = {
    -- the trail: a Cipher peon in the wash, a dune hiker on the north flats
    { id = "peon1", name = "peon_name", model = "pkx_agent_m_a1", stage = "M1_out_bf", prize = 960, lose = "whiteout",
      intro = "peon1_intro", after = "peon1_after", beaten = "peon1_beaten",
      mons = { { species = 41, level = 23 }, { species = 109, level = 24 } } },
    { id = "hiker", name = "hiker_name", model = "pkx_thief_m_a1", stage = "M1_out_bf", prize = 1000, lose = "whiteout",
      intro = "hiker_intro", after = "hiker_after", beaten = "hiker_beaten",
      mons = { { species = 74, level = 24 }, { species = 27, level = 25 } } },
    -- the camp: DACE's lookout
    { id = "lookout", name = "peon_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 1000, lose = "whiteout",
      intro = "lookout_intro", after = "lookout_after", beaten = "lookout_beaten",
      mons = { { species = 23, level = 24 }, { species = 96, level = 25 } } },
    -- DACE: Shadow HOUNDOUR + Shadow TRAPINCH (the roster's I1 rows) and his KOFFING
    { id = "dace", name = "dace_name", model = "pkx_agent_m_a1", stage = "M1_out_bf", prize = 1600, lose = "whiteout",
      intro = "dace_intro", after = "dace_after",
      mons = { { species = 228, level = 24, shadow = "sh01" }, { species = 332, level = 24, shadow = "sh02" }, { species = 109, level = 25 } } },
  },
}
