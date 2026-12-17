-- COLOSSEUM+ asset library (assets round 1): Cipher Lab pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Cipher's lab: the truck, pipe posts, generators, steel crates. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "cipher_lab", title = "Cipher Lab", room = "D1_out",
  list = {
    { id = "cipher_truck", title = "Cipher truck", tags = { "truck", "vehicle" }, coll = { "box" }, box = { -110.7, -0.8, 60.2, -71.6, 24.2, 132.6 } },
    { id = "pipe_post_a", title = "Pipe post", tags = { "pipe", "post", "steel" }, coll = { "cyl", r = 2 }, box = { -97.9, -0.2, 12.8, -92.8, 18.7, 18.4 } },
    { id = "pipe_post_b", title = "Pipe post (b)", tags = { "pipe", "post", "steel" }, coll = { "cyl", r = 2 }, box = { -96.4, -0.3, -27.8, -92.7, 25.2, -24.3 } },
    { id = "generator", title = "Generator unit", tags = { "generator", "machine", "steel" }, coll = { "box" }, box = { -167.3, -0.2, 44.5, -141.9, 19.7, 86.2 } },
    { id = "duct_block", title = "Duct block", tags = { "duct", "steel" }, coll = { "box" }, box = { 77.8, -0.3, -7.2, 90.2, 15.4, 4.2 } },
    { id = "curb", title = "Curb block", tags = { "curb", "block", "edge", "south_edge" }, coll = "none", box = { 19.8, -0.2, 81.7, 30.3, 1.2, 88.1 } },
    { id = "machine_pipes", title = "Machine with pipes", tags = { "machine", "pipe" }, room = "D1_garage_B2_2", coll = { "box" }, box = { 131.3, -17.2, 6.9, 160.3, -3.2, 33.7 } },
    { id = "fan_frame", title = "Fan frame", tags = { "fan", "machine" }, room = "D1_garage_B2_2", coll = "none", box = { 157, -0.2, -75.8, 163.5, 28.6, -56.9 } },
    { id = "wall_bracket", title = "Wall bracket", tags = { "bracket", "steel" }, room = "D1_garage_B2_2", coll = "none", box = { 142.7, -17.2, -40.2, 147.7, 12.2, -28.8 } },
    { id = "metal_crates", title = "Metal crates", tags = { "crate", "steel" }, room = "D1_garage_B2_2", coll = { "box" }, box = { 98.3, -0.2, -71.3, 134, 14, -39.9 } },
    { id = "steel_cylinders", title = "Steel cylinders", tags = { "cylinder", "steel" }, room = "D1_garage_B2_2", box = { 356.5, 11.7, -40.2, 363.7, 21.8, -33.2 } },
    { id = "floor_vent", title = "Floor vent", tags = { "vent", "floor", "steel", "edge", "south_edge" }, room = "D1_garage_B2_2", coll = "none", box = { -97.4, -0.3, -90.2, -64, 0.3, -70.4 } },
    { id = "floor_clamp", title = "Floor clamp", tags = { "clamp", "floor", "steel", "edge", "south_edge" }, room = "D1_garage_B2_2", coll = "none", box = { 391.7, -17.2, -20.6, 404.1, -15.8, -11.8 } },
    { id = "metal_crate", title = "Metal crate", tags = { "crate", "steel" }, room = "D1_garage_B2_2", coll = { "box" }, box = { 42.1, -0.2, -64.1, 64.6, 14, -45.6 } },
    { id = "steel_cylinder", title = "Steel cylinder", tags = { "cylinder", "steel" }, room = "D1_garage_B2_2", box = { 356.5, 21.8, -33.7, 363.7, 28.8, -26.8 } },
  },
}
