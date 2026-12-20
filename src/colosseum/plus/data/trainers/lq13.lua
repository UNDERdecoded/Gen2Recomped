-- COLOSSEUM+ LEGENDS round 14: the trainers of LQ13 "The Wishing Night" (the MESA OBSERVATORY's GREAT DOME; COLOSSEUM_PLUS.md
-- 8 LQ13: "Vesk: Shadow Jirachi Lv 66 + Porygon2 / Magneton / Claydol / Lunatone"). VESK's SIGNALS TEAM inside the dome.
-- + Shadows: sh37 PORYGON2 (the plan's "Vesk's signals team" row - NOLL), sh133 HOOTHOOT (appended - LORN), sh38 JIRACHI
-- (VESK; the plan's row, normal heart, very large gauge). Every battle stands on the Cipher lab's interior floor
-- (D1_labo_B1_bf, by reference). Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS, 208 MAGNET.
local AI = 8
return {
  kind = "trainers",
  ns = "lq13",
  list = {
    { id = "noll", name = "noll_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "noll_intro", after = "noll_after", beaten = "noll_beaten",
      mons = {
        { species = 233, level = 62, shadow = "sh37" },
        { species = 101, level = 61, moves = { 85, 86, 153, 113 }, item = 208 },  -- Electrode (Thunderbolt, Thunder Wave, Explosion, Light Screen; Magnet)
        { species = 82, level = 61, moves = { 85, 199, 192, 129 }, item = 198 },   -- Magneton (Thunderbolt, Lock-On, Zap Cannon, Swift; Scope Lens)
      } },
    { id = "lorn", name = "lorn_name", model = "pkx_agent_m_a3", stage = "D1_labo_B1_bf", prize = 6300, lose = "whiteout", ai = AI,
      intro = "lorn_intro", after = "lorn_after", beaten = "lorn_beaten",
      mons = {
        { species = 163, level = 62, shadow = "sh133" },
        { species = 178, level = 62, moves = { 94, 248, 109, 211 }, item = 142 },  -- Xatu (Psychic, Future Sight, Confuse Ray, Steel Wing; Sitrus)
        { species = 348, level = 62, moves = { 94, 58, 95, 113 }, item = 200 },   -- Lunatone (Psychic, Ice Beam, Hypnosis, Light Screen; Leftovers)
      } },
    -- VESK on the eyepiece platform: Shadow JIRACHI Lv 66 + PORYGON2 / MAGNETON / CLAYDOL / LUNATONE (section 8).
    -- PHASE (plus/umbral/UmbralPhase): when JIRACHI falls to half, the STAR NET flares - his side +1 SP.DEF / SPEED.
    { id = "vesk", name = "vesk_name", model = "pkx_agent_m_a4", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "vesk_trainer_after",
      umbralPhase = {
        { at = "hp", species = 409, below = 0.5, line = "vesk_phase", boost = { spd = 1, spe = 1 } },
      },
      mons = {
        { species = 409, level = 66, shadow = "sh38" },
        { species = 233, level = 63, moves = { 161, 85, 58, 105 }, item = 141 },  -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Lum)
        { species = 82, level = 63, moves = { 85, 86, 199, 192 }, item = 208 },   -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
        { species = 319, level = 63, moves = { 89, 94, 157, 113 }, item = 200 },  -- Claydol (Earthquake, Psychic, Rock Slide, Light Screen; Leftovers)
        { species = 348, level = 64, moves = { 94, 58, 95, 248 }, item = 142 },   -- Lunatone (Psychic, Ice Beam, Hypnosis, Future Sight; Sitrus)
      } },
    -- the rematch after a snag followed by a lost battle (JIRACHI kept, as LQ01-LQ12)
    { id = "vesk2", name = "vesk_name", model = "pkx_agent_m_a4", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "vesk_trainer_after",
      mons = {
        { species = 233, level = 63, moves = { 161, 85, 58, 105 }, item = 141 },
        { species = 82, level = 63, moves = { 85, 86, 199, 192 }, item = 208 },
        { species = 319, level = 63, moves = { 89, 94, 157, 113 }, item = 200 },
        { species = 348, level = 64, moves = { 94, 58, 95, 248 }, item = 142 },
      } },
    -- 3.7: a knocked-out JIRACHI is drawn back into the STAR NET - its field fields it ONCE more, a little higher
    { id = "netguard", name = "netguard_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI,
      intro = "netguard_intro", after = "netguard_after", beaten = "netguard_beaten",
      mons = { { species = 409, level = 71, shadow = "sh38" } } },
  },
}
