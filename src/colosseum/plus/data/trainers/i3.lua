-- COLOSSEUM+ LEGENDS round 7: the trainers of chapter I3 "Rustgate" (the RUSTGATE MINE off Pyrite; new characters).
-- Species by the disc's index (Gen 1-2 = their dex numbers; 339 Numel, 318 Baltoy as plus/data/shadow/roster.lua).
-- Shadows (the roster's I3 rows, holder "Gravel (Snagem mine boss)"): sh07 NUMEL, sh08 BALTOY with GRAVEL at the holding
-- cells; sh09 ONIX, handed over to BRASK, in the deep lab's double. Levels: the roster's 32-34 and DEX's Rustgate band
-- 30-34, against a Lv 30-35 party at the 1033 point (STORY's d25l_s121 save: ESPEON 32 / UMBREON 35 / MAKUHITA 30 /
-- BAYLEEF 30 / PLUSLE 13).
-- `courier`: the 3.7 RE-ISSUE holder (PlusShadow.reissue): `reissue = { slots, chapter, levels }` puts up to `slots` + Shadows
-- of EARLIER chapters that were knocked out instead of snagged in front of his own two (`levels` higher, once each); with
-- none owed he fields only his own.
return {
  kind = "trainers",
  ns = "i3",
  list = {
    -- the adit: GRAVEL's Snagem lookout
    { id = "lookout", name = "lookout_name", model = "pkx_snach_zako_a1", stage = "M2_out_bf", prize = 1400, lose = "whiteout",
      intro = "lookout_intro", after = "lookout_after", beaten = "lookout_beaten",
      mons = { { species = 41, level = 29 }, { species = 74, level = 30 } } },
    -- the haulage shaft: a Cipher peon by the points, a Snagem hand at the bottom station
    { id = "peon", name = "peon_name", model = "pkx_agent_m_a1", stage = "M2_out_bf", prize = 1300, lose = "whiteout",
      intro = "peon_intro", after = "peon_after", beaten = "peon_beaten",
      mons = { { species = 66, level = 30 }, { species = 109, level = 29 } } },
    { id = "hand", name = "hand_name", model = "pkx_snach_zako_a2", stage = "M2_out_bf", prize = 1500, lose = "whiteout",
      intro = "hand_intro", after = "hand_after", beaten = "hand_beaten",
      mons = { { species = 27, level = 29 }, { species = 75, level = 30 } } },
    -- the ore gallery: a Cipher digger
    { id = "digger", name = "digger_name", model = "pkx_agent_m_a2", stage = "M2_out_bf", prize = 1500, lose = "whiteout",
      intro = "digger_intro", after = "digger_after", beaten = "digger_beaten",
      mons = { { species = 104, level = 30 }, { species = 207, level = 31 } } },
    -- the holding cells: the 3.7 courier (re-issue slots first, then his own)
    { id = "courier", name = "courier_name", model = "pkx_agent_m_a2", stage = "M2_out_bf", prize = 1700, lose = "whiteout",
      intro = "courier_intro", after = "courier_after", beaten = "courier_beaten",
      reissue = { slots = 2, chapter = "I3", levels = 5 },
      mons = { { species = 42, level = 31 }, { species = 24, level = 30 } } },
    -- GRAVEL, the Snagem mine boss: Shadow NUMEL + Shadow BALTOY
    { id = "gravel", name = "gravel_name", model = "pkx_snach_zako_a3", stage = "M2_out_bf", prize = 3200, lose = "whiteout",
      intro = "gravel_intro", after = "gravel_after",
      mons = { { species = 339, level = 32, shadow = "sh07" }, { species = 318, level = 32, shadow = "sh08" }, { species = 75, level = 31 } } },
    -- BRASK, the Cipher cell boss, in the deep lab: a double, Shadow ONIX (GRAVEL's, handed over) first
    { id = "brask", name = "brask_name", model = "pkx_agent_m_a3", stage = "M2_out_bf", prize = 4200, lose = "whiteout", double = true,
      after = "brask_after",
      mons = { { species = 95, level = 34, shadow = "sh09" }, { species = 227, level = 32 }, { species = 228, level = 31 }, { species = 111, level = 31 } } },
  },
}
