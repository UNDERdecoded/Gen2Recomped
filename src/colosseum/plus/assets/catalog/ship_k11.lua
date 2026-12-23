-- COLOSSEUM+ asset library (KYOGRE round 11, 2026-12-22): original ship pieces (data/models/library_k11.lua,
-- make_library_models_k11.py). Front = the field camera (south) at f = 0. The companion ladder climbs along +X.
return {
  kind = "pieces", theme = "ship_k11", title = "Original, KYOGRE r11 (ship ladders, keel breach, mast foot)",
  list = {
    { id = "companion_ladder", model = "plus:lib_ship_ladder_k11", title = "Companion ladder up to an open hatch (climbs east)", tags = { "ship", "ladder", "stair", "hatch", "hold" }, coll = { "box", w = 40, d = 22 } },
    { id = "rope_ladder", model = "plus:lib_rope_ladder_k11", title = "Rope ladder from a breach in a keel (74 u)", tags = { "ship", "ladder", "rope", "keel", "cave" }, coll = "none" },
    { id = "keel_breach", model = "plus:lib_keel_breach_k11", title = "Breach in a hold's floor, the ladder going down", tags = { "ship", "hole", "ladder", "hold" }, coll = "none" },
    { id = "mast_foot", model = "plus:lib_mast_foot_k11", title = "Mast foot with fife rail and belaying pins (96 u)", tags = { "ship", "mast", "rail", "hold" }, coll = { "box", w = 30, d = 30 } },
  },
}
