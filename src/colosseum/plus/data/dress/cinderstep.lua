-- COLOSSEUM+ round 12: CINDERSTEP's interiors dressed with the interior kit (assets/Furnish styles; COLOSSEUM_PLUS.md
-- 16.17, the game's interior rule 16.4a: the south side open, the way in there). Plain data (assets/Dress).
return {
  kind = "dress_list",
  list = {
    { kind = "dress", room = "plus:cinder_pc", furnish = "pc_agate" },
    { kind = "dress", room = "plus:cinder_mart", furnish = "mart_wood" },
    { kind = "dress", room = "plus:cinder_kiln", furnish = "agate_home",
      props = { { id = "kiln_crates", piece = "interiors.barrel_crate", x = -40, y = 0, z = 14, f = 90 } } },
    { kind = "dress", room = "plus:cinder_glass", furnish = "phenac_home" },
    { kind = "dress", room = "plus:cinder_lodge", furnish = "agate_herbs" },
  },
}
