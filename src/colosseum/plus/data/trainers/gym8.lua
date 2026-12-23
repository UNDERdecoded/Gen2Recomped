-- COLOSSEUM+ round 11: the trainers of GYM 8, the Highmesa Wind Arena (DRAGON). Original names, lines, teams, levels; battle
-- models, the stage and the species are the player's own disc data by reference (species by the disc's index).
-- Levels (16.2 / 16.16, user decision 2026-12-16: DIFFICULT, near the party's level where the gym opens): after badge 7: trainers 59-62, leader 62-65 (doubles);
-- chosen moves, held items (disc item ids: 141 Lum, 142 Sitrus, 179 BrightPowder, 183 Quick Claw, 200 Leftovers,
-- 210 Sharp Beak, 212 NeverMeltIce, 215 Charcoal, 216 Dragon Fang). Rematches as G7.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym8",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_hunter_m_a2", stage = "D4_dome_2_bf", prize = 3500, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 148, level = 59, moves = { 239, 86, 58, 97 } }, { species = 333, level = 60, moves = { 225, 89, 157, 28 } } } }, -- Dragonair (Twister, Thunder Wave, Ice Beam, Agility); Vibrava (DragonBreath, Earthquake, Rock Slide, Sand-Attack)
    { id = "hand2", name = "hand2_name", model = "pkx_hunter_f_a2", stage = "D4_dome_2_bf", prize = 3600, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 396, level = 60, moves = { 225, 29, 182, 184 } }, { species = 359, level = 61, moves = { 225, 349, 89, 219 }, item = 142 } } }, -- Shelgon (DragonBreath, Headbutt, Protect, Scary Face); Altaria (DragonBreath, Dragon Dance, Earthquake, Safeguard; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_rider_m_a2", stage = "D4_dome_2_bf", prize = 3700, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 230, level = 61, moves = { 57, 225, 97, 56 } }, { species = 334, level = 62, moves = { 225, 89, 157, 53 }, item = 142 } } }, -- Kingdra (Surf, DragonBreath, Agility, Hydro Pump); Flygon (DragonBreath, Earthquake, Rock Slide, Flamethrower; Sitrus)
    { id = "hand4", name = "hand4_name", model = "pkx_mania_a1", stage = "D4_dome_2_bf", prize = 3700, lose = "whiteout",
      intro = "hand4_intro", after = "hand4_beaten", beaten = "hand4_after", rematch = REMATCH,
      mons = { { species = 148, level = 61, moves = { 239, 58, 85, 86 } }, { species = 359, level = 62, moves = { 225, 337, 89, 219 }, item = 183 } } }, -- Dragonair (Twister, Ice Beam, Thunderbolt, Thunder Wave); Altaria (Dragon Claw; Quick Claw)
    { id = "sayre", name = "sayre_name", model = "pkx_jiji_a_a1", stage = "D4_dome_2_bf", prize = 9400, lose = "whiteout", double = true,
      after = "sayre_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 230, level = 70 }, { species = 130, level = 71 }, { species = 148, level = 71 }, { species = 6, level = 72 }, { species = 142, level = 73 }, { species = 149, level = 75 } }, { { species = 148, level = 70 }, { species = 6, level = 71 }, { species = 142, level = 71 }, { species = 248, level = 72 }, { species = 131, level = 73 }, { species = 149, level = 75 } }, { { species = 142, level = 70 }, { species = 248, level = 71 }, { species = 131, level = 71 }, { species = 230, level = 72 }, { species = 130, level = 73 }, { species = 149, level = 75 } } }, prize = 18800, intro = "sayre_rematch", after = "sayre_rematch_after" },
      mons = { { species = 334, level = 63, moves = { 89, 337, 53, 157 }, item = 216 }, { species = 359, level = 63, moves = { 349, 337, 89, 219 }, item = 200 }, { species = 149, level = 64, moves = { 337, 89, 85, 63 }, item = 142 }, { species = 230, level = 64, moves = { 57, 225, 58, 182 } }, { species = 130, level = 64, moves = { 349, 89, 63, 182 } }, { species = 397, level = 65, moves = { 337, 53, 89, 332 }, item = 179 } } }, -- Flygon (Earthquake, Dragon Claw; Dragon Fang); Altaria (Leftovers); Dragonite (Dragon Claw, Earthquake, Thunderbolt, Hyper Beam; Sitrus); Salamence (Dragon Claw, Flamethrower, Earthquake, Aerial Ace; BrightPowder) -- plus12 (user 2026-12-16): post-credits leaders field MORE POKeMON than gyms 1-4 (4): 6 now
  },
}
