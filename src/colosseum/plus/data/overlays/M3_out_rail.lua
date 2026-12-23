-- COLOSSEUM+ RAILBIKE round 1: Agate Village (disc room M3_out, by reference) - ORRE RAIL's AGATE FLAG HALT at the head of the
-- boardwalk in (a request stop: the village has no flat ground free for an office - the kit's footprint probe found none
-- clear of its people, streams and terraces). Nothing of the disc room is changed: the TIMETABLE BOARD, a signal lamp and
-- the HALT AGENT (quest rail) on the boardwalk's east side, short of the way out over the water, the walk past them kept clear.
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "rail_agate_agent", char = 41, x = -106, y = 0, z = 180, f = 270, talk = "rail.talk_agent", name = "rail.agent_name" },
  },
  triggers = {
    { id = "rail_agate_board", x = -110, y = 0, z = 160, w = 8, d = 10, script = "rail.board_agate", uxHint = "clue" },
  },
  props = {
    { id = "rail_agate_boardp", piece = "rb1.board", x = -102, y = 0, z = 160, f = 270, scale = 0.8 },
    { id = "rail_agate_lamp", piece = "lights.barrel_lantern", x = -102, y = 0, z = 196, f = 270, solid = false },
  },
}