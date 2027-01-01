-- COLOSSEUM+ asset library (EG1, 2026-12-31): ORIGINAL models made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_eg1.py (no disc data, no game art). Origin = the egg's middle, 1 unit high.
-- Its painted shells: data/textures/egg_<type>_eg1.png (make_egg_textures_eg1.py), put on by plus/egg/EggLook.
return {
  kind = "models",
  list = {
    { id = "lib_egg_eg1", file = "models/lib_egg_eg1.glb", title = "LIB-EG1: an egg" },
    { id = "lib_egg_shards_eg1", file = "models/lib_egg_shards_eg1.glb", title = "LIB-EG1: the egg in eleven pieces" },
  },
}
