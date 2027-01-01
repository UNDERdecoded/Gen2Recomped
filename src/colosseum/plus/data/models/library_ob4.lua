-- COLOSSEUM+ asset library (BUILD round 4, 2026-12-23): ORIGINAL models for ORRE OUTPOSTS' EDITOR - the ANIMATED DOOR, its frame
-- and its hinged leaf (the field turns the leaf open / shut: outpost/OutpostDoor), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_ob4.py (seeded; no disc data). assets/catalog/outbuild4.lua lists them.
-- build9: every model re-made by tools/colosseum_plus/assets/make_library_models_b9.py (same names / bounds; new maps, shapes, AO).
return {
  kind = "models",
  list = {
    { id = "lib_door_frame_ob4", file = "models/lib_door_frame_ob4_op1.glb", title = "LIB-OB4: Plank door frame (jambs, lintel, threshold, hinge pins)" },
    { id = "lib_door_leaf_ob4", file = "models/lib_door_leaf_ob4_op1.glb", title = "LIB-OB4: Plank door leaf (origin at the hinge; straps, brace, ring pulls)" },
  },
}
