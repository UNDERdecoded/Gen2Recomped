-- COLOSSEUM+ asset library (OC1, 2026-12-31): ORIGINAL sea models (data/models/library_oc1.lua). y = 0 is the water's level; front = south at f = 0.
return {
  kind = "pieces", theme = "ocean1", title = "The open sea: rocks, markers, boats, drift (OC1 originals)",
  list = {
    { id = "dive_buoy", model = "plus:lib_dive_buoy_oc1", title = "Divers' buoy (over a dive spot)", tags = { "sea", "water", "dive_buoy" }, coll = "none" },
    { id = "channel_marker", model = "plus:lib_channel_marker_oc1", title = "Channel marker on piles", tags = { "sea", "water", "channel_marker" }, coll = { "cyl", r = 10 } },
    { id = "sea_stack", model = "plus:lib_sea_stack_oc1", title = "Tall sea stack", tags = { "sea", "water", "sea_stack" }, coll = { "cyl", r = 44 } },
    { id = "sea_arch", model = "plus:lib_sea_arch_oc1", title = "Sea arch (ride under it)", tags = { "sea", "water", "sea_arch" }, coll = { "boxes", { -98, -34, -30, 26 }, { 34, -26, 96, 26 } } },
    { id = "sea_rocks", model = "plus:lib_sea_rocks_oc1", title = "Low rocks in the swell", tags = { "sea", "water", "sea_rocks" }, coll = { "cyl", r = 26 } },
    { id = "reef_top", model = "plus:lib_reef_top_oc1", title = "A reef's crown out of the water", tags = { "sea", "water", "reef_top" }, coll = { "box", w = 34, d = 20 } },
    { id = "sandbar", model = "plus:lib_sandbar_oc1", title = "A sandbar with drift wood", tags = { "sea", "water", "sandbar" }, coll = { "box", w = 62, d = 24 } },
    { id = "fishing_boat", model = "plus:lib_fishing_boat_oc1", title = "Small fishing boat", tags = { "sea", "water", "fishing_boat" }, coll = { "box", w = 34, d = 11 } },
    { id = "raft", model = "plus:lib_raft_oc1", title = "A castaway's raft", tags = { "sea", "water", "raft" }, coll = { "cyl", r = 15 } },
    { id = "drift_crates", model = "plus:lib_drift_crates_oc1", title = "Lost cargo adrift", tags = { "sea", "water", "drift_crates" }, coll = "none" },
    { id = "net_floats", model = "plus:lib_net_floats_oc1", title = "A set net on floats", tags = { "sea", "water", "net_floats" }, coll = "none" },
    { id = "beacon", model = "plus:lib_beacon_oc1", title = "A small light on a rock", tags = { "sea", "water", "beacon" }, coll = { "cyl", r = 42 } },
    { id = "gull_post", model = "plus:lib_gull_post_oc1", title = "Mooring post with gulls", tags = { "sea", "water", "gull_post" }, coll = { "cyl", r = 7 } },
    { id = "drift_log", model = "plus:lib_drift_log_oc1", title = "A bleached trunk adrift", tags = { "sea", "water", "drift_log" }, coll = "none" },
    { id = "kelp_mat", model = "plus:lib_kelp_mat_oc1", title = "A mat of drifting kelp", tags = { "sea", "water", "kelp_mat" }, coll = "none" },
  },
}
