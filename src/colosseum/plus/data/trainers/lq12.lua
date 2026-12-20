-- COLOSSEUM+ REGISTEEL round 1: the trainers of LQ12 "The Deep Lab" (COLOSSEUM_PLUS.md 8, 28) - VOSSLER's people and BRASK's
-- last squad men (new characters, BRASK of I3 / E2). Post-game E7 levels (10.4: E7 wild 62-66, Shadows 60-68): FULL teams with
-- held items and hand-picked movesets, the disc's trainer AI by reference (ai = 8, as E9 / E17 / LQ04). Every battle stands
-- on the Cipher lab's interior floor (D1_labo_B1_bf, by reference). + Shadows (10.6, appended): sh107 LAIRON (BRASK), sh108
-- MAGNETON (IONE), sh109 NOSEPASS (KORR); VOSSLER's sh36 REGISTEEL (the plan's row, sealed heart).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 199 METAL COAT, 200 LEFTOVERS, 208 MAGNET, 222 SOFT SAND.
local AI = 8
return {
  kind = "trainers",
  ns = "lq12",
  list = {
    -- THE UPPER FLOOR: BRASK's last squad men (sight) in the barracks wing and at the security hub
    { id = "guard1", name = "guard1_name", model = "pkx_agent_m_a1", stage = "D1_labo_B1_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "guard1_intro", after = "guard1_after", beaten = "guard1_beaten",
      mons = {
        { species = 227, level = 62, moves = { 332, 91, 28, 191 }, item = 142 },  -- Skarmory (Aerial Ace, Dig, Sand-Attack, Spikes; Sitrus)
        { species = 76, level = 62, moves = { 89, 157, 153, 334 }, item = 183 },   -- Golem (Earthquake, Rock Slide, Explosion, Iron Defense; Quick Claw)
        { species = 101, level = 61, moves = { 85, 86, 153, 113 }, item = 208 },  -- Electrode (Thunderbolt, Thunder Wave, Explosion, Light Screen; Magnet)
      } },
    { id = "guard2", name = "guard2_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 5300, lose = "whiteout", ai = AI,
      intro = "guard2_intro", after = "guard2_after", beaten = "guard2_beaten",
      mons = {
        { species = 89, level = 62, moves = { 188, 174, 107, 151 }, item = 200 },  -- Muk (Sludge Bomb, Curse, Minimize, Acid Armor; Leftovers)
        { species = 110, level = 62, moves = { 188, 261, 85, 153 }, item = 141 },  -- Weezing (Sludge Bomb, Will-O-Wisp, Thunderbolt, Explosion; Lum)
        { species = 208, level = 63, moves = { 89, 231, 157, 103 }, item = 199 },  -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Metal Coat)
      } },
    -- BRASK at the stair head: a double - + Shadow LAIRON first
    { id = "brask", name = "brask_name", model = "pkx_agent_m_a3", stage = "D1_labo_B1_bf", prize = 9600, lose = "whiteout", ai = AI, double = true,
      after = "brask_trainer_after",
      mons = {
        { species = 383, level = 63, shadow = "sh107" },
        { species = 212, level = 64, moves = { 210, 14, 98, 332 }, item = 199 },  -- Scizor (Fury Cutter, Swords Dance, Quick Attack, Aerial Ace; Metal Coat)
        { species = 227, level = 63, moves = { 332, 91, 211, 191 }, item = 142 }, -- Skarmory (Aerial Ace, Dig, Steel Wing, Spikes; Sitrus)
        { species = 229, level = 63, moves = { 53, 242, 185, 46 }, item = 200 },  -- Houndoom (Flamethrower, Crunch, Faint Attack, Roar; Leftovers)
      } },
    -- THE MAGNET GALLERY: the floor's tech on the north landing (sight)
    { id = "ione", name = "ione_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "ione_intro", after = "ione_after", beaten = "ione_beaten",
      mons = {
        { species = 82, level = 64, shadow = "sh108" },
        { species = 101, level = 63, moves = { 85, 86, 129, 153 }, item = 208 },   -- Electrode (Thunderbolt, Thunder Wave, Swift, Explosion; Magnet)
        { species = 205, level = 63, moves = { 182, 191, 153, 229 }, item = 200 },  -- Forretress (Protect, Spikes, Explosion, Rapid Spin; Leftovers)
        { species = 125, level = 63, moves = { 9, 7, 8, 129 }, item = 198 },        -- Electabuzz (ThunderPunch, Fire Punch, Ice Punch, Swift; Scope Lens)
      } },
    -- THE LASER HALL: the curtains' lieutenant in the middle bay (sight)
    { id = "korr", name = "korr_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 8200, lose = "whiteout", ai = AI,
      intro = "korr_intro", after = "korr_after", beaten = "korr_beaten",
      mons = {
        { species = 320, level = 64, shadow = "sh109" },
        { species = 76, level = 64, moves = { 89, 157, 153, 205 }, item = 222 },    -- Golem (Earthquake, Rock Slide, Explosion, Rollout; Soft Sand)
        { species = 233, level = 64, moves = { 161, 85, 58, 105 }, item = 141 },    -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Lum)
        { species = 82, level = 64, moves = { 85, 86, 199, 129 }, item = 200 },     -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Swift; Leftovers)
      } },
    -- VOSSLER in the test chamber: Shadow REGISTEEL Lv 68 + MAGNETON / METANG / FORRETRESS / AGGRON (section 8).
    -- PHASES (plus/umbral/UmbralPhase): when REGISTEEL falls to half the rig's FIELD surges - his side +1 DEF / SP.DEF, and from
    -- then on the field pulls 8 % a turn from each of Wes's POKeMON without Light (a LIGHT / RADIANT one's glow holds it off);
    -- at a quarter: +1 ATK / SPEED.
    { id = "vossler", name = "vossler_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 13000, lose = "whiteout", ai = AI,
      after = "vossler_after",
      umbralPhase = {
        { at = "hp", species = 403, below = 0.5, line = "vossler_phase", boost = { def = 1, spd = 1 },
          vents = { hurt = 0.08, line = "vossler_vents", light = "vossler_vents_light" } },
        { at = "hp", species = 403, below = 0.25, line = "vossler_phase2", boost = { atk = 1, spe = 1 } },
      },
      mons = {
        { species = 403, level = 68, shadow = "sh36" },
        { species = 82, level = 65, moves = { 85, 86, 199, 192 }, item = 208 },    -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
        { species = 399, level = 65, moves = { 309, 94, 334, 97 }, item = 199 },    -- Metang (Meteor Mash, Psychic, Iron Defense, Agility; Metal Coat)
        { species = 205, level = 65, moves = { 191, 153, 182, 229 }, item = 200 },  -- Forretress (Spikes, Explosion, Protect, Rapid Spin; Leftovers)
        { species = 384, level = 66, moves = { 231, 89, 157, 334 }, item = 142 },   -- Aggron (Iron Tail, Earthquake, Rock Slide, Iron Defense; Sitrus)
      } },
    -- the rematch after a snag followed by a lost battle (REGISTEEL kept, as LQ01-LQ04)
    { id = "vossler2", name = "vossler_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 13000, lose = "whiteout", ai = AI,
      after = "vossler_after",
      mons = {
        { species = 82, level = 65, moves = { 85, 86, 199, 192 }, item = 208 },
        { species = 399, level = 65, moves = { 309, 94, 334, 97 }, item = 199 },
        { species = 205, level = 65, moves = { 191, 153, 182, 229 }, item = 200 },
        { species = 384, level = 66, moves = { 231, 89, 157, 334 }, item = 142 },
      } },
    -- 3.7: a knocked-out REGISTEEL is dragged back into the cradle - the rig's test program fields it ONCE more, a little higher
    { id = "rigguard", name = "rigguard_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI,
      intro = "rigguard_intro", after = "rigguard_after", beaten = "rigguard_beaten",
      mons = { { species = 403, level = 73, shadow = "sh36" } } },
  },
}
