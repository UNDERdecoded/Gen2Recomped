-- COLOSSEUM+ LEGENDS round 1: Mt. Battle's plaza (disc room D2_out, by reference) - the way onto the FROSTLINE TRAIL
-- (LQ01 "Frostvein Hollow", chapter I5 Valley Echoes; COLOSSEUM_PLUS.md 8 / 9 #8).
--   * the OLD TRAIL's mouth on the WEST LAWN (free since gym 5 moved to Cinderstep): two weathered gate posts, a
--     signpost and a lantern against the canyon wall, the door into plus:lq01_trail (entry 1) between them - in the
--     fixed camera's view (the lawn's west strip, nothing in front of it);
--   * OLD TOBIN (the hermit tracker; a disc character by reference, D-G7) at his lookout beside the posts once DAKIM is
--     beaten and two badges are held; after the credits he stays only while LQ01 is under way (the HM06 overlay's TOBIN
--     on the east side is the post-credits one).
local GATE = { all = { { discFlag = 2678 }, { badges = 2 } } }
local TOBIN_HERE = { all = { GATE, { any = { { credits = false }, { all = { { flag = "lq01.asked" }, { flag = "lq01.done", is = false } } } } } } }
-- legends r9: TOBIN is ONE man - he first asks Wes to walk the old valley trail (chapter I5, overlays/D2_out_i5.lua: he
-- stands at its mouth in the north-east corner) and comes to this lookout once that is done; a save that already asked
-- LQ01 keeps him here while LQ01 runs
TOBIN_HERE = { all = { TOBIN_HERE, { any = { { flag = "i5.done" }, { all = { { flag = "lq01.asked" }, { flag = "lq01.done", is = false } } } } } } }
return {
  kind = "overlay",
  room = "D2_out",
  npcs = {
    { id = "lq01_tobin", char = 15, x = -52, y = 0, z = 62, f = 60, talk = "lq01.talk_tobin", name = "lq01.tobin_name", when = TOBIN_HERE },
  },
  doors = {
    -- townfit5: the whole mouth (door, chained gate, posts, arch, lamps) 55 u north: it straddled the way out (plane at z 75 = the world map)
    { id = "lq01_trailhead", x = -86, y = 0, z = 25, r = 9, to = { room = "plus:lq01_trail", entry = 1 }, when = GATE }, -- legends r5: + the WEATHER PASS (quests/lq01.lua legendKey.locks)
  },
  -- legends r5 (user 2026-12-17: the legendary areas locked behind keys from new main quests): the WEATHER UNIT's chain
  -- across the old trail - a gate (the disc's outskirt fence run, as the road trail mouths) seated between the two rock
  -- spires, open with LQ01's gate AND the WEATHER PASS (legendKey.locks adds the key); walking up to it says why it is shut
  obstacles = {
    { id = "lq01_trail_gate", kind = "gate", piece = "outskirt.fence_run_b", x = -80, y = 0, z = 25, f = 90, w = 40, d = 6, scale = 0.45, when = GATE },
  },
  triggers = {
    { id = "lq01_gate_line", x = -72, y = 0, z = 25, w = 4, d = 18, h = 30, script = "lq01k.gate_line" },
  },
  props = {
    { id = "lq01_post_n", piece = "mt_battle.magma_spire", x = -88, y = 0, z = 7, f = 70, scale = 0.32 }, -- legends r2: a rock gate of the disc's Mt. Battle spires (was a plain post)
    { id = "lq01_post_s", piece = "mt_battle.magma_spire", x = -88, y = 0, z = 44, f = 250, scale = 0.28 }, -- legends r2
    { id = "lq01_sign", piece = "original3.signpost_old", x = -80, y = 0, z = 60, f = 60 },
    { id = "lq01_lamp", piece = "lights.barrel_lantern", x = -74, y = 0, z = 14.5, f = 0 },
  },
}
