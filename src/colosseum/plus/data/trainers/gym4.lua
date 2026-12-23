-- COLOSSEUM+ round 9: the trainers of GYM 4, the Phenac Pump Hall (ELECTRIC). Original names, lines, teams, levels;
-- battle models, the stage and the species are the player's own disc data by reference. Rematches as G7.
-- Levels (round 9, user decision 2026-12-16: DIFFICULT, at the story party's level at the gate): the Under lab chain (1101) after VENUS (Lv 44-45), a party of about Lv 44-47 - so trainers 44-47,
-- leader 47-50 (doubles), with chosen moves and held items.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym4",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_kenkyuin_a1", stage = "M1_out_bf", prize = 2300, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 100, level = 44, moves = { 209, 120, 113, 49 } }, { species = 179, level = 45, moves = { 84, 86, 178, 113 } } } },          -- Voltorb (Spark, Selfdestruct, Light Screen, SonicBoom), Mareep (ThunderShock, Thunder Wave, Cotton Spore, Light Screen)
    { id = "hand2", name = "hand2_name", model = "pkx_sport_m_a1", stage = "M1_out_bf", prize = 2400, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 170, level = 45, moves = { 209, 55, 86, 109 } }, { species = 180, level = 46, moves = { 85, 86, 178, 113 }, item = 142 } } }, -- Chinchou (Spark, Water Gun, Thunder Wave, Confuse Ray), Flaaffy (Thunderbolt; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_traner_m_a1", stage = "M1_out_bf", prize = 2500, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 101, level = 46, moves = { 209, 120, 113, 129 } }, { species = 125, level = 47, moves = { 9, 129, 113, 103 }, item = 183 } } }, -- Electrode, Electabuzz (ThunderPunch, Swift, Light Screen, Screech; Quick Claw)
    { id = "ilka", name = "ilka_name", model = "pkx_akami_f_a1", stage = "M1_out_bf", prize = 4900, lose = "whiteout",
      after = "ilka_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 26, level = 70 }, { species = 135, level = 71 }, { species = 82, level = 71 }, { species = 125, level = 72 }, { species = 101, level = 73 }, { species = 181, level = 75 } }, { { species = 82, level = 70 }, { species = 125, level = 71 }, { species = 101, level = 71 }, { species = 171, level = 72 }, { species = 121, level = 73 }, { species = 181, level = 75 } }, { { species = 101, level = 70 }, { species = 171, level = 71 }, { species = 121, level = 71 }, { species = 26, level = 72 }, { species = 135, level = 73 }, { species = 181, level = 75 } } }, prize = 9800, intro = "ilka_rematch", after = "ilka_rematch_after" },
      mons = { { species = 101, level = 47, moves = { 85, 86, 113, 153 }, item = 208 }, { species = 171, level = 48, moves = { 57, 85, 109, 86 }, item = 200 }, { species = 135, level = 49, moves = { 85, 24, 42, 86 }, item = 142 }, { species = 181, level = 50, moves = { 85, 7, 113, 86 }, item = 208 } } }, -- Electrode (Light Screen, Explosion; Magnet), Lanturn (Surf hits both foes, Thunderbolt; Leftovers), Jolteon (Sitrus), Ampharos (Thunderbolt, Fire Punch; Magnet)
  },
}
