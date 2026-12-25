-- COLOSSEUM+ round 17: Outskirt Stand (disc room S1_out, by reference) - chapter P2 "The Long Road" (COLOSSEUM_PLUS.md 3.4
-- P2, "Outskirt Stand trailer"). ROAD WARDEN TESS by her trailer office at the Stand's road out (the town's south edge, the
-- drive / fast-travel line): she has closed R1 after the storm at the SABLE DRIFT. Opens after the first Stand battle
-- (disc flag 986, READ ONLY); she stays (her later lines) once the convoy is home.
local OFFER = { discFlag = 986 }
return {
  kind = "overlay",
  room = "S1_out",
  npcs = {
    { id = "p2_tess", char = 31, x = 40, y = 0, z = 72, f = 180, talk = "p2.talk_tess", name = "p2.tess_name", when = OFFER },
  },
  props = {
    -- her trailer office: a crate desk, a sign board and a lamp (the Stand's own pieces by reference; not solid on the road line)
    -- town1 (user 2026-12-23: "someone standing in a box ... when I enter the town I'm standing in the box as well"): the desk
    -- was the crate at 0.55 = a 32 x 18 x 34 u box with no collider round TESS and the road arrival (entry 1, 50,70) - now a
    -- desk-sized crate (0.24: ~14 x 8 x 15 u) on her west side, clear of her and of the arrival; the lamp beyond it
    { id = "p2_tess_desk", piece = "outskirt.crate_weathered_b", x = 24, y = 0, z = 70, f = 0, scale = 0.24 }, -- town1
    { id = "p2_tess_lamp", piece = "lights.barrel_lantern", x = 10, y = 0, z = 64, f = 0 }, -- town1
    { id = "p2_tess_sign", piece = "original3.signpost_old", x = 66, y = 0, z = 74, f = 0, scale = 1.0, solid = false },
  },
}
