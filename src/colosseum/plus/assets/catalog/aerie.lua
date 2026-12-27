-- COLOSSEUM+ asset library (CPLUS-INTRO-4, 2026-12-26, "-- cpintro4"): original pieces for THE AERIE'S WRECK in the deep
-- desert (data/models/library_cpintro4.lua, tools/colosseum_plus/assets/make_library_models_cpintro4.py). Front = the
-- field camera (south) at f = 0; origins on the sand. The crash-site layout (piece spots, THE WAY IN) is
-- src/colosseum/plus/intro/CpiWreckLayout.lua.
-- Collision (piece units, scaled with the prop): the dais, the console and the hull section block as boxes. The BREACH
-- and the RING have NO box: the breach's opening (x -18..18 at its face, the passage running back to z -36) must stay
-- walkable, and the ring's middle is open sand under the arch - a room gives them its own wall segments.
return {
  kind = "pieces", theme = "aerie", title = "Original, the Aerie's wreck (cinematic + deep-desert crash site)",
  list = {
    { id = "breach", model = "plus:lib_aerie_breach_ci4", title = "Aerie hull wall with the walk-in breach (~140 x 60 u, 70 u tall; opening 36 x 30 u clear, passage 40 u deep)", tags = { "aerie", "wreck", "ruin", "door", "entrance", "metal" } },
    { id = "hull", model = "plus:lib_aerie_hull_ci4", title = "Aerie lens-hull section leaning out of the sand (~220 x 90 u, ~95 u tall)", tags = { "aerie", "wreck", "ruin", "metal", "landmark" }, coll = { "box", w = 170, d = 50 } },
    { id = "ring", model = "plus:lib_aerie_ring_ci4", title = "Aerie rotor ring arching out of a dune (~250 u across, ~105 u tall)", tags = { "aerie", "wreck", "ruin", "metal", "landmark", "arch" } },
    { id = "dais", model = "plus:lib_aerie_dais_ci4", title = "Burst containment-tube dais (74 x 52 u)", tags = { "aerie", "wreck", "lab", "machine", "glass" }, coll = { "box", w = 70, d = 50 } },
    { id = "debris", model = "plus:lib_aerie_debris_ci4", title = "Aerie debris field (~110 x 70 u, low)", tags = { "aerie", "wreck", "debris", "metal" } },
    { id = "console", model = "plus:lib_aerie_console_ci4", title = "Toppled lab console, screen faintly lit (22 x 14 u)", tags = { "aerie", "wreck", "lab", "computer", "machine" }, coll = { "box", w = 22, d = 14 } },
    -- cpintro5: each piece's DETAIL companion (place it at the SAME x / z / f / scale as its piece; no collision of its own:
    -- the base piece's box covers it) and four set-dressing pieces (CpiWreckLayout M.DETAIL / M.DRESSING)
    { id = "breach_det", model = "plus:lib_aerie_breach_det_ci5", title = "Detail for aerie.breach (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "hull_det", model = "plus:lib_aerie_hull_det_ci5", title = "Detail for aerie.hull (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "ring_det", model = "plus:lib_aerie_ring_det_ci5", title = "Detail for aerie.ring (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "dais_det", model = "plus:lib_aerie_dais_det_ci5", title = "Detail for aerie.dais (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "debris_det", model = "plus:lib_aerie_debris_det_ci5", title = "Detail for aerie.debris (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "console_det", model = "plus:lib_aerie_console_det_ci5", title = "Detail for aerie.console (same spot)", tags = { "aerie", "wreck", "detail" } },
    { id = "crater", model = "plus:lib_aerie_crater_ci5", title = "Scorched impact trench, low sand berms (~180 x 70 u, walkable)", tags = { "aerie", "wreck", "ground", "scorch" } },
    { id = "scatter", model = "plus:lib_aerie_scatter_ci5", title = "Small debris scatter (~44 x 30 u, low)", tags = { "aerie", "wreck", "debris", "metal" } },
    { id = "crates", model = "plus:lib_aerie_crates_ci5", title = "Half-buried lab cargo crates (~40 x 26 u)", tags = { "aerie", "wreck", "lab", "crate" }, coll = { "box", w = 36, d = 22 } },
    { id = "shards", model = "plus:lib_aerie_shards_ci5", title = "Tube-glass fragments + a dais ring piece (~50 x 36 u)", tags = { "aerie", "wreck", "glass", "debris" } },
  },
}
