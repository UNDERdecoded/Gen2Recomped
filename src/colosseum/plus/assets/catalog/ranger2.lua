-- COLOSSEUM+ asset library (RANGER round 2, 2026-12-24, "-- ranger2"): original pieces for the RANGER SPOT quests
-- (data/models/library_ranger2.lua, tools/colosseum_plus/assets/make_library_models_ranger2.py). Front = the field camera
-- (south) at f = 0.
return {
  kind = "pieces", theme = "ranger2", title = "Original, ranger round 2 (the ranger posts' kit)",
  list = {
    { id = "flare_case", model = "plus:lib_flare_case_rg2", title = "Signal flare case (ranger green, lid sprung, red flares)", tags = { "ranger", "camp", "desert", "case" }, coll = "none" },
    { id = "bramble", model = "plus:lib_bramble_rg4", title = "Dry thorn thicket (dead canes, hooked thorns, dead leaves)", tags = { "ranger", "bramble", "thorn", "brush", "dead", "desert" }, coll = { "cyl", r = 13 } }, -- ranger4: the `bramble` obstacle (ranger/RangerObstacles)
  },
}
