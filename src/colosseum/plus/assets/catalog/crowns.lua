-- COLOSSEUM+ asset library (CPLUS-PLACES-1, 2026-12-27, "-- cpplaces1"): THE THREE CROWNS as a walkable place (USER 2026-12-26:
-- "make sure the places in the cutscenes we made are accessible"). No new models: these are the post-credits montage's OWN set
-- (an ORIGINAL model piece draws at its own size - assets/Pieces.fieldModel ignores catalog and prop `scale` - so the montage's
-- unit-sized models are registered again at room size in data/models/library_cpplaces1.lua (same .glb files, per-model scale);
-- coll sizes here are in those room units)
-- pieces (data/models/library_cpworld3.lua / library_cpworld4.lua, drawn by intro/CpcWorld.lua for the RIMEFROST / THUNDERHEAD /
-- EMBER crowns: the birds' perches, ice spires, storm-rock spikes, obsidian blades, snow drifts, the lattice lightning mast, the
-- hunters' camp gear) wrapped as room catalog pieces, so plus:three_crowns shows the same landmarks as the montage. The montage's
-- unit-sized models get their size here (`scale`); front = the field camera (south) at f = 0; origins on the ground.
return {
  kind = "pieces", theme = "crowns", title = "Original, THE THREE CROWNS (the montage's crown set pieces as room pieces)",
  list = {
    -- the birds' perches (the montage's crag under each bird)
    { id = "perch_snow", model = "plus:lib_cr_perch_snow_cpp1", title = "RIMEFROST perch: snow-capped crag (~46 u across, cap ~32 u up; sunk ~22 u)", tags = { "crowns", "rock", "snow", "landmark" }, coll = { "cyl", r = 19 } },
    { id = "perch", model = "plus:lib_cr_perch_cpp1", title = "Storm / fire perch: the bird's crag (~46 u across, top ~22 u up; sunk ~24 u)", tags = { "crowns", "rock", "landmark" }, coll = { "cyl", r = 19 } },
    { id = "perch_storm", model = "plus:lib_cr_perch_storm_cpp1", title = "THUNDERHEAD perch: the crag in dark storm slate (~46 u across)", tags = { "crowns", "rock", "storm", "landmark" }, coll = { "cyl", r = 19 } }, -- cpplaces2: was the plain grey perch (read white)
    { id = "perch_ember", model = "plus:lib_cr_perch_ember_cpp1", title = "EMBER perch: the crag in scorched basalt (~46 u across)", tags = { "crowns", "rock", "volcanic", "landmark" }, coll = { "cyl", r = 19 } }, -- cpplaces2
    -- the crowns' spikes (CpcWorld W.spike3 kinds)
    { id = "icespire_a", model = "plus:lib_cr_icespire_a_cpp1", title = "Ice crystal cluster A (~34 u tall)", tags = { "crowns", "ice", "crystal" }, coll = { "cyl", r = 15 } },
    { id = "icespire_b", model = "plus:lib_cr_icespire_b_cpp1", title = "Ice crystal cluster B (~24 u tall)", tags = { "crowns", "ice", "crystal" }, coll = { "cyl", r = 11 } },
    { id = "thunderspike_a", model = "plus:lib_cr_thunderspike_a_cpp1", title = "Storm-rock spike A (~30 u tall)", tags = { "crowns", "rock", "storm" }, coll = { "cyl", r = 15 } },
    { id = "thunderspike_b", model = "plus:lib_cr_thunderspike_b_cpp1", title = "Storm-rock spike B (~20 u tall)", tags = { "crowns", "rock", "storm" }, coll = { "cyl", r = 10 } },
    { id = "obsidian_a", model = "plus:lib_cr_obsidian_a_cpp1", title = "Obsidian blade cluster A (~28 u tall)", tags = { "crowns", "rock", "volcanic" }, coll = { "cyl", r = 12 } },
    { id = "obsidian_b", model = "plus:lib_cr_obsidian_b_cpp1", title = "Obsidian blade cluster B (~19 u tall)", tags = { "crowns", "rock", "volcanic" }, coll = { "cyl", r = 8 } },
    { id = "drift_a", model = "plus:lib_cr_drift_a_cpp1", title = "Wind-sculpted snow drift A (~52 u, 8 u high; walk-through)", tags = { "crowns", "snow" }, coll = "none" },
    { id = "drift_b", model = "plus:lib_cr_drift_b_cpp1", title = "Wind-sculpted snow drift B (~57 x 40 u, 6 u high; walk-through)", tags = { "crowns", "snow" }, coll = "none" },
    { id = "smoke", model = "plus:lib_cr_smoke_cpp1", title = "Soft smoke column over a vent (~38 u tall; no collision)", tags = { "crowns", "fx", "volcanic" }, coll = "none" },
    -- the THUNDERHEAD's lattice lightning mast (three parts, ONE origin: place mast, mast_b, mast_c at the same spot / f / scale)
    { id = "mast", model = "plus:lib_cr_mast_cpp1", title = "Lattice lightning mast, part 1 (~67 u tall at 0.8)", tags = { "crowns", "metal", "storm", "landmark" }, coll = { "cyl", r = 4 } },
    { id = "mast_b", model = "plus:lib_cr_mast_b_cpp1", title = "Lightning mast part 2 (same spot)", tags = { "crowns", "metal", "detail" }, coll = "none" },
    { id = "mast_c", model = "plus:lib_cr_mast_c_cpp1", title = "Lightning mast part 3: platform, insulators, rod (same spot)", tags = { "crowns", "metal", "detail" }, coll = "none" },
    { id = "maststub", model = "plus:lib_maststub_cpw4", title = "The toppled mast's torn base section (~16 u)", tags = { "crowns", "metal", "storm" }, coll = { "cyl", r = 4 } },
    { id = "weathermast", model = "plus:lib_cr_weathermast_cpp1", title = "The hunters' weather mast (~45 u at 0.7)", tags = { "crowns", "metal", "camp" }, coll = { "cyl", r = 3 } },
    -- the hunters' capture camp (what they left at each crown)
    { id = "ridgetent", model = "plus:lib_cr_ridgetent_cpp1", title = "Hunters' ridge tent (~28 x 20 u at 0.7)", tags = { "crowns", "camp", "cloth" }, coll = { "box", w = 12.6, d = 8.4 } },
    { id = "dometent", model = "plus:lib_cr_dometent_cpp1", title = "Hunters' dome tent (~35 u across at 14)", tags = { "crowns", "camp", "cloth" }, coll = { "cyl", r = 15 } },
    { id = "sled", model = "plus:lib_sled_cpw3", title = "Cargo sled with the capture pod's empty cradle (~18 x 6 u)", tags = { "crowns", "camp", "snow" }, coll = { "box", w = 8.5, d = 2.8 } },
    { id = "crate", model = "plus:lib_cr_crate_cpp1", title = "Hunters' supply crate (~10 u)", tags = { "crowns", "camp", "cargo" }, coll = { "box", w = 5, d = 5 } },
    { id = "field_case", model = "plus:lib_cr_fieldcase_cpp1", title = "Hunters' ribbed field case (~11 u)", tags = { "crowns", "camp", "cargo" }, coll = { "box", w = 5.5, d = 5 } }, -- mv1
    { id = "floodrig", model = "plus:lib_cr_floodrig_cpp1", title = "Floodlight rig (~31 u tall at 0.8)", tags = { "crowns", "camp", "light", "metal" }, coll = { "cyl", r = 4 } },
    { id = "generator", model = "plus:lib_cr_generator_cpp1", title = "Field generator (~16 x 10 u at 0.8)", tags = { "crowns", "camp", "machine" }, coll = { "box", w = 7.6, d = 4.6 } },
    -- the AERIE II's drop skiff = the intro's hunter gunship (data/models/library_cpintro12.lua, six parts at ONE origin, the
    -- body's centre: place skiff..skiff_f at the same spot / f / scale, y ~8 so the skids touch the pad)
    { id = "skiff", model = "plus:lib_cr_skiff_cpp1", title = "Drop skiff (the hunters' gunship), part 1 (~55 x 62 u at 2.2)", tags = { "crowns", "craft", "metal", "landmark" }, coll = { "box", w = 20, d = 29 } },
    { id = "skiff_b", model = "plus:lib_cr_skiff_b_cpp1", title = "Drop skiff part 2 (same spot)", tags = { "crowns", "craft", "detail" }, coll = "none" },
    { id = "skiff_c", model = "plus:lib_cr_skiff_c_cpp1", title = "Drop skiff part 3 (same spot)", tags = { "crowns", "craft", "detail" }, coll = "none" },
    { id = "skiff_d", model = "plus:lib_cr_skiff_d_cpp1", title = "Drop skiff part 4 (same spot)", tags = { "crowns", "craft", "detail" }, coll = "none" },
    { id = "skiff_e", model = "plus:lib_cr_skiff_e_cpp1", title = "Drop skiff part 5 (same spot)", tags = { "crowns", "craft", "detail" }, coll = "none" },
    { id = "skiff_f", model = "plus:lib_cr_skiff_f_cpp1", title = "Drop skiff part 6 (same spot)", tags = { "crowns", "craft", "detail" }, coll = "none" },
  },
}
