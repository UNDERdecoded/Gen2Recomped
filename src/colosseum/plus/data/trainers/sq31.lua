-- COLOSSEUM+ LEGENDS round 9: SQ31 "Zone Breaker" - CASS (a new character) on Echo Ridge's high meadow. Lv 36-38 (DEX's
-- mtb_trails band 34-40). Species by the disc's index (Gen 1-2 = their dex numbers).
return {
  kind = "trainers",
  ns = "sq31",
  list = {
    { id = "cass", name = "cass_name", model = "pkx_sport_m_a1", stage = "D2_valley_1_bf", prize = 1520, lose = "continue",
      intro = "cass_intro", after = "cass_after",
      mons = { { species = 106, level = 35 }, { species = 125, level = 34 }, { species = 237, level = 36 } } }, -- (round 9 play: 36-38 whited out the Dakim-point party after two trail battles)
  },
}
