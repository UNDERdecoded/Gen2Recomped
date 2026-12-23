-- COLOSSEUM+ KYOGRE round 14: the KEY QUEST's trainer (ns "lq16k"; "The Crown Stair"): SENTRY KELD of the Collector's crew at
-- the ridge's crown stair - + Shadow TYPHLOSION (sh160); he carries the CROWN STAIR KEY. The disc's trainer AI by reference
-- (ai = 8). Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq16k",
  list = {
    { id = "keld", double = false, name = "keld_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 7000, lose = "whiteout", ai = AI,
      intro = "keld_battle", after = "keld_after", beaten = "keld_lost",
      mons = {
        { species = 157, level = 66, shadow = "sh160" },
        { species = 229, level = 64, moves = { 53, 242, 46, 185 }, item = 141 },  -- Houndoom (Flamethrower, Crunch, Roar, Faint Attack; Lum)
        { species = 227, level = 64, moves = { 211, 14, 97, 191 }, item = 200 },  -- Skarmory (Steel Wing, Swords Dance, Agility, Spikes; Leftovers)
      } },
  },
}
