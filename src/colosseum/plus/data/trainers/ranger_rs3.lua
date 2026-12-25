-- COLOSSEUM+ RANGER round 3: the RUSTFANG cable cutter of RANGER SPOT 3's quest (ranger_rs3). Original name, lines and
-- team; the battle model and stage are disc assets by reference. Level band: the party just after gym 3 (16.2).
return {
  kind = "trainers",
  ns = "ranger_rs3",
  list = {
    { id = "peon", name = "peon_name", model = "pkx_thief_m_a1", stage = "M1_out_bf", prize = 1500, lose = "whiteout",
      intro = "peon_intro", after = "peon_beaten", beaten = "peon_after",
      mons = { { species = 109, level = 39 }, { species = 82, level = 40 }, { species = 198, level = 41 } } },   -- Koffing, Magneton, Murkrow
  },
}
