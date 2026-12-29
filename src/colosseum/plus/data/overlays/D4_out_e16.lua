-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in REALGAM (disc room D4_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D4_out",
  triggers = {
    { id = "e16_bench_at_realgam", x = 45, y = -14, z = 166, w = 16, d = 12, h = 30, script = "e16.bench_realgam", when = OPEN, uxHint = "clue" },
    -- townfit5: the tripod (30,136) stood inside the green container; in the yard's north-west corner now
    { id = "e16_photo_at_realgam", x = -62, y = -14, z = 93, w = 12, d = 12, h = 30, script = "e16.photo_realgam", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_realgam", piece = "original3.signpost_old", x = 45, y = -14, z = 154, f = 0, when = OPEN },
    { id = "e16_benchstone_realgam", piece = "desert.stone_a", x = 54, y = -14, z = 157, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_realgam", piece = "legends.scope_small", x = -66, y = -14, z = 82, f = 0, when = OPEN },
  },
}
