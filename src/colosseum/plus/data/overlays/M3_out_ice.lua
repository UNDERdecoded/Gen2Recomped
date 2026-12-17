-- COLOSSEUM+ NORTHERN ICE REGION, round 1: Agate Village (disc room M3_out, by reference) - RANGER HILDE of the ORRE RANGERS'
-- north station (main quest "Word from the North", COLOSSEUM_PLUS.md 15.23), a new character wearing the disc's female hunter
-- row by reference, on the village side of the bridge after the credits. Nothing of the disc room is changed.
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "ice_hilde", char = 19, x = -140, y = 0, z = 124, f = 90, talk = "ice.talk_hilde", name = "ice.hilde_name", when = { credits = true } },
  },
}
