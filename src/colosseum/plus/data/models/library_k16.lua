-- COLOSSEUM+ asset library (KYOGRE round 16, 2026-12-22): ORIGINAL sea-coast pieces for the Saltwind Isles' sea expansion
-- (quests/sea15.lua; rooms/saltwind_isles.lua), made headless in Blender by tools/colosseum_plus/assets/make_library_models_k16.py
-- (seeded; vertex-coloured; no disc data, no game art, no reference image) and packed by pack_glb.py. Catalog theme sea_k16.
return {
  kind = "models",
  list = {
    { id = "lib_rock_stack_k16", file = "models/lib_rock_stack_k16_oc1.glb", title = "LIB-K16: Weathered sea stack (86 u; wet foot, strata, pale top, nests, gulls, guano)" }, -- ocean1
    { id = "lib_rock_arch_k16", file = "models/lib_rock_arch_k16_oc1.glb", title = "LIB-K16: Sea arch (two weathered legs, a rough lintel, a nest)" }, -- ocean1
    { id = "lib_smuggler_shack_k16", file = "models/lib_smuggler_shack_mo1.glb", title = "LIB-K16: Smugglers' timber shack (plank walls, tarred lean-to roof, door ajar, net, lantern)" },
    { id = "lib_cave_mouth_rock_k16", file = "models/lib_cave_mouth_rock_ms6.glb", title = "LIB-K16: Rock outcrop with a hidden cave mouth (timber props, plank steps, lantern)" },
    { id = "lib_sea_chest_k16", file = "models/lib_sea_chest_ms9.glb", title = "LIB-K16: Sea chest (planked, iron-banded, brass hasp)" },
    { id = "lib_tide_pool_rock_k16", file = "models/lib_tide_pool_rock_k16_oc1.glb", title = "LIB-K16: Tide pool in a ring of wet rocks (starfish, anemones)" }, -- ocean1
    { id = "lib_shells_k16", file = "models/lib_shells_k16_oc1.glb", title = "LIB-K16: Shells on the sand (scallops, a conch, a starfish)" }, -- ocean1
    { id = "lib_rope_rail_k16", file = "models/lib_rope_rail_k16.glb", title = "LIB-K16: Rope railing (three timber posts, two sagging ropes; 40 u)" },
    { id = "lib_rock_steps_k16", file = "models/lib_rock_steps_mb1.glb", title = "LIB-K16: Rock steps cut in a stack's flank (20 u up over 44 u)" },
    { id = "lib_reef_rock_k16", file = "models/lib_reef_rock_k16_oc1.glb", title = "LIB-K16: Reef rock (barnacles, branching coral, anemones, an urchin)" }, -- ocean1
    { id = "lib_driftwood_k16", file = "models/lib_driftwood_k16_oc1.glb", title = "LIB-K16: Bleached driftwood (trunk, root plate, broken branch)" }, -- ocean1
  },
}