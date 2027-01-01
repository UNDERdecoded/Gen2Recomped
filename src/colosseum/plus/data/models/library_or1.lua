-- COLOSSEUM+ asset library (OFFROAD round 1, 2026-12-22): ORIGINAL models made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_or1.py (seeded; no disc data, no game art) for the land beside and beyond
-- the open roads (road/RoadOffroad1): a power pylon, a dead tree, ground patches (scrub / rock scatter), snow rocks and
-- snow pines for the Northreach, a broken sandstone arch, ranch fence posts. Origin = the foot on the ground; front -Y.
return {
  kind = "models",
  list = {
    { id = "lib_or1_pylon", file = "models/lib_or1_pylon_ms4.glb", title = "LIB-OR1: Steel lattice power pylon" },
    { id = "lib_or1_dead_tree", file = "models/lib_or1_dead_tree_cpm7.glb", title = "LIB-OR1: Dead desert tree" }, -- cpmodel7
    { id = "lib_or1_scrub_patch", file = "models/lib_or1_scrub_patch_cpm7.glb", title = "LIB-OR1: Scrub / dry grass / pebble patch" }, -- cpmodel7
    { id = "lib_or1_rock_scatter", file = "models/lib_or1_rock_scatter_cpm7.glb", title = "LIB-OR1: Half-buried rock scatter" }, -- cpmodel7
    { id = "lib_or1_snow_rock", file = "models/lib_or1_snow_rock_cpm3.glb", title = "LIB-OR1: Snow-capped boulder group" }, -- cpmodel3
    { id = "lib_or1_snow_pine", file = "models/lib_or1_snow_pine.glb", title = "LIB-OR1: Snow-laden conifer" },
    { id = "lib_or1_ruin_arch", file = "models/lib_or1_ruin_arch_cpm6.glb", title = "LIB-OR1: Broken sandstone arch" }, -- cpmodel6
    { id = "lib_or1_fence_posts", file = "models/lib_or1_fence_posts_ms5.glb", title = "LIB-OR1: Ranch fence posts" },
  },
}
