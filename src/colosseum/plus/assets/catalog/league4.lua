-- COLOSSEUM+ asset library (CPLUS-LEAGUE-4, 2026-12-25, "-- league4"): original pieces for THE ORRE LEAGUE HALL
-- (data/models/library_league4.lua, tools/colosseum_plus/assets/make_library_models_league4.py). Front = the field camera
-- (south) at f = 0. The hall's body and its portal share one origin (the front's middle, on the ground); the dome stands
-- on the attic (y 84, 58 u back); the stair's origin is its TOP edge (it runs 24 u toward the camera, 12 u down).
-- Collision: none here - the rooms block the building with ground.blocks (the reach audit reads those).
return {
  kind = "pieces", theme = "league4", title = "Original, league round 4 (the Orre League Hall)",
  list = {
    { id = "hall", model = "plus:lib_league_hall_lg4", title = "League Hall body (196 x 104 u, 72 u to the attic)", tags = { "league", "building", "sandstone", "glass", "grand" }, coll = "none" },
    { id = "portal", model = "plus:lib_league_portal_lg4", title = "League Hall portal (frontispiece, door opening 28 x 36 u)", tags = { "league", "building", "door", "marble", "grand" }, coll = "none" },
    { id = "dome", model = "plus:lib_league_dome_lg4", title = "League Hall glass dome (r 44 u, beacon at ~95 u)", tags = { "league", "dome", "glass", "beacon", "grand" }, coll = "none" },
    { id = "tower", model = "plus:lib_league_tower_lg4", title = "League Hall corner tower (30 u square, 136 u tall)", tags = { "league", "tower", "sandstone", "banner", "grand" }, coll = "none" },
    { id = "stair", model = "plus:lib_league_stair_lg4", title = "Grand stair (80 u wide, 12 u rise over 24 u, braziers)", tags = { "league", "stair", "steps", "marble", "fire" }, coll = "none" },
    { id = "pylon", model = "plus:lib_league_pylon_lg4", title = "Processional pylon (fire bowl, banner; 50 u)", tags = { "league", "pillar", "fire", "banner", "way" }, coll = { "cyl", r = 6 } },
  },
}
