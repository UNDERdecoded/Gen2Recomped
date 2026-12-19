-- COLOSSEUM+ LEGENDS round 9: Mt. Battle's plaza (disc room D2_out, by reference) - chapter I5 "Valley Echoes"
-- (COLOSSEUM_PLUS.md 3.4 I5 / 4 SQ30-SQ33 / 9 #8). Opens once DAKIM is beaten (disc flag 2678, READ ONLY, as a gate).
--   * THE OLD VALLEY TRAIL's mouth in the canyon wall at the plaza's NORTH-EAST end, on the lawn strip just south of the
--     POKeMON CENTER's east wing (the west lawn holds LQ01's frost trail, the east lawn further south gym 6's hall; round 9
--     play: the corner behind the wing is not walkable, this strip is): a weathered rock arch turned toward the plaza, moss rocks and ferns at its feet, two lanterns, the trail's signboard; the door into plus:i5_ridge.
--   * OLD TOBIN (the hermit tracker; a disc character by reference, D-G7) on the lawn below the mouth until the chapter
--     is done (then he moves to the west lawn's lookout for LQ01 - overlays/D2_out_lq01.lua - one Tobin at a time).
--   * SQ30-SQ33: Tobin's logbook pages lie on the trail (the rooms); CASS (SQ31) waits on the ridge; the climber (SQ32) on
--     her shelf; Tobin's letter (SQ33) goes to Agate.
local OFFER = { discFlag = 2678 }
local LQ01_RUNNING = { all = { { flag = "lq01.asked" }, { flag = "lq01.done", is = false } } }
-- TOBIN here: before the credits (or while I5 runs after them), not while LQ01 runs, and until I5 is done - or after it
-- for a save without the two badges LQ01's lookout asks for (he stays here then, with his after-lines)
local TOBIN_HERE = { all = { OFFER,
  { any = { { credits = false }, { all = { { flag = "i5.asked" }, { flag = "i5.done", is = false } } } } },
  { any = { { flag = "lq01.asked", is = false }, { flag = "lq01.done" } } },
  { any = { { flag = "i5.done", is = false }, { badges = 2, is = false } } } } }
return {
  kind = "overlay",
  room = "D2_out",
  npcs = {
    { id = "i5_tobin", char = 15, x = 60, y = 0, z = -116, f = 0, talk = "i5.talk_tobin", name = "i5.tobin_name", when = TOBIN_HERE },
  },
  doors = {
    { id = "i5_trailhead", x = 96, y = 0, z = -97, r = 8, to = { room = "plus:i5_ridge", entry = 1 }, when = OFFER },
  },
  obstacles = {
    { id = "i5_trail_sign", kind = "sign", x = 86, y = 0, z = -114, f = 0, look = "i5.trail_sign", piece = "original3.signpost_old" },
  },
  triggers = {
    { id = "i5_trail_in", x = 88, y = 0, z = -97, w = 6, d = 12, h = 30, script = "i5.trail" },
    -- SQ30 / SQ33 at TOBIN (his talk is the chapter's): the logbook pages handed in, his letter for Agate
    { id = "sq30_hand_in", x = 60, y = 0, z = -104, w = 18, d = 10, script = "sq30.hand_in",
      when = { all = { { flag = "sq30.p1" }, { flag = "sq30.p2" }, { flag = "sq30.p3" }, { flag = "sq30.done", is = false } } } },
    { id = "sq33_offer", x = 60, y = 0, z = -104, w = 18, d = 10, script = "sq33.offer",
      when = { all = { { flag = "i5.done" }, { flag = "sq33.asked", is = false } } } },
  },
  props = {
    -- the rock arch over the trail's first steps, turned toward the plaza (the disc's desert arch, as LQ01's portal)
    { id = "i5_arch", piece = "desert.rock_arch", x = 99, y = 0, z = -97, f = 315, scale = 0.55, solid = false }, -- (turned toward the plaza and the camera: its opening reads, not its side)
    { id = "i5_rock1", piece = "desert.boulder_e", x = 102, y = 0, z = -116, f = 200, scale = 0.7 },
    { id = "i5_rock2", piece = "desert.rock_cluster", x = 102, y = 0, z = -80, f = 30, scale = 0.7 },
    { id = "i5_fern1", piece = "mt_battle.fern_cluster_a", x = 94, y = 0, z = -110, f = 0, solid = false },
    { id = "i5_fern2", piece = "mt_battle.fern_b", x = 96, y = 0, z = -84, f = 40, solid = false },
    { id = "i5_lamp1", piece = "lights.barrel_lantern", x = 92, y = 0, z = -107, f = 0 },
    { id = "i5_lamp2", piece = "lights.barrel_lantern", x = 92, y = 0, z = -87, f = 0 },
  },
}
