-- COLOSSEUM+ LEGENDS round 1: the trainers of LQ01 "Frostvein Hollow" (Cipher's WEATHER UNIT, new characters; 3.2).
-- Original names, lines and teams; battle models / stages / species are the player's own disc data by reference
-- (species by the disc's index: 346 Snorunt, 347 Glalie, 215 Sneasel, 220 Swinub, 221 Piloswine, 341 Spheal,
-- 87 Dewgong, 144 Articuno). Shadows: the + roster (plus/data/shadow/roster.lua): sh11 Snorunt, sh12 Articuno.
-- Levels: I5 (after Dakim; the real party at that point, STORY checkpoint d29j, is Lv 15-45 with two strong members: two
-- whiteouts in play at 37-38 -> the trainer POKeMON at 35-36, the dex band of the side trails); ARTICUNO Lv 44 as section 8.
-- HALVARD's phase rule (section 8): at half HP ARTICUNO's plant vents - HAIL for 5 turns (plus/legends/LegendPhase).
return {
  kind = "trainers",
  ns = "lq01",
  list = {
    { id = "scout", name = "scout_name", model = "pkx_agent_m_a1", stage = "D2_valley_1_bf", prize = 1600, lose = "whiteout",
      intro = "scout_intro", after = "scout_after", beaten = "scout_beaten",
      mons = { { species = 346, level = 40, shadow = "sh11" }, { species = 215, level = 36, moves = { 8, 98, 185, 43 } } } }, -- Shadow SNORUNT; Sneasel (Ice Punch, Quick Attack, Faint Attack, Leer)
    { id = "grunt", name = "grunt_name", model = "pkx_agent_m_a2", stage = "D2_valley_1_bf", prize = 1500, lose = "whiteout",
      intro = "grunt_intro", after = "grunt_after", beaten = "grunt_beaten",
      mons = { { species = 220, level = 36, moves = { 181, 54, 36, 31 } }, { species = 341, level = 37, moves = { 181, 62, 205, 34 } } } }, -- Swinub (Powder Snow, Mist, Take Down, Fury Attack); Spheal (Powder Snow, Aurora Beam, Rollout, Body Slam)
    { id = "halvard", name = "halvard_name", model = "pkx_agent_m_a6", stage = "D2_valley_1_bf", prize = 4400, lose = "whiteout", double = true,
      after = "halvard_after",
      phase = { { at = "hp", species = 144, below = 0.5, weather = "hail", line = "halvard_phase" } },
      mons = { { species = 144, level = 44, shadow = "sh12" },                                 -- Shadow ARTICUNO (SHADOW RUSH + level-up moves)
               { species = 347, level = 36, moves = { 58, 44, 196, 182 }, item = 212 },        -- Glalie (Ice Beam, Bite, Icy Wind, Protect; NeverMeltIce)
               { species = 221, level = 35, moves = { 181, 89, 54, 36 } },                     -- Piloswine (Powder Snow, Earthquake, Mist, Take Down)
               { species = 87, level = 36, moves = { 62, 57, 156, 29 } } } },                  -- Dewgong (Aurora Beam, Surf, Rest, Headbutt)
    -- the same team after ARTICUNO was snagged in a battle Wes then lost (no ARTICUNO; played 2026-12-16)
    { id = "halvard2", name = "halvard_name", model = "pkx_agent_m_a6", stage = "D2_valley_1_bf", prize = 4400, lose = "whiteout", double = true,
      after = "halvard_after",
      mons = { { species = 347, level = 36, moves = { 58, 44, 196, 182 }, item = 212 }, { species = 221, level = 35, moves = { 181, 89, 54, 36 } },
               { species = 87, level = 36, moves = { 62, 57, 156, 29 } } } },
    -- 3.7: the knocked-out ARTICUNO returns ONCE, about 5 levels higher, held by the plant technician
    { id = "tech", name = "tech_name", model = "pkx_kenkyuin_a1", stage = "D2_valley_1_bf", prize = 1800, lose = "whiteout", double = false,
      intro = "tech_intro", after = "tech_after", beaten = "tech_beaten",
      mons = { { species = 144, level = 49, shadow = "sh12" } } },
  },
}
