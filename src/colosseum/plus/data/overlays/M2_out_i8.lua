-- COLOSSEUM+ LEGENDS round 13: Pyrite Town (disc room M2_out, by reference) - chapter I8 "Eve of the Tower" (COLOSSEUM_PLUS.md
-- 3.4 I8) and SQ42 "Farewells". Opens once Realgam's doors stand open (disc flag 1117, READ ONLY).
--   * SABLE by the Rustgate mine head (the south canyon), listening to Cipher's frequencies on his relay set;
--   * DEPUTY RHEA (I3's SQ20) back on her beat - SQ42's Pyrite farewell.
local OFFER = { discFlag = 1117 }
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    { id = "i8_sable", char = 113, x = 40, y = 0, z = 200, f = 200, talk = "i8.talk_sable", name = "i8.sable_name", when = OFFER },
    { id = "sq42_rhea", char = 47, x = 66, y = 0, z = 196, f = 200, talk = "sq42.talk_rhea", name = "sq42.rhea_name", when = OFFER },
  },
  props = {
    { id = "i8_relay", piece = "legends.relay_rack", x = 52, y = 0, z = 190, f = 270, scale = 0.5, when = OFFER },
  },
}
