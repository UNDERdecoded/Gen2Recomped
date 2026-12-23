-- COLOSSEUM+ RAYQUAZA round 7: the GLASS kit (chapter E14 / LQ18; data/models/library_r7.lua) - THE GLASS FLATS' lightning glass,
-- the retrieval team's camp, the GLASS LABYRINTH's walls, mirrors, arches, lens, statues, dais and VANE's psi cage.
-- Drawn unlit like the disc pieces (light baked into vertex colours); the glass parts are translucent.
return {
  kind = "pieces", theme = "glasslab", title = "Glass Flats + Glass Labyrinth (E14)",
  list = {
    { id = "arch", model = "plus:lib_gl_arch", title = "Glass doorway arch (60 u)", tags = { "glass", "e14", "crystal" }, coll = "none" },
    { id = "cage", model = "plus:lib_gl_cage", title = "Psi cage", tags = { "glass", "e14", "machine" }, coll = { "cyl", r = 26 } },
    { id = "console", model = "plus:lib_gl_console", title = "Tracker's field console", tags = { "glass", "e14", "machine", "camp" }, coll = { "box", w = 20, d = 12 } },
    { id = "crates", model = "plus:lib_gl_crates", title = "Retrieval team supply crates", tags = { "glass", "e14", "camp" }, coll = { "box", w = 28, d = 14 } },
    { id = "dais", model = "plus:lib_gl_dais", title = "Six-sided glass dais (84 u)", tags = { "glass", "e14", "crystal" }, coll = "none" },
    { id = "fulgurite", model = "plus:lib_gl_fulgurite", title = "Fulgurite (lightning glass)", tags = { "glass", "e14", "desert" }, coll = { "cyl", r = 6 } },
    { id = "lens", model = "plus:lib_gl_lens", title = "Storm lens in its cradle", tags = { "glass", "e14", "crystal" }, coll = { "box", w = 30, d = 14 } },
    { id = "node", model = "plus:lib_gl_node", title = "Crystal node (receiver)", tags = { "glass", "e14", "crystal" }, coll = { "cyl", r = 8 } },
    { id = "node_lit", model = "plus:lib_gl_node_lit", title = "Crystal node (lit)", tags = { "glass", "e14", "crystal" }, coll = { "cyl", r = 8 } },
    { id = "mirror", model = "plus:lib_gl_mirror", title = "Mirror pane (40 u)", tags = { "glass", "e14", "crystal" }, coll = { "box", w = 40, d = 4 } },
    { id = "shards", model = "plus:lib_gl_shards", title = "Glass shard field", tags = { "glass", "e14", "desert" }, coll = "none" },
    { id = "spire", model = "plus:lib_gl_spire", title = "Glass spire", tags = { "glass", "e14", "crystal", "desert" }, coll = { "cyl", r = 12 } },
    { id = "statue", model = "plus:lib_gl_statue", title = "Glass statue on a plinth", tags = { "glass", "e14", "crystal" }, coll = { "cyl", r = 9 } },
    { id = "statue_lit", model = "plus:lib_gl_statue_lit", title = "Glass statue (lit)", tags = { "glass", "e14", "crystal" }, coll = { "cyl", r = 9 } },
    { id = "tent", model = "plus:lib_gl_tent", title = "Retrieval team field tent", tags = { "glass", "e14", "camp" }, coll = { "box", w = 36, d = 30 } },
    { id = "wall", model = "plus:lib_gl_wall", title = "Fused-glass maze wall (48 u)", tags = { "glass", "e14", "crystal" }, coll = { "box", w = 48, d = 6 } },
  },
}
