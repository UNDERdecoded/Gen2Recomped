-- COLOSSEUM+ LEGENDS round 13: Pyrite Town (disc room M2_out, by reference) - chapter I8 "Eve of the Tower" (COLOSSEUM_PLUS.md
-- 3.4 I8) and SQ42 "Farewells". Opens once Realgam's doors stand open (disc flag 1117, READ ONLY).
--   * SABLE by the Rustgate mine head (the south canyon), listening to Cipher's frequencies on his relay set;
--   * DEPUTY RHEA (I3's SQ20) back on her beat - SQ42's Pyrite farewell.
local OFFER = { discFlag = 1117 }
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    -- town1: z 200 -> 208: SQ17's JEB stands on 40,200 from i3.done on - both can be shown (spawn-guard scan, 2026-12-23)
    -- townfit1: SABLE and his relay set on the east side of the canyon lane, by the winding house (40,208 / 52,190 stood in
    -- the lane from the world-map arrival up into town; a first try on the west side put him in the Fortune Teller's doorway);
    -- the relay rack at 0.35 (0.5 = a 30 u cabinet); RHEA a step into the lane's edge to make room
    { id = "i8_sable", char = 113, x = 52, y = 0, z = 206, f = 200, talk = "i8.talk_sable", name = "i8.sable_name", when = OFFER },
    { id = "sq42_rhea", char = 47, x = 42, y = 0, z = 190, f = 200, talk = "sq42.talk_rhea", name = "sq42.rhea_name", when = OFFER }, -- townfit1: was 66,196
  },
  props = {
    { id = "i8_relay", piece = "legends.relay_rack", x = 64, y = 0, z = 196, f = 270, scale = 0.35, when = OFFER }, -- townfit1: was 52,190 / 0.5
  },
}
