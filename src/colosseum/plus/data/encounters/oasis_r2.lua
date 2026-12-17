-- COLOSSEUM+ round 8: wild POKeMON of the wash-bend oasis (COLOSSEUM_PLUS.md 15.13): the shore by day and
-- by night, and the pool's water (SURF). Species by the disc's species numbers (by reference); tables and
-- levels are original design data (R2 sits between Phenac and Pyrite: about Lv 20-26).
return {
  kind = "encounters",
  ns = "oasis_r2",
  tables = {
    { id = "shore", stage = "M1_out_bf", mons = {
      { species = 43, min = 20, max = 23, weight = 4 },   -- Oddish
      { species = 183, min = 20, max = 23, weight = 3 },  -- Marill
      { species = 54, min = 21, max = 24, weight = 3 },   -- Psyduck
      { species = 194, min = 20, max = 23, weight = 2 },  -- Wooper
    } },
    { id = "shore_night", stage = "M1_out_bf", mons = {
      { species = 163, min = 21, max = 24, weight = 3 },  -- Hoothoot
      { species = 167, min = 21, max = 24, weight = 3 },  -- Spinarak
    } },
    { id = "water", stage = "M1_out_bf", mons = {
      { species = 54, min = 22, max = 25, weight = 4 },   -- Psyduck
      { species = 60, min = 22, max = 25, weight = 3 },   -- Poliwag
      { species = 118, min = 22, max = 25, weight = 3 },  -- Goldeen
      { species = 183, min = 22, max = 25, weight = 2 },  -- Marill
    } },
  },
}
