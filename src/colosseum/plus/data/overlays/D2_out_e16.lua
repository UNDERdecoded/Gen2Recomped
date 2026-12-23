-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in MT. BATTLE (disc room D2_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D2_out",
  triggers = {
    { id = "e16_bench_at_mtbattle", x = 22, y = 0, z = 108, w = 16, d = 12, h = 30, script = "e16.bench_mtbattle", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_mtbattle", x = -18, y = 2, z = 82, w = 16, d = 12, h = 30, script = "e16.photo_mtbattle", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_mtbattle", piece = "original3.signpost_old", x = 22, y = 0, z = 96, f = 0, when = OPEN },
    { id = "e16_benchstone_mtbattle", piece = "desert.stone_a", x = 31, y = 0, z = 99, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_mtbattle", piece = "legends.scope_small", x = -18, y = 2, z = 70, f = 0, when = OPEN },
  },
}
