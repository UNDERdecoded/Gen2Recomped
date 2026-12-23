-- COLOSSEUM+ LEGENDS round 16: the era trainers of E10's GREEN AGE valley (COLOSSEUM_PLUS.md 3.6: "era battles against caretaker
-- trainers (original teams of era species)"). No Shadows (the past has none - the grieving VENUSAUR's darkness is a natural
-- closing). Levels: the plan's Green Age band (10.5: 50-58). Battles on Agate's field floor (M3_out_bf, by reference).
-- Hoenn indices: BRELOOM 307, LUDICOLO 297, MASQUERAIN 312.
-- legends17: the FOUNDING's era trainers (the ranch / the dig / PYRITE's first shaft; 10.3 "Founding": ranch and frontier
-- species; battles on Phenac's field floor M1_out_bf): HANK, LUPE, mine boss GAGE (the strongest, optional).
-- Species are the disc's INTERNAL rows (dex_plan `index`): CAMERUPT 340, CLAYDOL 319, LAIRON 383, AGGRON 384.
local AI = 8
-- legends20: the DAILY REMATCH (3.6 "Revisits": era encounters and rematches once per in-game day) - once E10 is done,
-- each era trainer fights again once a day (PlusBattle.trainerScript / rematchReady: rematch_day_<id>), 2 levels up each time (to Lv 100)
local REMATCH = { when = { flag = "e10.done" }, daily = true, levels = 2, intro = "era_rematch_intro", after = "era_rematch_after" }
return {
  kind = "trainers",
  ns = "e10",
  list = {
    { id = "tolan", name = "tolan_name", model = "pkx_worker_m_a1", stage = "M3_out_bf", prize = 4200, lose = "whiteout", ai = AI,
      intro = "tolan_intro", after = "tolan_after", beaten = "tolan_beaten", rematch = REMATCH,
      mons = {
        { species = 62, level = 56, moves = { 3, 61, 9, 34 } },      -- Poliwrath
        { species = 297, level = 56, moves = { 57, 202, 252, 240 } }, -- Ludicolo
        { species = 3, level = 57, moves = { 202, 79, 89, 73 } },     -- Venusaur (a young one of the valley)
      } },
    { id = "miri", name = "miri_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 4300, lose = "whiteout", ai = AI,
      intro = "miri_intro", after = "miri_after", beaten = "miri_beaten", rematch = REMATCH,
      mons = {
        { species = 123, level = 57, moves = { 17, 210, 98, 14 } },   -- Scyther
        { species = 312, level = 56, moves = { 16, 61, 78, 202 } },   -- Masquerain
        { species = 307, level = 57, moves = { 183, 202, 147, 73 } }, -- Breloom
      } },
    { id = "hank", name = "hank_name", model = "pkx_worker_m_a1", stage = "M1_out_bf", prize = 4400, lose = "whiteout", ai = AI,
      intro = "hank_intro", after = "hank_after", beaten = "hank_beaten", rematch = REMATCH,
      mons = {
        { species = 128, level = 56, moves = { 36, 89, 157, 99 } },   -- Tauros
        { species = 78, level = 56, moves = { 126, 23, 97, 24 } },    -- Rapidash
        { species = 241, level = 57, moves = { 34, 89, 208, 215 } },  -- Miltank
      } },
    { id = "lupe", name = "lupe_name", model = "pkx_agent_f_a1", stage = "M1_out_bf", prize = 4400, lose = "whiteout", ai = AI,
      intro = "lupe_intro", after = "lupe_after", beaten = "lupe_beaten", rematch = REMATCH,
      mons = {
        { species = 28, level = 56, moves = { 163, 89, 157, 154 } },  -- Sandslash
        { species = 319, level = 57, moves = { 89, 94, 248, 317 } },  -- Claydol (internal 319)
        { species = 340, level = 56, moves = { 53, 89, 157, 133 } },  -- Camerupt (internal 340)
      } },
    { id = "gage", name = "gage_name", model = "pkx_worker_m_a1", stage = "M1_out_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "gage_intro", after = "gage_after", beaten = "gage_beaten", rematch = REMATCH,
      mons = {
        { species = 95, level = 57, moves = { 157, 89, 231, 20 } },   -- Onix
        { species = 383, level = 57, moves = { 232, 29, 157, 89 } },  -- Lairon (internal 383)
        { species = 76, level = 58, moves = { 89, 157, 70, 317 } },   -- Golem
        { species = 384, level = 60, moves = { 232, 89, 157, 38 } },  -- Aggron (internal 384)
      } },
  },
}
