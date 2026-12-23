-- COLOSSEUM+ round 7: the trainers of GYM 1, the Pyrite Ore Hall (ROCK). Original design data: names,
-- lines, teams and levels (16.2; round 9, user decision 2026-12-16: DIFFICULT, at the story party's level at the gate - the Pyrite
-- Colosseum won (1033), a party of about Lv 29-33 - so trainers 29-31, leader 32-34 (doubles) with chosen moves and held items). Battle models, the stage and the
-- species are the player's own disc data by reference. Gym trainers rematch daily once all 8 badges
-- are held (G7).
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym1",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_gym_a_a1", stage = "M2_out_bf", prize = 1300, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 74, level = 29, moves = { 88, 222, 111, 205 } }, { species = 95, level = 30, moves = { 88, 91, 103, 231 } } } },          -- Geodude (Rock Throw, Magnitude, Defense Curl, Rollout), Onix (Rock Throw, Dig, Screech, Iron Tail)
    { id = "hand2", name = "hand2_name", model = "pkx_gym_b_a1", stage = "M2_out_bf", prize = 1400, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 75, level = 30, moves = { 350, 222, 120, 111 } }, { species = 185, level = 31, moves = { 88, 67, 185, 21 }, item = 142 } } }, -- Graveler (Rock Blast, Magnitude, Selfdestruct, Defense Curl), Sudowoodo (Rock Throw, Low Kick, Faint Attack, Slam; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_gym_c_a1", stage = "M2_out_bf", prize = 1450, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 111, level = 30, moves = { 350, 23, 36, 31 } }, { species = 138, level = 31, moves = { 55, 341, 44, 43 } }, { species = 140, level = 31, moves = { 71, 163, 317, 43 } } } }, -- Rhyhorn, Omanyte (Water Gun, Mud Shot), Kabuto (Absorb, Slash, Rock Tomb)
    { id = "brant", name = "brant_name", model = "pkx_worker_m_a1", stage = "M2_out_bf", prize = 3200, lose = "whiteout",
      after = "brant_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 141, level = 70 }, { species = 139, level = 71 }, { species = 248, level = 71 }, { species = 185, level = 72 }, { species = 142, level = 73 }, { species = 76, level = 75 } }, { { species = 248, level = 70 }, { species = 185, level = 71 }, { species = 142, level = 71 }, { species = 112, level = 72 }, { species = 213, level = 73 }, { species = 76, level = 75 } }, { { species = 142, level = 70 }, { species = 112, level = 71 }, { species = 213, level = 71 }, { species = 141, level = 72 }, { species = 139, level = 73 }, { species = 76, level = 75 } } }, prize = 7000, intro = "brant_rematch", after = "brant_rematch_after" },
      mons = { { species = 185, level = 32, moves = { 317, 185, 67, 182 }, item = 142 }, { species = 213, level = 32, moves = { 92, 227, 35, 156 }, item = 200 }, { species = 112, level = 33, moves = { 350, 23, 36, 182 }, item = 183 }, { species = 76, level = 34, moves = { 350, 89, 120, 182 }, item = 204 } } }, -- Sudowoodo (Rock Tomb slows, Sitrus), Shuckle (Toxic, Encore, Wrap, Rest; Leftovers), Rhydon (Quick Claw), Golem (Rock Blast, Earthquake + Protect partners, Selfdestruct; Hard Stone)
  },
}
