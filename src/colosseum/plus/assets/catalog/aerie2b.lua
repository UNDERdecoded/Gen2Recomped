-- COLOSSEUM+ asset library (CPLUS-AERIE2-2, 2026-12-26, "-- cpaerie2b"): original pieces for RIMEWATCH STATION - the hunters'
-- ground laboratory at THE BOARDING TETHER (data/models/library_cpaerie2b.lua, tools/colosseum_plus/assets/
-- make_library_models_cpaerie2b.py). Front = the field camera (south) at f = 0; origins on the ground. The STATION's origin is
-- the ground at its door (the block lies north of it, ~255 x 115 u, 62 u tall + the mast); place station_det at the SAME spot /
-- facing / scale as station.
return {
  kind = "pieces", theme = "aerie2b", title = "Original, RIMEWATCH STATION (the hunters' ice laboratory at the Aerie II's tether)",
  list = {
    { id = "station", model = "plus:lib_aerie2b_station_cpa2b", title = "RIMEWATCH STATION shell: armoured block, west wing, annexe, observatory dome, lit portal (~255 x 115 u; origin at the door)", tags = { "aerie2b", "lab", "building", "landmark", "metal" } },
    { id = "station_det", model = "plus:lib_aerie2b_stationdet_cpa2b", title = "Detail for aerie2b.station (same spot): tether mast + dish + power line, floodlights, vents, pipes, icicles", tags = { "aerie2b", "lab", "detail" } },
    { id = "tank", model = "plus:lib_aerie2b_tank_cpa2b", title = "Containment tank: lit cyan column in a ribbed glass tube (~26 u across, 52 u tall)", tags = { "aerie2b", "lab", "machine", "light" }, coll = { "box", w = 24, d = 24 } },
    { id = "server", model = "plus:lib_aerie2b_server_cpa2b", title = "Server cabinet pair: status lights, cable tray (38 x 12 u, 40 u tall)", tags = { "aerie2b", "lab", "computer", "machine" }, coll = { "box", w = 38, d = 12 } },
    -- road colliders for the station (road/RoadDecor: one circle per piece at its origin, r = min(coll w, d)), standing inside
    -- the station's walls; each wears its own tiny plinth model (a road draws an original model at its own size, and a
    -- model's collision is cached with the first piece that loads it - r l2: tank-dressed blockers stood full size in the snow)
    { id = "blocker", model = "plus:lib_aerie2b_blocker_cpa2b", title = "Hidden road collider for RIMEWATCH STATION (r 44; stand it inside the walls)", tags = { "aerie2b", "collider" }, coll = { "box", w = 44, d = 44 } },
    { id = "blocker_s", model = "plus:lib_aerie2b_blockers_cpa2b", title = "Hidden road collider for RIMEWATCH STATION's wings (r 24; inside the walls)", tags = { "aerie2b", "collider" }, coll = { "box", w = 24, d = 24 } },
    { id = "board", model = "plus:lib_aerie2b_board_cpa2b", title = "THE TRACKING BOARD: wall screen with the region map and sixteen marks (84 x 8 u, 48 u tall)", tags = { "aerie2b", "lab", "computer", "landmark" }, coll = { "box", w = 84, d = 8 } },
  },
}
