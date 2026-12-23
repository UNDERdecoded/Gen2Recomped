-- COLOSSEUM+ asset library (RAILBIKE round 2): the passenger car's bays, the scenery strips, the train (data/models/library_rb2.lua,
-- tools/colosseum_plus/assets/make_library_models_rb2.py). Front = the field camera (south) at f 0; box coll w / d = HALF extents.
return {
  kind = "pieces", theme = "rb2", title = "Original, railbike 2 (the passenger car, the train)",
  list = {
    { id = "wall_a", model = "plus:lib_rb2_wall_a", title = "Car window bay (open sash, wainscot, luggage rack with bags; mix a)", tags = { "rail", "train", "car" }, coll = { "box", w = 20, d = 1.5, z = 0 } },
    { id = "wall_b", model = "plus:lib_rb2_wall_b", title = "Car window bay (mix b)", tags = { "rail", "train", "car" }, coll = { "box", w = 20, d = 1.5, z = 0 } },
    { id = "seats", model = "plus:lib_rb2_seats", title = "Car seat bay (two facing benches, a table)", tags = { "rail", "train", "car" }, coll = { "box", w = 16, d = 6.5, z = 6.5 } },
    { id = "floor", model = "plus:lib_rb2_floor", title = "Car floor (planks, aisle runner)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "ceiling", model = "plus:lib_rb2_ceiling", title = "Car ceiling (down-facing, pendant lamp)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "end", model = "plus:lib_rb2_end", title = "Car end wall with the vestibule door", tags = { "rail", "train", "car" }, coll = { "box", w = 22, d = 1.5 } },
    { id = "nook", model = "plus:lib_rb2_nook", title = "Conductor's nook (desk, ticket rack, stool)", tags = { "rail", "train", "car" }, coll = { "box", w = 8.5, d = 4, z = -2 } },
    { id = "far", model = "plus:lib_rb2_far", title = "Scenery: far mesas (800 u strip)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "mid", model = "plus:lib_rb2_mid", title = "Scenery: rock cut and dunes (600 u strip)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "near", model = "plus:lib_rb2_near", title = "Scenery: telegraph poles, wires, scrub (400 u strip)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "ground", model = "plus:lib_rb2_ground", title = "The land under the car: sand, ballast, track", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "loco", model = "plus:lib_rb2_loco", title = "Desert diesel locomotive (red / cream, 64 u)", tags = { "rail", "train", "car" }, coll = "none" },
    { id = "coach", model = "plus:lib_rb2_coach", title = "Passenger coach (cream / red, 80 u)", tags = { "rail", "train", "car" }, coll = "none" },
  },
}
