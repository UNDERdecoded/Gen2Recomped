-- COLOSSEUM+ LEGENDS round 1: the trainers of LQ02 "The Storm Mast" (WEATHER UNIT, new characters). Species by the disc's
-- index (100 Voltorb, 137 Porygon, 145 Zapdos, 82 Magneton, 125 Electabuzz, 338 Manectric). Shadows: sh13 Voltorb, sh14
-- Porygon, sh15 Zapdos (plus/data/shadow/roster.lua). Phase rule (section 8): RAIN at the start (the mast's cloud seeding).
return {
  kind = "trainers",
  ns = "lq02",
  list = {
    { id = "tech1", name = "tech_name", model = "pkx_agent_m_a3", stage = "S1_out_bf", prize = 1700, lose = "whiteout",
      intro = "tech_intro", after = "tech_after", beaten = "tech_beaten",
      mons = { { species = 100, level = 41, shadow = "sh13" }, { species = 81, level = 39 } } },
    { id = "tech2", name = "tech_name", model = "pkx_agent_m_a4", stage = "S1_out_bf", prize = 1700, lose = "whiteout",
      intro = "tech_intro", after = "tech_after", beaten = "tech_beaten",
      mons = { { species = 137, level = 42, shadow = "sh14" }, { species = 125, level = 40 } } },
    { id = "liesel", name = "liesel_name", model = "pkx_agent_f_a1", stage = "S1_out_bf", prize = 4600, lose = "whiteout", double = true,
      after = "liesel_after",
      phase = { { at = "start", weather = "rain", line = "liesel_phase" } },
      -- legends r3: LIESEL's other POKeMON 41-42 -> 38-39 after the round-3 play on the real 1101 save (three whiteouts:
      -- a Lv 31-46 party against a double with ZAPDOS 46; LQ01's HALVARD was lowered the same way in round 1)
      mons = { { species = 145, level = 46, shadow = "sh15" }, { species = 82, level = 38 }, { species = 125, level = 38 }, { species = 338, level = 39 } } },
    -- legends r2: LIESEL's rematch after a snag-then-loss (ZAPDOS kept), as LQ01's halvard2
    { id = "liesel2", name = "liesel_name", model = "pkx_agent_f_a1", stage = "S1_out_bf", prize = 4600, lose = "whiteout", double = true,
      after = "liesel_after", phase = { { at = "start", weather = "rain", line = "liesel_phase" } },
      mons = { { species = 82, level = 38 }, { species = 125, level = 38 }, { species = 338, level = 39 } } }, -- (legends r3: as liesel)
    -- 3.7: the knocked-out ZAPDOS returns ONCE, about 5 levels higher, held by a WEATHER UNIT engineer
    { id = "eng", name = "eng_name", model = "pkx_kenkyuin_a1", stage = "S1_out_bf", prize = 1900, lose = "whiteout", double = false,
      intro = "eng_intro", after = "eng_after", beaten = "eng_beaten",
      mons = { { species = 145, level = 51, shadow = "sh15" } } },
  },
}
