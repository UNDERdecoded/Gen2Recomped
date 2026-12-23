-- COLOSSEUM+ asset library (ROAD-HM round 2, 2026-12-22): ORIGINAL models made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_rh2.py (seeded; no disc data, no game art) and packed with pack_glb.py.
-- The roads' hidden CAVE MOUTHS per biome (road/RoadHm1.MOUTH), the POLISH A mouth's build (rock outcrop, timber frame,
-- tunnel into the dark) in the FROSTLINE's snow, the VALLEY's moss and the LAB TRACK's salt. Origin = the opening's middle
-- on the ground at its front; the opening faces the camera at f 0 (the same door spot as road_pola.cave_mouth).
return {
  kind = "models",
  list = {
    { id = "lib_cave_mouth_rh2_snow", file = "models/lib_cave_mouth_rh2_snow.glb", title = "LIB-RH2: Cave mouth (frost rock under snow, icicles, timber frame)" },
    { id = "lib_cave_mouth_rh2_moss", file = "models/lib_cave_mouth_rh2_moss.glb", title = "LIB-RH2: Cave mouth (mossy valley rock, hanging ferns, timber frame)" },
    { id = "lib_cave_mouth_rh2_salt", file = "models/lib_cave_mouth_rh2_salt.glb", title = "LIB-RH2: Cave mouth (pale salt-flat rock, salt crust, bleached timber)" },
  },
}
