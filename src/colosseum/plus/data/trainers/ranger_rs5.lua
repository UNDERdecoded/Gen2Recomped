-- COLOSSEUM+ RANGER round 4: the RUSTFANG firebug of RANGER SPOT 5's quest (ranger_rs5). Original name, lines and team;
-- the battle model and stage are disc assets by reference. Level band: R10's (Lv 52-58), after gym 5.
return {
  kind = "trainers",
  ns = "ranger_rs5",
  list = {
    { id = "firebug", name = "firebug_name", model = "pkx_thief_m_a1", stage = "M2_out_bf", prize = 2600, lose = "whiteout",
      intro = "firebug_intro", after = "firebug_beaten", beaten = "firebug_after",
      mons = { { species = 218, level = 55 }, { species = 228, level = 56 }, { species = 126, level = 57 } } },   -- Slugma, Houndour, Magmar
  },
}