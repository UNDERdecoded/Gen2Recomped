-- COLOSSEUM+ asset library (RAILBIKE round 1): ORIGINAL models for THE ORRE RAIL LINE (the stations' ticket office and
-- timetable board, the passenger car's seat bay and window bay) and BIKE TUNING (the workshop's bike stand, the jump gap and
-- its kicker ramp, the time trial post), made headless in Blender by tools/colosseum_plus/assets/make_library_models_rb1.py
-- (seeded; no disc data). assets/catalog/rb1.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_rb1_station", file = "models/lib_rb1_station_mo1.glb", title = "LIB-RB1: ORRE RAIL ticket office (booth, awning, clock)" },
    { id = "lib_rb1_board", file = "models/lib_rb1_board_cpm5.glb", title = "LIB-RB1: Timetable board on posts" }, -- cpmodel5
    { id = "lib_rb1_seat", file = "models/lib_rb1_seat_mi1.glb", title = "LIB-RB1: Passenger car seat bay (two benches, a table)" },
    { id = "lib_rb1_window", file = "models/lib_rb1_window.glb", title = "LIB-RB1: Passenger car window bay (panelling, sash window, luggage rack)" },
    { id = "lib_rb1_gap", file = "models/lib_rb1_gap.glb", title = "LIB-RB1: Jump gap (a dry crack, 120 u along X)" },
    { id = "lib_rb1_ramp", file = "models/lib_rb1_ramp.glb", title = "LIB-RB1: Timber kicker ramp (rises toward -Z)" },
    { id = "lib_rb1_bike_stand", file = "models/lib_rb1_bike_stand_ms3.glb", title = "LIB-RB1: Workshop bike stand and parts rack" },
    { id = "lib_rb1_trial_post", file = "models/lib_rb1_trial_post_ms5.glb", title = "LIB-RB1: Time trial post (chequered board)" },
  },
}