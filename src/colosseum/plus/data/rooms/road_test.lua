-- COLOSSEUM+ round 4 room "plus:road_test": the OPEN ROAD feasibility patch
-- (road/RoadPatch). Its base disc room is only loaded for the field's setup;
-- the patch swaps in ORIGINAL generated terrain chunks, the terrain collision,
-- the clock's sky and the disc's journey bike (by reference). Developer
-- content: reached from the model lab's side door.
return {
  kind = "room",
  id = "plus:road_test",
  base = "M1_houseA_1F",
  title = "TEST: Open road patch",
  road = "test_patch",
  seed = 4,
  entries = { { base = 1 } },
}
