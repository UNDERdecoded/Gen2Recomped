-- COLOSSEUM+ asset library (assets round 1): Agate Village pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Agate's woods: roots, mossy spires, plank decks, root houses. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "agate", title = "Agate Village", room = "M3_out",
  list = {
    { id = "root_house", title = "House under a root", tags = { "building", "house", "root", "tree" }, coll = { "box" }, box = { -262.2, 39.6, -134.6, -107.3, 135.6, -69.8 } },
    { id = "bridge_rail", title = "Log bridge with rail", tags = { "bridge", "wood", "rail" }, coll = { "boxes", { -37, -15.5, 37, -9.2 }, { -37, 9.2, 37, 15.5 } }, -- polish3: the two rails only (was the whole footprint: the deck could not be walked)
      box = { -55.2, 32.8, 117.9, 18.9, 54.2, 149.2 } },
    { id = "moss_house", title = "Moss house", tags = { "building", "house", "moss" }, coll = { "box" }, box = { -243.9, 39.6, -51.5, -171.8, 87.8, 20 } },
    { id = "root_tall_a", title = "Tall root", tags = { "root", "tree", "wood" }, coll = { "cyl", r = 5 }, box = { -330.3, -169.7, -103.4, -289.4, 24.7, -76.5 } },
    { id = "root_tall_b", title = "Tall root (thin)", tags = { "root", "tree", "wood" }, coll = { "cyl", r = 4 }, box = { -321.6, -152.6, -17.3, -291.8, -13.7, 2 } },
    { id = "root_arch", title = "Root arch", tags = { "root", "tree", "wood", "arch" }, coll = "none", box = { -76.4, -31.6, 165.1, -54, 29.2, 267.8 } },
    { id = "root_knot", title = "Root knot", tags = { "root", "wood" }, box = { -233.1, -19.1, 53, -192.4, 32.9, 79.8 } },
    { id = "root_hanging", title = "Hanging root", tags = { "root", "wood" }, coll = "none", box = { 74.9, -11.3, 117.5, 84.2, 38.7, 130.3 } },
    { id = "root_thorn", title = "Root thorn", tags = { "root", "wood" }, coll = { "cyl", r = 3 }, box = { -309.6, -82.6, -57.7, -287.1, 18.7, -36.8 } },
    { id = "stump", title = "Mossy stump", tags = { "stump", "wood", "log", "moss" }, box = { 66.6, 80, -87.9, 83.4, 113.7, -73.3 } },
    { id = "plank_square", title = "Square plank deck", tags = { "plank", "deck", "wood", "edge", "south_edge" }, coll = "none", box = { -34.8, -7.5, 26.9, 2, -4, 63.7 } },
    { id = "spire_tree_a", title = "Mossy spire tree (small)", tags = { "tree", "spire", "moss" }, coll = { "cyl", r = 8 }, box = { -1198.5, -151.3, -1145.1, -1164.8, -69.9, -1116.1 } },
    { id = "spire_tree_b", title = "Mossy spire tree", tags = { "tree", "spire", "moss" }, coll = { "cyl", r = 10 }, box = { -569.3, -174.7, -1424.6, -524.1, -51.5, -1384 } },
    { id = "spire_tree_c", title = "Mossy spire tree (large)", tags = { "tree", "spire", "moss" }, coll = { "cyl", r = 18 }, box = { -547.8, -196.5, -214.5, -468.6, -4.2, -146.4 } },
    { id = "spire_tree_d", title = "Mossy spire tree (huge)", tags = { "tree", "spire", "moss" }, coll = { "cyl", r = 18 }, box = { -936.1, -185, -1210.6, -865.9, 33.4, -1138.8 } },
    { id = "deck_a", title = "Plank deck", tags = { "plank", "deck", "wood", "edge", "south_edge" }, coll = "none", box = { -152.8, -1.2, 220.2, -98.5, 0.2, 305.9 } },
    { id = "deck_b", title = "Plank deck (square)", tags = { "plank", "deck", "wood" }, coll = "none", box = { -151.2, -1.2, 537.2, -99.2, 0.2, 593 } },
    { id = "deck_c", title = "Plank deck (wide)", tags = { "plank", "deck", "wood" }, coll = "none", box = { -152.2, -1.2, 464.6, -100, 0.2, 509.8 } },
    { id = "plank_strip", title = "Plank strip", tags = { "plank", "wood", "path", "edge", "south_edge" }, coll = "none", box = { -144, -5.2, 444.6, -129.4, -3.8, 595.1 } },
  },
}
