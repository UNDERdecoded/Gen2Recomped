-- COLOSSEUM+ RANGER round 1: the RUSTFANG blaster of RANGER SPOT 1's quest (ranger_rs1). Original name, lines and team;
-- the battle model and stage are disc assets by reference. Level band: the party just after gym 1 (16.2: Lv 29-33).
return {
  kind = "trainers",
  ns = "ranger_rs1",
  list = {
    { id = "blaster", name = "blaster_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 960, lose = "whiteout",
      intro = "blaster_intro", after = "blaster_beaten", beaten = "blaster_after",
      mons = { { species = 74, level = 30 }, { species = 100, level = 31 }, { species = 75, level = 32 } } },   -- Geodude, Voltorb, Graveler
  },
}
