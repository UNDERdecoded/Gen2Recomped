-- COLOSSEUM+ asset library (CPLUS-MODELS-2, 2026-12-29, "-- cpmodel2"): NEW original pieces for labs and clinics (listed by
-- assets/catalog/labkit.lua) and the FAR versions ("<id>_lod", drawn by assets/PieceLod instead of <id> at a distance; same
-- pictures, about a third of the triangles). Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpmodel2.py (seeded; no disc data).
local list = {
  { id = "lib_lab_sign", file = "models/lib_lab_sign_cpm2.glb", title = "LIB-M2: Lab sign (steel board on two posts)" },
  { id = "lib_lab_column", file = "models/lib_lab_column_cpm2.glb", title = "LIB-M2: Sample column (lit fluid in glass)" },
  { id = "lib_lab_scanner", file = "models/lib_lab_scanner_cpm2.glb", title = "LIB-M2: Ring scanner with a slide bed" },
  { id = "lib_lab_core", file = "models/lib_lab_core_cpm2.glb", title = "LIB-M2: Power core (three field coils)" },
  { id = "lib_lab_crate", file = "models/lib_lab_crate_mi1.glb", title = "LIB-M2: Transit case (stackable)" },
  { id = "lib_sick_bed", file = "models/lib_sick_bed_cpm2.glb", title = "LIB-M2: Clinic bed with a drip stand" },
}
for _, n in ipairs({ "mesa_wall", "crag_wall", "gl_arch", "gl_statue", "gl_statue_lit", "gl_mirror", "gl_node", "gl_node_lit", "gl_console", "wagon", "roof_tank", "hay_bales", "camp_tent",
  "meteorite", "cr_racks", "trough", "cr_case", "incubator_rack", "lab_column", "lab_scanner", "lab_core", "sick_bed" }) do
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = "models/lib_" .. n .. ((n == "wagon" or n == "trough") and "_lod_mv1.glb" or "_lod_cpm2.glb") --[[ mv1: re-made with their full models ]], title = "LIB-M2: far version of lib_" .. n }
end
return { kind = "models", list = list }
