-- COLOSSEUM+ asset library (ROAD-HM round 2, 2026-12-22): ORIGINAL per-biome cave mouths (data/models/library_rh2.lua, made by
-- tools/colosseum_plus/assets/make_library_models_rh2.py). Every model's front faces the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "road_rh2", title = "Road cave mouths per biome (ROAD-HM r2 originals)",
  list = {
    { id = "cave_mouth_snow", model = "plus:lib_cave_mouth_rh2_snow", title = "Cave mouth in frost rock under snow (icicles, timber frame)", tags = { "cave", "mouth", "tunnel", "entrance", "rock", "snow", "ice" }, coll = "none" },
    { id = "cave_mouth_moss", model = "plus:lib_cave_mouth_rh2_moss", title = "Cave mouth in mossy rock (hanging ferns, timber frame)", tags = { "cave", "mouth", "tunnel", "entrance", "rock", "moss", "green" }, coll = "none" },
    { id = "cave_mouth_salt", model = "plus:lib_cave_mouth_rh2_salt", title = "Cave mouth in pale salt rock (salt crust, timber frame)", tags = { "cave", "mouth", "tunnel", "entrance", "rock", "salt" }, coll = "none" },
  },
}
