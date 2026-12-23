-- COLOSSEUM+ LEGENDS round 23: PHENAC STADIUM (disc room M1_stadium_1F, by reference) - side quest SQ15 "Exhibition Night"
-- (chapter I2; COLOSSEUM_PLUS.md 4 / 9 #4 "stadium side wing"). Opens once the Waterworks run again (i2.done): the city
-- celebrates with an exhibition night in the stadium's side wing.
--   * PROMOTER DESMA in the entrance hall, by the wing's door (the giver);
--   * THE WING'S DOOR in the entrance corridor's west wall (by the way in): Phenac's own door (M1_out set 1, by reference),
--     its front to the corridor, flush in a Phenac frame; it opens once DESMA has asked Wes (stop -> open -> walk in on contact, polish/PolishDoorWalkC);
--     before that, A at it reads its card.
local OFFER = { flag = "i2.done" }
local ASKED = { flag = "sq15.asked" }
return {
  kind = "overlay",
  room = "M1_stadium_1F",
  npcs = {
    { id = "sq15_desma", char = 42, x = 9, y = 0, z = 160, f = 270, talk = "sq15.talk_desma", name = "sq15.desma_name", when = OFFER },
  },
  doors = {
    -- (played r23: in the hall's short corridor a stepIn door (polish/DoorStepB: heading at it within 31 u) pulled everyone walking
    -- past into the wing; the panel's own walk-in (polish/PolishDoorWalkC: stop at the door, it opens, walk in) only on contact)
    { id = "sq15_wing_door", x = -14.5, y = 0, z = 174, r = 3, to = { room = "plus:sq15_wing", entry = 1 }, when = ASKED,
      -- legends24 (user: "here the door looks backwards" - f 270 turned the panel's BACK to the corridor, its leaves swung out into
      -- the walk): Phenac's own door turned f 90 = its front faces the corridor (east), flush in the wall plane as the + rooms'
      -- doors stand (just proud of the frame's dark doorway), the leaves open INTO the wing
      look = { room = "M1_out", set = 1, x = -17.0, y = 0, z = 174, f = 90 } },
  },
  triggers = {
    { id = "sq15_wing_card", x = -10, y = 0, z = 174, w = 6, d = 14, script = "sq15.door_closed", when = { flag = "sq15.asked", is = false },
      uxHint = { icon = "hand" } },
  },
  props = {
    -- the doorway: a dark open frame in the wall behind the panel (Phenac's building kit) (legends24: the lit arrow dropped - its sign stood out past the wall top)
    { id = "sq15_wing_frame", piece = "bk_phenac.door_frame", x = -17.3, y = 0, z = 174, f = 90, kit = { dw = 13, dh = 25, open = true }, solid = false }, -- legends24: sized to the panel; its dark doorway on the wall plane shows behind the opened leaves
  },
}
