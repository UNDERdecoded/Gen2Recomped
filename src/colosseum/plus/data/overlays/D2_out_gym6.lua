-- COLOSSEUM+ round 11: Mt. Battle's plaza (disc room D2_out, by reference) - GYM 6's EXTERIOR and the HM06 quest.
--   * the WINDWARD GYM (gym 6, FLYING; COLOSSEUM_PLUS.md 16.2: "Mt. Battle side trail"): a kit building (the Agate
--     building kit by reference: timber and stone of the valley) on the plaza's EAST lawn, the gym 5 station's twin
--     across the path, placed by the same collision-fit pass (kit plus11/app/fit11.lua, out/fit2c_g6.png); lit
--     entrance to the camera; the door leads to plus:gym6_wind (entry 1).
--   * OLD TOBIN (I5; a disc character by reference, D-G7) came up from Agate to watch the valley fog: HM06 "Clear
--     Skies" - his lost lookout bell in the lawn, the SWABLU flock (a roosting spot on the east lawn's edge).
local GYM_OPEN = { any = { { all = { { credits = true }, { badges = 5 } } }, { flag = "hm.circuit_open" } } }
local ASKED = { flag = "hm_defog.asked" }
return {
  kind = "overlay",
  room = "D2_out",
  buildings = {
    -- townfit5: 64,124 f 0 -> 85,13 f 315, 44 -> 30 wide: it stood 50 u past the way out (plane at z 75: walking there opened the world map).
    -- Now its back is in the canyon wall on the plaza's east lawn, across from the old trail's mouth
    { id = "gym6", style = "agate", kit = "shell_hall", wing = false, x = 85, y = 0, z = 13, f = 315, w = 30, d = 28, floors = 1, windows = 2, -- polish9: one storey (two = 65 u, as high as the default camera: walking the plaza north of it the camera stood inside the hall and the plaza behind was hidden; LEGENDS r9 note)
      sign = false, -- (the Agate kit's sign board is the village PC's lettering: the gym sign stands at the door instead)
      door = { stepIn = true, at = 0, to = { room = "plus:gym6_wind", entry = 1 }, when = GYM_OPEN, hole = 7 }, -- townfit5: hole (the canyon wall and its fern are behind it)
      parts = {
        { piece = "original.gym_sign", x = -27, z = 15, f = 0 }, -- townfit5: sign, lamps, plinth clear of the narrower front's door
        { piece = "original2.gym_emblem", x = 0, y = 29.5, z = 14.6, f = 0 }, -- polish9: on the one-storey front's parapet (was y 50)
        { piece = "lights.street_lamp", x = 13.5, z = 18, f = 0 },
        { piece = "lights.street_lamp", x = -13.5, z = 18, f = 0 },
        { piece = "original.badge_plinth", x = -29, z = 29, f = 0 },
      } },
  },
  npcs = {
    { id = "tobin", char = 15, x = 46, y = 0, z = 34, f = 330, talk = "hm_defog.talk_tobin", name = "hm_defog.tobin_name", when = { credits = true } },
  },
  props = {
    { id = "tobin_bell", piece = "lights.barrel_lantern", x = -70, y = 0, z = 40, f = 0, scale = 0.5, when = { all = { ASKED, { flag = "hm_defog.bell", is = false } } } },
  },
  triggers = {
    { id = "bell", x = -70, y = 0, z = 50, w = 16, d = 12, script = "hm_defog.bell", when = ASKED },
    { id = "flock", x = 76, y = 0, z = 63, w = 18, d = 10, script = "hm_defog.flock", when = ASKED },
  },
}
