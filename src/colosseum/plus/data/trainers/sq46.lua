-- COLOSSEUM+ POSTGAME round 2: SQ46 "Master Rematches" - three E2 cell bosses back as straight trainers (no Shadows;
-- levels 60-62). Species by the disc's index (Gen 1-2 = dex numbers). Items: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 200 LEFTOVERS.
return {
  kind = "trainers",
  ns = "sq46",
  list = {
    { id = "rusk", name = "rusk_name", model = "pkx_agent_m_a2", stage = "S1_out_bf", prize = 4800, lose = "continue", ai = 8, after = "rusk_after_line",
      mons = {
        { species = 82, level = 60, moves = { 85, 86, 103, 129 }, item = 142 },
        { species = 76, level = 60, moves = { 89, 157, 153, 46 }, item = 141 },
        { species = 59, level = 61, moves = { 53, 242, 98, 46 }, item = 200 },
      } },
    { id = "voss", name = "voss_name", model = "pkx_agent_m_a1", stage = "M2_out_bf", prize = 4800, lose = "continue", ai = 8, after = "voss_after_line",
      mons = {
        { species = 87, level = 60, moves = { 58, 57, 156, 32 }, item = 200 },
        { species = 124, level = 60, moves = { 8, 94, 142, 95 }, item = 141 },
        { species = 131, level = 62, moves = { 58, 85, 57, 109 }, item = 142 },  -- Lapras (Ice Beam, Thunderbolt, Surf, Confuse Ray)
      } },
    { id = "esker", name = "esker_name", model = "pkx_agent_m_a3", stage = "M1_out_bf", prize = 4800, lose = "continue", ai = 8, after = "esker_after_line",
      mons = {
        { species = 101, level = 60, moves = { 85, 87, 113, 153 }, item = 183 },  -- Electrode
        { species = 135, level = 60, moves = { 85, 24, 98, 86 }, item = 142 },    -- Jolteon
        { species = 181, level = 62, moves = { 85, 9, 86, 89 }, item = 200 },     -- Ampharos (Thunderbolt, ThunderPunch, Thunder Wave, ... )
      } },
  },
}
