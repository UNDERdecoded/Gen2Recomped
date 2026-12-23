-- COLOSSEUM+ round 9: the trainers of GYM 3, the Under Lamp Hall (GHOST). Original names, lines, teams, levels;
-- battle models, the stage and the species are the player's own disc data by reference. Rematches as G7.
-- Levels (round 9, user decision 2026-12-16: DIFFICULT, at the story party's level at the gate): the Under labo (1086), a party of about Lv 38-42 after Dakim (Lv 36-40) - so trainers 39-42,
-- leader 42-45 (doubles), with chosen moves and held items.
local REMATCH = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5 }
return {
  kind = "trainers",
  ns = "gym3",
  list = {
    { id = "hand1", name = "hand1_name", model = "pkx_thief_f_a1", stage = "M2_out_bf", prize = 1900, lose = "whiteout",
      intro = "hand1_intro", after = "hand1_beaten", beaten = "hand1_after", rematch = REMATCH,
      mons = { { species = 92, level = 39, moves = { 95, 101, 109, 138 } }, { species = 200, level = 40, moves = { 60, 109, 310, 180 } } } },           -- Gastly (Hypnosis, Night Shade, Confuse Ray, Dream Eater), Misdreavus (Psybeam, Confuse Ray, Astonish, Spite)
    { id = "hand2", name = "hand2_name", model = "pkx_mania_a1", stage = "M2_out_bf", prize = 2000, lose = "whiteout",
      intro = "hand2_intro", after = "hand2_beaten", beaten = "hand2_after", rematch = REMATCH,
      mons = { { species = 93, level = 41, moves = { 325, 95, 138, 109 } }, { species = 92, level = 40, moves = { 101, 109, 212, 174 } } } },            -- Haunter (Shadow Punch, Hypnosis, Dream Eater, Confuse Ray), Gastly (Night Shade, Confuse Ray, Mean Look, Curse)
    { id = "hand3", name = "hand3_name", model = "pkx_hunter_f_a2", stage = "M2_out_bf", prize = 2100, lose = "whiteout",
      intro = "hand3_intro", after = "hand3_beaten", beaten = "hand3_after", rematch = REMATCH,
      mons = { { species = 200, level = 41, moves = { 60, 109, 220, 310 }, item = 142 }, { species = 93, level = 42, moves = { 325, 101, 95, 138 } } } }, -- Misdreavus (Pain Split; Sitrus), Haunter
    { id = "odile", name = "odile_name", model = "pkx_ojo_a1", stage = "M2_out_bf", prize = 4400, lose = "whiteout",
      after = "odile_after",
      rematch = { when = { flag = "hm.badge_8" }, daily = true, levels = 4, max = 5, days = { { { species = 200, level = 70 }, { species = 93, level = 71 }, { species = 197, level = 71 }, { species = 229, level = 72 }, { species = 215, level = 73 }, { species = 94, level = 75 } }, { { species = 197, level = 70 }, { species = 229, level = 71 }, { species = 215, level = 71 }, { species = 169, level = 72 }, { species = 110, level = 73 }, { species = 94, level = 75 } }, { { species = 215, level = 70 }, { species = 169, level = 71 }, { species = 110, level = 71 }, { species = 200, level = 72 }, { species = 93, level = 73 }, { species = 94, level = 75 } } }, prize = 8800, intro = "odile_rematch", after = "odile_rematch_after" },
      mons = { { species = 200, level = 42, moves = { 60, 109, 220, 310 }, item = 141 }, { species = 93, level = 43, moves = { 325, 95, 138, 109 }, item = 179 }, { species = 200, level = 43, moves = { 247, 85, 220, 109 }, item = 142 }, { species = 94, level = 45, moves = { 247, 85, 95, 138 }, item = 213 } } }, -- Misdreavus (Lum), Haunter (BrightPowder), Misdreavus (Shadow Ball, Thunderbolt; Sitrus), Gengar (Shadow Ball, Thunderbolt, Hypnosis, Dream Eater; Spell Tag)
  },
}
