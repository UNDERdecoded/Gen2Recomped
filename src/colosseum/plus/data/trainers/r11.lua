-- COLOSSEUM+ POSTGAME round 15: the trainers of R11 THE COAST ROAD (COLOSSEUM_PLUS.md 10.4: R11 50-56). Three roadside trainers
-- who spot Wes on foot (new characters). Species by the disc's index (Gen 1-2 = their dex numbers). Item rows: 141 LUM, 142 SITRUS.
-- No Shadows (E5's Shadows stand in its rooms).
local STAGE = "M1_out_bf"
return {
  kind = "trainers",
  ns = "r11",
  list = {
    { id = "ilsa", name = "r11.ilsa_name", model = "pkx_traner_f_a1", stage = STAGE, prize = 5000,
      intro = "ilsa_intro", after = "ilsa_after", beaten = "ilsa_beaten",
      mons = { { species = 99, level = 50 }, { species = 55, level = 51 }, { species = 195, level = 52, item = 142 } } },   -- Kingler, Golduck, Quagsire
    { id = "corwin", name = "r11.corwin_name", model = "pkx_worker_m_a1", stage = STAGE, prize = 5300,
      intro = "corwin_intro", after = "corwin_after", beaten = "corwin_beaten",
      mons = { { species = 73, level = 53 }, { species = 119, level = 53 }, { species = 171, level = 54, item = 141 } } },  -- Tentacruel, Seaking, Lanturn
    { id = "bree", name = "r11.bree_name", model = "pkx_mania_a1", stage = STAGE, prize = 5600,
      intro = "bree_intro", after = "bree_after", beaten = "bree_beaten",
      mons = { { species = 87, level = 55 }, { species = 80, level = 55 }, { species = 121, level = 56, item = 142 } } },   -- Dewgong, Slowbro, Starmie
  },
}
