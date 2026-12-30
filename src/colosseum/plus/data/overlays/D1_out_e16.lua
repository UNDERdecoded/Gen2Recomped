-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in THE LAB MESA (disc room D1_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D1_out",
  triggers = {
    -- townfit5: both sites stood past the way out (plane at z 210: walking there opened the world map); by the fence's west run now
    { id = "e16_bench_at_mesa", x = -150, y = 0, z = 188, w = 16, d = 12, h = 30, script = "e16.bench_mesa", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_mesa", x = -184, y = 0, z = 188, w = 16, d = 12, h = 30, script = "e16.photo_mesa", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_mesa", piece = "original3.signpost_old", x = -150, y = 0, z = 176, f = 0, when = OPEN }, -- townfit5
    { id = "e16_benchstone_mesa", piece = "desert.stone_a", x = -141, y = 0, z = 179, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_mesa", piece = "legends.scope_small", x = -184, y = 0, z = 176, f = 0, when = OPEN }, -- townfit5
  },
}
