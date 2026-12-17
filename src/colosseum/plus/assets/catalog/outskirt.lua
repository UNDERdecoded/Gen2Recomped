-- COLOSSEUM+ asset library (assets round 1): Outskirt Stand pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- The Stand: the old locomotive, fences, wagon wheels, green drums. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "outskirt", title = "Outskirt Stand", room = "S1_out",
  list = {
    { id = "locomotive", title = "Old locomotive", tags = { "train", "locomotive", "wreck", "vehicle" }, coll = { "box" }, box = { -180.3, -6.7, -71.3, 106.3, 92.7, 8.5 } },
    { id = "generator_slab", title = "Generator on a slab", tags = { "generator", "machine", "slab" }, coll = { "box" }, box = { 62.2, -2.1, 37.7, 119.9, 18.2, 64.8 } },
    { id = "fence_door", title = "Fence with door panel", tags = { "fence", "door", "wood" }, coll = "none", box = { -199.4, -6, -124.3, -73.8, 53.1, -101.5 } },
    { id = "crate_wheel", title = "Crate with wagon wheel", tags = { "crate", "wheel", "wood" }, coll = { "box" }, box = { 229.4, -9, -31.6, 285.7, 33.6, 5.2 } },
    { id = "fence_run_a", title = "Broken fence run", tags = { "fence", "wood", "edge", "south_edge" }, coll = "none", box = { 191.4, -2.6, -148.4, 337.5, 53.1, -78 } },
    { id = "fence_run_b", title = "Fence run", tags = { "fence", "wood" }, coll = "none", box = { -21.3, -6, -106.6, 76.2, 51.7, -101.5 } },
    { id = "drums_green_trio", title = "Green drums (three)", tags = { "barrel", "drum", "green" }, box = { 108, -0.4, -48.5, 139.2, 10.2, -24.5 } },
    { id = "wagon_wheel", title = "Wagon wheel", tags = { "wheel", "wood" }, coll = "none", box = { 92.6, -9.1, 89.8, 113.5, 12, 94.5 } },
    { id = "fence_corner", title = "Fence corner", tags = { "fence", "wood" }, coll = "none", box = { -72, -6, -105.3, -22, 43.9, -100.7 } },
    { id = "drums_green_pair", title = "Green drums (pair)", tags = { "barrel", "drum", "green" }, box = { 116.9, -0.4, -63.3, 135.6, 10.2, -47 } },
    { id = "drum_green", title = "Green drum", tags = { "barrel", "drum", "green" }, box = { 213.8, -0.4, -42.7, 226.8, 10.2, -30 } },
    { id = "crate_weathered_a", title = "Weathered crate", tags = { "crate", "wood" }, coll = { "box" }, box = { -222.5, -0.1, -88.9, -159.4, 33.6, -32.6 } },
    { id = "crate_weathered_b", title = "Weathered crate (b)", tags = { "crate", "wood" }, coll = { "box" }, box = { 311.3, -0.1, -54.3, 370.2, 33.7, 8.2 } },
    { id = "door_panel", title = "Door panel and post", tags = { "door", "wood" }, coll = "none", box = { 72.5, -0.5, -148.3, 135.4, 51.9, -99 } },
    { id = "rust_block", title = "Rusty block", tags = { "block", "rust" }, box = { 139.6, -0.2, -87.9, 144.2, 2.7, -82 } },
  },
}
