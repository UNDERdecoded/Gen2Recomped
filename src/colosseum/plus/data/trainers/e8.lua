-- COLOSSEUM+ LEGENDS round 14: the trainers of chapter E8 "Star Watch" (the MESA OBSERVATORY's grounds, the STAR TRAIL,
-- STARFALL BASIN, THE SCAR; COLOSSEUM_PLUS.md 3.5 E8, 10.4: R13 / starfall wild 58-65, post-game Shadows 60-66). VESK's
-- SIGNALS TEAM (the Cipher remnant's signals men - VESK of I7 / I8, now the remnant's signals chief). New characters.
-- Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn = the GBA internal order: CLAYDOL 319, LUNATONE 348,
-- SOLROCK 349). + Shadows appended to the roster (one per species): sh130 STARMIE (KADE), sh131 MR. MIME (DOV), sh132
-- CLEFAIRY (SOLENNE).
--   KADE     the grounds' signals hand (sight)
--   DOV      the STAR TRAIL's hand (sight)
--   GAUL     the basin's surveyor (sight; no Shadow)
--   SOLENNE  the team's LIEUTENANT at THE SCAR's survey rig - a 3.7 RE-ISSUE holder (+ Shadows Wes knocked out in EARLIER
--            chapters come back in front of her team once, 5 levels up, up to two)
local AI = 8
return {
  kind = "trainers",
  ns = "e8",
  list = {
    { id = "kade", name = "kade_name", model = "pkx_agent_m_a1", stage = "S1_out_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "kade_intro", after = "kade_after", beaten = "kade_beaten",
      mons = {
        { species = 121, level = 60, shadow = "sh130" },
        { species = 82, level = 58, moves = { 85, 86, 199, 129 }, item = 208 },   -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Swift; Magnet)
        { species = 178, level = 59, moves = { 94, 248, 109, 211 }, item = 142 },  -- Xatu (Psychic, Future Sight, Confuse Ray, Steel Wing; Sitrus)
      } },
    { id = "dov", name = "dov_name", model = "pkx_agent_m_a2", stage = "S1_out_bf", prize = 5500, lose = "whiteout", ai = AI,
      intro = "dov_intro", after = "dov_after", beaten = "dov_beaten",
      mons = {
        { species = 122, level = 60, shadow = "sh131" },
        { species = 42, level = 59, moves = { 109, 44, 17, 188 }, item = 183 },   -- Golbat (Confuse Ray, Bite, Wing Attack, Sludge Bomb; Quick Claw)
        { species = 319, level = 60, moves = { 89, 94, 153, 113 }, item = 200 },  -- Claydol (Earthquake, Psychic, Explosion, Light Screen; Leftovers)
      } },
    { id = "gaul", name = "gaul_name", model = "pkx_kenkyuin_a1", stage = "S1_out_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "gaul_intro", after = "gaul_after", beaten = "gaul_beaten",
      mons = {
        { species = 348, level = 60, moves = { 94, 58, 95, 113 }, item = 142 },   -- Lunatone (Psychic, Ice Beam, Hypnosis, Light Screen; Sitrus)
        { species = 349, level = 60, moves = { 157, 76, 89, 115 }, item = 200 },  -- Solrock (Rock Slide, SolarBeam, Earthquake, Reflect; Leftovers)
        { species = 101, level = 59, moves = { 85, 86, 153, 129 } },               -- Electrode (Thunderbolt, Thunder Wave, Explosion, Swift)
      } },
    -- LIEUTENANT SOLENNE at the survey rig over the pit (talk): + Shadow CLEFAIRY first
    { id = "solenne", name = "solenne_name", model = "pkx_agent_f_a1", stage = "S1_out_bf", prize = 8800, lose = "whiteout", ai = AI,
      after = "solenne_trainer_after",
      reissue = { slots = 2, chapter = "E8", levels = 5 },
      mons = {
        { species = 35, level = 61, shadow = "sh132" },
        { species = 319, level = 62, moves = { 89, 94, 157, 113 }, item = 200 },  -- Claydol (Earthquake, Psychic, Rock Slide, Light Screen; Leftovers)
        { species = 82, level = 61, moves = { 85, 86, 199, 192 }, item = 208 },   -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
        { species = 164, level = 62, moves = { 94, 95, 138, 185 }, item = 141 },  -- Noctowl (Psychic, Hypnosis, Dream Eater, Faint Attack; Lum)
      } },
  },
}
