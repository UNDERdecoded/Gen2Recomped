-- COLOSSEUM+ OPEN ROAD, round 5: wild POKeMON of road R1's open desert (off the
-- bike only, decision OR3) and of its relay-hut stop. Species by the disc's
-- species numbers (by reference); tables and levels are original design data.
return {
  kind = "encounters",
  ns = "road_r1",
  tables = {
    { id = "dunes", stage = "S1_out_bf", mons = {
      { species = 27, min = 18, max = 22, weight = 5 },   -- Sandshrew
      { species = 50, min = 18, max = 21, weight = 4 },   -- Diglett
      { species = 104, min = 19, max = 22, weight = 1 },  -- Cubone
    } },
    { id = "dunes_night", stage = "S1_out_bf", mons = {
      { species = 41, min = 18, max = 22, weight = 4 },   -- Zubat
      { species = 198, min = 19, max = 22, weight = 2 },  -- Murkrow
      { species = 27, min = 18, max = 21, weight = 3 },   -- Sandshrew
    } },
    { id = "flats", stage = "S1_out_bf", mons = {
      { species = 231, min = 18, max = 22, weight = 4 },  -- Phanpy
      { species = 50, min = 18, max = 21, weight = 3 },   -- Diglett
      { species = 177, min = 19, max = 22, weight = 2 },  -- Natu
    } },
    { id = "rocks", stage = "S1_out_bf", mons = {
      { species = 74, min = 19, max = 23, weight = 5 },   -- Geodude
      { species = 207, min = 20, max = 23, weight = 2 },  -- Gligar
      { species = 95, min = 21, max = 24, weight = 1 },   -- Onix
    } },
    { id = "spring", stage = "S1_out_bf", mons = {
      { species = 183, min = 18, max = 21, weight = 4 },  -- Marill
      { species = 194, min = 18, max = 21, weight = 4 },  -- Wooper
      { species = 54, min = 19, max = 22, weight = 2 },   -- Psyduck
    } },
  },
}
