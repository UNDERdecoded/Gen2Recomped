-- COLOSSEUM+ LEGENDS round 18: the trainers of chapter E11 THE DEEPEST LIGHT (the lower Relic Depths; COLOSSEUM_PLUS.md 3.5,
-- 10.4 band E11-E14: Shadows 72-78). The remnant's archive thieves - + Shadows sh146-148 (shadow/roster.lua). Battles on the
-- Agate cave field floor (M3_out_bf, by reference). Species are the disc's internal rows (GARDEVOIR 394, DUSCLOPS 362,
-- BANETTE 378, SLOWKING 199, EXEGGUTOR 103).
local AI = 8
return {
  kind = "trainers",
  ns = "e11",
  list = {
    -- THE ROOT STAIR: a delver who came down the shaft on a rope and cannot see the way on
    { id = "kess", name = "kess_name", model = "pkx_agent_m_a1", stage = "M3_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "kess_intro", after = "kess_after", beaten = "kess_beaten",
      mons = {
        { species = 65, level = 72, shadow = "sh146" },
        { species = 362, level = 71, item = 200 },  -- Dusclops
        { species = 97, level = 71 },               -- Hypno
      } },
    -- THE LIGHT ARCHIVE: the remnant's binder, cataloguing what they mean to take
    { id = "osk", name = "osk_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "osk_intro", after = "osk_after", beaten = "osk_beaten",
      mons = {
        { species = 94, level = 74, shadow = "sh147" },
        { species = 378, level = 73 },              -- Banette
        { species = 202, level = 72 },              -- Wobbuffet
      } },
    -- THE DEEPEST LIGHT: ARCHIVIST VORN, the boss
    { id = "vorn", name = "vorn_name", model = "pkx_sensei_a1", stage = "M3_out_bf", prize = 9000, lose = "whiteout", ai = AI,
      intro = "vorn_intro", after = "vorn_after", beaten = "vorn_beaten",
      mons = {
        { species = 199, level = 75, item = 200 },  -- Slowking
        { species = 103, level = 75 },              -- Exeggutor
        { species = 64, level = 74 },               -- Kadabra
        { species = 394, level = 76, shadow = "sh148" },
      } },
  },
}
