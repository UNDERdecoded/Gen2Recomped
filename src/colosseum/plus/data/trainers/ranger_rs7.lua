-- COLOSSEUM+ RANGER round 4: the RUSTFANG diver of RANGER SPOT 7's quest (ranger_rs7). Original name, lines and team; the
-- battle model and stage are disc assets by reference. Level band: after gym 7 (R11's Lv 50-56 plus the badge's step).
return {
  kind = "trainers",
  ns = "ranger_rs7",
  list = {
    { id = "diver", name = "diver_name", model = "pkx_thief_m_a1", stage = "M1_out_bf", prize = 3100, lose = "whiteout",
      intro = "diver_intro", after = "diver_beaten", beaten = "diver_after",
      mons = { { species = 195, level = 60 }, { species = 224, level = 61 }, { species = 226, level = 62 } } },   -- Quagsire, Octillery, Mantine
  },
}