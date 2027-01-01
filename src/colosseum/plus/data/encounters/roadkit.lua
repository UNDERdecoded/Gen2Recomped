-- ROADS-KIT (roadkit1): wild POKeMON of the filled roads' hidden places (original design data; species by the disc's numbers).
return {
  kind = "encounters",
  ns = "roadkit",
  tables = {
    { id = "r1_pond", stage = "S1_out_bf", mons = { { species = 194, min = 20, max = 24, weight = 4 }, { species = 60, min = 20, max = 24, weight = 3 }, { species = 147, min = 20, max = 23, weight = 1 } } }, -- Wooper, Poliwag, Dratini (rare)
    { id = "r1_tarn", stage = "S1_out_bf", mons = { { species = 129, min = 18, max = 26, weight = 4 }, { species = 54, min = 21, max = 25, weight = 3 }, { species = 79, min = 22, max = 25, weight = 1 } } }, -- Magikarp, Psyduck, Slowpoke
    { id = "r1_verge", stage = "M2_out_bf", mons = { { species = 41, min = 19, max = 23, weight = 4 }, { species = 46, min = 19, max = 23, weight = 3 }, { species = 200, min = 20, max = 23, weight = 1 } } }, -- Zubat, Paras, Misdreavus (rare)
    { id = "r5_drift", stage = "M3_out_bf", mons = { { species = 60, min = 28, max = 32, weight = 4 }, { species = 118, min = 28, max = 32, weight = 3 }, { species = 61, min = 30, max = 33, weight = 2 }, { species = 131, min = 30, max = 32, weight = 1 } } }, -- Poliwag, Goldeen, Poliwhirl, Lapras (rare)
    { id = "r5_glen", stage = "M3_out_bf", mons = { { species = 43, min = 28, max = 32, weight = 4 }, { species = 102, min = 28, max = 32, weight = 3 }, { species = 123, min = 30, max = 33, weight = 1 }, { species = 1, min = 28, max = 30, weight = 1 } } }, -- Oddish, Exeggcute, Scyther, Bulbasaur (rare)
    { id = "r5_orchard", stage = "M3_out_bf", mons = { { species = 204, min = 28, max = 32, weight = 4 }, { species = 191, min = 28, max = 32, weight = 3 }, { species = 214, min = 31, max = 33, weight = 1 } } }, -- Pineco, Sunkern, Heracross (rare)
    { id = "r5_fern", stage = "M2_out_bf", mons = { { species = 42, min = 28, max = 32, weight = 4 }, { species = 46, min = 28, max = 32, weight = 3 }, { species = 195, min = 30, max = 33, weight = 2 } } }, -- Golbat, Paras, Quagsire
    { id = "r5_guest", area = "rk_r5_ridge", method = "static", time = "any", stage = "M2_out_bf", mons = { { species = 148, min = 36, max = 36, weight = 1 } } }, -- the one-off DRAGONAIR
  },
}
