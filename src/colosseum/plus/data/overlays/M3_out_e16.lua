-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in AGATE (disc room M3_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "M3_out",
  triggers = {
    { id = "e16_bench_at_agate", x = -104, y = 2, z = 124, w = 16, d = 12, h = 30, script = "e16.bench_agate", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_agate", x = -134, y = 0, z = 168, w = 16, d = 12, h = 30, script = "e16.photo_agate", when = OPEN, uxHint = "clue" },
  },
  props = {
    -- townfit1: the benchstone -95,115 -> -112,116 (it lay under the terrace east of the path: floor 40 u above it)
    { id = "e16_benchmark_agate", piece = "original3.signpost_old", x = -104, y = 2, z = 112, f = 0, when = OPEN },
    { id = "e16_benchstone_agate", piece = "desert.stone_a", x = -112, y = 2, z = 116, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_agate", piece = "legends.scope_small", x = -134, y = 0, z = 156, f = 0, when = OPEN },
  },
}
