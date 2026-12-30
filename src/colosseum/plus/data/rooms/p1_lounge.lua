-- COLOSSEUM+ round 17 / 18 room "plus:p1_lounge": GONZAP's LOUNGE, BEFORE THE OPENING (COLOSSEUM_PLUS.md 3.4 P1, chapter P1
-- "Last Job"). Round 18: the disc's own lounge from the opening (S2_bossroom_1: the long orange room the movie's grunts
-- drink in, the sofa, the long table, the bar, the boss's desk) BY REFERENCE - the INTACT room (round 17 stood on the
-- second floor of the blown-up hideout, S2_building_2F_2). It has no collision on the disc: built from its own render
-- triangles (`discColl`). The stairwell in its east side goes down to the halls. The "before" layer: GONZAP at his desk,
-- the cook HABB by the bar with his crate of berries (a rest; SQ02's ORAN BERRY), a hand on the sofa, the ledger on the
-- desk, JORY's DECK under the long table (SQ01).
--   entries: 1 at the head of the stairwell (from the halls).
local REPORTED = { flag = "p1.reported" }
local NOT_REPORTED = { flag = "p1.reported", is = false }
return {
  kind = "room",
  id = "plus:p1_lounge",
  base = "S2_building_1F_2",
  visual = "S2_bossroom_1",
  discColl = { ceiling = 20, translucentFloors = true, flight = "down" }, -- cpstair1: flight (prologue/P1Stairs) -- (the roof slab at 26 cut: Wes walks the floor at 0; the grates carry him)
  title = "SNAGEM HIDEOUT LOUNGE",
  music = 0x3FA, musicNight = 0x3D1, -- cpprofix1: the hideout's song by day, the night shift's at night (prologue/Prologue.roomMusic)
  -- (the user's bug "the upstairs floor is see through": the lounge's stairwell is a hole in the disc model with nothing
  -- drawn under it - the cutscene room never needed the flight below - so the camera looked through the floor into the
  -- clear colour; prologue/P1Backdrop's `well` builds the shaft, its landing and the steps down under the hole)
  -- cpstair1 (user: "not facing the right way"): the flight starts at the shaft's open NORTH edge and goes down along z in
  -- the disc's own shaft (`flight`, prologue/P1Stairs; the old well's boxes ran across it from the east wall)
  backdrop = { kind = "well", x0 = 16, z0 = -42, x1 = 40, z1 = -16, top = 0, depth = 30, flight = "down", around = "auto" }, -- polish13: + the dark ground and ring round the building (audit e VOID; prologue/P1Backdrop `around`)
  entries = { { 25.5, 0, -52, 180 } }, -- cpstair1: at the head of the flight, facing away from it (was 8, -40: behind the railing)
  arrive = "p1.lounge_first", -- round 18: the room's first-sight scene (prologue/Prologue.tick starts it once the fade is in)
  doors = {
    { id = "down_e", x = 25.7, y = -17, z = -20, r = 15, h = 15, -- cpstair1: some five steps down the flight (was plus18: the whole stairwell, a fall into the shaft)
      to = { room = "plus:p1_hall", entry = 3 } },
  },
  npcs = {
    { id = "p1_gonzap", char = 79, x = 26, y = 0, z = 46, f = 270, talk = "p1.talk_gonzap", name = "p1.gonzap_name", when = NOT_REPORTED },
    { id = "p1_cook", char = 26, x = 24, y = 0, z = 8, f = 270, talk = "p1.talk_cook", name = "p1.cook_name" },
    { id = "p1_lounger", char = 108, x = -12, y = 0, z = -40, f = 90, name = "p1.grunt_name", talk = "p1.lounge_in", when = NOT_REPORTED },
  },
  props = {
    { id = "p1_berries", piece = "original2.produce_crates", x = 28, y = 0, z = 22, f = 270, scale = 0.5 },
  },
  triggers = {
    { id = "p1_ledger", x = 8, y = 0, z = 38, w = 6, d = 6, script = "p1.ledger" },
    { id = "sq02_berry", x = 19, y = 0, z = 16, w = 8, d = 6, script = "sq02.berry", when = { flag = "sq02.fed", is = false } },
    { id = "sq01_deck", x = -12, y = 0, z = -4, w = 6, d = 8, script = "sq01.deck", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.deck", is = false } } } },
  },
}
