-- COLOSSEUM+ asset library (RAILBIKE round 1, 2026-12-22): original pieces for THE ORRE RAIL LINE and BIKE TUNING
-- (data/models/library_rb1.lua, tools/colosseum_plus/assets/make_library_models_rb1.py). Front = the field camera (south) at f 0.
-- box coll: w / d are HALF extents (Pieces.collision).
return {
  kind = "pieces", theme = "rb1", title = "Original, railbike 1 (rail line + bike tuning)",
  list = {
    { id = "station", model = "plus:lib_rb1_station", title = "ORRE RAIL ticket office (booth 34 x 18, awning in front)", tags = { "rail", "station", "ticket", "building", "kiosk" }, coll = { "box", w = 19, d = 11, z = -2 } },
    { id = "board", model = "plus:lib_rb1_board", title = "Timetable board", tags = { "rail", "station", "board", "sign", "timetable" }, coll = { "box", w = 10, d = 2 } },
    { id = "seat", model = "plus:lib_rb1_seat", title = "Passenger car seat bay", tags = { "rail", "train", "seat", "bench", "car" }, coll = { "box", w = 11, d = 12 } },
    { id = "window", model = "plus:lib_rb1_window", title = "Passenger car window bay (wall section, 40 u)", tags = { "rail", "train", "window", "wall", "car" }, coll = "none" },
    { id = "gap", model = "plus:lib_rb1_gap", title = "Jump gap (dry crack, 120 u along X)", tags = { "gap", "crack", "jump", "bike", "road" }, coll = "none" },
    { id = "ramp", model = "plus:lib_rb1_ramp", title = "Kicker ramp (timber)", tags = { "ramp", "jump", "bike", "timber" }, coll = "none" },
    { id = "bike_stand", model = "plus:lib_rb1_bike_stand", title = "Workshop bike stand + parts rack", tags = { "bike", "workshop", "tools", "rack", "wheel" }, coll = { "box", w = 14, d = 7, z = -4 } },
    { id = "trial_post", model = "plus:lib_rb1_trial_post", title = "Time trial post", tags = { "trial", "race", "post", "flag", "bike" }, coll = { "cyl", r = 2.5 } },
  },
}