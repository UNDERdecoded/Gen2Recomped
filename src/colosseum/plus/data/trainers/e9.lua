-- COLOSSEUM+ LIGHT round 4: the trainers of chapter E9 "Relic Depths" (the upper Depths under the RELIC CIRCLE; new
-- characters). Post-game levels (10.4: E6-E9 wild 56-66, Shadows 62-72): two REMNANT DELVERS (the Collector's people,
-- digging for anything that glows) with the + roster's E9 Shadows (10.6: sh72 XATU, sh73 WOBBUFFET - appended after
-- UMBRAL r3's sh71), and a scholar lost in the shifting hall. Species by the disc's index (Gen 1-2 = their dex numbers;
-- Hoenn = the disc's index). Moves left to the level-up rows except where named. Item rows: 142 SITRUS, 200 LEFTOVERS.
return {
  kind = "trainers",
  ns = "e9",
  list = {
    -- THE SEALED STAIR: a delver prising gold out of the hearts' carvings
    { id = "iskar", name = "iskar_name", model = "pkx_agent_m_a1", stage = "M3_out_bf", prize = 5200, lose = "whiteout", ai = 8,
      intro = "iskar_intro", after = "iskar_after", beaten = "iskar_beaten",
      mons = {
        { species = 178, level = 63, shadow = "sh72" },
        { species = 319, level = 62, item = 142 },  -- Claydol (the disc's index 319)
        { species = 42, level = 62 },               -- Golbat
      } },
    -- THE BEAM HALL: a delver who has been shoving the mirror stones for a week
    { id = "brenn", name = "brenn_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 5400, lose = "whiteout", ai = 8,
      intro = "brenn_intro", after = "brenn_after", beaten = "brenn_beaten",
      mons = {
        { species = 202, level = 64, shadow = "sh73" },
        { species = 362, level = 63, item = 200 },  -- Dusclops
        { species = 97, level = 63 },               -- Hypno
      } },
    -- THE SHIFTING HALL: a scholar who keeps ending up at the start
    { id = "oma", name = "oma_name", model = "pkx_sensei_a1", stage = "M3_out_bf", prize = 4800, lose = "whiteout",
      intro = "oma_intro", after = "oma_after", beaten = "oma_beaten",
      mons = { { species = 64, level = 63 }, { species = 378, level = 64 }, { species = 201, level = 62 } } },
  },
}
