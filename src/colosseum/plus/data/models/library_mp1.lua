-- COLOSSEUM+ asset library (MODELS+ round 1): the roughest LEGENDS r10 library models REBUILT as ORIGINAL models (real
-- sub-parts, two-segment bevels on the main bodies, procedural plank / panel textures), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_mp1.py (seeded; no disc data, no game art). Same footprint, origin
-- and front (-z of the field = the camera side at f 0) as the originals, so the owner's swap is one line each in
-- library_l10.lua (file = "models/<id>_mp1.glb") - or a piece's model = "plus:<id>_mp1" in assets/catalog/legends.lua.
-- PlusModelImport converts each .glb (disc guard) at run time.
return {
  kind = "models",
  list = {
    { id = "lib_trail_box_mp1", file = "models/lib_trail_box_mp1.glb", title = "LIB-MP1: Rangers' trail box (planks, iron, hasp)" },
    { id = "lib_relay_dish_mp1", file = "models/lib_relay_dish_mp1.glb", title = "LIB-MP1: Relay dish on a lattice tower" },
    { id = "lib_relay_rack_mp1", file = "models/lib_relay_rack_mp1.glb", title = "LIB-MP1: Signals equipment rack (screens, dials, patch panel)" },
  },
}
