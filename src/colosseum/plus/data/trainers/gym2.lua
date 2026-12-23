-- COLOSSEUM+ round 9: the trainers of GYM 2, the Stand Rail Yard (STEEL). Original design data: names,
-- lines, teams and levels (16.2, D-G1; round 9 playtest on the Mt. Battle story checkpoint - a party of Lv 30-40 - set them under the plan: trainers 28-31, leader ace 34 - the checkpoint party has one Lv 40 and four Lv 14-35). Battle models, the stage and the
-- species are the player's own disc data by reference. Rematches daily once all 8 badges are held (G7).
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym2",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_gym_a_a2", stage = "S1_out_bf", prize = 1650, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 81, level = 28 }, { species = 204, level = 29 } } },          -- Magnemite, Pineco
    { id = "hand2", name = "hand2_name", model = "pkx_gym_a_a3", stage = "S1_out_bf", prize = 1750, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 205, level = 30 }, { species = 81, level = 29 } } },          -- Forretress, Magnemite
    { id = "hand3", name = "hand3_name", model = "pkx_gym_a_a4", stage = "S1_out_bf", prize = 1800, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 81, level = 30 }, { species = 82, level = 31 } } },          -- Magnemite, Magneton (round 9 playtest)
    { id = "hollis", name = "hollis_name", model = "pkx_grandpa_a2", stage = "S1_out_bf", prize = 3900, lose = "whiteout",
      after = "hollis_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 227, level = 70 }, { species = 82, level = 71 }, { species = 205, level = 71 }, { species = 212, level = 72 }, { species = 95, level = 73 }, { species = 208, level = 75 } }, { { species = 205, level = 70 }, { species = 212, level = 71 }, { species = 95, level = 71 }, { species = 248, level = 72 }, { species = 76, level = 73 }, { species = 208, level = 75 } }, { { species = 95, level = 70 }, { species = 248, level = 71 }, { species = 76, level = 71 }, { species = 227, level = 72 }, { species = 82, level = 73 }, { species = 208, level = 75 } } }, prize = 7800, intro = "hollis_rematch", after = "hollis_rematch_after" },
      mons = { { species = 82, level = 31 }, { species = 205, level = 31 }, { species = 227, level = 32 }, { species = 208, level = 34 } } }, -- Magneton, Forretress, Skarmory, Steelix
  },
}
