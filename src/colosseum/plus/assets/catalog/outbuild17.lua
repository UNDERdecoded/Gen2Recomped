-- COLOSSEUM+ asset library (BUILD round 17, 2026-12-24, tag "-- build17"): ORRE OUTPOSTS' new gathering nodes
-- (data/models/library_b17.lua, tools/colosseum_plus/assets/make_library_models_b17.py). Origin = the footprint's middle at the
-- bottom. light = none (baked); collision = none here (the node's own circle: outpost/Outpost.buildNodes, OutpostData17 r).
return {
  kind = "pieces", theme = "outbuild17", title = "Original, build 17 (Orre Outposts route resource nodes)",
  list = {
    { id = "boulder_big", model = "plus:lib_boulder_big_b17", title = "Granite boulder", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "ore_rich", model = "plus:lib_ore_rich_b17", title = "Rich iron seam", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "coal_seam", model = "plus:lib_coal_seam_b17", title = "Coal seam", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "gravel_bed", model = "plus:lib_gravel_bed_b17", title = "Gravel bed", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "cactus", model = "plus:lib_cactus_b17", title = "Barrel cactus cluster", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "log", model = "plus:lib_log_b17", title = "Fallen log", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "driftwood", model = "plus:lib_driftwood_b17", title = "Driftwood tangle", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "quartz", model = "plus:lib_quartz_b17", title = "Frost quartz", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
    { id = "scrap", model = "plus:lib_scrap_b17", title = "Scrap heap", tags = { "outpost", "node" }, coll = "none", light = { none = true } },
  },
}
