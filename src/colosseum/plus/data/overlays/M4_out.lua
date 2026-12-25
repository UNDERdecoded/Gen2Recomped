-- COLOSSEUM+ The Under (disc room M4_out, by reference): GYM 3, the Under Lamp Hall, and TAM's main quest "Lamps of
-- the Under" (HM03 FLASH, 16.3a). Round 9.
-- The gym is the asset library's terminus building at the west end of the subway platform (user feedback
-- 2026-12-16); it opens once badge 2 is held and Wes has reached the Under (disc flag 1086, read only).
-- TAM (a disc character, D-G7) waits by the walk once Wes is in the Under (D-G6); four dead lamps (lantern posts,
-- lit by their quest flags) and the stolen oil can are on the same walk.
-- round 10: the Under is not a world-map place (its map marker is the desert entrance M4_out_2), so the road's
-- "visited" list never holds M4_out - the quest gates on the Under's own story flag only (TAM never appeared)
local QUEST = { discFlag = 1086 }
local ASKED = { flag = "hm_flash.asked" }
return {
  kind = "overlay",
  room = "M4_out",
  -- (the gym's EXTERIOR - the closed subway terminus building with its sign, neon arrow, lamps and the Under's door
  -- panel - is the asset library's, overlays/M4_out_assets2.lua; round 9's bare door spot in the wall is gone)
  -- round 10 (played on a real post-game save): the quest moved down to the street lane in front of the gym (y 0) that
  -- the shop's street door and the gym's door share: TAM at its east end, the four lamps along its north side (the gym moved there in assets r3). Round 9 had it on the south walk (y 25), a stop of the Under's UFO (F-DISK) line only - not reachable
  -- on foot from the street, the lift landing or the gym.
  npcs = {
    -- town1: z -62 -> -58: inside a wall (spawn-guard scan, 2026-12-23)
    { id = "tam", char = 48, x = 100, y = 0, z = -58, f = 0, talk = "hm_flash.talk_tam", name = "hm_flash.tam_name", when = QUEST },
  },
  obstacles = {
    { id = "dead_lamp1", kind = "lantern", x = 40, y = 0, z = -45, lit = "hm_flash.lamp1", look = "hm_flash.lamp_lit", when = ASKED },
    { id = "dead_lamp2", kind = "lantern", x = 64, y = 0, z = -45, lit = "hm_flash.lamp2", look = "hm_flash.lamp_lit", when = ASKED },
    { id = "dead_lamp3", kind = "lantern", x = 88, y = 0, z = -45, lit = "hm_flash.lamp3", look = "hm_flash.lamp_lit", when = ASKED },
    { id = "dead_lamp4", kind = "lantern", x = 112, y = 0, z = -45, lit = "hm_flash.lamp4", look = "hm_flash.lamp_lit", when = ASKED },
  },
  triggers = {
    { id = "lamp1", x = 40, y = 0, z = -52, w = 8, d = 5, script = "hm_flash.lamp1", when = ASKED },
    { id = "lamp2", x = 64, y = 0, z = -52, w = 8, d = 5, script = "hm_flash.lamp2", when = ASKED },
    { id = "lamp3", x = 88, y = 0, z = -52, w = 8, d = 5, script = "hm_flash.lamp3", when = ASKED },
    { id = "lamp4", x = 112, y = 0, z = -52, w = 8, d = 5, script = "hm_flash.lamp4", when = ASKED },
    { id = "oil", x = 48, y = 0, z = -58, w = 8, d = 5, script = "hm_flash.oil", when = ASKED },
  },
}
