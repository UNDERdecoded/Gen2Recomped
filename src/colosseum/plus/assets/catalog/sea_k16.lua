-- COLOSSEUM+ asset library (KYOGRE round 16, 2026-12-22): original sea-coast pieces (data/models/library_k16.lua,
-- make_library_models_k16.py). Front = the field camera (south) at f = 0. Names carry "rock" / "driftwood" / "shells" so the
-- build-right scan reads the ones standing in the sea as sea pieces.
return {
  kind = "pieces", theme = "sea_k16", title = "Original, KYOGRE r16 (sea stacks, arch, smugglers' shack, cave mouth, reef, tide pool)",
  list = {
    { id = "rock_stack", model = "plus:lib_rock_stack_k16", title = "Weathered sea stack, nesting gulls (86 u)", tags = { "sea", "rock", "stack", "gull", "cliff" }, coll = { "cyl", r = 16 } },
    { id = "rock_arch", model = "plus:lib_rock_arch_k16", title = "Sea arch (56 u)", tags = { "sea", "rock", "arch" }, coll = "none" },
    { id = "smuggler_shack", model = "plus:lib_smuggler_shack_k16", title = "Smugglers' timber shack (34 x 26)", tags = { "shack", "hut", "wood", "smuggler", "coast" }, coll = { "box", w = 36, d = 28 } },
    { id = "cave_mouth_rock", model = "plus:lib_cave_mouth_rock_k16", title = "Rock outcrop with a cave mouth", tags = { "rock", "cave", "smuggler" }, coll = { "box", w = 50, d = 26 } },
    { id = "sea_chest", model = "plus:lib_sea_chest_k16", title = "Sea chest", tags = { "chest", "smuggler", "treasure" }, coll = { "box", w = 12, d = 8 } },
    { id = "tide_pool_rock", model = "plus:lib_tide_pool_rock_k16", title = "Tide pool in wet rocks", tags = { "sea", "rock", "pool", "shore" }, coll = "none" },
    { id = "shells", model = "plus:lib_shells_k16", title = "Shells on the sand", tags = { "shore", "shell", "beach" }, coll = "none" },
    { id = "rope_rail", model = "plus:lib_rope_rail_k16", title = "Rope railing (40 u)", tags = { "rail", "rope", "wood" }, coll = "none" },
    { id = "rock_steps", model = "plus:lib_rock_steps_k16", title = "Rock steps (20 u up over 44 u, climbing north)", tags = { "rock", "stair", "steps" }, coll = "none" },
    { id = "reef_rock", model = "plus:lib_reef_rock_k16", title = "Reef rock with coral", tags = { "sea", "rock", "reef", "coral" }, coll = { "cyl", r = 9 } },
    { id = "driftwood", model = "plus:lib_driftwood_k16", title = "Bleached driftwood", tags = { "shore", "driftwood", "wood" }, coll = "none" },
  },
}