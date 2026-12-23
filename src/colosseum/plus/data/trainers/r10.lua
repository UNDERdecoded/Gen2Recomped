-- COLOSSEUM+ POSTGAME round 15: the trainers of R10 THE CALDERA ROAD (COLOSSEUM_PLUS.md 10.4: R10 52-58). Three roadside
-- trainers who spot Wes on foot (new characters). Species by the disc's index (Gen 1-2 = their dex numbers). Item rows: 141 LUM,
-- 142 SITRUS. No Shadows (the caldera's Shadows stand in E4's rooms).
local STAGE = "M2_out_bf"
return {
  kind = "trainers",
  ns = "r10",
  list = {
    { id = "hess", name = "r10.hess_name", model = "pkx_kenkyuin_a1", stage = STAGE, prize = 5200,
      intro = "hess_intro", after = "hess_after", beaten = "hess_beaten",
      mons = { { species = 75, level = 52 }, { species = 219, level = 54 }, { species = 208, level = 55, item = 142 } } },  -- Graveler, Magcargo, Steelix
    { id = "dallow", name = "r10.dallow_name", model = "pkx_mania_a1", stage = STAGE, prize = 5500,
      intro = "dallow_intro", after = "dallow_after", beaten = "dallow_beaten",
      mons = { { species = 112, level = 55 }, { species = 76, level = 56 }, { species = 38, level = 56, item = 141 } } },  -- Rhydon, Golem, Ninetales
    { id = "kemp", name = "r10.kemp_name", model = "pkx_hunter_m_a1", stage = STAGE, prize = 5800,
      intro = "kemp_intro", after = "kemp_after", beaten = "kemp_beaten",
      mons = { { species = 229, level = 57 }, { species = 78, level = 57 }, { species = 126, level = 58, item = 142 } } }, -- Houndoom, Rapidash, Magmar
  },
}
