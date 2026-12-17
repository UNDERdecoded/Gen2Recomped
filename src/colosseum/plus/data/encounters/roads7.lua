-- COLOSSEUM+ OPEN ROAD, ROAD round 7 (COLOSSEUM_PLUS.md 15.21): wild tables of the round-7 water - the waterfalls' plunge
-- pools and streams (SURF), STILLWATER LAKE on R4, the brook and pond at R1's grassy Outskirt Stand end, R6's new spring
-- meadow (its grass and its water). Species by the disc's species index (Gen 1-2 = national number), weights and levels
-- are original design data, each road's level band. `area` = the DEX area id.
return {
  kind = "encounters",
  ns = "roads7",
  tables = {
    -- R1 The Long Road (Lv 18-22): the Stand brook, its falls and pond
    { id = "r1_brook", area = "r1_brook", method = "surf", time = "any", stage = "S1_out_bf", mons = {
      { species = 60, dex = 60, min = 18, max = 21, weight = 4 },   -- Poliwag
      { species = 118, dex = 118, min = 18, max = 21, weight = 3 }, -- Goldeen
      { species = 129, dex = 129, min = 15, max = 20, weight = 2 }, -- Magikarp
    } },
    -- R4 The Mine Road (Lv 27-31): the falls' pools, STILLWATER LAKE
    { id = "r4_falls", area = "r4_falls", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 54, dex = 54, min = 27, max = 30, weight = 4 },   -- Psyduck
      { species = 61, dex = 61, min = 28, max = 30, weight = 2 },   -- Poliwhirl
      { species = 119, dex = 119, min = 29, max = 31, weight = 1 }, -- Seaking
    } },
    { id = "r4_lake", area = "r4_lake", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 118, dex = 118, min = 27, max = 30, weight = 4 }, -- Goldeen
      { species = 79, dex = 79, min = 27, max = 30, weight = 3 },   -- Slowpoke
      { species = 119, dex = 119, min = 29, max = 31, weight = 2 }, -- Seaking
      { species = 131, dex = 131, min = 30, max = 31, weight = 1 }, -- Lapras
    } },
    -- R5 The Valley Road (Lv 28-33): the falls' pools and streams
    { id = "r5_falls", area = "r5_falls", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 60, dex = 60, min = 28, max = 31, weight = 3 },   -- Poliwag
      { species = 54, dex = 54, min = 28, max = 31, weight = 3 },   -- Psyduck
      { species = 129, dex = 129, min = 25, max = 30, weight = 2 }, -- Magikarp
      { species = 55, dex = 55, min = 32, max = 33, weight = 1 },   -- Golduck
    } },
    -- R6 The Lab Track (Lv 30-33): the spring meadow (grass) and its falls, stream and pond
    { id = "r6_meadow", area = "r6_meadow", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 43, dex = 43, min = 30, max = 33, weight = 3 },   -- Oddish
      { species = 69, dex = 69, min = 30, max = 33, weight = 3 },   -- Bellsprout
      { species = 187, dex = 187, min = 30, max = 32, weight = 2 }, -- Hoppip
      { species = 191, dex = 191, min = 30, max = 32, weight = 1 }, -- Sunkern
    } },
    { id = "r6_water", area = "r6_water", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 194, dex = 194, min = 30, max = 33, weight = 4 }, -- Wooper
      { species = 183, dex = 183, min = 30, max = 33, weight = 3 }, -- Marill
      { species = 195, dex = 195, min = 32, max = 33, weight = 1 }, -- Quagsire
    } },
  },
}
