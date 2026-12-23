-- COLOSSEUM+ LEGENDS round 19: SQ68's trainers on the EMBER STEPPE (E4 tier, 10.4 band 50-66 / the steppe 54-60). + Shadow
-- FLAREON sh149 (shadow/roster.lua). Battles on Mt. Battle's field floor (D2_out_bf, by reference). Species = internal rows.
local AI = 8
return {
  kind = "trainers",
  ns = "sq68",
  list = {
    { id = "hollis", name = "hollis_name", model = "pkx_worker_m_a1", stage = "D2_out_bf", prize = 3800, lose = "whiteout", ai = AI,
      intro = "hollis_intro", after = "hollis_after", beaten = "hollis_beaten",
      mons = { { species = 128, level = 56 }, { species = 59, level = 57 } } },          -- Tauros, Arcanine
    { id = "tam", name = "tam_name", model = "pkx_agent_f_a1", stage = "D2_out_bf", prize = 3800, lose = "whiteout", ai = AI,
      intro = "tam_intro", after = "tam_after", beaten = "tam_beaten",
      mons = { { species = 78, level = 56 }, { species = 31, level = 56 }, { species = 34, level = 57 } } },   -- Rapidash, Nidoqueen, Nidoking
    { id = "cole", name = "cole_name", model = "pkx_worker_m_a1", stage = "D2_out_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "cole_intro", after = "cole_after", beaten = "cole_beaten",
      mons = { { species = 136, level = 58, shadow = "sh149" }, { species = 38, level = 57 }, { species = 157, level = 57 } } },  -- Flareon, Ninetales, Typhlosion
  },
}
