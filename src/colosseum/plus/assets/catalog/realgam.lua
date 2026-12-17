-- COLOSSEUM+ asset library (assets round 1): Realgam Tower pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Realgam's white towers: domes, columns, planters, glass. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "realgam", title = "Realgam Tower", room = "D4_out",
  list = {
    { id = "sphere_tank", title = "Sphere tank", tags = { "tank", "sphere", "tower" }, box = { -100.2, 540.8, -3400.2, 100.2, 766.2, -3199.8 } },
    { id = "tower_column", title = "Tower column", tags = { "column", "tower", "pillar" }, box = { 241.2, 1482.6, -3548.8, 356.2, 1778.2, -3433.8 } },
    { id = "dome_pod", title = "Dome pod", tags = { "dome", "building" }, coll = { "box" }, box = { 750.8, -0.4, -848.4, 849.2, 42.2, -754.5 } },
    { id = "hex_tunnel", title = "Hex tunnel", tags = { "tunnel", "hex" }, coll = { "box" }, box = { -23.5, -18.4, -3122.2, 23.5, 20.7, -3054.4 } },
    { id = "planter_wall", title = "Curved planter wall", tags = { "planter", "wall", "edge", "south_edge" }, coll = { "box" }, box = { -55, 1224.8, -3316, -15, 1252.2, -3282 } },
    { id = "planter_box", title = "Planter box", tags = { "planter", "box" }, coll = { "box" }, box = { -20, 156.8, -3316, 20, 184.2, -3282 } },
    { id = "glass_column", title = "Glass column", tags = { "column", "glass", "pillar" }, box = { -39.4, 2444.1, -4176.8, 43.7, 2680.9, -4062.7 } },
    { id = "curved_rail", title = "Curved rail", tags = { "rail", "curved", "wall", "edge", "south_edge" }, coll = "none", box = { -104.6, 1264.8, -4063.3, 122.1, 1314.7, -3900.5 } },
    { id = "capsule_column", title = "Capsule column", tags = { "column", "capsule", "pillar" }, room = "D4_casino_colo", box = { -16.6, 1263.1, 729.6, 91.5, 1558.9, 874.3 } },
    { id = "curved_barrier", title = "Curved barrier", tags = { "barrier", "rail", "curved" }, room = "D4_casino_colo", coll = "none", box = { -97, 1234.2, 844.5, 183.6, 1296.5, 1070.7 } },
  },
}
