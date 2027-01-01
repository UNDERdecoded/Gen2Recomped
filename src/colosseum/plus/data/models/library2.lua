-- COLOSSEUM+ asset library (assets round 2): ORIGINAL models in Colosseum's style (COLOSSEUM_PLUS.md 17.5 / 17.11),
-- made headless in Blender by tools/colosseum_plus/assets/make_library_models2.py (seeded; no disc data). Harbour,
-- market and gym-facade pieces the new towns need, and round 1's two fixes (climb face v2, short palm v2).
-- PlusModelImport converts each .glb (disc guard) at run time; assets/catalog/original2.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_gym_emblem", file = "models/lib_gym_emblem_cpm1.glb", title = "LIB2: Gym emblem (facade)" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py; old file = PlusModelImport.CPMODEL1_OLD)
    { id = "lib_stone_bench", file = "models/lib_stone_bench_mi1.glb", title = "LIB2: Stone bench" }, -- cpmodel1
    { id = "lib_market_stall", file = "models/lib_market_stall_cpm6b.glb", title = "LIB2: Market stall" }, -- cpmodel6
    { id = "lib_scrap_pile", file = "models/lib_scrap_pile_mp3.glb", title = "LIB2: Scrap pile" }, -- modelsplus3: the rebuilt scrap heap (library_mp3.lua)
    { id = "lib_scrap_fence", file = "models/lib_scrap_fence_op2.glb", title = "LIB2: Scrap fence run" },
    { id = "lib_lamp_post", file = "models/lib_lamp_post_mp3.glb", title = "LIB2: Lamp post" }, -- modelsplus3: the rebuilt lamp post (library_mp3.lua)
    { id = "lib_fish_crates", file = "models/lib_fish_crates_cpm1.glb", title = "LIB2: Fish crates" }, -- cpmodel1
    { id = "lib_net_rack", file = "models/lib_net_rack_cpm1.glb", title = "LIB2: Net drying rack" }, -- cpmodel1
    { id = "lib_rope_coil", file = "models/lib_rope_coil_cpm1.glb", title = "LIB2: Rope coil" }, -- cpmodel1
    { id = "lib_rowboat", file = "models/lib_rowboat_oc1.glb", title = "LIB2: Rowboat" }, -- cpmodel1 -- ocean1
    { id = "lib_bollard", file = "models/lib_bollard_ms3.glb", title = "LIB2: Mooring bollard" },
    { id = "lib_buoy", file = "models/lib_buoy_ms3.glb", title = "LIB2: Buoy" },
    { id = "lib_anchor", file = "models/lib_anchor_uw1.glb" --[[ under1 ]], title = "LIB2: Anchor" },
    { id = "lib_produce_crates", file = "models/lib_produce_crates_cpm1.glb", title = "LIB2: Produce crates" }, -- cpmodel1
    { id = "lib_canvas_awning", file = "models/lib_canvas_awning_cpm3.glb", title = "LIB2: Striped canvas awning" }, -- cpmodel3
    { id = "lib_roof_tank", file = "models/lib_roof_tank_cpm2.glb", title = "LIB2: Rooftop water tank" }, -- cpmodel2
    { id = "lib_neon_frame", file = "models/lib_neon_frame.glb", title = "LIB2: Neon sign frame" },
    { id = "lib_mailbox_post", file = "models/lib_mailbox_post_cpm2.glb", title = "LIB2: Mailbox signpost" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_climb_face_v2", file = "models/lib_climb_face_v2.glb", title = "LIB2: Climb face v2 (ROCK CLIMB, calmer strata)" },
    { id = "lib_palm_short_v2", file = "models/lib_palm_short_v2_mp3.glb", title = "LIB2: Short palm v2 (lighter)" }, -- modelsplus3: the rebuilt palm, v2 colours
    { id = "lib_coast_cliff", file = "models/lib_coast_cliff_oc1.glb", title = "LIB2: coastal cliff segment" }, -- cpmodel5 -- ocean1
    { id = "lib_dune_skirt", file = "models/lib_dune_skirt_cpm5.glb", title = "LIB2: dune skirt (edge of the world)" }, -- cpmodel5
    { id = "lib_pier", file = "models/lib_pier_mo1.glb", title = "LIB2: wooden pier" },
  },
}
