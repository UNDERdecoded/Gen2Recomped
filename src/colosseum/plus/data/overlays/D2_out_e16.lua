-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in MT. BATTLE (disc room D2_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- The town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "D2_out",
  triggers = {
    -- townfit5: both sites lay on / past the way out (plane at z 75: it opened the world map); inside the plaza now
    { id = "e16_bench_at_mtbattle", x = 20, y = 0, z = 60, w = 16, d = 12, h = 30, script = "e16.bench_mtbattle", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_mtbattle", x = -17, y = 2, z = 60, w = 16, d = 12, h = 30, script = "e16.photo_mtbattle", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_benchmark_mtbattle", piece = "original3.signpost_old", x = 20, y = 0, z = 48, f = 0, when = OPEN }, -- townfit5
    { id = "e16_benchstone_mtbattle", piece = "desert.stone_a", x = 27, y = 0, z = 40, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_mtbattle", piece = "legends.scope_small", x = -17, y = 2, z = 50, f = 0, when = OPEN }, -- townfit5
  },
}
