-- COLOSSEUM+ RANGER round 1: the RUSTFANG trapper of RANGER SPOT 2's quest (ranger_rs2). Original name, lines and team;
-- the battle model and stage are disc assets by reference. Level band: the party just after gym 2 (16.2: Lv 30-40).
return {
  kind = "trainers",
  ns = "ranger_rs2",
  list = {
    { id = "trapper", name = "trapper_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 1200, lose = "whiteout",
      intro = "trapper_intro", after = "trapper_beaten", beaten = "trapper_after",
      mons = { { species = 48, level = 35 }, { species = 167, level = 35 }, { species = 207, level = 37 } } },   -- Venonat, Spinarak, Gligar
  },
}
