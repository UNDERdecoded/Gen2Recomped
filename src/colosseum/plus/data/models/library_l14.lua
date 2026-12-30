-- COLOSSEUM+ asset library (LEGENDS round 14): ORIGINAL models for chapter E8 "Star Watch" / LQ13 "The Wishing Night"
-- (the MESA OBSERVATORY, STARFALL BASIN), made headless in Blender by tools/colosseum_plus/assets/make_library_models_l14.py
-- (seeded; no disc data). PlusModelImport converts each .glb (disc guard) at run time; assets/catalog/legends.lua lists
-- them as library pieces (theme "legends").
return {
  kind = "models",
  list = {
    { id = "lib_obs_dome", file = "models/lib_obs_dome_cpm6b.glb", title = "LIB-L14: Mesa Observatory (sandstone drum, white dome, open slit)" }, -- cpmodel6
    { id = "lib_telescope", file = "models/lib_telescope_cpm6b.glb", title = "LIB-L14: The great telescope on its pier" }, -- cpmodel6
    { id = "lib_scope_small", file = "models/lib_scope_small_cpm1.glb", title = "LIB-L14: Field telescope on a tripod" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_sighting_stone", file = "models/lib_sighting_stone_cpm6.glb", title = "LIB-L14: Survey sighting stone (ring sight)" }, -- cpmodel6
    { id = "lib_meteorite", file = "models/lib_meteorite_cpm2.glb", title = "LIB-L14: Fallen meteorite" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
  },
}
