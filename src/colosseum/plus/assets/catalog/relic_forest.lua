-- COLOSSEUM+ asset library (assets round 1): Relic Forest pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- The forest by the Relic Stone: hollow logs, roots, reeds. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "relic_forest", title = "Relic Forest", room = "M3_cave_1F_1",
  list = {
    { id = "hollow_log", title = "Hollow log tunnel", tags = { "log", "tunnel", "wood", "tree" }, coll = { "box" }, box = { 24.7, -0.8, -152.3, 93.3, 39, -111.8 } },
    { id = "root_arch_grass", title = "Root arch with grass", tags = { "root", "grass", "plant" }, coll = "none", box = { 31.1, -0.5, -19.8, 79, 20.1, -2.6 } },
    { id = "root_snake", title = "Creeping root with grass", tags = { "root", "grass", "plant" }, coll = "none", box = { 0.3, -3.3, -88.4, 41.3, 14.3, -53.6 } },
    { id = "root_curl", title = "Curled root", tags = { "root", "plant" }, coll = "none", box = { -35.4, -3.8, -20.8, 18.8, 16.6, 18.8 } },
    { id = "thorn_plant", title = "Thorn plant", tags = { "plant", "thorn" }, box = { 71.9, -0.3, -91, 80.4, 10.2, -77.2 } },
    { id = "tall_plants", title = "Tall flowering plants", tags = { "plant", "reed", "grass", "flower" }, coll = "none", box = { -7.5, -0.3, 3.5, 0.2, 10.1, 11.7 } },
    { id = "plank_mossy", title = "Mossy plank", tags = { "plank", "wood", "moss", "edge", "south_edge" }, coll = "none", box = { 21.3, -0.5, -31.6, 31.7, 0.6, -15.4 } },
    -- polish3 (user request 2026-12-16): the RELIC STONE SANCTUARY's forest (M3_shrine_1F, the clearing where POKeMON are
    -- purified), cut BY REFERENCE: each pine = its trunk island + the bough islands it owns (the nearest trunk), limited to
    -- the trunk / bough materials (`mats`) so the ground plants under it stay behind; the boughs keep the sanctuary's own
    -- atlas and alpha cut; pivot = the trunk's foot, collision = the trunk only (cyl). Static cuts: road/RoadMerge bakes them.
    { id = "tree_pine_a", title = "Forest pine (four boughs)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.4 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { 72.5, -9.3, -25.7, 124.4, 123.2, 63.6 }, pivot = { 105.5, -9.0, 21.1 } },
    { id = "tree_pine_b", title = "Forest pine (three boughs)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.4 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { -2.5, -9.3, -110.5, 75.8, 123.2, -23.5 }, pivot = { 36.8, -9.0, -77.9 }, drop = { { 50.5, -9.2, -99.3, 66.9, 123.1, -82.9 } } },
    { id = "tree_pine_c", title = "Forest pine (three boughs, b)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.1 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { -60.8, -9.3, -154.1, -8.0, 123.2, -78.9 }, pivot = { -27.1, -9.0, -112.3 } },
    { id = "tree_pine_d", title = "Forest pine (two boughs)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.3 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { -112.5, -9.3, 6.5, -41.6, 123.2, 53.8 }, pivot = { -80.5, -9.0, 23.4 } },
    { id = "tree_tall_a", title = "Tall forest pine", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.4 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { -91.6, -9.3, 60.6, -7.1, 183.3, 77.9 }, pivot = { -50.3, -9.0, 69.6 } },
    { id = "tree_tall_b", title = "Tall forest pine (b)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 6.0 }, room = "M3_shrine_1F", mats = { 11, 12 }, box = { -8.9, -9.3, 81.7, 108.0, 171.1, 106.8 }, pivot = { 59.6, -9.0, 96.6 } },
    { id = "tree_tall_c", title = "Tall forest pine (c)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 8.7 }, room = "M3_shrine_1F", mats = { 11, 12, 13 }, box = { -29.5, -9.3, -92.1, 35.4, 169.3, -24.8 }, pivot = { 4.5, -9.0, -73.5 } },
    { id = "tree_tall_d", title = "Tall forest pine (d)", tags = { "tree", "pine", "forest", "wood" }, coll = { "cyl", r = 8.0 }, room = "M3_shrine_1F", mats = { 11, 12 }, box = { -130.8, -9.3, -84.6, -66.5, 156.1, -21.8 }, pivot = { -97.6, -9.0, -65.3 }, drop = { { -88.8, -9.2, -50.8, -72.8, 123.1, -34.8 } } },
    { id = "trunk_tall", title = "Tall bare trunk", tags = { "tree", "trunk", "forest", "wood" }, coll = { "cyl", r = 11.3 }, room = "M3_shrine_1F", mats = { 11 }, box = { 65.7, -9.3, -39.4, 94.5, 162.7, -10.6 }, pivot = { 80.1, -9.0, -25.0 } },
    { id = "trunk_thick", title = "Thick forest trunk", tags = { "tree", "trunk", "forest", "wood" }, coll = { "cyl", r = 15.9 }, room = "M3_shrine_1F", mats = { 4 }, box = { 9.9, -9.3, -165.4, 50.3, 119.9, -136.0 }, pivot = { 30.1, -9.0, -150.7 } },
    { id = "canopy_a", title = "Leaf canopy clump", tags = { "canopy", "leaves", "plant", "forest" }, coll = "none", room = "M3_shrine_1F", mats = { 21 }, box = { -32.5, 51.9, 170.7, 22.3, 75.9, 214.3 } },
    { id = "canopy_b", title = "Leaf canopy clump (wide)", tags = { "canopy", "leaves", "plant", "forest" }, coll = "none", room = "M3_shrine_1F", mats = { 21 }, box = { 37.6, 48.3, 154.2, 95.8, 68.4, 195.7 } },
    { id = "bough_a", title = "Pine bough", tags = { "canopy", "leaves", "pine", "forest" }, coll = "none", room = "M3_shrine_1F", mats = { 13 }, box = { 80.1, 83.8, -25.7, 124.4, 107.6, 34.6 } },
    { id = "mound_moss", title = "Mossy mound with roots", tags = { "mound", "moss", "root", "forest" }, coll = { "box" }, room = "M3_shrine_1F", mats = { 1 }, box = { -52.7, -14.3, 118.1, 57.1, 58.4, 188.7 } },
    { id = "rock_moss_a", title = "Mossy forest rock", tags = { "rock", "moss", "forest" }, coll = "auto", room = "M3_shrine_1F", mats = { 7 }, box = { 55.9, -17.7, -64.1, 76.9, 4.3, -41.1 } },
    { id = "rock_moss_b", title = "Mossy forest rock (low)", tags = { "rock", "moss", "forest" }, coll = "auto", room = "M3_shrine_1F", mats = { 7 }, box = { -72.9, -14.9, 32.5, -46.3, -2.7, 44.1 } },
  },
}
