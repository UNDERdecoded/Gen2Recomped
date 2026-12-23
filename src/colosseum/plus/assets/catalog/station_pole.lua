-- COLOSSEUM+ asset library (POLISH E, 2026-12-21): ORIGINAL models (data/models/library_pole.lua, made by
-- tools/colosseum_plus/assets/make_library_models_pole.py). Every model's front faces the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "station_pole", title = "Original, POLISH E (station shutters, shore life)",
  list = {
    { id = "shore_life", model = "plus:lib_shore_life_pole", title = "Shore life cluster (starfish, shells, anemones; beaches / tide pools / reef / wreck)", tags = { "sea", "shore", "beach", "marine", "decor" }, coll = "none" }, -- polishE2
    { id = "blast_shutter", model = "plus:lib_shutter_pole", title = "Steel blast shutter (60 u; station / lab / dome gates)", tags = { "gate", "door", "shutter", "steel", "station", "lab" }, coll = "none" },
  },
}
