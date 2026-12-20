-- COLOSSEUM+ LEGENDS round 1: the trainers of LQ03 "The Kiln Car" (Snagem smugglers, new characters). Species by the
-- disc's index (376 Absol, 146 Moltres, 110 Weezing, 229 Houndoom, 219 Magcargo, 109 Koffing). Shadows: sh16 Arbok (24; roster r1: was Absol, the disc's own Shadow), sh17
-- Moltres. Phase rule (section 8): SUNNY DAY when the car's doors open (the battle's start).
-- legends r4: KILNER's other POKeMON 43-44 -> 38-39 (as LQ01's HALVARD and LQ02's LIESEL after their plays on the real
-- saves: a Lv 16-46 party at the 1101 point against a double with a Lv 48 legendary), the smuggler's 44 / 40 -> 42 / 38;
-- `kilner2` (the rematch after a snag-then-loss, MOLTRES kept), `stoker` (3.7: the knocked-out MOLTRES returns ONCE,
-- about 5 levels higher, held by one of KILNER's stokers).
return {
  kind = "trainers",
  ns = "lq03",
  list = {
    { id = "smuggler", name = "smuggler_name", model = "pkx_snach_zako_a1", stage = "M2_out_bf", prize = 1800, lose = "whiteout",
      intro = "smuggler_intro", after = "smuggler_after", beaten = "smuggler_beaten",
      mons = { { species = 24, level = 42, shadow = "sh16" }, { species = 109, level = 38 } } },
    { id = "kilner", name = "kilner_name", model = "pkx_snach_zako_a3", stage = "M2_out_bf", prize = 4800, lose = "whiteout", double = true,
      after = "kilner_after",
      phase = { { at = "start", weather = "sun", line = "kilner_phase" } },
      mons = { { species = 146, level = 48, shadow = "sh17" }, { species = 110, level = 38 }, { species = 229, level = 39 }, { species = 219, level = 38 } } },
    { id = "kilner2", name = "kilner_name", model = "pkx_snach_zako_a3", stage = "M2_out_bf", prize = 4800, lose = "whiteout", double = true,
      after = "kilner_after", phase = { { at = "start", weather = "sun", line = "kilner_phase" } },
      mons = { { species = 110, level = 38 }, { species = 229, level = 39 }, { species = 219, level = 38 } } },
    { id = "stoker", name = "stoker_name", model = "pkx_snach_zako_a1", stage = "M2_out_bf", prize = 1900, lose = "whiteout", double = false,
      intro = "stoker_intro", after = "stoker_after", beaten = "stoker_beaten",
      mons = { { species = 146, level = 53, shadow = "sh17" } } },
  },
}
