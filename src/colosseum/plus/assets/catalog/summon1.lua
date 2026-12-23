-- COLOSSEUM+ asset library (SUMMON round 1, 2026-12-22): THE SUMMONING SIGNAL's original piece (data/models/library_sm1.lua,
-- tools/colosseum_plus/assets/make_library_models_sm1.py). Front = the field camera (south) at f = 0 (the lectern side).
-- Collision: the outpost gives a placed piece its own footprint circles (plus/outpost).
return {
  kind = "pieces", theme = "summon1", title = "Original, summon 1 (the Summoning Signal)",
  list = {
    { id = "signal", model = "plus:lib_summon_signal_sm1", title = "Summoning signal (stone dais, rune posts, braziers, obelisk with a crystal, lectern)", tags = { "outpost", "build", "summon" }, coll = "none" },
    { id = "altar", model = "plus:lib_summon_altar_sm1", title = "Roadside summoning altar (cracked stone circle, standing stones and lintel with a crystal, lectern stone)", tags = { "road", "summon" }, coll = "none" }, -- summon2
  },
}
