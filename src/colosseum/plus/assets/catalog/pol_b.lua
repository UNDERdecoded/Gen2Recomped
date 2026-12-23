-- COLOSSEUM+ asset library (POLISH B, 2026-12-21): original pieces for polish B's rooms (data/models/library_polB.lua,
-- make_library_models_polB.py). Front = the field camera (south) at f = 0; the handcar runs along X.
return {
  kind = "pieces", theme = "pol_b", title = "Original, polish B (rail handcar)",
  list = {
    { id = "handcar", model = "plus:lib_handcar_polB", title = "Rail handcar (pump stand, walking beam)", tags = { "rail", "handcar", "vehicle", "mine", "freight" }, coll = { "box", w = 34, d = 16 } },
  },
}
