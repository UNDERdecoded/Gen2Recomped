-- COLOSSEUM+ RAILBIKE round 1: Outskirt Stand (disc room S1_out, by reference) - ORRE RAIL's first stop beside the Stand's
-- own old line (railbike2: the open sand in front of the Stand's freight cars - they stand behind it, never between the camera and it; found by the kit's footprint probe). Nothing of the disc room is changed: the
-- TICKET OFFICE (rb1.station, original), its CLERK (quest rail), the TIMETABLE BOARD, a lamp.
return {
  kind = "overlay",
  room = "S1_out",
  npcs = {
    { id = "rail_outskirt_clerk", char = 16, x = -118, y = 0, z = 24, f = 0, talk = "rail.talk_clerk_outskirt", name = "rail.clerk_name" },
  },
  triggers = {
    { id = "rail_outskirt_board", x = -80, y = 0, z = 20, w = 12, d = 6, script = "rail.board_outskirt", uxHint = "clue" },
  },
  props = {
    { id = "rail_outskirt_office", piece = "rb1.station", x = -112, y = 0, z = 8, f = 0 },
    { id = "rail_outskirt_boardp", piece = "rb1.board", x = -80, y = 0, z = 14, f = 0 },
    { id = "rail_outskirt_lamp", piece = "lights.street_lamp", x = -140, y = 0, z = 26, f = 0, solid = false },
  },
}