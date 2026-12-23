-- COLOSSEUM+ LEGENDS round 29: Realgam's plaza (D4_out, disc room by reference) - THE REALGAM ELITE's host (quests/elite.lua;
-- COLOSSEUM_PLUS.md 19.42k): ELITE HOST REGAN at the top of the yard's south steps, against the cup podiums' side (the way to the tower kept clear), a lit standard by him. After the credits.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D4_out",
  npcs = {
    { id = "elite_regan", char = 47, x = -10, y = -14, z = 152, f = 60, talk = "elite.talk_regan", name = "elite.regan_name", when = OPEN },
  },
  props = {
    { id = "elite_lamp_w", piece = "lights.lamp_stand", x = -14, y = -14, z = 164, f = 0, when = OPEN },
  },
}