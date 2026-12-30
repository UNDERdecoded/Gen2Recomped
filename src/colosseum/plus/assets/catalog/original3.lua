-- COLOSSEUM+ asset library (ROAD round 3): ORIGINAL models (data/models/library3.lua, made by
-- tools/colosseum_plus/assets/make_library_models3.py) for the road biomes, the desert's detail and the seabed.
-- Every model's front faces the field camera (south) at f = 0. Drawn like the other library originals.
return {
  kind = "pieces", theme = "original3", title = "Original, round 3 (road biomes / seabed)",
  list = {
    { id = "cactus_saguaro", model = "plus:lib_cactus_saguaro", title = "Column cactus", tags = { "cactus", "desert", "plant" }, coll = { "cyl", r = 4 } },
    { id = "cactus_barrel", model = "plus:lib_cactus_barrel", title = "Barrel cactus cluster", tags = { "cactus", "desert", "plant", "flower" }, coll = { "cyl", r = 5 } },
    { id = "prickly_pear", model = "plus:lib_prickly_pear", title = "Paddle cactus", tags = { "cactus", "desert", "plant" }, coll = "none" },
    { id = "dry_grass", model = "plus:lib_dry_grass", title = "Dry grass clump", tags = { "grass", "desert", "plant", "dry" }, coll = "none" },
    { id = "bones", model = "plus:lib_bones", title = "Bleached bones in the sand", tags = { "bones", "desert", "skeleton" }, coll = { "cyl", r = 9 } },
    { id = "ruin_column", model = "plus:lib_ruin_column", title = "Broken sandstone column", tags = { "ruin", "column", "stone", "desert", "underwater" }, coll = { "cyl", r = 6 } },
    { id = "signpost_old", model = "plus:lib_signpost_old", title = "Weathered signpost (blank)", tags = { "sign", "post", "wood", "desert" }, coll = { "cyl", r = 1.5 }, disc = { ref = "signage.signpost", scale = 0.45 } },
    { id = "orre_pine", model = "plus:lib_orre_pine", title = "Conifer", tags = { "tree", "pine", "forest" }, coll = { "cyl", r = 3 }, disc = { ref = "agate.spire_tree_a", scale = 0.72 } },
    { id = "orre_oak", model = "plus:lib_orre_oak", title = "Broadleaf tree", tags = { "tree", "oak", "forest" }, coll = { "cyl", r = 4 } },
    { id = "fallen_log", model = "plus:lib_fallen_log", title = "Mossy fallen log", tags = { "log", "wood", "forest" }, coll = "none" },
    { id = "basalt_rock", model = "plus:lib_basalt_rock", title = "Basalt rock", tags = { "rock", "volcanic", "basalt", "black" }, coll = { "cyl", r = 7 }, disc = { ref = "mt_battle.magma_rock", scale = 0.2, coll = { "cyl", r = 7 } } },
    { id = "lava_vent", model = "plus:lib_lava_vent", title = "Cinder vent", tags = { "volcanic", "vent", "lava" }, coll = { "cyl", r = 8 }, disc = { ref = "mt_battle.magma_rock_pool", scale = 0.24, coll = { "cyl", r = 8 } } },
    { id = "kelp_tall", model = "plus:lib_kelp_tall", title = "Tall kelp stand", tags = { "kelp", "seaweed", "underwater", "plant" }, coll = "none" },
    { id = "barnacle_rock", model = "plus:lib_barnacle_rock", title = "Barnacle rock", tags = { "rock", "barnacle", "underwater", "sea" }, coll = { "cyl", r = 7 } },
    { id = "ship_bow", model = "plus:lib_ship_bow", title = "Sunken ship's bow", tags = { "ship", "wreck", "underwater", "hull" }, coll = { "cyl", r = 14 } },
    -- polish2: village furniture at the disc's level of detail (tools/colosseum_plus/assets/make_library_models5.py)
    { id = "village_sign", model = "plus:lib_village_sign", title = "Village signpost (board on posts, blank)", tags = { "sign", "board", "post", "village", "wood" }, coll = { "box", w = 10.5, d = 1.6 } }, -- polish2
    { id = "lantern_post", model = "plus:lib_lantern_post", title = "Lantern post (timber, hanging lantern)", tags = { "lamp", "lantern", "light", "post", "village", "wood" }, coll = { "cyl", r = 2 } }, -- polish2
    { id = "harbour_lamp", model = "plus:lib_harbour_lamp", title = "Harbour lamp (cast iron)", tags = { "lamp", "light", "post", "harbour", "street", "coast" }, coll = { "cyl", r = 2.2 } }, -- polish2
    -- road6: outpost life (tools/colosseum_plus/assets/make_library_models6.py)
    { id = "laundry_line", model = "plus:lib_laundry_line", title = "Laundry line (two posts, washing pegged out)", tags = { "laundry", "washing", "line", "village", "outpost" }, coll = { "box", w = 16, d = 4 } }, -- road6 -- townfit6: w / d are HALF sizes (was 32: solid air twice as wide as the line)
    { id = "workbench", model = "plus:lib_workbench", title = "Workbench on trestles (vice, tools, bucket)", tags = { "bench", "work", "tools", "outpost" }, coll = { "box", w = 14, d = 5 } }, -- road6 -- townfit6: HALF sizes (was 30 x 9: a 60 u wall round a 24 u bench)
  },
}
