-- COLOSSEUM+ round 11: the trainers of GYM 7, the Saltwind Ice House (ICE). Original names, lines, teams, levels; battle
-- models, the stage and the species are the player's own disc data by reference (species by the disc's index).
-- Levels (16.2 / 16.16, user decision 2026-12-16: DIFFICULT, near the party's level where the gym opens): after badge 6: trainers 56-59, leader 59-61 (doubles);
-- chosen moves, held items (disc item ids: 141 Lum, 142 Sitrus, 179 BrightPowder, 183 Quick Claw, 200 Leftovers,
-- 210 Sharp Beak, 212 NeverMeltIce, 215 Charcoal, 216 Dragon Fang). Rematches as G7.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym7",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_niku_m_a1", stage = "M1_out_bf", prize = 3300, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 342, level = 56, moves = { 58, 57, 34, 301 } }, { species = 225, level = 57, moves = { 58, 59, 332, 92 } } } }, -- Sealeo (Ice Beam, Surf, Body Slam, Ice Ball); Delibird (Ice Beam, Blizzard, Aerial Ace, Toxic)
    { id = "hand2", name = "hand2_name", model = "pkx_niku_f_a1", stage = "M1_out_bf", prize = 3400, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 221, level = 57, moves = { 89, 58, 54, 133 } }, { species = 215, level = 58, moves = { 8, 185, 43, 98 }, item = 142 } } }, -- Piloswine (Earthquake, Ice Beam, Mist, Amnesia); Sneasel (Ice Punch, Faint Attack; Sitrus)
    { id = "hand3", name = "hand3_name", model = "pkx_ojisan_a1", stage = "M1_out_bf", prize = 3500, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 91, level = 58, moves = { 58, 191, 128, 48 } }, { species = 124, level = 59, moves = { 8, 142, 94, 195 }, item = 183 } } }, -- Cloyster (Ice Beam, Spikes, Clamp, Supersonic); Jynx (Ice Punch, Lovely Kiss, Psychic, Perish Song; Quick Claw)
    { id = "maren", name = "maren_name", model = "pkx_obo_a1", stage = "M1_out_bf", prize = 8600, lose = "whiteout", double = true,
      after = "maren_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 124, level = 70 }, { species = 87, level = 71 }, { species = 91, level = 71 }, { species = 221, level = 72 }, { species = 215, level = 73 }, { species = 131, level = 75 } }, { { species = 91, level = 70 }, { species = 221, level = 71 }, { species = 215, level = 71 }, { species = 130, level = 72 }, { species = 73, level = 73 }, { species = 131, level = 75 } }, { { species = 215, level = 70 }, { species = 130, level = 71 }, { species = 73, level = 71 }, { species = 124, level = 72 }, { species = 87, level = 73 }, { species = 131, level = 75 } } }, prize = 17200, intro = "maren_rematch", after = "maren_rematch_after" },
      mons = { { species = 347, level = 59, moves = { 58, 242, 89, 182 }, item = 200 }, { species = 131, level = 59, moves = { 57, 58, 94, 195 }, item = 212 }, { species = 124, level = 60, moves = { 142, 58, 94, 248 }, item = 179 }, { species = 87, level = 60, moves = { 57, 58, 156, 182 } }, { species = 91, level = 61, moves = { 58, 191, 57, 153 } }, { species = 343, level = 61, moves = { 58, 57, 89, 182 }, item = 142 } } }, -- Glalie (Crunch, Earthquake, Protect; Leftovers); Lapras (Surf hits both foes, Perish Song; NeverMeltIce); Jynx (Lovely Kiss; BrightPowder); Walrein (Ice Beam, Surf, Earthquake, Protect; Sitrus) -- plus12 (user 2026-12-16): post-credits leaders field MORE POKeMON than gyms 1-4 (4): 6 now
  },
}
