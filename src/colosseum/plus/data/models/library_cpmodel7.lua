-- COLOSSEUM+ asset library (CPLUS-MODELS-7, 2026-12-29, "-- cpmodel7"): the FAR versions ("<id>_lod", drawn by assets/PieceLod
-- instead of <id> at a distance; same pictures, fewer triangles) of the seventh batch's pieces. The pieces themselves stay listed
-- in their own libraries (files *_cpm7.glb). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpmodel7.py
-- (seeded; no disc data).
local list = {}
for _, n in ipairs({ "aerie_dais_ci4", "aerie_dais_det_ci5", "aerie_debris_ci4", "aerie_debris_det_ci5", "cps1_marble_round", "cps1_ice_round", "cps1_crystal_tiered", "cps1_bronze_round",
  "cps1_bronze_square", "cps1_alloy_tiered", "cps1_sand_ruin", "cps1_stone_ruin", "or1_scrub_patch", "or1_rock_scatter", "or1_dead_tree", "orre_oak" }) do
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = "models/lib_" .. n .. "_lod_cpm7.glb", title = "LIB-M7: far version of lib_" .. n }
end
return { kind = "models", list = list }
