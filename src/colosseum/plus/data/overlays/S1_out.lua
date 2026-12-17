-- COLOSSEUM+ Outskirt Stand (disc room S1_out, by reference): GYM 2, the Stand Rail Yard, and OLD HENNICK's
-- main quest "Off the Rails" (HM02 STRENGTH, 16.3a).
-- The gym is a REAL building of the town (user decisions G10 / D-G1, feedback 2026-12-16): the engine shed of the
-- asset library's building kit at the yard's west end (overlays/S1_out_assets2.lua) with the Under train's sliding
-- car door (by reference); it opens once badge 1 is held and Wes has reached Mt. Battle (disc flag 1071, read only).
-- OLD HENNICK (a disc character, D-G7) stands by the freight cars once the Stand's story has reached Mt. Battle
-- (D-G6: the quest opens on arrival / after the town's events, not with the badge). His three track bolts are in
-- three crates around the Stand; a scrap thief turns up once he has asked.
local QUEST = { all = { { visited = "S1_out" }, { discFlag = 1071 } } }
local ASKED = { flag = "hm_strength.asked" }
return {
  kind = "overlay",
  room = "S1_out",
  -- (the gym's EXTERIOR - an engine shed with a sign, lamps and the sliding car door - is the asset library's building
  -- in overlays/S1_out_assets2.lua, user feedback 2026-12-16: a real, visible building on the yard; its door leads to
  -- plus:gym2_yard entry 1)
  npcs = {
    { id = "hennick", char = 14, x = -30, y = 0, z = 66, f = 270, talk = "hm_strength.talk_hennick", name = "hm_strength.hennick_name", when = QUEST },
    { id = "scrap_thief", char = 41, x = 100, y = 0, z = 72, f = 180, trainer = "hm_strength.thief", sight = 50,
      name = "hm_strength.thief_name", when = ASKED },
  },
  props = {
    { id = "bolt_crate1", model = "t_box_00", x = -128, y = 0, z = 80, f = 10, solid = true, when = ASKED },
    { id = "bolt_crate2", model = "t_box_00", x = 58, y = 0, z = 40, f = 60, solid = true, when = ASKED },
    { id = "bolt_crate3", model = "t_box_00", x = 118, y = 0, z = 36, f = 25, solid = true, when = ASKED },
  },
  triggers = {
    { id = "bolt1", x = -112, y = 0, z = 80, w = 10, d = 18, script = "hm_strength.bolt1", when = ASKED },
    { id = "bolt2", x = 40, y = 0, z = 40, w = 8, d = 16, script = "hm_strength.bolt2", when = ASKED },
    { id = "bolt3", x = 102, y = 0, z = 36, w = 10, d = 18, script = "hm_strength.bolt3", when = ASKED },
  },
}
