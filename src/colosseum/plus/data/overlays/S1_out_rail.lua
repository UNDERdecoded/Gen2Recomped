-- COLOSSEUM+ RAILBIKE round 1: Outskirt Stand (disc room S1_out, by reference) - ORRE RAIL's first stop beside the Stand's
-- own old line (railbike2: the open sand in front of the Stand's freight cars - they stand behind it, never between the camera and it; found by the kit's footprint probe). Nothing of the disc room is changed: the
-- TICKET OFFICE (rb1.station, original), its CLERK (quest rail), the TIMETABLE BOARD, a lamp.
-- cprail1: moved from the west edge (-112,8) to the open sand at the back EAST of the diner: gym 2 (-80,28) had been built over its
-- board and its arrival spot, and the office lay across the way out's plane (x -128).
return {
  kind = "overlay",
  room = "S1_out",
  npcs = {
    { id = "rail_outskirt_clerk", char = 16, x = 29, y = 0, z = -16, f = 0, talk = "rail.talk_clerk_outskirt", name = "rail.clerk_name" },
  },
  triggers = {
    { id = "rail_outskirt_board", x = 14, y = 0, z = -14, w = 12, d = 6, script = "rail.board_outskirt", uxHint = "clue" },
  },
  props = {
    { id = "rail_outskirt_office", piece = "rb1.station", x = 53, y = 0, z = -20, f = 0 },
    { id = "rail_outskirt_boardp", piece = "rb1.board", x = 14, y = 0, z = -20, f = 0, scale = 0.8 },
    { id = "rail_outskirt_lamp", piece = "lights.street_lamp", x = 76, y = 0, z = -16, f = 0, solid = false },
  },
}