-- COLOSSEUM+ LEGENDS round 8: Phenac City (disc room M1_out, by reference) - chapter I1 "Dust Trail" (COLOSSEUM_PLUS.md
-- 3.4 I1 / 4 SQ07-SQ11 / 9 #3). Opens once Wes and Rui have reached Phenac (disc flag 992, READ ONLY, as a gate); the
-- chapter belongs before Pyrite's police (1020) and, like I2 / I3, stays open afterwards if it was never started.
--   * The trail itself leaves from R1 THE LONG ROAD just outside the city (quests/i1.lua roadMark: a rock gate beside the
--     road). Round 8 play / POLISH r7: the south plaza's pockets hold gym 4's door (west) and the I2 gatehouse (east), and
--     the gate path is the map link, so the round's first postern / rock props here were taken out again.
--   * CORRA VELL, the courier, inside the gate; ODELL the postmaster (SQ07), the busker FENWICK (SQ08), NELL who lost her
--     purse (SQ09).
local OFFER = { discFlag = 992 }
local ASKED = { flag = "i1.asked" }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "i1_corra", char = 18, x = 100, y = 0, z = 284, f = 225, talk = "i1.talk_corra", name = "i1.corra_name", when = OFFER }, -- phwall1: 116,296 f0 -> 100,284 f225 (USER BUG: she stood 4 u INSIDE the east ring wall, its face runs x + z ~ 404 here; now 14 u in front of it on the walk, facing into the city)
    { id = "sq07_odell", char = 25, x = -110, y = 0, z = 200, f = 0, talk = "sq07.talk_odell", name = "sq07.odell_name", when = { all = { OFFER, ASKED } } },
    { id = "sq08_fenwick", char = 11, x = 140, y = 0, z = 230, f = 270, -- phwall1: 146,236 -> 140,230 (his back touched the ring wall's face)
 talk = "sq08.talk_fenwick", name = "sq08.fenwick_name", when = OFFER },
    { id = "sq09_nell", char = 13, x = -128, y = 0, z = 254, f = 45, talk = "sq09.talk_nell", name = "sq09.nell_name", when = OFFER },
  },
  obstacles = {
    { id = "i1_trail_sign", kind = "sign", x = -14, y = 0, z = 318, f = 0, look = "i1.trail_sign", piece = "original3.signpost_old" },
  },
  triggers = {
    -- SQ07: back at CORRA with her ROUTE BOOK (a trigger round her, as SQ21's hand-in)
    { id = "sq07_hand_in", x = 93, y = 0, z = 277, w = 14, d = 12, -- phwall1: 116,306 -> 93,277 (round CORRA's new spot, on her walk side; it was inside the wall)
 script = "sq07.hand_in", when = { all = { { flag = "sq07.book" }, { flag = "sq07.done", is = false } } } },
  },
  props = {
    -- CORRA's parcels by her spot inside the gate
    { id = "i1_parcels", piece = "outskirt.crate_weathered_a", x = 114, y = 0, z = 268, f = 315, scale = 0.45 }, -- phwall1: 132,292 f270 -> 114,268 f315 (USER BUG: the crate stood 12.7 u inside the east ring wall and poked out of its face; now beside CORRA, square to the wall, 8 u clear of it)
  },
}
