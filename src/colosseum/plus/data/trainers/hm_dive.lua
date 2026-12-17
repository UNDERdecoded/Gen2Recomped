-- COLOSSEUM+ round 11: the net thief of CORA's quest (hm_dive). Original name, lines and team; the battle model and
-- the stage are disc assets by reference.
return {
  kind = "trainers",
  ns = "hm_dive",
  list = {
    { id = "thief", name = "thief_name", model = "pkx_thief_m_a2", stage = "M1_out_bf", prize = 2400, lose = "whiteout",
      intro = "thief_intro", after = "thief_beaten", beaten = "thief_after",
      mons = { { species = 327, level = 63, moves = { 152, 242, 14, 57 } }, { species = 73, level = 64, moves = { 188, 57, 132, 92 } } } }, -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Surf), Tentacruel (Sludge Bomb, Surf, Constrict, Toxic)
  },
}
