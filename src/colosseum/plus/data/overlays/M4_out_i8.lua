-- COLOSSEUM+ LEGENDS round 13: The Under (disc room M4_out, by reference) - SQ42 "Farewells": MERRIT (I7's collector) at his
-- stall. Opens once Realgam's doors stand open (disc flag 1117, READ ONLY).
local OFFER = { discFlag = 1117 }
return {
  kind = "overlay",
  room = "M4_out",
  npcs = {
    { id = "sq42_merrit", char = 25, x = 75, y = 0, z = -58, f = 0, -- phwall1: 76,-80 -> 75,-58 (3 u inside a wall: the wallin audit)
 talk = "sq42.talk_merrit", name = "sq42.merrit_name", when = OFFER },
  },
}
