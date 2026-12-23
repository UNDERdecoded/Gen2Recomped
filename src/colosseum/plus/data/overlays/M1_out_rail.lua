-- COLOSSEUM+ RAILBIKE round 1: Phenac City (disc room M1_out, by reference) - ORRE RAIL's PHENAC office on the sand outside
-- the city wall, west of the bridge in (a free, flat patch found by the kit's footprint probe). Nothing of the disc room is
-- changed: the TICKET OFFICE (rb1.station, original), its CLERK (quest rail), the TIMETABLE BOARD, a lamp.
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "rail_phenac_clerk", char = 16, x = -126, y = 0, z = 342, f = 0, talk = "rail.talk_clerk_phenac", name = "rail.clerk_name" },
  },
  triggers = {
    { id = "rail_phenac_board", x = -88, y = 0, z = 338, w = 12, d = 6, script = "rail.board_phenac", uxHint = "clue" },
  },
  props = {
    { id = "rail_phenac_office", piece = "rb1.station", x = -120, y = 0, z = 326, f = 0 },
    { id = "rail_phenac_boardp", piece = "rb1.board", x = -88, y = 0, z = 332, f = 0 },
    { id = "rail_phenac_lamp", piece = "lights.street_lamp", x = -146, y = 0, z = 344, f = 0, solid = false },
  },
}