-- COLOSSEUM+ round 4 room "plus:model_lab": a disc house (M1_houseA_1F, by
-- reference, as plus:test_annex) holding the ORIGINAL Blender test models
-- (models/models.lua) drawn by the port's renderer. Developer content.
return {
  kind = "room",
  id = "plus:model_lab",
  base = "M1_houseA_1F",
  title = "TEST: Model lab",
  entries = { { base = 1 } },
  npcs = {
    { id = "lab_figure", model = "plus:test_figure", x = 0, y = 0, z = -4, f = 0 },
  },
  props = {
    { id = "lab_cube", model = "plus:test_cube", x = -15, y = 0, z = -2, f = 20, solid = true },
    { id = "lab_rock", model = "plus:test_rock", x = 15, y = 0, z = -1, f = 30, solid = true },
  },
  doors = {
    { id = "lab_out", x = 1, y = 0, z = 25, r = 5, to = { room = "plus:test_annex", entry = 1 } },
    { id = "lab_road", x = -26, y = 0, z = -10, r = 5, to = { room = "plus:road_test", entry = 1 } },
  },
}
