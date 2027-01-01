-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the wild POKeMON of THE SALT NAVE and THE STILL LAKE; `milotic` is the one-off fight at the lake.
-- Species by the disc's species index (`dex` = the national number); `area` = the DEX area id. Original design data.
return {
  kind = "encounters",
  ns = "da2",
  tables = {
    { id = "nave", area = "da_nave", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 382, dex = 304, min = 34, max = 37, weight = 30 }, -- Aron
      { species = 111, dex = 111, min = 34, max = 37, weight = 24 }, -- Rhyhorn
      { species = 322, dex = 302, min = 35, max = 38, weight = 16 }, -- Sableye
      { species = 383, dex = 305, min = 36, max = 38, weight = 16 }, -- Lairon
      { species = 355, dex = 303, min = 36, max = 39, weight = 14 }, -- Mawile (signature, rare)
    } },
    { id = "lake_shore", area = "da_lake", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 222, dex = 222, min = 35, max = 38, weight = 34 }, -- Corsola
      { species = 98, dex = 98, min = 34, max = 37, weight = 30 }, -- Krabby
      { species = 355, dex = 303, min = 36, max = 39, weight = 20 }, -- Mawile (rare)
      { species = 381, dex = 369, min = 37, max = 39, weight = 16 }, -- Relicanth (rare)
    } },
    { id = "lake_water", area = "da_lake", method = "surf", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 120, dex = 120, min = 34, max = 37, weight = 34 }, -- Staryu
      { species = 90, dex = 90, min = 34, max = 37, weight = 26 }, -- Shellder
      { species = 222, dex = 222, min = 35, max = 38, weight = 20 }, -- Corsola
      { species = 381, dex = 369, min = 37, max = 39, weight = 12 }, -- Relicanth (rare)
      { species = 121, dex = 121, min = 38, max = 40, weight = 8 }, -- Starmie (rare)
    } },
    { id = "milotic", area = "da_lake", method = "static", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 329, dex = 350, min = 45, max = 45, weight = 100 }, -- Milotic (one-off: the lady of the lake)
    } },
  },
}
