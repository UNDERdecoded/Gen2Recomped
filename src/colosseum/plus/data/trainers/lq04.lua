-- COLOSSEUM+ GROUDON round 1: the trainers of LQ04 "The Dry Season" (COLOSSEUM_PLUS.md 8, 22) - Dr. KESSIT's crew (the
-- Cipher remnant, the Collector's people; new characters). Post-game E4 levels (10.4: E4 wild 56-62, Shadows 56-65): FULL
-- teams with held items and hand-picked movesets, the disc's trainer AI by reference (ai = 8, as E9 / E17). The cavern's
-- battles stand on Mt. Battle's magma-cavern battle floor (D2_magma_1_bf), the lab's on the Cipher lab's interior floor
-- (D1_labo_B1_bf), both by reference. + Shadows: sh90 RHYDON (OREN), the plan's E4 rows sh26 MAGCARGO (LIEUTENANT VARGA; roster r1: was SLUGMA)
-- and sh25 TORKOAL (LIEUTENANT BRISK) - 10.6. Round 2: LIEUTENANT ASHE (+ Shadow NINETALES sh99), KESSIT (sh27 GROUDON, phases).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS, 208 MAGNET, 215 CHARCOAL, 222 SOFT SAND.
local AI = 8
return {
  kind = "trainers",
  ns = "lq04",
  list = {
    -- THE CINDER RIFT: the crew's slag hand on the middle tier (sight)
    { id = "oren", name = "oren_name", model = "pkx_worker_m_a1", stage = "D2_magma_1_bf", prize = 5000, lose = "whiteout", ai = AI,
      intro = "oren_intro", after = "oren_after", beaten = "oren_beaten",
      mons = {
        { species = 112, level = 58, shadow = "sh90" },
        { species = 219, level = 59, moves = { 53, 157, 133, 34 }, item = 200 },  -- Magcargo (Flamethrower, Rock Slide, Amnesia, Body Slam; Leftovers)
        { species = 232, level = 58, moves = { 89, 157, 229, 34 }, item = 222 },  -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam; Soft Sand)
      } },
    -- THE SLUICE GALLERY: the sluice hand on the middle island (sight)
    { id = "mera", name = "mera_name", model = "pkx_worker_f_a1", stage = "D2_magma_1_bf", prize = 5100, lose = "whiteout", ai = AI,
      intro = "mera_intro", after = "mera_after", beaten = "mera_beaten",
      mons = {
        { species = 38, level = 60, moves = { 53, 261, 109, 241 }, item = 141 },  -- Ninetales (Flamethrower, Will-O-Wisp, Confuse Ray, Sunny Day; Lum)
        { species = 208, level = 60, moves = { 89, 231, 157, 103 }, item = 142 }, -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Sitrus)
        { species = 340, level = 60, moves = { 89, 53, 157, 133 }, item = 200 },  -- Camerupt (Earthquake, Flamethrower, Rock Slide, Amnesia; Leftovers)
      } },
    -- THE OBSIDIAN HALL: KESSIT's first lieutenant in the heat (sight)
    { id = "varga", name = "varga_name", model = "pkx_hunter_f_a2", stage = "D2_magma_1_bf", prize = 7600, lose = "whiteout", ai = AI,
      intro = "varga_intro", after = "varga_after", beaten = "varga_beaten",
      mons = {
        { species = 219, level = 56, shadow = "sh26" },
        { species = 59, level = 61, moves = { 53, 245, 242, 46 }, item = 215 },  -- Arcanine (Flamethrower, ExtremeSpeed, Crunch, Roar; Charcoal)
        { species = 227, level = 60, moves = { 332, 91, 28, 191 }, item = 142 },  -- Skarmory (Aerial Ace, Dig, Sand-Attack, Spikes; Sitrus)
        { species = 110, level = 60, moves = { 188, 261, 153, 85 }, item = 200 }, -- Weezing (Sludge Bomb, Will-O-Wisp, Explosion, Thunderbolt; Leftovers)
      } },
    -- THE MAGMA LAB: a heat tech at the manifold (sight) and KESSIT's second lieutenant on the north deck (sight)
    { id = "soll", name = "soll_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "soll_intro", after = "soll_after", beaten = "soll_beaten",
      mons = {
        { species = 82, level = 60, moves = { 85, 86, 129, 103 }, item = 208 },  -- Magneton (Thunderbolt, Thunder Wave, Swift, Screech; Magnet)
        { species = 76, level = 61, moves = { 89, 157, 153, 205 }, item = 183 },  -- Golem (Earthquake, Rock Slide, Explosion, Rollout; Quick Claw)
        { species = 126, level = 60, moves = { 7, 9, 126, 109 }, item = 215 },   -- Magmar (Fire Punch, ThunderPunch, Fire Blast, Confuse Ray; Charcoal)
      } },
    { id = "brisk", name = "brisk_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 7800, lose = "whiteout", ai = AI,
      intro = "brisk_intro", after = "brisk_after", beaten = "brisk_beaten",
      mons = {
        { species = 321, level = 58, shadow = "sh25" },
        { species = 319, level = 61, moves = { 89, 94, 113, 157 }, item = 142 },  -- Claydol (Earthquake, Psychic, Light Screen, Rock Slide; Sitrus)
        { species = 78, level = 61, moves = { 53, 34, 97, 98 }, item = 198 },     -- Rapidash (Flamethrower, Body Slam, Agility, Quick Attack; Scope Lens)
        { species = 82, level = 61, moves = { 85, 86, 199, 129 }, item = 200 },   -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Swift; Leftovers)
      } },
    -- GROUDON round 2: THE CONVERTER CORE's lieutenant (sight) - + Shadow NINETALES sh99 (appended; not a Shadow anywhere else)
    { id = "ashe", name = "ashe_name", model = "pkx_hunter_f_a2", stage = "D1_labo_B1_bf", prize = 8200, lose = "whiteout", ai = AI,
      intro = "ashe_intro", after = "ashe_after", beaten = "ashe_beaten",
      mons = {
        { species = 38, level = 62, shadow = "sh99" },
        { species = 229, level = 62, moves = { 53, 242, 185, 46 }, item = 215 },  -- Houndoom (Flamethrower, Crunch, Faint Attack, Roar; Charcoal)
        { species = 232, level = 62, moves = { 89, 157, 229, 34 }, item = 142 },  -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam; Sitrus)
        { species = 208, level = 63, moves = { 89, 231, 157, 103 }, item = 200 }, -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Leftovers)
      } },
    -- KESSIT in the containment hall: Shadow GROUDON Lv 65 (Drought) + CAMERUPT / MAGCARGO / WEEZING / CLAYDOL (section 8).
    -- PHASES: the rig VENTS when GROUDON falls to half - the sun renewed (LegendPhase) and the hall's heat (UmbralPhase vents:
    -- every turn each of Wes's POKeMON without Light loses 8 %; a LIGHT / RADIANT one's glow holds it off), his side +1 ATK / SP.ATK.
    { id = "kessit", name = "kessit_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "kessit_after",
      phase = { { at = "hp", species = 405, below = 0.5, weather = "sun", line = "kessit_phase" } },
      umbralPhase = { { at = "hp", species = 405, below = 0.5, boost = { atk = 1, spa = 1 },
        vents = { hurt = 0.08, line = "kessit_vents", light = "kessit_vents_light" } } },
      mons = {
        { species = 405, level = 65, shadow = "sh27" },
        { species = 340, level = 62, moves = { 89, 53, 157, 133 }, item = 200 },  -- Camerupt (Earthquake, Flamethrower, Rock Slide, Amnesia; Leftovers)
        { species = 219, level = 62, moves = { 53, 157, 133, 241 }, item = 142 },  -- Magcargo (Flamethrower, Rock Slide, Amnesia, Sunny Day; Sitrus)
        { species = 110, level = 62, moves = { 188, 261, 85, 153 }, item = 141 },  -- Weezing (Sludge Bomb, Will-O-Wisp, Thunderbolt, Explosion; Lum)
        { species = 319, level = 63, moves = { 89, 94, 113, 157 }, item = 198 },  -- Claydol (Earthquake, Psychic, Light Screen, Rock Slide; Scope Lens)
      } },
    -- the rematch after a snag followed by a lost battle (GROUDON kept, as LQ01-LQ03)
    { id = "kessit2", name = "kessit_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "kessit_after",
      mons = {
        { species = 340, level = 62, moves = { 89, 53, 157, 133 }, item = 200 },
        { species = 219, level = 62, moves = { 53, 157, 133, 241 }, item = 142 },
        { species = 110, level = 62, moves = { 188, 261, 85, 153 }, item = 141 },
        { species = 319, level = 63, moves = { 89, 94, 113, 157 }, item = 198 },
      } },
    -- 3.7: a knocked-out GROUDON is clamped back into the rig - the rig's own guard system fields it ONCE more, a little higher
    { id = "rigguard", name = "rigguard_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI,
      intro = "rigguard_intro", after = "rigguard_after", beaten = "rigguard_beaten",
      mons = { { species = 405, level = 67, shadow = "sh27" } } },
  },
}
