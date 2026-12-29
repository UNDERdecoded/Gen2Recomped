-- COLOSSEUM+ RAILBIKE round 1: Phenac City (disc room M1_out, by reference) - ORRE RAIL's PHENAC office on the sand outside
-- the city wall, west of the bridge in (a free, flat patch found by the kit's footprint probe). Nothing of the disc room is
-- changed: the TICKET OFFICE (rb1.station, original), its CLERK (quest rail), the TIMETABLE BOARD, a lamp.
-- cprail1 (user 2026-12-29: "in phenac its out of bounds trying to get there causes you to hit the fast travel or drive menu"):
-- the whole office moved INSIDE the city: just through the gate, left, its back to the planter's wall, everything facing the way
-- in (it stood outside the wall at -120,326, past the exit plane). In a row: lamp, booth (0.8: the way past stays half its
-- width or more), the clerk at its side, the board. The arrival spot: railbike/RailLine. It opens with the line (I7's gate, disc
-- flag 1101): in the city's earlier story states the disc blocks that street off.
local OPEN = { discFlag = 1101 }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "rail_phenac_clerk", char = 16, x = -54, y = 0, z = 285, f = 0, talk = "rail.talk_clerk_phenac", name = "rail.clerk_name", when = OPEN },
  },
  triggers = {
    { id = "rail_phenac_board", x = -70, y = 0, z = 286, w = 12, d = 6, script = "rail.board_phenac", uxHint = "clue", when = OPEN },
  },
  props = {
    { id = "rail_phenac_office", piece = "rb1.station", x = -33, y = 0, z = 290.5, f = 0, scale = 0.8, when = OPEN },
    { id = "rail_phenac_boardp", piece = "rb1.board", x = -70, y = 0, z = 280, f = 0, scale = 0.8, when = OPEN },
    { id = "rail_phenac_lamp", piece = "lights.street_lamp", x = -82, y = 0, z = 279, f = 0, solid = false, when = OPEN },
  },
}