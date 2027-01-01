-- COLOSSEUM+ asset library (CPLUS-POLISH round 2, 2026-12-23): ORIGINAL pieces for the look / feel leftovers - SPRINGSTONE
-- QUARRY's stepped corner spur and partial collapse (plus/jump/JumpSites' quarry `outworks`), BARNACLE BAR's half-sunk skiff
-- and reef spine (quests/sea15.lua's roomAdds). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpol2.py
-- (seeded; no disc data). assets/catalog/cpol2.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_cpol2_q_spur", file = "models/lib_cpol2_q_spur.glb", title = "LIB-CPOL2: Quarry corner spur - three cut-stone benches stepping down round a terrace's SE corner (32 / 20 / 9 u)" },
    { id = "lib_cpol2_q_collapse", file = "models/lib_cpol2_q_collapse.glb", title = "LIB-CPOL2: Quarry partial collapse - a scree heap and tumbled cut blocks under a face" },
    { id = "lib_cpol2_sunk_skiff", file = "models/lib_sunk_skiff_ms9.glb", title = "LIB-CPOL2: Half-sunk clinker skiff, down by the stern, its hold silted" },
    { id = "lib_cpol2_cargo_52", file = "models/lib_cpol2_cargo_52_ms3.glb", title = "LIB-CPOL2: Stowed cargo 34 x 52 on pallets (plank crates, air-hole transport crates, a barred captive crate, drums, a tarp)" },
    { id = "lib_cpol2_cargo_42", file = "models/lib_cpol2_cargo_42_ms3.glb", title = "LIB-CPOL2: Stowed cargo 34 x 42 on pallets" },
    { id = "lib_cpol2_cargo_26", file = "models/lib_cpol2_cargo_26_ms3.glb", title = "LIB-CPOL2: Stowed cargo 34 x 26 on pallets" },
    { id = "lib_cpol2_stanchion", file = "models/lib_cpol2_stanchion_ms3.glb", title = "LIB-CPOL2: Hold stanchion - riveted I-beam column 40 u, knee braces, hazard band" },
    { id = "lib_cpol2_bar_spine", file = "models/lib_cpol2_bar_spine.glb", title = "LIB-CPOL2: Reef spine - a broken chain of pale flat reef shelves (wave-cut tables, coralline crust, barnacles, tide pools; ~90 u) - cpol3" },
  },
}
