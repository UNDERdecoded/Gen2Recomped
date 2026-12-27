-- COLOSSEUM+ asset library (CPLUS-PLACES-2, 2026-12-27, "-- cpplaces2"): THE ROAMING LANDS as walkable places (USER 2026-12-26:
-- "make sure the places in the cutscenes we made are accessible"). No new models: the intro's beast lands (intro/CpiBeastLand +
-- CpiShots4: the storm plain's wind-bent broadleaves and boulders, the caldera's charred land, the lake's pines) and the montage's
-- STORMPLAIN / ASHEN STEPPE / MIRRORLAKE (intro/CpcWorld D.steppe / D.ashen / D.mirrorlake: standing stones, ruined wall line,
-- charred trees, the stone in the spring) use the montage kits library_cpworld2 / cpworld3; their room-size registrations are in
-- data/models/library_cpplaces2.lua (an original model piece ignores scale). coll sizes in room units; front = south at f = 0.
-- The hunters' camp gear (floodlights, generator, crates, tents, sled) and the obsidian / ice / smoke pieces are the crowns
-- catalog's (assets/catalog/crowns.lua), used by the rooms directly.
return {
  kind = "pieces", theme = "beastlands", title = "Original, THE ROAMING LANDS (the intro / montage beast lands' nature + ruins as room pieces)",
  list = {
    -- the wind-bent broadleaves (three parts at ONE origin: place oak_a, oak_a_b, oak_a_c at the same spot / f)
    { id = "oak_a", model = "plus:lib_rl_oak_a_cpp2", title = "Wind-bent broadleaf A, trunk (~38 u tall)", tags = { "beastlands", "tree", "landmark" }, coll = { "cyl", r = 5 } },
    { id = "oak_a_b", model = "plus:lib_rl_oak_a_b_cpp2", title = "Broadleaf A leaf mass 2 (same spot)", tags = { "beastlands", "tree", "detail" }, coll = "none" },
    { id = "oak_a_c", model = "plus:lib_rl_oak_a_c_cpp2", title = "Broadleaf A leaf mass 3 (same spot)", tags = { "beastlands", "tree", "detail" }, coll = "none" },
    { id = "oak_b", model = "plus:lib_rl_oak_b_cpp2", title = "Wind-bent broadleaf B, trunk (~42 u tall)", tags = { "beastlands", "tree", "landmark" }, coll = { "cyl", r = 5 } },
    { id = "oak_b_b", model = "plus:lib_rl_oak_b_b_cpp2", title = "Broadleaf B leaf mass 2 (same spot)", tags = { "beastlands", "tree", "detail" }, coll = "none" },
    { id = "oak_b_c", model = "plus:lib_rl_oak_b_c_cpp2", title = "Broadleaf B leaf mass 3 (same spot)", tags = { "beastlands", "tree", "detail" }, coll = "none" },
    { id = "standing_a", model = "plus:lib_rl_standing_a_cpp2", title = "Standing stone A (~40 u tall, lichen grooves)", tags = { "beastlands", "rock", "landmark" }, coll = { "cyl", r = 6 } },
    { id = "standing_b", model = "plus:lib_rl_standing_b_cpp2", title = "Standing stone B, leaning pair (~40 u tall)", tags = { "beastlands", "rock", "landmark" }, coll = { "cyl", r = 9 } },
    { id = "rock_hero", model = "plus:lib_rl_rock_hero_cpp2", title = "Boulder, fine (~25 u across)", tags = { "beastlands", "rock" }, coll = { "cyl", r = 11 } },
    { id = "rock_moss", model = "plus:lib_rl_rock_moss_cpp2", title = "Mossy boulder (~20 u across)", tags = { "beastlands", "rock", "moss" }, coll = { "cyl", r = 9 } },
    { id = "rock_a", model = "plus:lib_rl_rock_a_cpp2", title = "Boulder A (~17 u across)", tags = { "beastlands", "rock" }, coll = { "cyl", r = 7 } },
    { id = "bush", model = "plus:lib_rl_bush_cpp2", title = "Bush (~13 u; walk-round)", tags = { "beastlands", "plant" }, coll = { "cyl", r = 5 } },
    -- THE ASHEN STEPPE
    { id = "dead_a", model = "plus:lib_rl_dead_a_cpp2", title = "Charred tree A (split top, snapped limbs; ~45 u)", tags = { "beastlands", "tree", "volcanic" }, coll = { "cyl", r = 4 } },
    { id = "dead_b", model = "plus:lib_rl_dead_b_cpp2", title = "Charred tree B (~46 u)", tags = { "beastlands", "tree", "volcanic" }, coll = { "cyl", r = 4 } },
    { id = "ruinwall_a", model = "plus:lib_rl_ruinwall_a_cpp2", title = "Ruined wall, low (~22 u long, origin at its west end)", tags = { "beastlands", "ruin", "stone" }, coll = { "box", w = 11, d = 3, x = 11 } },
    { id = "ruinwall_b", model = "plus:lib_rl_ruinwall_b_cpp2", title = "Ruined wall with the arched window (~22 u long, ~34 u tall)", tags = { "beastlands", "ruin", "stone", "landmark" }, coll = { "box", w = 11, d = 3, x = 11 } },
    -- THE MIRRORLAKE
    { id = "pine_a", model = "plus:lib_rl_pine_a_cpp2", title = "Conifer A (~57 u tall)", tags = { "beastlands", "tree", "pine" }, coll = { "cyl", r = 5 } },
    { id = "pine_b", model = "plus:lib_rl_pine_b_cpp2", title = "Conifer B (~57 u tall)", tags = { "beastlands", "tree", "pine" }, coll = { "cyl", r = 5 } },
    { id = "fern", model = "plus:lib_rl_fern_cpp2", title = "Fern clump (~11 u; walk-through)", tags = { "beastlands", "plant" }, coll = "none" },
    { id = "springstone", model = "plus:lib_rl_springstone_cpp2", title = "THE STONE IN THE SPRING (~58 u across; stands in the lake)", tags = { "beastlands", "rock", "landmark" }, coll = { "cyl", r = 24 } },
  },
}
