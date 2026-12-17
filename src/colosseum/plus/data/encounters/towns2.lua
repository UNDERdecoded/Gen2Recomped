-- COLOSSEUM+ assets round 2: wild POKeMON of Saltwind Cove's sea (SURF). Species by the disc's species numbers (by
-- reference); levels are original design data (a coastal hamlet reached late: about Lv 30-36).
return {
  kind = "encounters",
  ns = "towns2",
  tables = {
    { id = "cove_sea", stage = "M1_out_bf", mons = {
      { species = 72, min = 30, max = 34, weight = 4 },   -- Tentacool
      { species = 98, min = 30, max = 34, weight = 4 },   -- Krabby
      { species = 116, min = 31, max = 35, weight = 2 },  -- Horsea
      { species = 222, min = 32, max = 36, weight = 1 },  -- Corsola
    } },
  },
}
