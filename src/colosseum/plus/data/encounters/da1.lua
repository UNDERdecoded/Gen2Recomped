-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the wild POKeMON of THE LANTERN REST's cistern and THE HOWLING TEMPLE; `flygon` is the one-off fight in the temple's crown.
-- Species by the disc's species index (`dex` = the national number); `area` = the DEX area id. Original design data.
return {
  kind = "encounters",
  ns = "da1",
  tables = {
    { id = "cistern", area = "da_cistern", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 23, dex = 23, min = 34, max = 36, weight = 30 }, -- Ekans
      { species = 104, dex = 104, min = 34, max = 37, weight = 26 }, -- Cubone
      { species = 24, dex = 24, min = 35, max = 38, weight = 18 }, -- Arbok
      { species = 105, dex = 105, min = 36, max = 38, weight = 14 }, -- Marowak
      { species = 213, dex = 213, min = 35, max = 38, weight = 12 }, -- Shuckle (rare)
    } },
    { id = "temple", area = "da_temple", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 177, dex = 177, min = 34, max = 37, weight = 28 }, -- Natu
      { species = 193, dex = 193, min = 34, max = 37, weight = 22 }, -- Yanma
      { species = 348, dex = 337, min = 35, max = 38, weight = 18 }, -- Lunatone
      { species = 349, dex = 338, min = 35, max = 38, weight = 18 }, -- Solrock
      { species = 178, dex = 178, min = 37, max = 39, weight = 9 }, -- Xatu (rare)
      { species = 359, dex = 334, min = 38, max = 39, weight = 5 }, -- Altaria (rare)
    } },
    { id = "flygon", area = "da_temple", method = "static", time = "any", stage = "S1_out_bf", mons = {
      { species = 334, dex = 330, min = 45, max = 45, weight = 100 }, -- Flygon (one-off: the singer of the storm)
    } },
  },
}
