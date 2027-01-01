-- COLOSSEUM+ RAYQUAZA round 6: ORIGINAL models for chapter E13 - THE SAND-CRAWLER outside (pieces moved together by
-- plus/spire/CrawlerField) and its decks inside, made headless in Blender by tools/colosseum_plus/assets/make_library_models_r6.py
-- (seeded; no disc data; light / AO baked into vertex colours; each packed by pack_glb.py under 64 KB). Catalog theme "crawler".
return {
  kind = "models",
  list = {
    { id = "lib_cr_bridge", file = "models/lib_cr_bridge_cpm3.glb", title = "LIB-R6: crawler bridge cab, searchlights, mast" }, -- cpmodel3: re-made (make_library_models_cpmodel3.py)
    { id = "lib_cr_bridge_wall", file = "models/lib_cr_bridge_wall.glb", title = "LIB-R6: bridge house rear wall" },
    { id = "lib_cr_cable", file = "models/lib_cr_cable_cpm2.glb", title = "LIB-R6: cable reel" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_cr_case", file = "models/lib_cr_case_cpm2.glb", title = "LIB-R6: collector's display case" }, -- cpmodel2
    { id = "lib_cr_catwalk", file = "models/lib_cr_catwalk_ms4.glb", title = "LIB-R6: catwalk truss (64 u)" },
    { id = "lib_cr_crane", file = "models/lib_cr_crane_ms4.glb", --[[ cpmodel6 ]] title = "LIB-R6: crawler roof crane" },
    { id = "lib_cr_deck_crane", file = "models/lib_cr_deck_crane_ms4.glb", --[[ cpmodel6 ]] title = "LIB-R6: deck crane" },
    { id = "lib_cr_deck_rail", file = "models/lib_cr_deck_rail_cpm4.glb", title = "LIB-R6: deck railing section" }, -- cpmodel4
    { id = "lib_cr_gauge_panel", file = "models/lib_cr_gauge_panel_cpm1.glb", title = "LIB-R6: gauge panel" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_cr_hatch", file = "models/lib_cr_hatch_ms6.glb", title = "LIB-R6: raised deck hatch" }, -- cpmodel6
    { id = "lib_cr_hull_bow", file = "models/lib_cr_hull_bow_cpm3.glb", title = "LIB-R6: crawler bow: glacis, dozer blade, insignia" }, -- cpmodel3
    { id = "lib_cr_hull_section", file = "models/lib_cr_hull_section_cpm3.glb", title = "LIB-R6: crawler hull section (35 u)" }, -- cpmodel3
    { id = "lib_cr_hull_stern", file = "models/lib_cr_hull_stern_cpm3.glb", title = "LIB-R6: crawler stern: ramp bay, ladders" }, -- cpmodel3
    { id = "lib_cr_pipe_run", file = "models/lib_cr_pipe_run_cpm5.glb", title = "LIB-R6: wall pipe run with valves + gauges" }, -- cpmodel5
    { id = "lib_cr_piston", file = "models/lib_cr_piston_cpm5.glb", title = "LIB-R6: V engine block" }, -- cpmodel5
    { id = "lib_cr_racks", file = "models/lib_cr_racks_cpm2.glb", title = "LIB-R6: crawler flank cargo racks + ladder" }, -- cpmodel2
    { id = "lib_cr_stack", file = "models/lib_cr_stack_ms4.glb", title = "LIB-R6: crawler exhaust stack" },
    { id = "lib_cr_track_band", file = "models/lib_cr_track_band.glb", title = "LIB-R6: crawler track band + skirt" },
    { id = "lib_cr_track_wheels", file = "models/lib_cr_track_wheels_ms5.glb", title = "LIB-R6: crawler track running gear" },
    { id = "lib_cr_vault_ring", file = "models/lib_cr_vault_ring_ms4.glb", title = "LIB-R6: vault door ring" },
    { id = "lib_cr_vent", file = "models/lib_cr_vent_cpm2.glb", title = "LIB-R6: mushroom vents" }, -- cpmodel2
    { id = "lib_cr_windsock", file = "models/lib_cr_windsock_ms6.glb", title = "LIB-R6: wind sock" },
  },
}
