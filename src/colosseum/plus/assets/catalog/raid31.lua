-- COLOSSEUM+ asset library (LEGENDS round 31, 2026-12-22): PROF. HALDANE's research camp + the SHADOW RAID beacon on CINDERSTEP
-- (data/models/library_l31.lua, tools/colosseum_plus/assets/make_library_models_l31.py). Front = the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "raid31", title = "Original, the research camp and the raid beacon (LEGENDS r31)",
  list = {
    { id = "rs_scope", model = "plus:lib_rs_scope", title = "Field refractor on an equatorial tripod", tags = { "telescope", "tripod", "research", "camp", "brass" }, coll = { "cyl", r = 8 } },
    { id = "rs_tent", model = "plus:lib_rs_tent", title = "Canvas wall tent with a porch (research camp)", tags = { "tent", "camp", "canvas", "research" }, coll = { "box", w = 32, d = 32 } },
    { id = "raid_beacon", model = "plus:lib_raid_beacon", title = "The RAID BEACON (Shadow raids)", tags = { "beacon", "raid", "shadow", "crystal", "obelisk", "landmark" }, coll = { "cyl", r = 11 } },
  },
}