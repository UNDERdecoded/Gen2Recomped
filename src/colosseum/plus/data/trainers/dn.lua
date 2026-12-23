-- COLOSSEUM+ DAYNIGHT round 1: the NIGHT SHIFT trainers on the roads (COLOSSEUM_PLUS.md 44.3). Each stands where a road trainer
-- stands by day (daynight/DayData.SHIFTS) from 20:30 to 05:00; DayNight.apply sets their levels from that day trainer's top
-- level (+1 for the last) and lends them its battle model / stage. Species by the disc's index, original people.
return {
  kind = "trainers",
  ns = "dn",
  list = {
    { id = "night_owl", name = "night_owl_name", prize = 900, lose = "continue", intro = "owl_intro", after = "owl_after", beaten = "owl_beaten",
      mons = { { species = 163, level = 20 }, { species = 198, level = 21 } } },             -- Hoothoot, Murkrow
    { id = "moth_chaser", name = "moth_name", prize = 700, lose = "continue", intro = "moth_intro", after = "moth_after", beaten = "moth_beaten",
      mons = { { species = 48, level = 20 }, { species = 294, level = 20 }, { species = 386, level = 21 } } }, -- Venonat, Dustox, Volbeat
    { id = "lantern_hiker", name = "lantern_name", prize = 1000, lose = "continue", intro = "lantern_intro", after = "lantern_after", beaten = "lantern_beaten",
      mons = { { species = 170, level = 20 }, { species = 219, level = 20 }, { species = 171, level = 21 } } }, -- Chinchou, Magcargo, Lanturn
    { id = "stargazer", name = "celes_name", prize = 1100, lose = "continue", intro = "celes_intro", after = "celes_after", beaten = "celes_beaten",
      mons = { { species = 35, level = 20 }, { species = 178, level = 20 }, { species = 348, level = 21 } } }, -- Clefairy, Xatu, Lunatone
    { id = "night_rider", name = "rider_name", prize = 1200, lose = "continue", intro = "rider_intro", after = "rider_after", beaten = "rider_beaten",
      mons = { { species = 287, level = 20 }, { species = 215, level = 21 } } },             -- Mightyena, Sneasel
  },
}