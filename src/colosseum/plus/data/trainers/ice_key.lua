-- COLOSSEUM+ NORTHERN ICE REGION, round 1: the key quest's trainer (ns "ice_key": a quest fights only its own trainers) -
-- VAULT DIGGER ORRIN, RIME's Snagem crew of the plan's LQ11 (new character; the disc's thief battle model by reference).
return {
  kind = "trainers",
  ns = "ice_key",
  list = {
    -- the key quest's vault digger (Snagem; RIME's crew of the plan's LQ11)
    { id = "orrin", name = "ice_key.orrin_name", model = "pkx_thief_m_a1", stage = "D2_valley_1_bf", prize = 6400, lose = "continue",
      mons = { { species = 208, level = 55 }, { species = 76, level = 55 }, { species = 28, level = 55 }, { species = 347, level = 56 } } }, -- Steelix, Golem, Sandslash, Glalie
  },
}
