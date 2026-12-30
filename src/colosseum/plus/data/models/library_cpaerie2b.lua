-- COLOSSEUM+ asset library (CPLUS-AERIE2-2, 2026-12-26, "-- cpaerie2b"): ORIGINAL models for RIMEWATCH STATION - the hunters'
-- ground laboratory at THE BOARDING TETHER under the moored AERIE II (the Frostline Road's end) - and its research pieces.
-- Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpaerie2b.py (seeded; no disc data). Used by
-- quests/cpaerie2l.lua's roadMark (the station on the ice road) and the rooms plus:aerie2_lab_hall / _main / _wing through
-- assets/catalog/aerie2b.lua.
return {
  kind = "models",
  list = {
    { id = "lib_aerie2b_station_cpa2b", file = "models/lib_aerie2b_station_cpa2b.glb", title = "LIB-CPAERIE2B: RIMEWATCH STATION's shell (armoured block, west wing, east annexe, observatory dome, lit entrance portal, drifts)" },
    { id = "lib_aerie2b_stationdet_cpa2b", file = "models/lib_aerie2b_stationdet_cpa2b.glb", title = "LIB-CPAERIE2B: RIMEWATCH STATION's dressing (tether mast, uplink dish, power line to the ship, floodlights, vents, pipes, icicles)" },
    { id = "lib_aerie2b_tank_cpa2b", file = "models/lib_aerie2b_tank_cpa2b_cpm6.glb", title = "LIB-CPAERIE2B: a containment tank (lit cyan column, ribbed glass tube, frosted base)" }, -- cpmodel6
    { id = "lib_aerie2b_server_cpa2b", file = "models/lib_aerie2b_server_cpa2b_cpm6.glb", title = "LIB-CPAERIE2B: a server cabinet pair (status lights, cable tray)" }, -- cpmodel6
    { id = "lib_aerie2b_blocker_cpa2b", file = "models/lib_aerie2b_blocker_cpa2b.glb", title = "LIB-CPAERIE2B: a tiny plinth worn by the station's hidden road collider (r 44)" },
    { id = "lib_aerie2b_blockers_cpa2b", file = "models/lib_aerie2b_blockers_cpa2b.glb", title = "LIB-CPAERIE2B: a tiny plinth worn by the station's wing colliders (r 24)" },
    { id = "lib_aerie2b_board_cpa2b", file = "models/lib_aerie2b_board_cpa2b_cpm6.glb", title = "LIB-CPAERIE2B: THE TRACKING BOARD (wall screen: the region map, sixteen marks, read-outs)" }, -- cpmodel6
  },
}
