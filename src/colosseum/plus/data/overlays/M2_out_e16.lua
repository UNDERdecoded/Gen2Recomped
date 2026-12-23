-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in PYRITE (disc room M2_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "M2_out",
  triggers = {
    { id = "e16_bench_at_pyrite", x = -4, y = 0, z = 198, w = 16, d = 12, h = 30, script = "e16.bench_pyrite", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_pyrite", x = 18, y = 0, z = 156, w = 16, d = 12, h = 30, script = "e16.photo_pyrite", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_pyrite", piece = "original3.signpost_old", x = -4, y = 0, z = 186, f = 0, when = OPEN },
    { id = "e16_benchstone_pyrite", piece = "desert.stone_a", x = 5, y = 0, z = 189, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_pyrite", piece = "legends.scope_small", x = 18, y = 0, z = 144, f = 0, when = OPEN },
  },
}
