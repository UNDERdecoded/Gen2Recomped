-- COLOSSEUM+ POSTGAME round 4: Realgam's plaza (D4_out, disc room by reference) - E12 SUMMIT AND CUPS' CUP BOARD
-- (COLOSSEUM_PLUS.md 3.5 E12): CUP STEWARD LINNEA and the three cup PODIUMS (BRONZE / SILVER / GOLD; walking up to one
-- asks to enter its bracket - quests/e12.lua). Original people on the disc's own floor (y -14). After the credits.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D4_out",
  npcs = {
    { id = "e12_clerk", char = 55, x = 27, y = -14, z = 164, f = 270, -- phwall1: 30,180 -> 27,164 (8 u inside a wall: the wallin audit)
 talk = "e12.talk_clerk", name = "e12.clerk_name", when = OPEN },
    -- postgame5: DR. FENWICK and his FOSSIL REVIVER, east of the cup board
    { id = "e12_fenwick", char = 20, x = 84, y = -14, z = 182, f = 225, -- phwall1: 70,176 f270 -> 84,182 f225 (10 u inside a wall: the wallin audit; now beside his reviver, off its look spot)
 talk = "e12.talk_fenwick", name = "e12.fenwick_name", when = OPEN },
  },
  triggers = {
    { id = "e12_reviver_look", x = 84, y = -14, z = 170, w = 8, d = 12, script = "e12.look_reviver", when = OPEN, uxHint = "clue" }, -- postgame5
    { id = "e12_cup_bronze", x = -62, y = -14, z = 152, w = 12, d = 10, script = "e12.cup_bronze", when = OPEN, uxHint = { icon = "hand", spent = { flag = "e12.bronze" } } },
    { id = "e12_cup_silver", x = -42, y = -14, z = 152, w = 12, d = 10, script = "e12.cup_silver", when = OPEN, uxHint = { icon = "hand", spent = { flag = "e12.silver" } } },
    { id = "e12_cup_gold", x = -22, y = -14, z = 150, w = 12, d = 10, script = "e12.cup_gold", when = OPEN, uxHint = { icon = "hand", spent = { flag = "e12.gold" } } },
  },
  props = {
    { id = "e12_reviver", piece = "realgam2.lab_pod", x = 92, y = -14, z = 170, f = 270, scale = 0.6, when = OPEN },   -- postgame5: the FOSSIL REVIVER
    { id = "e12_reviver_cart", piece = "cipher_lab.metal_crate", x = 96, y = -14, z = 196, f = 0, scale = 0.45, when = OPEN },
    { id = "e12_podium_bronze", piece = "original.badge_plinth", x = -62, y = -14, z = 142, f = 0, scale = 0.7, solid = false, when = OPEN },
    { id = "e12_podium_silver", piece = "original.badge_plinth", x = -42, y = -14, z = 142, f = 0, scale = 0.8, solid = false, when = OPEN },
    { id = "e12_podium_gold", piece = "original.badge_plinth", x = -22, y = -14, z = 140, f = 0, scale = 0.9, solid = false, when = OPEN },
  },
}
