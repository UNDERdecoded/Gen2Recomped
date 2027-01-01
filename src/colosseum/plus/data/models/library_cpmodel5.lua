-- COLOSSEUM+ asset library (CPLUS-MODELS-5, 2026-12-29, "-- cpmodel5"): the FAR versions ("<id>_lod", drawn by assets/PieceLod
-- instead of <id> at a distance; same pictures, fewer triangles) of the fifth batch's pieces. The pieces themselves stay listed
-- in their own libraries (files *_cpm5.glb). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpmodel5.py
-- (seeded; no disc data).
local list = {}
for _, n in ipairs({ "coast_cliff", "dune_skirt", "crag_spur", "j1_pillar_36", "j1_pillar_54", "shoring_frame_lg3", "crystal_spine", "crystal_cluster", "cr_piston", "rb1_board" }) do
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = "models/lib_" .. n .. (n == "coast_cliff" and "_lod_oc1.glb" --[[ ocean1 ]] or "_lod_cpm5.glb"), title = "LIB-M5: far version of lib_" .. n }
end
return { kind = "models", list = list }
