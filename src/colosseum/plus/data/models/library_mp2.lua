-- COLOSSEUM+ asset library (MODELS+ round 2): the library3 pieces the + areas place most that were still untextured and
-- lowest in detail, REBUILT as ORIGINAL models (cut arrow boards, cinder / speckle / plank textures painted procedurally,
-- sub-parts), made headless in Blender by tools/colosseum_plus/assets/make_library_models_mp2.py (seeded; no disc data, no
-- game art). Same footprint, origin and front as the originals; library3.lua points its three ids at these files
-- ("-- modelsplus2" lines). PlusModelImport converts each .glb (disc guard) at run time.
return {
  kind = "models",
  list = {
    { id = "lib_signpost_old_mp2", file = "models/lib_signpost_old_mp2.glb", title = "LIB-MP2: Weathered signpost (arrow boards, straps, stone foot)" },
    { id = "lib_lava_vent_mp2", file = "models/lib_lava_vent_mp2.glb", title = "LIB-MP2: Cinder vent (layered cone, glowing fissures)" },
    { id = "lib_basalt_rock_mp2", file = "models/lib_basalt_rock_mp2.glb", title = "LIB-MP2: Basalt columns (chamfered tops, a fallen column)" },
  },
}
