-- COLOSSEUM+ RANGER round 4: the RUSTFANG smoke-bomber of RANGER SPOT 6's quest (ranger_rs6). Original name, lines and
-- team; the battle model and stage are disc assets by reference. Level band: R12's (Lv 56-62), after gym 6.
return {
  kind = "trainers",
  ns = "ranger_rs6",
  list = {
    { id = "smoker", name = "smoker_name", model = "pkx_thief_m_a1", stage = "M3_out_bf", prize = 2900, lose = "whiteout",
      intro = "smoker_intro", after = "smoker_beaten", beaten = "smoker_after",
      mons = { { species = 109, level = 58 }, { species = 198, level = 59 }, { species = 110, level = 60 } } },   -- Koffing, Murkrow, Weezing
  },
}