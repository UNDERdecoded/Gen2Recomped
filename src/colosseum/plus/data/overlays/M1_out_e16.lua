-- COLOSSEUM+ POSTGAME round 6: chapter E16 ORRE SURVEY in PHENAC (disc room M1_out, by reference; COLOSSEUM_PLUS.md 3.5 E16).
-- LINDE, the Phenac historian, and the SURVEY BOARD (E16's giver, SQ54's board), and the town's two survey sites:
-- the SURVEY BENCHMARK (a signpost by a brass benchmark stone) and the PANORAMA (the survey camera on its tripod). Walking
-- up to either runs its script (quests/e16.lua site(); a look line before the survey starts). Library pieces only.
local OPEN = { credits = true }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "e16_linde", char = 53, x = -62, y = 0, z = 152, f = 0, talk = "e16.talk_linde", name = "e16.linde_name", when = OPEN },
    -- the SURVEY CLERK keeps the board (A: the SQ54 menu - REPORT, TASKS, TODAY)
    { id = "e16_clerk", char = 55, x = -70, y = 0, z = 134, f = 0, -- phwall1: -82,134 -> -70,134 (3 u inside a wall: the wallin audit)
 talk = "sq54.board", name = "sq54.clerk_name", when = OPEN },
  },
  triggers = {
    { id = "e16_bench_at_phenac", x = -66, y = 0, z = 212, w = 16, d = 12, h = 30, script = "e16.bench_phenac", when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_phenac", x = -41, y = 0, z = 252, w = 16, d = 12, h = 30, script = "e16.photo_phenac", when = OPEN, uxHint = "clue" },
  },
  props = {
    { id = "e16_board", piece = "signage.chalkboard", x = -62, y = 0, z = 128, f = 0, scale = 0.8, when = OPEN },
    { id = "e16_desk", piece = "original2.stone_bench", x = -38, y = 0, z = 130, f = 0, scale = 0.7, when = OPEN },
    { id = "e16_benchmark_phenac", piece = "original3.signpost_old", x = -66, y = 0, z = 200, f = 0, when = OPEN },
    { id = "e16_benchstone_phenac", piece = "desert.stone_a", x = -57, y = 0, z = 203, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_phenac", piece = "legends.scope_small", x = -41, y = 0, z = 240, f = 0, when = OPEN },
  },
}
