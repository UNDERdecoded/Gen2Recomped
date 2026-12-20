-- COLOSSEUM+ KYOGRE round 1: the trainers of LQ05 "The Tide Cave" (COLOSSEUM_PLUS.md 8, LQ05 as built) - CAPTAIN ONDRA's
-- remnant divers (the Cipher remnant, the Collector's people; new characters). Post-game E5 levels (10.4: E2-E5 wild 50-66,
-- Shadows 55-70): FULL teams with held items and hand-picked movesets, the disc's trainer AI by reference (ai = 8, as
-- E9 / E17 / LQ04). The deep's battles stand on the seabed's battle floor (M1_out_bf, as ROAD r3's divers), by reference.
-- + Shadows: sh91 RELICANTH (DIVER NERISE, appended this round) and the plan's E5 row sh28 SHARPEDO (DIVER CORVO, "Ondra's
-- divers" - 10.6). Round 2: LIEUTENANT VASK (+ Shadow MILOTIC sh100), the dome's crew, ONDRA (sh29 KYOGRE, phases).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq05",
  list = {
    -- THE KELP STEPS: the divers' net hand in the lower grove (sight)
    { id = "nerise", name = "nerise_name", model = "pkx_akami_f_a1", stage = "M1_out_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "nerise_intro", after = "nerise_after", beaten = "nerise_beaten",
      mons = {
        { species = 381, level = 59, shadow = "sh91" },
        { species = 171, level = 60, moves = { 85, 57, 86, 109 }, item = 142 },  -- Lanturn (Thunderbolt, Surf, Thunder Wave, Confuse Ray; Sitrus)
        { species = 375, level = 60, moves = { 57, 94, 58, 240 }, item = 141 },  -- Gorebyss (Surf, Psychic, Ice Beam, Rain Dance; Lum)
      } },
    -- THE BLACKWATER TRENCH: Ondra's diver at the fork (sight)
    { id = "corvo", name = "corvo_name", model = "pkx_sport_m_a1", stage = "M1_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "corvo_intro", after = "corvo_after", beaten = "corvo_beaten",
      mons = {
        { species = 331, level = 58, shadow = "sh28" },
        { species = 327, level = 61, moves = { 152, 242, 14, 57 }, item = 183 },  -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Surf; Quick Claw)
        { species = 374, level = 60, moves = { 242, 57, 58, 104 }, item = 200 },  -- Huntail (Crunch, Surf, Ice Beam, Double Team; Leftovers)
        { species = 224, level = 60, moves = { 56, 58, 63, 60 }, item = 198 },    -- Octillery (Hydro Pump, Ice Beam, Hyper Beam, Psybeam; Scope Lens)
      } },
    -- ===== KYOGRE round 2 =====
    -- THE PRESSURE DOME's crew (sight)
    { id = "orrin", name = "orrin_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "orrin_intro", after = "orrin_after", beaten = "orrin_beaten",
      mons = {
        { species = 195, level = 62, moves = { 89, 57, 105, 92 }, item = 200 },    -- Quagsire (Earthquake, Surf, Recover, Toxic; Leftovers)
        { species = 314, level = 62, moves = { 56, 58, 34, 156 }, item = 142 },    -- Wailord (Hydro Pump, Ice Beam, Body Slam, Rest; Sitrus)
        { species = 81, level = 62, moves = { 85, 86, 87, 129 }, item = 198 },     -- Magneton (Thunderbolt, Thunder Wave, Thunder, Swift; Scope Lens)
      } },
    { id = "dune", name = "dune_name", model = "pkx_sport_m_a1", stage = "D1_labo_B1_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "dune_intro", after = "dune_after", beaten = "dune_beaten",
      mons = {
        { species = 131, level = 63, moves = { 57, 58, 85, 94 }, item = 200 },     -- Lapras (Surf, Ice Beam, Thunderbolt, Psychic; Leftovers)
        { species = 327, level = 62, moves = { 152, 242, 14, 57 }, item = 183 },   -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Surf; Quick Claw)
        { species = 232, level = 62, moves = { 89, 157, 229, 34 }, item = 141 },   -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam; Lum)
      } },
    { id = "varn", name = "varn_name", model = "pkx_agent_m_a1", stage = "M1_out_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "varn_intro", after = "varn_after", beaten = "varn_beaten",
      mons = {
        { species = 374, level = 63, moves = { 242, 57, 58, 104 }, item = 200 },   -- Huntail (Crunch, Surf, Ice Beam, Double Team; Leftovers)
        { species = 224, level = 62, moves = { 56, 58, 63, 60 }, item = 198 },     -- Octillery (Hydro Pump, Ice Beam, Hyper Beam, Psybeam; Scope Lens)
        { species = 171, level = 62, moves = { 85, 57, 86, 109 }, item = 142 },    -- Lanturn (Thunderbolt, Surf, Thunder Wave, Confuse Ray; Sitrus)
      } },
    -- CAPTAIN ONDRA in the cage hall: Shadow KYOGRE Lv 66 (Drizzle) + SHARPEDO / LANTURN / WALREIN / KINGDRA (section 8).
    -- PHASES: THE DOME FLOODS when KYOGRE falls to half - the rain renewed (LegendPhase) and the flood (UmbralPhase vents:
    -- every turn each of Wes's POKeMON without Light loses 8 %; a LIGHT / RADIANT one's glow holds it off), her side
    -- +1 SP.ATK / SPEED.
    { id = "ondra", name = "ondra_name", model = "pkx_hunter_f_a1", stage = "D1_labo_B1_bf", prize = 13000, lose = "whiteout", ai = AI,
      after = "ondra_after",
      phase = { { at = "hp", species = 404, below = 0.5, weather = "rain", line = "ondra_phase" } },
      umbralPhase = { { at = "hp", species = 404, below = 0.5, boost = { spa = 1, spe = 1 },
        vents = { hurt = 0.08, line = "ondra_flood", light = "ondra_flood_light" } } },
      mons = {
        { species = 404, level = 66, shadow = "sh29" },
        { species = 331, level = 63, moves = { 242, 57, 89, 104 }, item = 183 },   -- Sharpedo (Crunch, Surf, Earthquake, Double Team; Quick Claw)
        { species = 171, level = 63, moves = { 85, 57, 109, 240 }, item = 142 },   -- Lanturn (Thunderbolt, Surf, Confuse Ray, Rain Dance; Sitrus)
        { species = 343, level = 63, moves = { 58, 57, 34, 156 }, item = 200 },    -- Walrein (Ice Beam, Surf, Body Slam, Rest; Leftovers)
        { species = 230, level = 64, moves = { 57, 58, 225, 240 }, item = 141 },   -- Kingdra (Surf, Ice Beam, Dragon Breath, Rain Dance; Lum)
      } },
    -- the rematch after a snag followed by a lost battle (KYOGRE kept, as LQ01-LQ04)
    { id = "ondra2", name = "ondra_name", model = "pkx_hunter_f_a1", stage = "D1_labo_B1_bf", prize = 13000, lose = "whiteout", ai = AI,
      after = "ondra_after",
      mons = {
        { species = 331, level = 63, moves = { 242, 57, 89, 104 }, item = 183 },
        { species = 171, level = 63, moves = { 85, 57, 109, 240 }, item = 142 },
        { species = 343, level = 63, moves = { 58, 57, 34, 156 }, item = 200 },
        { species = 230, level = 64, moves = { 57, 58, 225, 240 }, item = 141 },
      } },
    -- 3.7: a knocked-out KYOGRE is clamped back into the cage - the dome's own guard system fields it ONCE more
    { id = "cageguard", name = "cageguard_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI,
      intro = "cageguard_intro", after = "cageguard_after", beaten = "cageguard_beaten",
      mons = { { species = 404, level = 68, shadow = "sh29" } } },
  },
}
