-- COLOSSEUM+ POSTGAME round 3: the trainers of chapter E4 "The Dry Season" (COLOSSEUM_PLUS.md 3.5 E4, 10.6) - KESSIT
-- DRILLING's surface crew on the SUNSCAR CALDERA (Dr. KESSIT's remnant engineers; KESSIT himself and his lieutenants
-- below are LQ04's). Post-game levels (10.4 / 26: the caldera 56-62). The disc's trainer AI by reference (`ai`, as E2 / E3).
-- Shadows (the roster; one Shadow per species): POSTGAME r3's rows appended after the roster's last row - DUGTRIO (BRIX,
-- the flats), MAROWAK (PYRA, the rim), SOLROCK (SOREN, the flats), RAPIDASH (DRILL BOSS CARRAN, the drain head). CARRAN
-- is the chapter's 3.7 RE-ISSUE holder: an E4 Shadow knocked out earlier on the caldera comes back in front of his team.
-- Species by the disc's index (Gen 1-2 = their dex numbers; SOLROCK 349, CAMERUPT 340, TORKOAL 321, CLAYDOL 319).
-- Items: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "e4",
  list = {
    -- the rim trail, the vent row's east end
    { id = "task", name = "task_name", model = "pkx_worker_m_a1", stage = "D2_magma_1_bf", prize = 3600, lose = "whiteout", ai = AI,
      intro = "task_intro", after = "task_after", beaten = "task_beaten",
      mons = {
        { species = 76, level = 56, moves = { 157, 89, 153, 111 }, item = 141 },     -- Golem (Rock Slide, Earthquake, Explosion, Defense Curl; Lum)
        { species = 340, level = 56, moves = { 53, 89, 157, 156 }, item = 142 },    -- Camerupt (Flamethrower, Earthquake, Rock Slide, Rest; Sitrus)
      } },
    -- the rim, the top tier: the first lieutenant
    { id = "pyra", name = "pyra_name", model = "pkx_hunter_f_a2", stage = "D2_magma_1_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "pyra_intro", after = "pyra_after", beaten = "pyra_beaten",
      mons = {
        { species = 105, level = 58, shadow = "sh120" },
        { species = 219, level = 57, moves = { 53, 157, 133, 156 }, item = 200 },   -- Magcargo (Flamethrower, Rock Slide, Amnesia, Rest; Leftovers)
        { species = 59, level = 57, moves = { 53, 242, 97, 46 }, item = 198 },      -- Arcanine (Flamethrower, Crunch, Agility, Roar; Scope Lens)
      } },
    -- the ash flats: the crust's north bank, the east nook
    { id = "brix", name = "brix_name", model = "pkx_worker_m_a1", stage = "D2_magma_1_bf", prize = 3800, lose = "whiteout", ai = AI,
      intro = "brix_intro", after = "brix_after", beaten = "brix_beaten",
      mons = {
        { species = 51, level = 58, shadow = "sh121" },
        { species = 28, level = 57, moves = { 89, 163, 157, 14 }, item = 183 },     -- Sandslash (Earthquake, Slash, Rock Slide, Swords Dance; Quick Claw)
        { species = 321, level = 57, moves = { 53, 108, 133, 89 }, item = 141 },    -- Torkoal (Flamethrower, Smokescreen, Amnesia, Earthquake; Lum)
      } },
    -- the ash flats: the second lieutenant on the way to the derrick
    { id = "soren", name = "soren_name", model = "pkx_agent_m_a2", stage = "D2_magma_1_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "soren_intro", after = "soren_after", beaten = "soren_beaten",
      mons = {
        { species = 349, level = 59, shadow = "sh122" },
        { species = 110, level = 58, moves = { 188, 126, 85, 153 }, item = 142 },   -- Weezing (Sludge Bomb, Fire Blast, Thunderbolt, Explosion; Sitrus)
        { species = 112, level = 59, moves = { 89, 157, 32, 46 }, item = 198 },     -- Rhydon (Earthquake, Rock Slide, Horn Drill, Roar; Scope Lens)
      } },
    -- the drain head: the drill boss (talk; the 3.7 re-issue holder)
    { id = "carran", name = "carran_name", model = "pkx_battleyama_a1", stage = "D2_magma_1_bf", prize = 9200, lose = "whiteout", ai = AI,
      after = "carran_wait", reissue = { slots = 1, chapter = "E4", levels = 4 },
      mons = {
        { species = 78, level = 60, shadow = "sh123" },
        { species = 208, level = 58, moves = { 89, 157, 242, 231 }, item = 200 },   -- Steelix (Earthquake, Rock Slide, Crunch, Iron Tail; Leftovers)
        { species = 229, level = 59, moves = { 53, 242, 261, 185 }, item = 141 },   -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Faint Attack; Lum)
        { species = 340, level = 59, moves = { 53, 89, 157, 156 }, item = 142 },    -- Camerupt (Flamethrower, Earthquake, Rock Slide, Rest; Sitrus)
      } },
  },
}
