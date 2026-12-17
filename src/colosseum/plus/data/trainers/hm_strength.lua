-- COLOSSEUM+ round 9: the scrap thief of OLD HENNICK's quest (hm_strength). Original name, lines and team;
-- the battle model and stage are disc assets by reference.
return {
  kind = "trainers",
  ns = "hm_strength",
  list = {
    { id = "thief", name = "thief_name", model = "pkx_thief_m_a1", stage = "S1_out_bf", prize = 900, lose = "whiteout",
      intro = "thief_intro", after = "thief_beaten", beaten = "thief_after",
      mons = { { species = 88, level = 31 }, { species = 109, level = 32 } } },   -- Grimer, Koffing
  },
}
