-- COLOSSEUM+ asset library (RAILBIKE round 2): ORIGINAL models for the ORRE RAIL's passenger car (window / seat bays, floor,
-- ceiling, end door, conductor's nook), the scenery scrolled past its windows and the train seen from outside, made headless in
-- Blender by tools/colosseum_plus/assets/make_library_models_rb2.py (seeded; no disc data). assets/catalog/rb2.lua lists them.
return {
  kind = "models",
  list = {
    -- cpmodel5: the car, its land and its scenery re-made (files *_cpm5.glb)
    { id = "lib_rb2_wall_a", file = "models/lib_rb2_wall_a_cpm5.glb", title = "LIB-RB2: Car window bay (open sash, wainscot, luggage rack with bags; mix a)" },
    { id = "lib_rb2_wall_b", file = "models/lib_rb2_wall_b_cpm5.glb", title = "LIB-RB2: Car window bay (mix b)" },
    { id = "lib_rb2_seats", file = "models/lib_rb2_seats_cpm5.glb", title = "LIB-RB2: Car seat bay (two facing benches, a table)" },
    { id = "lib_rb2_floor", file = "models/lib_rb2_floor_cpm5.glb", title = "LIB-RB2: Car floor (planks, aisle runner)" },
    { id = "lib_rb2_ceiling", file = "models/lib_rb2_ceiling_cpm5.glb", title = "LIB-RB2: Car ceiling (down-facing, pendant lamp)" },
    { id = "lib_rb2_end", file = "models/lib_rb2_end_cpm5.glb", title = "LIB-RB2: Car end wall with the vestibule door" },
    { id = "lib_rb2_nook", file = "models/lib_rb2_nook_cpm5.glb", title = "LIB-RB2: Conductor's nook (desk, ticket rack, stool)" },
    { id = "lib_rb2_far", file = "models/lib_rb2_far_cpm5.glb", title = "LIB-RB2: Scenery: far mesas (800 u strip)" },
    { id = "lib_rb2_mid", file = "models/lib_rb2_mid_cpm5.glb", title = "LIB-RB2: Scenery: rock cut and dunes (600 u strip)" },
    { id = "lib_rb2_near", file = "models/lib_rb2_near_cpm5.glb", title = "LIB-RB2: Scenery: telegraph poles, wires, scrub (400 u strip)" },
    { id = "lib_rb2_ground", file = "models/lib_rb2_ground_cpm5.glb", title = "LIB-RB2: The land under the car: sand, ballast, track" },
    { id = "lib_rb2_loco", file = "models/lib_rb2_loco_mv1.glb", title = "LIB-RB2: Desert diesel locomotive (red / cream, 64 u)" },
    { id = "lib_rb2_coach", file = "models/lib_rb2_coach_mv1.glb", title = "LIB-RB2: Passenger coach (cream / red, 80 u)" },
  },
}
