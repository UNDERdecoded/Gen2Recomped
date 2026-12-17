-- COLOSSEUM+ OPEN ROAD, round 6: wild POKeMON of road R2's open desert (off the bike only,
-- decision OR3) and of its camp's pool. Species by the disc's species numbers (by reference);
-- tables and levels are original design data.
return {
  kind = "encounters",
  ns = "road_r2",
  tables = {
    { id = "dunes", stage = "M2_out_bf", mons = {
      { species = 27, min = 22, max = 25, weight = 5 },   -- Sandshrew
      { species = 37, min = 22, max = 25, weight = 2 },   -- Vulpix
      { species = 104, min = 23, max = 26, weight = 2 },  -- Cubone
    } },
    { id = "wash", stage = "M2_out_bf", mons = {
      { species = 58, min = 22, max = 25, weight = 3 },   -- Growlithe
      { species = 50, min = 22, max = 25, weight = 3 },   -- Diglett
      { species = 231, min = 22, max = 25, weight = 2 },  -- Phanpy
    } },
    { id = "rocks", stage = "M2_out_bf", mons = {
      { species = 74, min = 23, max = 26, weight = 5 },   -- Geodude
      { species = 207, min = 23, max = 26, weight = 2 },  -- Gligar
      { species = 95, min = 24, max = 27, weight = 1 },   -- Onix
    } },
    { id = "night", stage = "M2_out_bf", mons = {
      { species = 41, min = 22, max = 25, weight = 4 },   -- Zubat
      { species = 228, min = 23, max = 26, weight = 2 },  -- Houndour
      { species = 198, min = 23, max = 26, weight = 2 },  -- Murkrow
    } },
    { id = "pool", stage = "M2_out_bf", mons = {
      { species = 194, min = 22, max = 25, weight = 4 },  -- Wooper
      { species = 54, min = 22, max = 25, weight = 3 },   -- Psyduck
    } },
  },
}
