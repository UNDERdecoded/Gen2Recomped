-- COLOSSEUM+ asset library (CPLUS-SNOWSTAGE, 2026-12-23, tag "-- snow1"): ORIGINAL BATTLE STAGES - the parts plus/stage/PlusStage
-- puts together as one battle stage (the disc has no snow / ice battle field). Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_snow1.py (seeded; no disc data). Not catalog pieces (no field placement).
-- The stage's centre / floor height = the disc stages' (0, 0, 0): flat inside r 235, the battlers' feet at y 0.
return {
  kind = "models",
  list = {
    -- THE NORTHREACH SNOWFIELD (R15 THE FROSTLINE ROAD)
    { id = "lib_bst1_snow_floor", file = "models/lib_bst1_snow_floor.glb", title = "LIB-SNOW1: snowfield battle floor - trodden ring with footprints, soft sparkling snow, drifts toward the rim (r 720)" },
    { id = "lib_bst1_snow_drifts", file = "models/lib_bst1_snow_drifts_ms7.glb", title = "LIB-SNOW1: wind-sculpted snow drifts and frost shrubs round the floor" },
    { id = "lib_bst1_snow_ice", file = "models/lib_bst1_snow_ice_ms7.glb", title = "LIB-SNOW1: ice rock clusters (faceted pale blue shards, snow at their feet)" },
    { id = "lib_bst1_snow_peaks", file = "models/lib_bst1_snow_peaks.glb", title = "LIB-SNOW1: the range - craggy peaks, rock faces with snow on their ledges, snowfields on the gentle slopes, misted feet (r 1,560-2,480)" }, -- snow2
    { id = "lib_bst1_snow_sky", file = "models/lib_bst1_snow_sky.glb", title = "LIB-SNOW1: pale overcast sky dome (r 3,400)" },
    { id = "lib_bst1_snow_far", file = "models/lib_bst1_snow_far_ms7.glb", title = "LIB-SNOW1: the far side - rolling foothills (r 700-1,660), a pine band in clumps, the far blue peaks (r 2,650-3,200)" }, -- snow2
    { id = "lib_bst1_snow_icepatch", file = "models/lib_bst1_snow_icepatch.glb", title = "LIB-SNOW1: frozen ice patches on the snowfield (blue centres, frosted rims, white cracks)" }, -- snow2
    -- THE SABLE FLATS (R1 THE LONG ROAD)
    { id = "lib_bst1_sable_floor", file = "models/lib_bst1_sable_floor.glb", title = "LIB-SNOW1: desert battle floor - rippled sand, a hard-packed earth ring with wheel ruts" },
    { id = "lib_bst1_sable_grass", file = "models/lib_bst1_sable_grass.glb", title = "LIB-SNOW1: the same floor in dry meadow grass (R1's green start by Outskirt Stand)" },
    { id = "lib_bst1_sable_dunes", file = "models/lib_bst1_sable_dunes_ms7.glb", title = "LIB-SNOW1: low dune crests and banded sandstone ledges round the floor" },
    { id = "lib_bst1_sable_rail", file = "models/lib_bst1_sable_rail.glb", title = "LIB-SNOW1: the railway - ballast bank with sleepers, two rails, telegraph poles and wires, a signal post, a water tower" },
    { id = "lib_bst1_sable_mesas", file = "models/lib_bst1_sable_mesas_ms7.glb", title = "LIB-SNOW1: far mesas and buttes in banded sandstone, hazed" },
    { id = "lib_bst1_sable_rocks", file = "models/lib_bst1_sable_rocks_ms7.glb", title = "LIB-SNOW1: banded sandstone boulders, pebble clusters and dry grass tufts near the battle ring" }, -- snow3
    { id = "lib_bst1_sable_sky", file = "models/lib_bst1_sable_sky.glb", title = "LIB-SNOW1: hot clear desert sky dome (r 3,400)" },
  },
}
