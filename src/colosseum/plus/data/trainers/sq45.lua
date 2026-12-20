-- COLOSSEUM+ POSTGAME round 2: SQ45 "Tournament Ladder"'s three rungs (Realgam; post-game levels 56-62; no Shadows).
-- Species by the disc's index (Gen 1-2 = dex numbers). Items: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 200 LEFTOVERS.
return {
  kind = "trainers",
  ns = "sq45",
  list = {
    { id = "rung1", name = "rung1_name", model = "pkx_traner_m_a1", stage = "D4_out_bf", prize = 3000, lose = "continue", ai = 8, after = "rung1_after",
      mons = {
        { species = 130, level = 56, moves = { 57, 239, 63, 104 }, item = 142 },  -- Gyarados (Surf, Twister, Hyper Beam, Double Team)
        { species = 26, level = 56, moves = { 85, 9, 86, 98 }, item = 141 },     -- Raichu (Thunderbolt, ThunderPunch, Thunder Wave, Quick Attack)
      } },
    { id = "rung2", name = "rung2_name", model = "pkx_traner_f_a1", stage = "D4_out_bf", prize = 3400, lose = "continue", ai = 8, after = "rung2_after",
      mons = {
        { species = 121, level = 58, moves = { 57, 94, 105, 58 }, item = 200 },  -- Starmie (Surf, Psychic, Recover, Ice Beam)
        { species = 3, level = 58, moves = { 76, 188, 79, 235 }, item = 142 },    -- Venusaur (SolarBeam, Sludge Bomb, Sleep Powder, Synthesis)
        { species = 6, level = 58, moves = { 53, 19, 89, 9 }, item = 141 },       -- Charizard (Flamethrower, Fly, Earthquake... ThunderPunch)
      } },
    { id = "rung3", name = "rung3_name", model = "pkx_sport_m_a1", stage = "D4_out_bf", prize = 4200, lose = "continue", ai = 8, after = "rung3_after",
      mons = {
        { species = 149, level = 62, moves = { 63, 89, 85, 53 }, item = 141 },   -- Dragonite (Hyper Beam, Earthquake, Thunderbolt, Flamethrower)
        { species = 65, level = 60, moves = { 94, 7, 8, 105 }, item = 183 },     -- Alakazam (Psychic, Fire Punch, Ice Punch, Recover)
        { species = 143, level = 60, moves = { 34, 156, 214, 89 }, item = 200 }, -- Snorlax (Body Slam, Rest, Sleep Talk, Earthquake)
      } },
  },
}
