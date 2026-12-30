-- COLOSSEUM+ asset library (CPLUS-LEAGUE-3, 2026-12-25, "-- league3"): original pieces for VICTORY ROAD
-- (data/models/library_league3.lua, tools/colosseum_plus/assets/make_library_models_league3.py). Front = the field camera
-- (south) at f = 0; the set spans X (70 u clear between the posts).
return {
  kind = "pieces", theme = "league3", title = "Original, league round 3 (Victory Road's shoring)",
  list = {
    { id = "shoring_frame", model = "plus:lib_shoring_frame_lg3", title = "Mine shoring set (posts, cap beam, wedges, lantern)", tags = { "mine", "cave", "timber", "shoring", "ranger" }, coll = "none" },
    { id = "shoring_boards", model = "plus:lib_shoring_boards_lg3", title = "Shoring lagging (planks, X braces, rubble)", tags = { "mine", "cave", "timber", "shoring", "barrier" }, coll = "none" },
  },
}
