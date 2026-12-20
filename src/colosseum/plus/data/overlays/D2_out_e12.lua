-- COLOSSEUM+ POSTGAME round 4: Mt. Battle's plaza (disc room D2_out, by reference) - E12 / LQ16's SUMMIT TRAILHEAD
-- (COLOSSEUM_PLUS.md 9 #23). The foot of the plaza's north terrace, west of the stair (the west lawn holds LQ01's frost trail, the north-east I5's
-- valley trail): the old SUMMIT TRAIL's mouth - a weathered rock arch, two lanterns, the masters' sign, a rope across it
-- until the GOLD CUP is won (E12) or the summit's rainbow has drawn the crew (LQ16). The door into plus:e12_trail.
local OPEN = { any = { { flag = "e12.summit_open" }, { flag = "lq16.moment" } } }
local SHUT = { all = { { flag = "e12.summit_open", is = false }, { flag = "lq16.moment", is = false } } }
return {
  kind = "overlay",
  room = "D2_out",
  doors = {
    { id = "e12_trailhead", x = -50, y = 0, z = -110, r = 9, to = { room = "plus:e12_trail", entry = 1 }, when = OPEN },
  },
  obstacles = {
    { id = "e12_trail_sign_out", kind = "sign", x = -30, y = 0, z = -100, f = 0, look = "e12.trail_sign", piece = "original3.signpost_old" },
  },
  triggers = {
    { id = "e12_trail_shut", x = -50, y = 0, z = -98, w = 16, d = 8, script = "e12.trail_closed", when = { credits = true }, uxHint = false },
  },
  props = {
    { id = "e12_arch", piece = "desert.rock_arch", x = -50, y = 0, z = -114, f = 0, scale = 0.42, solid = false },
    { id = "e12_lamp_w", piece = "lights.barrel_lantern", x = -66, y = 0, z = -104, f = 0, solid = false },
    { id = "e12_lamp_e", piece = "lights.barrel_lantern", x = -34, y = 0, z = -106, f = 0, solid = false },
    { id = "e12_rope", piece = "original.road_barrier", x = -50, y = 0, z = -104, f = 0, scale = 0.5, when = SHUT },
  },
}
