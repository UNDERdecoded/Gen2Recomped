-- COLOSSEUM+ POSTGAME round 15: the trainers of R12 THE HIGHMESA CLIMB (COLOSSEUM_PLUS.md 10.4: R12 56-62). Three roadside
-- trainers who spot Wes on foot (new characters; the nomads of the HIGHMESA and their wind-riders). Species by the disc's index
-- (Gen 1-2 = their dex numbers). Item rows: 141 LUM, 142 SITRUS. No Shadows.
local STAGE = "S1_out_bf"
return {
  kind = "trainers",
  ns = "r12",
  list = {
    { id = "tova", name = "r12.tova_name", model = "pkx_traner_f_a1", stage = STAGE, prize = 5800,
      intro = "tova_intro", after = "tova_after", beaten = "tova_beaten",
      mons = { { species = 22, level = 56 }, { species = 85, level = 57 }, { species = 18, level = 58, item = 142 } } },   -- Fearow, Dodrio, Pidgeot
    { id = "grum", name = "r12.grum_name", model = "pkx_mania_a1", stage = STAGE, prize = 6100,
      intro = "grum_intro", after = "grum_after", beaten = "grum_beaten",
      mons = { { species = 76, level = 59 }, { species = 185, level = 59 }, { species = 208, level = 60, item = 141 } } },  -- Golem, Sudowoodo, Steelix
    { id = "sky", name = "r12.sky_name", model = "pkx_hunter_m_a1", stage = STAGE, prize = 6400,
      intro = "sky_intro", after = "sky_after", beaten = "sky_beaten",
      mons = { { species = 142, level = 61 }, { species = 207, level = 61 }, { species = 169, level = 62, item = 142 } } }, -- Aerodactyl, Gligar, Crobat
  },
}
