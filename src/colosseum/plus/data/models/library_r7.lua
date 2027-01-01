-- COLOSSEUM+ RAYQUAZA round 7: ORIGINAL models for chapter E14 "The Glass Labyrinth" / LQ18 MEWTWO - THE GLASS FLATS (R14) and
-- the GLASS LABYRINTH, made headless in Blender by tools/colosseum_plus/assets/make_library_models_r7.py (seeded; no disc
-- data; light / AO baked into vertex colours; the glass parts translucent; each packed by pack_glb.py under 64 KB).
-- Catalog theme "glasslab".
return {
  kind = "models",
  list = {
    { id = "lib_gl_arch", file = "models/lib_gl_arch_cpm2.glb", title = "LIB-R7: glass doorway arch (60 u)" }, -- cpmodel2
    { id = "lib_gl_cage", file = "models/lib_gl_cage_ms5.glb", title = "LIB-R7: psi cage (six emitter posts, violet field)" },
    { id = "lib_gl_console", file = "models/lib_gl_console_cpm2.glb", title = "LIB-R7: tracker's field console, radar dish" }, -- cpmodel2
    { id = "lib_gl_crates", file = "models/lib_gl_crates_mi1.glb", title = "LIB-R7: retrieval team supply crates" }, -- cpmodel6
    { id = "lib_gl_dais", file = "models/lib_gl_dais_cpm3.glb", title = "LIB-R7: six-sided glass dais (84 u)" }, -- cpmodel3: re-made (make_library_models_cpmodel3.py)
    { id = "lib_gl_fulgurite", file = "models/lib_gl_fulgurite_cpm4.glb", title = "LIB-R7: fulgurite (lightning glass)" }, -- cpmodel4
    { id = "lib_gl_lens", file = "models/lib_gl_lens_mi1.glb", --[[ cpmodel6 ]] title = "LIB-R7: the storm lens in its cradle" },
    { id = "lib_gl_node", file = "models/lib_gl_node_cpm2.glb", title = "LIB-R7: crystal node (receiver, dark)" }, -- cpmodel2
    { id = "lib_gl_node_lit", file = "models/lib_gl_node_lit_cpm2.glb", title = "LIB-R7: crystal node (receiver, lit)" }, -- cpmodel2
    { id = "lib_gl_mirror", file = "models/lib_gl_mirror_cpm2.glb", title = "LIB-R7: mirror pane in a fused-glass frame (40 u)" }, -- cpmodel2
    { id = "lib_gl_shards", file = "models/lib_gl_shards_cpm3.glb", title = "LIB-R7: glass shard field" }, -- cpmodel3
    { id = "lib_gl_spire", file = "models/lib_gl_spire_cpm3.glb", title = "LIB-R7: glass spire (crystal cluster)" }, -- cpmodel3
    { id = "lib_gl_statue", file = "models/lib_gl_statue_cpm2.glb", title = "LIB-R7: glass statue on a plinth" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_gl_statue_lit", file = "models/lib_gl_statue_lit_cpm2.glb", title = "LIB-R7: glass statue (lit)" }, -- cpmodel2
    { id = "lib_gl_tent", file = "models/lib_gl_tent_mo1.glb", title = "LIB-R7: retrieval team field tent" },
    { id = "lib_gl_tent_lod", file = "models/lib_gl_tent_lod_mo1.glb", title = "lib_gl_tent, far version" },
    { id = "lib_gl_wall", file = "models/lib_gl_wall_cpm3.glb", title = "LIB-R7: fused-glass maze wall (48 u)" }, -- cpmodel3
  },
}
