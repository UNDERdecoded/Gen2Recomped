-- COLOSSEUM+ RAYQUAZA round 5: the trainers of chapter E13 "The Collector" / LQ17 "The Collector's Prize" (COLOSSEUM_PLUS.md
-- 3.5 E13, 8 LQ17, 31.14) - the Collector's crawler crew (new characters), BRASK and VESK one last time, the VAULT KEEPERS
-- (the Collector's own trainers: no Shadows, section 8 LQ17), THE COLLECTOR. Post-game E13 levels (10.4: E13 66-74), the
-- disc's trainer AI by reference (ai = 8), battle floors by reference.
-- cpcred1 (user 2026-12-26: Mew / Mewtwo rescued BEFORE the credits): E13 now runs in Mt. Battle's window (after HM02 +
-- badge 2), so every level moved to that band: 65->34, 66->35, 67->36, 69->37, 70->38, 71->39 (marked --[[cpcred1]]).
-- + Shadows (10.6, appended after the last row): sh141 ELECTABUZZ (NIX), sh142 KINGLER (ROOK), sh143 SLAKING (BRASK), sh144
-- AMPHAROS (VESK); the Collector's SHADOW MEW is the plan's sh45 (LQ17).
-- Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn: SALAMENCE 397, METAGROSS 400, GARDEVOIR 394).
-- Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 183 QUICK CLAW, 186 CHOICE BAND, 200 LEFTOVERS, 208 MAGNET, 213 HARD STONE,
-- 216 BLACKGLASSES.
local AI = 8
local DESERT = "D2_valley_1_bf"
local LAB = "D1_labo_B1_bf"
return {
  kind = "trainers",
  ns = "e13",
  list = {
    { id = "nix", name = "nix_name", model = "pkx_hunter_m_a1", stage = DESERT, prize = 7000, lose = "whiteout", ai = AI,
      intro = "nix_intro", after = "nix_after", beaten = "nix_beaten",
      mons = {
        { species = 125, level = 35 --[[cpcred1]], shadow = "sh141" },
        { species = 28, level = 34 --[[cpcred1]], moves = { 89, 163, 157, 201 }, item = 183 },   -- Sandslash (Earthquake, Slash, Rock Slide, Sandstorm; Quick Claw)
        { species = 22, level = 34 --[[cpcred1]], moves = { 65, 98, 97, 228 }, item = 141 },     -- Fearow (Drill Peck, Quick Attack, Agility, Pursuit; Lum)
      } },
    { id = "rook", name = "rook_name", model = "pkx_worker_m_a1", stage = LAB, prize = 7200, lose = "whiteout", ai = AI,
      intro = "rook_intro", after = "rook_after", beaten = "rook_beaten",
      mons = {
        { species = 99, level = 36 --[[cpcred1]], shadow = "sh142" },
        { species = 68, level = 36 --[[cpcred1]], moves = { 238, 89, 157, 7 }, item = 142 },     -- Machamp (Cross Chop, Earthquake, Rock Slide, Fire Punch; Sitrus)
        { species = 55, level = 35 --[[cpcred1]], moves = { 57, 94, 58, 50 }, item = 200 },      -- Golduck (Surf, Psychic, Ice Beam, Disable; Leftovers)
      } },
    -- BRASK, E2's leader, one last time (a double, as E2): Shadow SLAKING + the squad's heavies
    { id = "brask", name = "brask_name", model = "pkx_agent_m_a3", stage = LAB, prize = 11000, lose = "whiteout", ai = AI, double = true,
      after = "brask_after",
      mons = {
        { species = 366, level = 38 --[[cpcred1]], shadow = "sh143" },
        { species = 68, level = 37 --[[cpcred1]], moves = { 238, 89, 157, 9 }, item = 186 },     -- Machamp (Cross Chop, Earthquake, Rock Slide, ThunderPunch; Choice Band)
        { species = 217, level = 37 --[[cpcred1]], moves = { 163, 89, 157, 156 }, item = 200 },  -- Ursaring (Slash, Earthquake, Rock Slide, Rest; Leftovers)
        { species = 112, level = 38 --[[cpcred1]], moves = { 89, 157, 231, 30 }, item = 142 },   -- Rhydon (Earthquake, Rock Slide, Iron Tail, Horn Attack; Sitrus)
      } },
    { id = "brask2", name = "brask_name", model = "pkx_agent_m_a3", stage = LAB, prize = 11000, lose = "whiteout", ai = AI, double = true,
      after = "brask_after",
      mons = {
        { species = 68, level = 37 --[[cpcred1]], moves = { 238, 89, 157, 9 }, item = 186 },
        { species = 217, level = 37 --[[cpcred1]], moves = { 163, 89, 157, 156 }, item = 200 },
        { species = 112, level = 38 --[[cpcred1]], moves = { 89, 157, 231, 30 }, item = 142 },
      } },
    -- VESK, the signals officer, one last time: Shadow AMPHAROS + his signal team
    { id = "vesk", name = "vesk_name", model = "pkx_agent_m_a4", stage = LAB, prize = 12000, lose = "whiteout", ai = AI,
      after = "vesk_after",
      mons = {
        { species = 181, level = 38 --[[cpcred1]], shadow = "sh144" },
        { species = 233, level = 37 --[[cpcred1]], moves = { 161, 85, 58, 105 }, item = 141 },  -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Lum)
        { species = 82, level = 37 --[[cpcred1]], moves = { 85, 86, 199, 192 }, item = 208 },   -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
        { species = 348, level = 38 --[[cpcred1]], moves = { 94, 58, 95, 248 }, item = 142 },   -- Lunatone (Psychic, Ice Beam, Hypnosis, Future Sight; Sitrus)
      } },
    { id = "vesk2", name = "vesk_name", model = "pkx_agent_m_a4", stage = LAB, prize = 12000, lose = "whiteout", ai = AI,
      after = "vesk_after",
      mons = {
        { species = 233, level = 37 --[[cpcred1]], moves = { 161, 85, 58, 105 }, item = 141 },
        { species = 82, level = 37 --[[cpcred1]], moves = { 85, 86, 199, 192 }, item = 208 },
        { species = 348, level = 38 --[[cpcred1]], moves = { 94, 58, 95, 248 }, item = 142 },
      } },
    -- THE VAULT KEEPERS (the Collector's own: no Shadows)
    { id = "odile", name = "odile_name", model = "pkx_agent_f_a1", stage = LAB, prize = 9000, lose = "whiteout", ai = AI,
      intro = "odile_intro", after = "odile_after", beaten = "odile_beaten",
      mons = {
        { species = 65, level = 38 --[[cpcred1]], moves = { 94, 247, 113, 115 }, item = 179 },  -- Alakazam (Psychic, Shadow Ball, Light Screen, Reflect; BrightPowder)
        { species = 394, level = 38 --[[cpcred1]], moves = { 94, 85, 95, 247 }, item = 142 },   -- Gardevoir (Psychic, Thunderbolt, Hypnosis, Shadow Ball; Sitrus)
        { species = 121, level = 39 --[[cpcred1]], moves = { 57, 85, 58, 105 }, item = 200 },   -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
      } },
    { id = "marsh", name = "marsh_name", model = "pkx_agent_m_a2", stage = LAB, prize = 9200, lose = "whiteout", ai = AI,
      intro = "marsh_intro", after = "marsh_after", beaten = "marsh_beaten",
      mons = {
        { species = 229, level = 39 --[[cpcred1]], moves = { 53, 242, 185, 76 }, item = 216 },  -- Houndoom (Flamethrower, Crunch, Faint Attack, SolarBeam; BlackGlasses)
        { species = 227, level = 38 --[[cpcred1]], moves = { 65, 14, 92, 18 }, item = 200 },    -- Skarmory (Drill Peck, Swords Dance, Toxic, Whirlwind; Leftovers)
        { species = 230, level = 39 --[[cpcred1]], moves = { 57, 58, 349, 225 }, item = 142 },  -- Kingdra (Surf, Ice Beam, Dragon Dance, DragonBreath; Sitrus)
      } },
  },
}
