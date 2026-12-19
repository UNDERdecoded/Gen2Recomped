-- COLOSSEUM+ LEGENDS round 6: the trainers of chapter I2 "The Old Waterworks" (a Cipher cell under Phenac; new
-- characters). Species by the disc's index (88 Grimer, 109 Koffing, 81 Magnemite, 41 Zubat, 23 Ekans, 198 Murkrow,
-- 218 Slugma, 72 Tentacool, 195 Quagsire). Shadows: sh04 Grimer, sh05 Koffing, sh06 Magnemite (plus/data/shadow/
-- roster.lua: "Peon Sluice (waterworks foreman)"). Levels: the roster's 29-30 and DEX's Waterworks band 28-32, against a
-- Lv 27-30 party at the 1015 + 2468 point.
return {
  kind = "trainers",
  ns = "i2",
  list = {
    { id = "peon1", name = "peon_name", model = "pkx_agent_m_a1", stage = "M1_out_bf", prize = 1200, lose = "whiteout",
      intro = "peon1_intro", after = "peon1_after", beaten = "peon1_beaten",
      mons = { { species = 41, level = 26 }, { species = 23, level = 27 } } },
    { id = "peon2", name = "peon_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 1300, lose = "whiteout",
      intro = "peon2_intro", after = "peon2_after", beaten = "peon2_beaten",
      mons = { { species = 198, level = 27 }, { species = 218, level = 28 } } },
    -- SLUICE in the tunnels: a Shadow GRIMER; he runs for the cistern when beaten
    { id = "sluice1", name = "sluice_name", model = "pkx_agent_m_a3", stage = "M1_out_bf", prize = 1800, lose = "whiteout",
      intro = "sluice1_intro", after = "sluice1_after", beaten = "sluice1_beaten",
      mons = { { species = 88, level = 29, shadow = "sh04" }, { species = 72, level = 27 } } },
    -- SLUICE at the transfer machine: a double, Shadow KOFFING + Shadow MAGNEMITE first
    { id = "sluice2", name = "sluice_name", model = "pkx_agent_m_a3", stage = "M1_out_bf", prize = 3000, lose = "whiteout", double = true,
      after = "sluice2_after",
      mons = { { species = 109, level = 29, shadow = "sh05" }, { species = 81, level = 30, shadow = "sh06" }, { species = 195, level = 28 }, { species = 72, level = 28 } } },
  },
}
