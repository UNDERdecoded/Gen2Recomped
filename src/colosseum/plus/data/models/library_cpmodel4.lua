-- COLOSSEUM+ asset library (CPLUS-MODELS-4, 2026-12-29, "-- cpmodel4"): the FAR versions ("<id>_lod", drawn by assets/PieceLod
-- instead of <id> at a distance; same pictures, fewer triangles) of the fourth batch's pieces. The pieces themselves stay listed
-- in their own libraries (files *_cpm4.glb). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpmodel4.py
-- (seeded; no disc data).
local list = {}
for _, n in ipairs({ "salv_strata_cps3", "mesa_spur", "gulch_bank_pg17", "j1_spoil", "meteor_core_pg11", "aerie2_cradle_cpa2", "league_hall_lg4", "cr_deck_rail", "i9_timberset", "i9_lantern",
  "i9_crystal_m", "i9_crystal_l", "dragon_spine", "roost_nest", "stone_sledge", "gl_fulgurite", "seaweed", "kelp_tall" }) do
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = n == "league_hall_lg4" and "models/lib_league_hall_lod_ms3.glb" --[[ ms3: the far version of the re-made hall ]] or "models/lib_" .. n .. ((n == "seaweed" or n == "kelp_tall") and "_lod_uw1.glb" --[[ under1 ]] or "_lod_cpm4.glb"), title = "LIB-M4: far version of lib_" .. n }
end
return { kind = "models", list = list }
