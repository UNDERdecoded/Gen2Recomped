-- COLOSSEUM+ RANGER round 3: the RUSTFANG netter of RANGER SPOT 4's quest (ranger_rs4). Original name, lines and team;
-- the battle model and stage are disc assets by reference. Level band: the party just after gym 4 (16.2).
return {
  kind = "trainers",
  ns = "ranger_rs4",
  list = {
    { id = "netter", name = "netter_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 1800, lose = "whiteout",
      intro = "netter_intro", after = "netter_beaten", beaten = "netter_after",
      mons = { { species = 73, level = 45 }, { species = 195, level = 45 }, { species = 224, level = 47 } } },   -- Tentacruel, Quagsire, Octillery
  },
}
