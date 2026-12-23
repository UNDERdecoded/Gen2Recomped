-- COLOSSEUM+ asset library (CPLUS-POLISH round 2, 2026-12-23): original pieces (data/models/library_cpol2.lua,
-- tools/colosseum_plus/assets/make_library_models_cpol2.py). Front = the field camera (south) at f 0. The quarry pieces'
-- collision is plus/jump/JumpSites' outwork blocks, so their own coll is "none".
return {
  kind = "pieces", theme = "cpol2", title = "Original, polish 2 (quarry spur and collapse, sunk skiff, reef spine)",
  list = {
    { id = "q_spur", model = "plus:lib_cpol2_q_spur", title = "Quarry corner spur (stepped benches)", tags = { "quarry", "stone", "terrace", "bench", "step", "cut" }, coll = "none" },
    { id = "q_collapse", model = "plus:lib_cpol2_q_collapse", title = "Quarry partial collapse (scree, tumbled blocks)", tags = { "quarry", "stone", "rubble", "scree", "collapse" }, coll = "none" },
    { id = "sunk_skiff", model = "plus:lib_cpol2_sunk_skiff", title = "Half-sunk skiff (silted hold)", tags = { "sea", "boat", "skiff", "wreck", "sunk" }, coll = "none" },
    { id = "cargo_52", model = "plus:lib_cpol2_cargo_52", title = "Stowed cargo 34 x 52 (pallets, crates, drums, tarp)", tags = { "cargo", "crate", "pallet", "hold", "drum" }, coll = "none" },
    { id = "cargo_42", model = "plus:lib_cpol2_cargo_42", title = "Stowed cargo 34 x 42", tags = { "cargo", "crate", "pallet", "hold" }, coll = "none" },
    { id = "cargo_26", model = "plus:lib_cpol2_cargo_26", title = "Stowed cargo 34 x 26", tags = { "cargo", "crate", "pallet", "hold" }, coll = "none" },
    { id = "stanchion", model = "plus:lib_cpol2_stanchion", title = "Hold stanchion (I-beam column)", tags = { "steel", "column", "post", "hold", "girder" }, coll = { "box", w = 4, d = 4 } },
    { id = "bar_spine", model = "plus:lib_cpol2_bar_spine", title = "Reef spine (a broken chain of flat reef shelves)", tags = { "sea", "reef", "rock", "ledge", "barnacle" }, coll = { "box", w = 44, d = 7 } },
  },
}
