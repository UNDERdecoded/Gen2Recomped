-- COLOSSEUM+ round 11: the trainers of GYM 5, the Ember Station (FIRE). Original names, lines, teams, levels; battle
-- models, the stage and the species are the player's own disc data by reference (species by the disc's index).
-- Levels (16.2 / 16.16, user decision 2026-12-16: DIFFICULT, near the party's level where the gym opens): party at the credits about Lv 55-66: trainers 52-55, leader 55-57 (played: the post-game party is Lv 50-68; a 5-strong 57-60 team beat it) (doubles);
-- chosen moves, held items (disc item ids: 141 Lum, 142 Sitrus, 179 BrightPowder, 183 Quick Claw, 200 Leftovers,
-- 210 Sharp Beak, 212 NeverMeltIce, 215 Charcoal, 216 Dragon Fang). Rematches as G7.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym5",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_kenkyuin_a1", stage = "D2_out_bf", prize = 2900, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 219, level = 52, moves = { 53, 157, 133, 156 } }, { species = 78, level = 53, moves = { 53, 23, 97, 36 } } } }, -- Magcargo (Flamethrower, Rock Slide, Amnesia, Rest); Rapidash (Flamethrower, Stomp, Agility, Take Down)
    { id = "hand2", name = "hand2_name", model = "pkx_hunter_m_a1", stage = "D2_out_bf", prize = 3000, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 321, level = 53, moves = { 53, 108, 34, 334 } }, { species = 229, level = 54, moves = { 53, 242, 46, 108 }, item = 142 } } }, -- Torkoal (Flamethrower, Smokescreen, Body Slam, Iron Defense); Houndoom (Crunch, Roar; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_worker_m_a1", stage = "D2_out_bf", prize = 3100, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 340, level = 54, moves = { 53, 89, 157, 133 } }, { species = 126, level = 55, moves = { 7, 9, 109, 108 }, item = 183 } } }, -- Camerupt (Flamethrower, Earthquake, Rock Slide, Amnesia); Magmar (Fire Punch, ThunderPunch, Confuse Ray, Smokescreen; Quick Claw)
    { id = "tamar", name = "tamar_name", model = "pkx_ippan_f_a1", stage = "D2_out_bf", prize = 7400, lose = "whiteout", double = true,
      after = "tamar_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 6, level = 70 }, { species = 229, level = 71 }, { species = 219, level = 71 }, { species = 126, level = 72 }, { species = 78, level = 73 }, { species = 59, level = 75 } }, { { species = 219, level = 70 }, { species = 126, level = 71 }, { species = 78, level = 71 }, { species = 157, level = 72 }, { species = 38, level = 73 }, { species = 59, level = 75 } }, { { species = 78, level = 70 }, { species = 157, level = 71 }, { species = 38, level = 71 }, { species = 6, level = 72 }, { species = 229, level = 73 }, { species = 59, level = 75 } } }, prize = 14800, intro = "tamar_rematch", after = "tamar_rematch_after" },
      mons = { { species = 321, level = 55, moves = { 257, 34, 334, 182 }, item = 200 }, { species = 340, level = 55, moves = { 89, 53, 157, 182 }, item = 215 }, { species = 229, level = 56, moves = { 53, 242, 261, 46 }, item = 179 }, { species = 219, level = 56, moves = { 53, 157, 133, 182 } }, { species = 59, level = 57, moves = { 245, 53, 46, 44 }, item = 142 } } }, -- Torkoal (Heat Wave hits both foes, Protect; Leftovers); Camerupt (Earthquake, Protect; Charcoal); Houndoom (BrightPowder); Arcanine (ExtremeSpeed; Sitrus) -- plus12 (user 2026-12-16): post-credits leaders field MORE POKeMON than gyms 1-4 (4): 5 now
  },
}
