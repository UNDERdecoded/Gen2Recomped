-- COLOSSEUM+ asset library (POSTGAME round 10, 2026-12-22): original pieces for R13 THE STAR TRAIL (E8's road segment;
-- data/models/library_pg10.lua, tools/colosseum_plus/assets/make_library_models_pg10.py). Front = the field camera (south)
-- at f = 0: the van's door side and awning face it; the van runs along X (the cab at +X).
return {
  kind = "pieces", theme = "pg10", title = "Original, postgame 10 (R13's stargazers' camp)",
  list = {
    { id = "star_van", model = "plus:lib_star_van_pg10", title = "Stargazers' van (roof telescope, striped awning, chart table)", tags = { "vehicle", "van", "desert", "camp", "astronomy" }, coll = { "box", w = 54, d = 22 } },
    { id = "meteor_core", model = "plus:lib_meteor_core_pg11", title = "The fallen stone, half-buried, glowing", tags = { "meteorite", "crater", "space" }, coll = { "cyl", r = 26 } },
  },
}
