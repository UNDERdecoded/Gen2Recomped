-- COLOSSEUM+ POSTGAME round 4: LQ16 "Ashes on the Summit" - the Collector's crew on MT. BATTLE's summit (COLOSSEUM_PLUS.md
-- 8 LQ16): two DIGGERS on the climb (sight; plain teams) and CINDER on the crown with Shadow HO-OH (sh41, the roster's own
-- planned row: Lv 72) + HOUNDOOM / CAMERUPT / NINETALES / MAGMAR (plain; the species' Shadows elsewhere are other
-- individuals - the rule counts Shadows only). `cinder2` = his team once HO-OH is snagged (a lost battle after the snag).
local AI = 8
return {
  kind = "trainers",
  ns = "lq16",
  list = {
    { id = "digger_a", name = "digger_name", model = "pkx_agent_m_a1", stage = "D2_valley_1_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "digger_a_intro", after = "digger_a_after", beaten = "digger_a_beaten",
      mons = { { species = 232, level = 68, moves = { 89, 157, 229, 34 }, item = 141 },   -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam)
        { species = 229, level = 68, moves = { 53, 242, 261, 185 }, item = 142 } } },     -- Houndoom
    { id = "digger_b", name = "digger_name", model = "pkx_agent_m_a2", stage = "D2_valley_1_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "digger_b_intro", after = "digger_b_after", beaten = "digger_b_beaten",
      mons = { { species = 126, level = 69, moves = { 53, 9, 94, 7 }, item = 198 },        -- Magmar
        { species = 112, level = 69, moves = { 89, 157, 32, 46 }, item = 200 } } },       -- Rhydon
    { id = "cinder", name = "cinder_name", model = "pkx_hunter_f_a2", stage = "D2_valley_1_bf", prize = 15000, lose = "whiteout", ai = AI,
      after = "cinder_after",
      mons = {
        { species = 250, level = 72, shadow = "sh41" },
        { species = 229, level = 67, moves = { 53, 242, 261, 185 }, item = 141 },   -- Houndoom
        { species = 340, level = 67, moves = { 53, 89, 157, 156 }, item = 200 },    -- Camerupt
        { species = 38, level = 67, moves = { 53, 261, 94, 104 }, item = 142 },     -- Ninetales (Flamethrower, Will-O-Wisp, Psychic, Double Team)
        { species = 126, level = 68, moves = { 53, 9, 94, 7 }, item = 198 },        -- Magmar
      } },
    { id = "cinder2", name = "cinder_name", model = "pkx_hunter_f_a2", stage = "D2_valley_1_bf", prize = 15000, lose = "whiteout", ai = AI,
      after = "cinder_after",
      mons = {
        { species = 229, level = 67, moves = { 53, 242, 261, 185 }, item = 141 },
        { species = 340, level = 67, moves = { 53, 89, 157, 156 }, item = 200 },
        { species = 38, level = 67, moves = { 53, 261, 94, 104 }, item = 142 },
        { species = 126, level = 68, moves = { 53, 9, 94, 7 }, item = 198 },
      } },
  },
}
