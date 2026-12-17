-- COLOSSEUM+ asset library (assets round 1): Mt. Battle pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Mt. Battle's greenery: round bushes, hedges, ferns, flowers. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "mt_battle", title = "Mt. Battle", room = "D2_out",
  list = {
    { id = "hedge_row_a", title = "Hedge row", tags = { "hedge", "bush", "plant", "edge", "south_edge" }, coll = { "box" }, box = { -45.9, -0.5, -3.1, -15.9, 11, 171 } },
    { id = "hedge_row_b", title = "Hedge row (b)", tags = { "hedge", "bush", "plant", "edge", "south_edge" }, coll = { "box" }, box = { 16.2, -0.5, -3.1, 50.1, 11, 172.5 } },
    { id = "bush_a", title = "Round bush", tags = { "bush", "plant", "shrub" }, box = { 65.5, -0.5, 117, 85.5, 11, 137.1 } },
    { id = "bush_b", title = "Round bush (b)", tags = { "bush", "plant", "shrub" }, box = { 59.2, -0.5, 37.2, 80.5, 11, 58.6 } },
    { id = "bush_c", title = "Round bush (c)", tags = { "bush", "plant", "shrub" }, box = { 29.4, -0.5, 119, 51.4, 11, 141 } },
    { id = "bush_d", title = "Round bush (d)", tags = { "bush", "plant", "shrub" }, box = { 24.6, -0.5, 38.9, 47.4, 11, 63.5 } },
    { id = "bush_e", title = "Round bush (e)", tags = { "bush", "plant", "shrub" }, box = { 62.9, -0.5, 156.4, 82.7, 11, 176.7 } },
    { id = "fern_cluster_a", title = "Fern cluster", tags = { "fern", "plant", "grass" }, coll = "none", box = { -43.6, -0.3, 100.6, -30.9, 1.8, 112.3 } },
    { id = "fern_cluster_b", title = "Fern cluster (b)", tags = { "fern", "plant", "grass" }, coll = "none", box = { 47.3, -0.3, -125.2, 62.6, 1.8, -113.5 } },
    { id = "fern_a", title = "Fern", tags = { "fern", "plant" }, coll = "none", box = { 30.9, -0.3, 61.7, 40.9, 1.8, 67.9 } },
    { id = "fern_b", title = "Fern (b)", tags = { "fern", "plant" }, coll = "none", box = { 27, -0.3, 103.2, 36.6, 1.8, 110 } },
    { id = "flower_orange", title = "Orange flower", tags = { "flower", "plant" }, coll = "none", box = { 29.5, -0.2, 110.9, 35.9, 1, 117.3 } },
    { id = "flower_pink", title = "Pink flower", tags = { "flower", "plant" }, coll = "none", box = { 33.6, -0.2, 70.7, 39.4, 1, 76.6 } },
    { id = "sprout", title = "Leaf sprout", tags = { "plant", "sprout" }, coll = "none", box = { -39.2, -0.3, 148, -31.4, 1.8, 156 } },
    { id = "leaf_plant", title = "Broad leaf plant", tags = { "plant", "leaf" }, coll = "none", box = { 35.5, -0.3, 101.1, 40.8, 1.8, 107.3 } },
    -- assets round 4: Mt. Battle's volcanic zone (D2_magma_1) and the crater colosseum (D2_crater_colo) - the disc's own
    -- lava rocks, the DISC FIRST models of original3.basalt_rock / lava_vent (17.16)
    { id = "magma_rock", room = "D2_magma_1", title = "Magma rock", tags = { "rock", "volcanic", "lava", "magma" }, coll = { "cyl", r = 30 }, box = { -39.3, -136.5, -992.9, 39.4, -86, -906.8 } },
    { id = "magma_rock_pool", room = "D2_magma_1", title = "Magma rock in a glowing pool", tags = { "rock", "volcanic", "lava", "magma", "vent" }, coll = { "cyl", r = 22 }, box = { -14.3, -136.4, -1114.6, 72.6, -115.6, -1031 } },
    { id = "magma_spire", room = "D2_magma_1", title = "Magma spire", tags = { "rock", "volcanic", "lava", "magma", "spire" }, coll = { "cyl", r = 28 }, box = { -72.3, -136.3, -1534.6, 2.1, -8.4, -1454.7 } },
    { id = "lava_spire", room = "D2_crater_colo", title = "Lava-lit rock spire", tags = { "rock", "volcanic", "lava", "spire" }, coll = { "cyl", r = 26 }, box = { -386.7, -58.9, 87.8, -308.9, 37.5, 184.7 } },
  },
}
