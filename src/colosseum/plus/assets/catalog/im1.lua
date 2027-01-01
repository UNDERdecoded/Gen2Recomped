-- COLOSSEUM+ asset library (IM1, 2026-12-31): the INSIDES made to match their buildings (data/models/library_im1.lua). Placed at the
-- room's origin (x 0, y 0, z 0, f 0); the room's ground record keeps the collision.
return {
  kind = "pieces", theme = "im1", title = "Insides that match their buildings (IM1 originals)",
  list = {
    { id = "obs_hall", model = "plus:lib_obs_hall_im1", title = "The Great Dome inside", tags = { "interior", "hall", "observatory", "round" }, coll = "none" },
    { id = "league_lobby", model = "plus:lib_league_lobby_im1", title = "Orre League lobby walls", tags = { "interior", "hall", "league", "marble" }, coll = "none" },
    { id = "league_long", model = "plus:lib_league_long_im1", title = "Orre League long hall walls", tags = { "interior", "hall", "league", "marble" }, coll = "none" },
    { id = "league_mid", model = "plus:lib_league_mid_im1", title = "Orre League hall walls", tags = { "interior", "hall", "league", "marble" }, coll = "none" },
    { id = "sigbox_hall", model = "plus:lib_sigbox_hall_im1", title = "Signal box inside: patched plate tower, gallery, ladders", tags = { "interior", "hall", "patched" }, coll = "none" },
    { id = "shed_hall", model = "plus:lib_shed_hall_im1", title = "Engine shed inside: patched plate walls", tags = { "interior", "hall", "patched" }, coll = "none" },
    { id = "signals_hall", model = "plus:lib_signals_hall_im1", title = "Signals hall inside: grey patched plate walls", tags = { "interior", "hall", "patched" }, coll = "none" },
    { id = "facet_hall", model = "plus:lib_facet_hall_im1", title = "The glass annex inside", tags = { "interior", "hall", "dome", "white" }, coll = "none" },
    { id = "league_champ", model = "plus:lib_league_champ_im1", title = "Orre League champion hall walls", tags = { "interior", "hall", "league", "marble" }, coll = "none" },
    { id = "league_fame", model = "plus:lib_league_fame_im1", title = "Orre League hall of fame walls", tags = { "interior", "hall", "league", "marble" }, coll = "none" },
  },
}
