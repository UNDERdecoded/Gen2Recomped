-- COLOSSEUM+ LEGENDS round 15: the trainers of LQ15 "The Grove Hunt" (the TIME GROVE; COLOSSEUM_PLUS.md 8 LQ15: "Fenn: Shadow
-- Celebi Lv 68 + Shiftry / Breloom / Ninjask"). FENN's trackers (the Collector's crew). + Shadows: sh135 VILEPLUME (SAPLA),
-- sh136 BEEDRILL (HOLM), sh40 CELEBI (FENN; the plan's row, normal heart, very large gauge). Hoenn indices: SHIFTRY 300,
-- BRELOOM 307, NINJASK 302. Battles stand on Agate's field floor (M3_out_bf, by reference).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq15",
  list = {
    { id = "sapla", name = "sapla_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "sapla_intro", after = "sapla_after", beaten = "sapla_beaten",
      mons = {
        { species = 45, level = 65, shadow = "sh135" },
        { species = 300, level = 64, moves = { 202, 185, 98, 14 }, item = 142 },   -- Shiftry (Giga Drain, Faint Attack, Quick Attack, Swords Dance; Sitrus)
        { species = 49, level = 64, moves = { 94, 188, 79, 48 }, item = 198 },     -- Venomoth (Psychic, Sludge Bomb, Sleep Powder, Supersonic; Scope Lens)
      } },
    { id = "holm", name = "holm_name", model = "pkx_agent_m_a3", stage = "M3_out_bf", prize = 6800, lose = "whiteout", ai = AI,
      intro = "holm_intro", after = "holm_after", beaten = "holm_beaten",
      mons = {
        { species = 15, level = 66, shadow = "sh136" },
        { species = 302, level = 65, moves = { 210, 14, 232, 91 }, item = 183 },   -- Ninjask (Fury Cutter, Swords Dance, Metal Claw, Dig; Quick Claw)
        { species = 103, level = 65, moves = { 94, 76, 79, 153 }, item = 200 },    -- Exeggutor (Psychic, SolarBeam, Sleep Powder, Explosion; Leftovers)
      } },
    -- FENN in the GROVE'S HEART: Shadow CELEBI Lv 68 + SHIFTRY / BRELOOM / NINJASK (section 8). PHASE: at half HP the BRAND
    -- pulls - his side +1 DEF / SPEED.
    { id = "fenn", name = "fenn_name", model = "pkx_agent_m_a4", stage = "M3_out_bf", prize = 12400, lose = "whiteout", ai = AI,
      after = "fenn_trainer_after",
      umbralPhase = { { at = "hp", species = 251, below = 0.5, line = "fenn_phase", boost = { def = 1, spe = 1 } } },
      mons = {
        { species = 251, level = 68, shadow = "sh40" },
        { species = 300, level = 66, moves = { 202, 185, 98, 14 }, item = 142 },   -- Shiftry
        { species = 307, level = 66, moves = { 73, 202, 183, 147 }, item = 141 },  -- Breloom
        { species = 302, level = 66, moves = { 210, 14, 232, 91 }, item = 183 },   -- Ninjask
      } },
    { id = "fenn2", name = "fenn_name", model = "pkx_agent_m_a4", stage = "M3_out_bf", prize = 12400, lose = "whiteout", ai = AI,
      after = "fenn_trainer_after",
      mons = {
        { species = 300, level = 66, moves = { 202, 185, 98, 14 }, item = 142 },
        { species = 307, level = 66, moves = { 73, 202, 183, 147 }, item = 141 },
        { species = 302, level = 66, moves = { 210, 14, 232, 91 }, item = 183 },
      } },
    -- 3.7: a knocked-out CELEBI is dragged back into the brand - its field fields it ONCE more, a little higher
    { id = "brandguard", name = "brand_name", model = "pkx_agent_m_a4", stage = "M3_out_bf", prize = 0, lose = "whiteout", ai = AI,
      intro = "brandguard_intro", after = "brandguard_after", beaten = "brandguard_beaten",
      mons = { { species = 251, level = 73, shadow = "sh40" } } },
  },
}
