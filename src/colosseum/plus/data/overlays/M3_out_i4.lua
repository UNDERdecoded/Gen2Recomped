-- COLOSSEUM+ LIGHT round 2: AGATE VILLAGE (disc room M3_out, by reference) - GRANDMOTHER WYNNE (chapter I4's side quest SQ27
-- "Grandmother's Wish", COLOSSEUM_PLUS.md 4) on the low path outside the RELIC CAVE's mouth (the way to the stone), off the
-- walk (ELDER TAMSIN, SQ24, waits at the stone itself: overlays/M3_shrine_1F_i4.lua); she appears once
-- the chapter can start (light.first_purify). (First placed on the green by the gate: Wynne's spot was the upper terrace
-- and she stood under it at y 0 - moved down to the cave path, y -5 like the cave mouth's own entry.)
-- LIGHT round 3: the VILLAGE ROAD (the way in from the world map, entry 1 - wide enough for people to stand by) holds
-- (south of z ~170: the road's DRIVE / FAST TRAVEL prompt starts north of it) CARPENTER BRAM (SQ25 "Fence for the Yard") and the first SOUND PLANK, LAMPLIGHTER NOOR (SQ29 "Night Glow") and two
-- NIGHTBLOOMS that open only at night (+ flag light.night, plus/light/LightQuests), and THE ELDERS' BOARD with its
-- LIGHT REQUESTS (quests/lboard.lua). (First put on the cave path: its lanes between the roots are too narrow.)
local OFFER = { flag = "light.first_purify" }
local UNLOCKED = { flag = "light.unlocked" }
local function bloom(n) return { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom" .. n, is = false }, { flag = "light.night" } } } end
local function plank(n) return { all = { { flag = "sq25.asked" }, { flag = "sq25.plank" .. n, is = false } } } end
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "sq27_wynne", char = 16, x = 2, y = -5, z = 64, f = 270, talk = "sq27.talk_wynne", name = "sq27.wynne_name", when = OFFER },
    { id = "sq25_bram", char = 12, x = -110, y = 0, z = 150, f = 270, talk = "sq25.talk_bram", name = "sq25.bram_name", when = { flag = "i4.asked" } },
    { id = "sq29_noor", char = 11, x = -146, y = 0, z = 110, f = 90, talk = "sq29.talk_noor", name = "sq29.noor_name", when = UNLOCKED },
  },
  props = {
    { id = "lboard_board", piece = "original3.village_sign", x = -146, y = 0, z = 136, f = 90 }, -- townfit1: x -154 -> -146 (it stood over the path's west drop, no floor under it)
    { id = "sq25_plank1", piece = "relic_forest.plank_mossy", x = -122, y = 0, z = 118, f = 30, solid = false, when = plank(1) },
    { id = "sq29_bloom1", piece = "relic_forest.tall_plants", x = -144, y = 0, z = 160, f = 0, solid = false, when = bloom(1) },
    { id = "sq29_bloom2", piece = "relic_forest.tall_plants", x = -112, y = 0, z = 104, f = 0, solid = false, when = bloom(2) },
  },
  triggers = {
    { id = "lboard_read", x = -146, y = 0, z = 136, w = 3, d = 6, script = "lboard.board" },
    { id = "sq25_p1", x = -122, y = 0, z = 118, w = 9, d = 9, script = "sq25.plank1", when = plank(1) },
    { id = "sq29_b1", x = -142, y = 0, z = 160, w = 10, d = 10, script = "sq29.bloom1", when = bloom(1) },
    { id = "sq29_b2", x = -114, y = 0, z = 104, w = 10, d = 10, script = "sq29.bloom2", when = bloom(2) },
  },
}
