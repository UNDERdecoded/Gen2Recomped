-- COLOSSEUM+ asset library (LEGENDS round 17): ORIGINAL models for chapter E10 "Echoes of Orre" (the GREEN AGE's standing
-- stone, the FOUNDING-era ranch, the FUTURE RIDGE's view), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_l17.py (seeded; no disc data). PlusModelImport converts each .glb (disc
-- guard) at run time; assets/catalog/legends.lua lists them as library pieces (theme "legends").
return {
  kind = "models",
  list = {
    { id = "lib_standing_stone", file = "models/lib_standing_stone_cpm1.glb", title = "LIB-L17: The first standing stone (carved leaf ring)" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_stone_sledge", file = "models/lib_stone_sledge.glb", title = "LIB-L17: Cut stone on a log sledge" },
    { id = "lib_wind_pump", file = "models/lib_wind_pump.glb", title = "LIB-L17: Ranch wind pump" },
    { id = "lib_first_pump", file = "models/lib_first_pump.glb", title = "LIB-L17: Phenac's first pump" },
    { id = "lib_scaffold", file = "models/lib_scaffold.glb", title = "LIB-L17: Timber scaffolding" },
    { id = "lib_adobe_wall", file = "models/lib_adobe_wall.glb", title = "LIB-L17: Half-built adobe wall" },
    { id = "lib_hay_bales", file = "models/lib_hay_bales.glb", title = "LIB-L17: Stacked hay bales" },
    { id = "lib_trough", file = "models/lib_trough.glb", title = "LIB-L17: Plank water trough" },
    { id = "lib_headframe", file = "models/lib_headframe.glb", title = "LIB-L17: Mine headframe" },
    { id = "lib_wagon", file = "models/lib_wagon.glb", title = "LIB-L17: Covered wagon" },
    { id = "lib_storm_cloud", file = "models/lib_storm_cloud.glb", title = "LIB-L17: Storm cloud mass" },
    { id = "lib_coast_lights", file = "models/lib_coast_lights.glb", title = "LIB-L17: Distant shoreline lights" },
  },
}
