-- COLOSSEUM+ asset library (assets round 1): Phenac City pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Phenac's sandstone town: fountains, houses, planters, stairs. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "phenac", title = "Phenac City", room = "M1_out",
  list = {
    { id = "fountain", title = "Fountain (round pool)", tags = { "fountain", "water", "plaza", "stone" }, box = { -43.7, -5.2, 137.8, 43.7, 27.2, 224.2 } },
    { id = "mart_tower", title = "Mart tower", tags = { "building", "shop", "tower" }, coll = { "box" }, box = { -154, -0.7, 8, -82.9, 87.8, 93.3 } },
    { id = "pokecenter", title = "POKeMON CENTER (Phenac's)", tags = { "building", "pokecenter", "pc" }, coll = { "box" }, box = { -196, -1, 112, -98, 82, 190 } }, -- kyogre5: Phenac's POKeMON CENTER (its door at -147, 181), for HOLLOWMERE
    { id = "house_a", title = "Sandstone house (two storey)", tags = { "building", "house", "sandstone" }, coll = { "box" }, box = { -165.2, 32.3, -133.2, -88.8, 90.2, -61.8 } },
    { id = "house_waterfall", title = "House with roof cascade", tags = { "building", "house", "water", "sandstone" }, coll = { "box" }, box = { 89.8, -7.2, 126.8, 170.2, 31.2, 220.2 } },
    { id = "house_b", title = "Sandstone house (flat roof)", tags = { "building", "house", "sandstone" }, coll = { "box" }, box = { 70.8, 26.3, -131.2, 172.2, 64.2, -47.8 } },
    { id = "palm_planter", title = "Palm in a round planter", tags = { "palm", "plant", "tree", "planter" }, coll = { "cyl", r = 6 }, box = { 29.3, -6.2, 256.9, 75.3, 55.2, 301.2 } },
    { id = "round_house", title = "Round house with dome", tags = { "building", "house", "round" }, coll = { "box" }, box = { -60.7, 19.3, -97, 60.7, 62.2, 20.2 } },
    { id = "stairs", title = "Stone stairway", tags = { "stairs", "steps", "stone" }, coll = { "box" }, box = { -15.2, -0.2, 41.8, 15.2, 41.2, 105.2 } },
    { id = "planter_round", title = "Round planter (sand)", tags = { "planter", "stone", "plant" }, box = { 44.6, -6.2, 71.3, 70.6, 4.3, 97.2 } },
    { id = "wall_block", title = "Sandstone wall block", tags = { "wall", "block", "stone", "ruin", "edge", "south_edge" }, coll = { "box" }, box = { -168.6, 53.6, -69.3, -154.8, 62.7, -61.4 } },
    { id = "palm", title = "Palm (bare)", tags = { "palm", "plant", "tree", "oasis" }, coll = { "cyl", r = 2 }, box = { 29.3, 1, 256.9, 75.3, 55.2, 301.2 } },
  },
}
