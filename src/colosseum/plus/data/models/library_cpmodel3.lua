-- COLOSSEUM+ asset library (CPLUS-MODELS-3, 2026-12-29, "-- cpmodel3"): steel signs with their own wording (listed by
-- assets/catalog/labkit.lua) and the FAR versions ("<id>_lod", drawn by assets/PieceLod instead of <id> at a distance; same
-- pictures, fewer triangles) of this round's pieces and of MODELS-1's twenty. Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpmodel3.py (seeded; no disc data).
local list = {
  { id = "lib_sign_dock", file = "models/lib_sign_dock_cpm3.glb", title = "LIB-M3: Steel sign DOCK (landing pad)" },
  { id = "lib_sign_slides", file = "models/lib_sign_slides_cpm3.glb", title = "LIB-M3: Steel sign SLIDES (moving floors)" },
  { id = "lib_sign_cells", file = "models/lib_sign_cells_cpm4.glb", title = "LIB-M3: Steel sign CELLS" }, -- cpmodel4: painted over, as its text says (HOLDING STORE under KEEP OUT - C.)
  { id = "lib_sign_hall", file = "models/lib_sign_hall_cpm3.glb", title = "LIB-M3: Steel sign HALL" },
  { id = "lib_sign_tower", file = "models/lib_sign_tower_cpm3.glb", title = "LIB-M3: Steel sign TOWER (mast)" },
}
for _, n in ipairs({ "cr_hull_section", "cr_hull_bow", "cr_hull_stern", "cr_bridge", "gl_shards", "gl_spire", "gl_wall", "gl_dais", "or1_snow_rock", "village_sign", "road_gate_post", "shadow_lamp", "canvas_awning",
  "rope_coil", "gym_emblem", "ruin_column", "scope_small", "stone_bench", "standing_stone", "campfire", "bones", "net_rack", "barnacle_rock", "cr_gauge_panel", "coral_rock", "fallen_log", "cactus_barrel", "rowboat",
  "produce_crates", "fish_crates", "vent_valve", "gym_sign", "badge_plinth" }) do
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = "models/lib_" .. n .. (n == "stone_bench" and "_lod_mi1.glb" --[[ mi1 ]] or n == "rowboat" and "_lod_oc1.glb" --[[ ocean1 ]] or "_lod_cpm3.glb"), title = "LIB-M3: far version of lib_" .. n }
end
return { kind = "models", list = list }
