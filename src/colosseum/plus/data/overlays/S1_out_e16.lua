-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in OUTSKIRT STAND (disc room S1_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "S1_out",
  triggers = {
    { id = "e16_bench_at_stand", x = -15, y = 0, z = 104, w = 16, d = 12, h = 30, script = "e16.bench_stand", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_stand", x = -52, y = 0, z = 116, w = 16, d = 12, h = 30, script = "e16.photo_stand", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_stand", piece = "original3.signpost_old", x = -15, y = 0, z = 92, f = 0, when = OPEN },
    { id = "e16_benchstone_stand", piece = "desert.stone_a", x = -6, y = 0, z = 95, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_stand", piece = "legends.scope_small", x = -52, y = 0, z = 104, f = 0, when = OPEN },
  },
}
