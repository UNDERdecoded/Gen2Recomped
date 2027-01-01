-- COLOSSEUM+ asset library (LEGENDS round 17): ORIGINAL models for chapter E10 "Echoes of Orre" (the GREEN AGE's standing
-- stone, the FOUNDING-era ranch, the FUTURE RIDGE's view), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_l17.py (seeded; no disc data). PlusModelImport converts each .glb (disc
-- guard) at run time; assets/catalog/legends.lua lists them as library pieces (theme "legends").
return {
  kind = "models",
  list = {
    { id = "lib_standing_stone", file = "models/lib_standing_stone_cpm1.glb", title = "LIB-L17: The first standing stone (carved leaf ring)" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_stone_sledge", file = "models/lib_stone_sledge_cpm4.glb", title = "LIB-L17: Cut stone on a log sledge" }, -- cpmodel4
    { id = "lib_wind_pump", file = "models/lib_wind_pump_mo1.glb", title = "LIB-L17: Ranch wind pump" },
    { id = "lib_first_pump", file = "models/lib_first_pump_ms3.glb", title = "LIB-L17: Phenac's first pump" },
    { id = "lib_scaffold", file = "models/lib_scaffold_mv1.glb", title = "LIB-L17: Timber scaffolding" }, -- cpmodel6
    { id = "lib_adobe_wall", file = "models/lib_adobe_wall_mb1.glb", title = "LIB-L17: Half-built adobe wall" },
    { id = "lib_hay_bales", file = "models/lib_hay_bales_cpm2.glb", title = "LIB-L17: Stacked hay bales" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_trough", file = "models/lib_trough_mv1.glb", title = "LIB-L17: Plank water trough" }, -- cpmodel2
    { id = "lib_headframe", file = "models/lib_headframe_mo1.glb", title = "LIB-L17: Mine headframe" },
    { id = "lib_wagon", file = "models/lib_wagon_mv1.glb", title = "LIB-L17: Covered wagon" }, -- cpmodel2
    { id = "lib_storm_cloud", file = "models/lib_storm_cloud_cpm4.glb", title = "LIB-L17: Storm cloud mass" }, -- cpmodel4
    { id = "lib_coast_lights", file = "models/lib_coast_lights_cpm4.glb", title = "LIB-L17: Distant shoreline lights" }, -- cpmodel4
  },
}
