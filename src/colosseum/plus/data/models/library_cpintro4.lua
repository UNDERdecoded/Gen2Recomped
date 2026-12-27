-- COLOSSEUM+ asset library (CPLUS-INTRO-4, 2026-12-26, "-- cpintro4"): ORIGINAL models for THE AERIE'S WRECK (the
-- floating lab of the opening cinematic, fallen into the deep desert; docs/colosseum/CPLUS_INTRO.md), made headless in
-- Blender by tools/colosseum_plus/assets/make_library_models_cpintro4.py (seeded; no disc data). Used by the cinematic
-- (intro/CpiGlb + CpiSet.wreckGlb) and by field rooms through assets/catalog/aerie.lua; the crash-site layout is
-- intro/CpiWreckLayout.lua.
return {
  kind = "models",
  list = {
    { id = "lib_aerie_breach_ci4", file = "models/lib_aerie_breach_ci4.glb", title = "LIB-CPINTRO4: Aerie hull wall with the torn walk-in breach (the way into the wreck)" },
    { id = "lib_aerie_hull_ci4", file = "models/lib_aerie_hull_ci4.glb", title = "LIB-CPINTRO4: Aerie lens-hull section leaning out of the sand (torn edges, rib stubs, gold rim band)" },
    { id = "lib_aerie_ring_ci4", file = "models/lib_aerie_ring_ci4.glb", title = "LIB-CPINTRO4: Aerie rotor ring arching out of a dune, sheared end and torn cables" },
    { id = "lib_aerie_dais_ci4", file = "models/lib_aerie_dais_ci4.glb", title = "LIB-CPINTRO4: burst containment-tube dais (glass shards, fallen cap, bent feed lines, sand)" },
    { id = "lib_aerie_debris_ci4", file = "models/lib_aerie_debris_ci4.glb", title = "LIB-CPINTRO4: Aerie debris field (bent hull plates, rib girder, half-buried engine pod)" },
    { id = "lib_aerie_console_ci4", file = "models/lib_aerie_console_ci4.glb", title = "LIB-CPINTRO4: toppled lab console, screen still faintly lit" },
    -- cpintro5 (the user: "polish the crash site ... make it more detailed"): make_library_models_cpintro5.py rebuilt the six
    -- above (same shapes, footprints and walk-in opening; vertex-colour soot / rust / wear) and adds a DETAIL companion per
    -- piece (drawn at the same spot: seams, vents, torn teeth, girders, cables, glass, keys ...; each model < 64 KB) and
    -- four set-dressing pieces for round the crash site.
    { id = "lib_aerie_breach_det_ci5", file = "models/lib_aerie_breach_det_ci5.glb", title = "LIB-CPINTRO5: breach detail (seams, torn teeth, passage frames, grating, cable trays, lights)" },
    { id = "lib_aerie_hull_det_ci5", file = "models/lib_aerie_hull_det_ci5.glb", title = "LIB-CPINTRO5: lens-hull detail (seams, vents, torn teeth, bent girders, ribs, cables, light port)" },
    { id = "lib_aerie_ring_det_ci5", file = "models/lib_aerie_ring_det_ci5.glb", title = "LIB-CPINTRO5: rotor ring detail (segment collars, seams, fins, light ports, sheared-end teeth, cables)" },
    { id = "lib_aerie_dais_det_ci5", file = "models/lib_aerie_dais_det_ci5.glb", title = "LIB-CPINTRO5: tube dais detail (broken glass, curved tube fragment, cracks, bolts, conduits, control stub)" },
    { id = "lib_aerie_debris_det_ci5", file = "models/lib_aerie_debris_det_ci5.glb", title = "LIB-CPINTRO5: debris detail (I-beam girder + braces, pod fins / nozzle rings, bolts, rods, cables, glass)" },
    { id = "lib_aerie_console_det_ci5", file = "models/lib_aerie_console_det_ci5.glb", title = "LIB-CPINTRO5: console detail (cracked screen, keys, vents, torn panel, cable bundle)" },
    { id = "lib_aerie_crater_ci5", file = "models/lib_aerie_crater_ci5.glb", title = "LIB-CPINTRO5: scorched impact trench with fused glass and low sand berms (~180 x 70 u, walkable)" },
    { id = "lib_aerie_scatter_ci5", file = "models/lib_aerie_scatter_ci5.glb", title = "LIB-CPINTRO5: small debris scatter (plates, pipe, rods, I-beam stub, bolts, glass; ~44 x 30 u, low)" },
    { id = "lib_aerie_crates_ci5", file = "models/lib_aerie_crates_ci5.glb", title = "LIB-CPINTRO5: three half-buried lab cargo crates, one torn open (~40 x 26 u)" },
    { id = "lib_aerie_shards_ci5", file = "models/lib_aerie_shards_ci5.glb", title = "LIB-CPINTRO5: tube-glass fragments and a broken dais ring piece in the sand (~50 x 36 u)" },
  },
}
