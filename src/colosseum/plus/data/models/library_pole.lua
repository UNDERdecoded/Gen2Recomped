-- COLOSSEUM+ asset library (POLISH E, 2026-12-21): ORIGINAL models made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_pole.py (seeded; no disc data, no game art). The station / lab / dome
-- GATES' steel blast shutter (hm gates drew sandstone brick courses there). Origin = the shutter's middle on the ground;
-- the front faces the camera at f 0; 60 u wide (a gate piece is scaled by its width).
return {
  kind = "models",
  list = {
    { id = "lib_shore_life_pole", file = "models/lib_shore_life_oc1.glb", title = "LIB-PE: Shore life (starfish, shells, anemones, an urchin, pebbles)" }, -- polishE2 -- ocean1
    { id = "lib_shutter_pole", file = "models/lib_shutter_pole.glb", title = "LIB-PE: Steel blast shutter (posts, roller housing, slats, hazard bar)" },
  },
}
