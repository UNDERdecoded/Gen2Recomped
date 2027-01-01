-- COLOSSEUM+ FOS1 (2026-12-30): the wild POKeMON of THE COILSTONE TOWER on R1 (species by the disc's index, `dex` = the national number).
return {
  kind = "encounters",
  ns = "fos1",
  tables = {
    { id = "low", area = "st_tower", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 27, dex = 27, min = 26, max = 28, weight = 34 }, -- Sandshrew
      { species = 74, dex = 74, min = 26, max = 28, weight = 28 }, -- Geodude
      { species = 318, dex = 343, min = 26, max = 28, weight = 20 }, -- Baltoy
      { species = 104, dex = 104, min = 27, max = 29, weight = 18 }, -- Cubone
    } },
    { id = "high", area = "st_tower", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 318, dex = 343, min = 28, max = 30, weight = 30 }, -- Baltoy
      { species = 104, dex = 104, min = 28, max = 30, weight = 26 }, -- Cubone
      { species = 75, dex = 75, min = 29, max = 31, weight = 22 }, -- Graveler
      { species = 207, dex = 207, min = 29, max = 31, weight = 14 }, -- Gligar
    } },
  },
}
