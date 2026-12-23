-- COLOSSEUM+ asset library (CPLUS-POLISH round 4, 2026-12-23): original pieces (data/models/library_cpol4.lua,
-- tools/colosseum_plus/assets/make_library_models_cpol4.py). Front = the field camera (south) at f 0. A stair's low end is
-- its south (+z) end, its foot at the low tier's height; its walk is the room's own ramp (coll "none").
return {
  kind = "pieces", theme = "cpol4", title = "Original, polish 4 (timber cliff stairs, net shed)",
  list = {
    { id = "cliff_stair", model = "plus:lib_cpol4_cliff_stair", title = "Cliff stair 48 x 48 (timber steps, stone base, rope rails)", tags = { "stair", "steps", "timber", "rope", "coast", "cliff" }, coll = "none" },
    { id = "knoll_stair", model = "plus:lib_cpol4_knoll_stair", title = "Knoll stair 32 x 32 (timber steps, stone base, rope rails)", tags = { "stair", "steps", "timber", "rope", "coast", "cliff" }, coll = "none" },
    { id = "net_shed", model = "plus:lib_cpol4_net_shed", title = "Net shed with drying rack (38 x 24)", tags = { "shed", "hut", "wood", "net", "fishing", "coast" }, coll = { "box", w = 19, d = 11, x = 2 } },
  },
}
