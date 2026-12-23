-- COLOSSEUM+ ENEMY CAMPS round 1 (COLOSSEUM_PLUS.md 47): the RUSTFANG RING's people in the five poacher camps - a LOOKOUT,
-- a GATE GUARD, a PATROL and the RING BOSS per camp. The levels here are placeholders: enemycamp/EnemyCamp.scale sets them from
-- Wes's party when the battle starts (the top-three average; lookout -3, guard / patrol -2, boss +1, +2 more when the camp is
-- on ALERT; each camp's band). No Shadow POKeMON (the camps' one Shadow is FERNBRAKE's captive, freed - roster sh164).
-- `camp` / `role` are read by EnemyCamp.scale. Species by the disc's species index (Hoenn = GBA internal order).
local function T(camp, role, prize, mons, model)
  local list = {}
  for i, sp in ipairs(mons) do list[i] = { species = sp, level = 20 + i } end
  local t = { id = camp .. "_" .. role, name = camp .. "_" .. role .. "_name", model = model or "pkx_hunter_m_a1", prize = prize, lose = "continue",
    camp = camp, role = role, mons = list }
  -- the gate guard and the patrol run the generic trainer flow (their sight battles): its lines
  if role == "guard" or role == "patrol" then t.intro, t.after, t.beaten = role .. "_intro", role .. "_after", role .. "_beaten" end
  return t
end
return {
  kind = "trainers",
  ns = "camp1",
  list = {
    -- SCRUBLINE CAMP (R2)
    T("scrub", "lookout", 720, { 27, 21 }), T("scrub", "guard", 800, { 287, 344 }), T("scrub", "patrol", 800, { 109, 23 }, "pkx_hunter_f_a2"),
    T("scrub", "boss", 3000, { 24, 28, 229 }, "pkx_hunter_m_a1"),
    -- TALUS CAMP (R4)
    T("talus", "lookout", 760, { 74, 41 }), T("talus", "guard", 840, { 66, 95 }), T("talus", "patrol", 840, { 81, 75 }, "pkx_hunter_f_a2"),
    T("talus", "boss", 3400, { 67, 227, 76 }, "pkx_hunter_f_a2"),
    -- FERNBRAKE CAMP (R5)
    T("fern", "lookout", 800, { 163, 46 }, "pkx_hunter_f_a2"), T("fern", "guard", 880, { 168, 70 }), T("fern", "patrol", 880, { 56, 30 }),
    T("fern", "boss", 3600, { 71, 57, 34 }, "pkx_hunter_f_a2"),
    -- SALTGLARE CAMP (R6)
    T("salt", "lookout", 800, { 100, 81 }), T("salt", "guard", 880, { 337, 109 }, "pkx_hunter_f_a2"), T("salt", "patrol", 880, { 82, 88 }),
    T("salt", "boss", 3600, { 101, 338, 110 }, "pkx_hunter_m_a1"),
    -- RIMEFANG CAMP (R15)
    T("rime", "lookout", 900, { 225, 220 }), T("rime", "guard", 960, { 215, 221 }), T("rime", "patrol", 960, { 124, 87 }, "pkx_hunter_f_a2"),
    T("rime", "boss", 4200, { 221, 91, 87 }, "pkx_hunter_m_a1"),
  },
}
