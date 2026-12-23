-- COLOSSEUM+ RAILBIKE round 1: the CIPHER hijackers on the ORRE RAIL (a short battle sequence in the passenger car; Lv as R7,
-- 36-42). Species by the disc's index (Gen 1-2 = dex numbers). No Shadows (one Shadow per species is kept elsewhere).
local STAGE = "M2_out_bf"
return {
  kind = "trainers",
  ns = "rail",
  list = {
    { id = "peon_a", name = "rail.peon_name", model = "pkx_agent_m_a3", stage = STAGE, prize = 2400,
      intro = "peon_intro", after = "peon_after", beaten = "peon_beaten",
      mons = { { species = 42, level = 38 }, { species = 24, level = 39 } } },              -- Golbat, Arbok
    { id = "peon_b", name = "rail.peon_b_name", model = "pkx_agent_m_a1", stage = STAGE, prize = 3600,
      intro = "peon_b_intro", after = "peon_b_after", beaten = "peon_b_beaten",
      mons = { { species = 82, level = 40 }, { species = 89, level = 41 }, { species = 229, level = 42 } } }, -- Magneton, Muk, Houndoom
  },
}
