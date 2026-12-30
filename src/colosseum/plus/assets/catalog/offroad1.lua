-- COLOSSEUM+ asset library (OFFROAD round 1, 2026-12-22): ORIGINAL models (data/models/library_or1.lua, made by
-- tools/colosseum_plus/assets/make_library_models_or1.py) for the land beside and beyond the roads (road/RoadOffroad1).
-- Every model's front faces the field camera (south) at f = 0; origin = its foot on the ground.
return {
  kind = "pieces", theme = "offroad1", title = "Off-road land (OFFROAD 1 originals)",
  list = {
    { id = "pylon", model = "plus:lib_or1_pylon", title = "Steel lattice power pylon (150 u, insulator strings)", tags = { "pylon", "power", "tower", "industrial", "landmark" }, coll = { "box", w = 30, d = 30 } },
    { id = "dead_tree", model = "plus:lib_or1_dead_tree", title = "Dead desert tree (gnarled, bare branches)", tags = { "tree", "dead", "desert", "canyon" }, coll = { "cyl", r = 4 } },
    { id = "bare_trunk", model = "plus:lib_or1_dead_tree", title = "Bare trunk (no branches; drawn as a procedural snag by foliage/FieldFoliage, the dead tree model as its fallback)", tags = { "tree", "dead", "desert", "canyon", "wood" }, coll = { "cyl", r = 4 } }, -- cpres1: a wood source with no branches
    { id = "scrub_patch", model = "plus:lib_or1_scrub_patch", title = "Low scrub, dry grass and pebble patch (56 u)", tags = { "scrub", "grass", "desert", "ground", "patch" }, coll = "none" },
    { id = "rock_scatter", model = "plus:lib_or1_rock_scatter", title = "Half-buried red rock scatter (64 u)", tags = { "rock", "scatter", "desert", "canyon", "ground" }, coll = { "cyl", r = 8 } },
    { id = "snow_rock", model = "plus:lib_or1_snow_rock", title = "Snow-capped granite boulder group with a drift", tags = { "rock", "snow", "ice", "boulder" }, coll = { "cyl", r = 14 } },
    { id = "snow_pine", model = "plus:lib_or1_snow_pine", title = "Snow-laden conifer", tags = { "tree", "pine", "snow", "ice", "forest" }, coll = { "cyl", r = 6 } },
    { id = "ruin_arch", model = "plus:lib_or1_ruin_arch", title = "Broken sandstone arch with a wall stub and fallen blocks", tags = { "ruin", "arch", "stone", "desert", "landmark" }, coll = { "box", w = 80, d = 18 } },
    { id = "fence_posts", model = "plus:lib_or1_fence_posts", title = "Leaning ranch fence posts with sagging wire (96 u)", tags = { "fence", "ranch", "post", "wire", "desert" }, coll = "none" },
  },
}
