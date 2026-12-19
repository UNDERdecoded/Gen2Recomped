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
    { id = "p2_tess_desk", piece = "outskirt.crate_weathered_b", x = 56, y = 0, z = 66, f = 0, scale = 0.55 },
    { id = "p2_tess_lamp", piece = "lights.barrel_lantern", x = 26, y = 0, z = 64, f = 0 },
    { id = "p2_tess_sign", piece = "original3.signpost_old", x = 66, y = 0, z = 74, f = 0, scale = 1.0, solid = false },
  },
}
