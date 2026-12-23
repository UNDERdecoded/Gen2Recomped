-- COLOSSEUM+ round 11: the trainers of GYM 6, the Windward Gym (FLYING). Original names, lines, teams, levels; battle
-- models, the stage and the species are the player's own disc data by reference (species by the disc's index).
-- Levels (16.2 / 16.16, user decision 2026-12-16: DIFFICULT, near the party's level where the gym opens): after badge 5: trainers 54-57, leader 57-59 (doubles);
-- chosen moves, held items (disc item ids: 141 Lum, 142 Sitrus, 179 BrightPowder, 183 Quick Claw, 200 Leftovers,
-- 210 Sharp Beak, 212 NeverMeltIce, 215 Charcoal, 216 Dragon Fang). Rematches as G7.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym6",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_sport_m_a1", stage = "M3_out_bf", prize = 3100, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 18, level = 54, moves = { 332, 98, 28, 18 } }, { species = 164, level = 55, moves = { 94, 95, 115, 101 } } } }, -- Pidgeot (Aerial Ace, Quick Attack, Sand-Attack, Whirlwind); Noctowl (Psychic, Hypnosis, Reflect, Night Shade)
    { id = "hand2", name = "hand2_name", model = "pkx_hunter_f_a1", stage = "M3_out_bf", prize = 3200, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 85, level = 55, moves = { 65, 161, 97, 31 } }, { species = 310, level = 56, moves = { 57, 17, 48, 54 }, item = 142 } } }, -- Dodrio (Drill Peck, Tri Attack, Agility, Fury Attack); Pelipper (Surf, Wing Attack, Supersonic, Mist; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_traner_m_a1", stage = "M3_out_bf", prize = 3300, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 22, level = 56, moves = { 65, 97, 31, 228 } }, { species = 178, level = 57, moves = { 94, 248, 109, 115 }, item = 183 } } }, -- Fearow (Drill Peck, Agility, Fury Attack, Pursuit); Xatu (Psychic, Future Sight, Confuse Ray, Reflect; Quick Claw)
    { id = "wren", name = "wren_name", model = "pkx_traner_f_a1", stage = "M3_out_bf", prize = 8000, lose = "whiteout", double = true,
      after = "wren_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 169, level = 70 }, { species = 18, level = 71 }, { species = 142, level = 71 }, { species = 149, level = 72 }, { species = 22, level = 73 }, { species = 227, level = 75 } }, { { species = 142, level = 70 }, { species = 149, level = 71 }, { species = 22, level = 71 }, { species = 164, level = 72 }, { species = 6, level = 73 }, { species = 227, level = 75 } }, { { species = 22, level = 70 }, { species = 164, level = 71 }, { species = 6, level = 71 }, { species = 169, level = 72 }, { species = 18, level = 73 }, { species = 227, level = 75 } } }, prize = 16000, intro = "wren_rematch", after = "wren_rematch_after" },
      mons = { { species = 227, level = 57, moves = { 211, 191, 92, 182 }, item = 200 }, { species = 169, level = 57, moves = { 332, 109, 188, 17 }, item = 210 }, { species = 359, level = 58, moves = { 349, 337, 89, 219 }, item = 142 }, { species = 18, level = 58, moves = { 332, 98, 211, 182 } }, { species = 142, level = 59, moves = { 332, 157, 89, 97 }, item = 179 } } }, -- Skarmory (Steel Wing, Spikes, Toxic, Protect; Leftovers); Crobat (Sharp Beak); Altaria (Dragon Dance, Dragon Claw, Earthquake, Safeguard; Sitrus); Aerodactyl (Rock Slide, Earthquake; BrightPowder) -- plus12 (user 2026-12-16): post-credits leaders field MORE POKeMON than gyms 1-4 (4): 5 now
  },
}
