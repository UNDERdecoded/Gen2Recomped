-- COLOSSEUM+ asset catalog, theme "legends2" (LEGENDS round 21 on: the legends theme file keeps under 8 KB): ORIGINAL library
-- models made headless in Blender (data/models/library_l21.lua, tools/colosseum_plus/assets/make_library_models_l21.py).
-- coll box w / d are HALF extents.
return {
  kind = "pieces", theme = "legends2", title = "Legendary quests: originals (round 21 on)", room = "S1_out",
  list = {
    { id = "incubator_rack", model = "plus:lib_incubator_rack", title = "Incubator rack", tags = { "lab", "egg" }, coll = { "box", w = 21, d = 8 } },
    { id = "egg_crib", model = "plus:lib_egg_crib", title = "Nursery crib", tags = { "lab", "egg" }, coll = { "box", w = 10, d = 7 } },
    { id = "shadow_lamp", model = "plus:lib_shadow_lamp", title = "Shadow lamp", tags = { "lab", "landmark" }, coll = { "boxes", { -26, -26, -19, -19 }, { 19, -26, 26, -19 }, { -26, 19, -19, 26 }, { 19, 19, 26, 26 }, { -19, -19, 19, 19 } } },
    { id = "egg_shells", model = "plus:lib_egg_shells", title = "Eggshells", tags = { "egg" }, coll = "none" },
    { id = "vent_valve", model = "plus:lib_vent_valve", title = "Vent valve", tags = { "lab", "valve" }, coll = { "cyl", r = 6 } },
  },
}
