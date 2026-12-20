-- COLOSSEUM+ LEGENDS round 15: the trainer of LQ15's key quest "The Ring of Hours" (the Relic Depths' SHIFTING HALL).
-- TRACKER RUSH (FENN's tracker; the Collector's crew): + Shadow TANGELA sh134 (appended). Post-game E9 levels.
local AI = 8
return {
  kind = "trainers",
  ns = "lq15k",
  list = {
    { id = "rush", name = "rush_name", model = "pkx_agent_m_a2", stage = "M3_out_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "rush_intro", after = "rush_after", beaten = "rush_beaten",
      mons = {
        { species = 114, level = 64, shadow = "sh134" },
        { species = 42, level = 63, moves = { 109, 44, 17, 188 }, item = 183 },    -- Golbat (Confuse Ray, Bite, Wing Attack, Sludge Bomb; Quick Claw)
        { species = 307, level = 63, moves = { 73, 202, 183, 147 }, item = 141 },  -- Breloom (Leech Seed, Giga Drain, Mach Punch, Spore; Lum)
      } },
  },
}
