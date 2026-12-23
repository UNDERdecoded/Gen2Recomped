-- COLOSSEUM+ asset library (POSTGAME round 13, 2026-12-22): original pieces for R7 THE RAIL LINE (data/models/library_pg13.lua,
-- tools/colosseum_plus/assets/make_library_models_pg13.py). Front = the field camera (south) at f = 0; the line pieces run along X.
return {
  kind = "pieces", theme = "pg13", title = "Original, postgame 13 (R7's freight line)",
  list = {
    { id = "rail_bank", model = "plus:lib_rail_bank_pg13", title = "Freight line on its embankment (128 u along X)", tags = { "rail", "track", "railway", "desert" }, coll = "none" },
    { id = "rail_trestle", model = "plus:lib_rail_trestle_pg13", title = "Timber trestle span (96 u along X, deck 30 u up)", tags = { "rail", "bridge", "trestle", "timber" }, coll = "none" },
    { id = "tunnel_portal", model = "plus:lib_tunnel_portal_pg13", title = "Tunnel portal (the line runs in at +X)", tags = { "rail", "tunnel", "stone", "arch" }, coll = { "box", w = 70, d = 20 } },
    { id = "signal_box", model = "plus:lib_signal_box_pg13", title = "Signal box (brick base, timber cabin, outside stair)", tags = { "rail", "building", "signal", "camp" }, coll = { "box", w = 32, d = 20 } },
  },
}
