-- ROAD-HM round 1 (COLOSSEUM_PLUS.md 41): the RARE wild zones of the roads' hidden areas (original design data; species by
-- the disc's species numbers, by reference). Each table has one uncommon POKeMON not met on the open road beside it.
return {
  kind = "encounters",
  ns = "roadhm1",
  tables = {
    { id = "r1_cellar", stage = "S1_out_bf", mons = {
      { species = 28, min = 24, max = 27, weight = 4 },   -- Sandslash
      { species = 207, min = 24, max = 27, weight = 4 },  -- Gligar
      { species = 246, min = 22, max = 25, weight = 1 },  -- Larvitar (rare)
    } },
    { id = "r2_cistern", stage = "M2_out_bf", mons = {
      { species = 183, min = 24, max = 28, weight = 4 },  -- Marill
      { species = 223, min = 24, max = 28, weight = 4 },  -- Remoraid
      { species = 131, min = 28, max = 30, weight = 1 },  -- Lapras (rare)
    } },
    { id = "r5_spring", stage = "M3_out_bf", mons = {
      { species = 60, min = 26, max = 30, weight = 4 },   -- Poliwag
      { species = 54, min = 26, max = 30, weight = 4 },   -- Psyduck
      { species = 158, min = 26, max = 28, weight = 1 },  -- Totodile (rare)
    } },
    { id = "r6_bunker", stage = "M1_out_bf", mons = {
      { species = 81, min = 28, max = 32, weight = 4 },   -- Magnemite
      { species = 100, min = 28, max = 32, weight = 4 },  -- Voltorb
      { species = 125, min = 30, max = 33, weight = 1 },  -- Electabuzz (rare)
    } },
    { id = "ice_hollow", stage = "D2_cloud_1_bf", mons = {
      { species = 220, min = 34, max = 38, weight = 4 },  -- Swinub
      { species = 215, min = 34, max = 38, weight = 4 },  -- Sneasel
      { species = 225, min = 35, max = 38, weight = 1 },  -- Delibird (rare)
    } },
  },
}
