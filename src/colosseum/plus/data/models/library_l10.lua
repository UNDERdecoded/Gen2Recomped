-- COLOSSEUM+ asset library (LEGENDS round 10): ORIGINAL models for the legends rooms' look pass (mountain / sandstone
-- CLIFF segments and buttresses that turn a room's flat box walls into cliffs with depth, the rangers' trail box) and
-- chapter I6 "Signal at the Mesa" (the relay dish, the signals rack), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_l10.py (seeded; no disc data). PlusModelImport converts each .glb
-- (disc guard) at run time; assets/catalog/legends.lua lists them as library pieces (theme "legends").
return {
  kind = "models",
  list = {
    { id = "lib_crag_wall", file = "models/lib_crag_wall_cpm2.glb", title = "LIB-L10: Mountain cliff segment (granite)" }, -- cpmodel2
    { id = "lib_crag_spur", file = "models/lib_crag_spur_cpm5.glb", title = "LIB-L10: Mountain buttress (granite)" }, -- cpmodel5
    { id = "lib_mesa_wall", file = "models/lib_mesa_wall_cpm2.glb", title = "LIB-L10: Sandstone cliff segment" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_mesa_spur", file = "models/lib_mesa_spur_cpm4.glb", title = "LIB-L10: Sandstone buttress" }, -- cpmodel4
    { id = "lib_trail_box", file = "models/lib_trail_box_mp1.glb", title = "LIB-L10: Rangers' trail box" }, -- legends13: MODELS+ r1's rebuild
    { id = "lib_relay_dish", file = "models/lib_relay_dish_mp1.glb", -- legends13: MODELS+ r1's rebuild
      title = "LIB-L10: Relay dish on a lattice stand" },
    { id = "lib_relay_rack", file = "models/lib_relay_rack_mp1.glb", -- legends13: MODELS+ r1's rebuild
      title = "LIB-L10: Signals equipment rack" },
  },
}
