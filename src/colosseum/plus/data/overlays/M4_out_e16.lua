-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in THE UNDER (disc room M4_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "M4_out",
  triggers = {
    { id = "e16_bench_at_under", x = -47, y = 0, z = -60, w = 16, d = 12, h = 30, script = "e16.bench_under", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_under", x = 8, y = 0, z = -47, w = 16, d = 12, h = 30, script = "e16.photo_under", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_under", piece = "original3.signpost_old", x = -47, y = 0, z = -72, f = 0, when = OPEN },
    { id = "e16_benchstone_under", piece = "desert.stone_a", x = -38, y = 0, z = -69, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_under", piece = "legends.scope_small", x = 8, y = 0, z = -59, f = 0, when = OPEN },
  },
}
