-- COLOSSEUM+ asset library (CPLUS-PLACES-1, 2026-12-27, "-- cpplaces1"): THE THREE CROWNS' room sizes of the post-credits montage's
-- OWN models. No new .glb: each entry points at a montage model (library_cpworld3 / cpworld4, the intro's hunter gunship of
-- library_cpintro12) with the per-model `scale` (PlusModelImport) the room needs - a room prop cannot scale an original model
-- (assets/Pieces.fieldModel draws it at its own size), and the montage's kit models are unit-sized (intro/CpcWorld scales them
-- per placement). Pieces: assets/catalog/crowns.lua; room: data/rooms/three_crowns.lua.
local L = { kind = "models", list = {} }
local function add(id, file, scale, title) L.list[#L.list + 1] = { id = id, file = "models/" .. file .. ".glb", scale = scale, title = "LIB-CPPLACES1: " .. title } end
-- cpcmod2: the perches re-made (make_library_models_cpcmod2.py), same radius and top + far versions; PlusModelImport.CPCMOD2 = false -> the older files
add("lib_cr_perch_snow_cpp1", "lib_perch_snow_cpw8", 24, "the RIMEFROST perch at room size (montage model x24)") -- cpcmod2
add("lib_cr_perch_cpp1", "lib_perch_cpw8", 24, "the storm / fire perch at room size (x24)") -- cpcmod2
add("lib_cr_perch_storm_cpp1", "lib_perch_storm_cpw8", 24, "the THUNDERHEAD perch, dark storm slate (x24)") -- cpplaces2 cpcmod2
add("lib_cr_perch_ember_cpp1", "lib_perch_ember_cpw8", 24, "the EMBER perch, scorched basalt (x24)") -- cpplaces2 cpcmod2
for _, k in ipairs({ "snow_", "", "storm_", "ember_" }) do add("lib_cr_perch_" .. k .. "cpp1_lod", "lib_perch_" .. k .. "lod_cpw8", 24, "far version of the perch (x24)") end -- cpcmod2
add("lib_cr_icespire_a_cpp1", "lib_icespire_a_cpw3", 34, "ice crystal cluster A (x34)")
add("lib_cr_icespire_b_cpp1", "lib_icespire_b_cpw3", 24, "ice crystal cluster B (x24)")
add("lib_cr_thunderspike_a_cpp1", "lib_thunderspike_a_cpw3", 30, "storm-rock spike A (x30)")
add("lib_cr_thunderspike_b_cpp1", "lib_thunderspike_b_cpw3", 20, "storm-rock spike B (x20)")
add("lib_cr_obsidian_a_cpp1", "lib_obsidian_a_cpw3", 30, "obsidian blade cluster A (x30)")
add("lib_cr_obsidian_b_cpp1", "lib_obsidian_b_cpw3", 20, "obsidian blade cluster B (x20)")
add("lib_cr_drift_a_cpp1", "lib_drift_a_cpw3", 26, "snow drift A (x26)")
add("lib_cr_drift_b_cpp1", "lib_drift_b_cpw3", 20, "snow drift B (x20)")
add("lib_cr_smoke_cpp1", "lib_smoke_cpw3", 30, "smoke column (x30)")
add("lib_cr_crate_cpp1", "lib_crate_a_mv1", 5, "hunters' supply crate (x5)") -- mv1 (the cutscenes keep the light lib_crate_a_cpw3: they are at their vertex limit)
add("lib_cr_fieldcase_cpp1", "lib_crate_b_mv1", 5, "hunters' ribbed field case (x5)") -- mv1
add("lib_cr_dometent_cpp1", "lib_dometent_a_cpw3", 14, "hunters' dome tent (x14)")
add("lib_cr_mast_cpp1", "lib_mast_cpw4", 0.8, "lattice lightning mast part 1 (x0.8)")
add("lib_cr_mast_b_cpp1", "lib_mast_b_cpw4", 0.8, "lightning mast part 2 (x0.8)")
add("lib_cr_mast_c_cpp1", "lib_mast_c_cpw4", 0.8, "lightning mast part 3 (x0.8)")
add("lib_cr_floodrig_cpp1", "lib_floodrig_mi1", 0.8, "floodlight rig (x0.8)")
add("lib_cr_generator_cpp1", "lib_generator_mi1", 0.8, "field generator (x0.8)")
add("lib_cr_weathermast_cpp1", "lib_weathermast_cpw4", 0.7, "weather mast (x0.7)")
add("lib_cr_ridgetent_cpp1", "lib_ridgetent_a_cpw4", 0.7, "ridge tent (x0.7)")
add("lib_cr_skiff_cpp1", "lib_craft_gunship_cpi12", 2.2, "drop skiff = the hunter gunship, part 1 (x2.2)")
add("lib_cr_skiff_b_cpp1", "lib_craft_gunship_b_cpi12", 2.2, "drop skiff part 2 (x2.2)")
add("lib_cr_skiff_c_cpp1", "lib_craft_gunship_c_cpi12", 2.2, "drop skiff part 3 (x2.2)")
add("lib_cr_skiff_d_cpp1", "lib_craft_gunship_d_cpi12", 2.2, "drop skiff part 4 (x2.2)")
add("lib_cr_skiff_e_cpp1", "lib_craft_gunship_e_cpi12", 2.2, "drop skiff part 5 (x2.2)")
add("lib_cr_skiff_f_cpp1", "lib_craft_gunship_f_cpi12", 2.2, "drop skiff part 6 (x2.2)")
return L
