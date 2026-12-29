-- COLOSSEUM+ POLISH round 6: Mt. Battle's plaza (disc room D2_out, by reference) - the LQ01 FROSTLINE TRAIL's mouth gets a
-- real TRAIL PORTAL (user 2026-12-18: "the bare LQ01 Mt. Battle trailhead door"). LEGENDS' overlay (D2_out_lq01.lua: the
-- door, TOBIN, the WEATHER PASS gate, the two spire posts, sign and lantern) is unchanged; this file only adds look pieces
-- around that door (coordinated by note with LEGENDS, scratch_claude/colosseum/NOTE_polish6_to_legends.txt):
--   * a weathered ROCK ARCH (the asset library's desert.rock_arch, cut from the player's own cache) spanning the old trail
--     against the canyon wall, its legs on LEGENDS' two spires, the WEATHER PASS gate standing inside its opening;
--   * a second lantern, so the mouth reads as a trail head from the plaza (boulders tried: original3.basalt_rock drew as
--     untextured boxes here - left out).
-- No collision is added (the arch's cut has none), no logic.
return {
  kind = "overlay",
  room = "D2_out",
  props = {
    { id = "p6_trail_arch", piece = "desert.rock_arch", x = -91, y = 0, z = 25, f = 90, scale = 0.62, solid = false }, -- townfit5: with the trail's mouth
    { id = "p6_trail_lamp", piece = "lights.barrel_lantern", x = -76, y = 0, z = 36.5, f = 0 },
  },
}
