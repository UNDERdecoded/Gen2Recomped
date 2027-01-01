-- COLOSSEUM+ DEEP1 (user 2026-12-31: "the fitting overworld pokemon and wild pokemon for the areas"): the wild POKeMON of the deep places under the
-- SALTWIND SEA (rooms/dp_*.lua). Species by the disc's species index (`dex` = the national number); levels = the seabed's band (encounters/roads3 40 - 51), a
-- little higher deeper in. `shade` and `lamp` are the two one-off fights, `crate` is what lived in a crate. Original design data.
return {
  kind = "encounters",
  ns = "dp1",
  tables = {
    { id = "ravine", area = "dp_ravine", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 223, dex = 223, min = 45, max = 48, weight = 28 }, -- Remoraid
      { species = 313, dex = 320, min = 46, max = 49, weight = 24 }, -- Wailmer
      { species = 330, dex = 318, min = 46, max = 49, weight = 22 }, -- Carvanha
      { species = 226, dex = 226, min = 47, max = 50, weight = 16 }, -- Mantine
      { species = 224, dex = 224, min = 47, max = 50, weight = 10 }, -- Octillery
    } },
    { id = "ravine_floor", area = "dp_ravine_floor", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 331, dex = 319, min = 49, max = 52, weight = 26 }, -- Sharpedo
      { species = 226, dex = 226, min = 49, max = 52, weight = 24 }, -- Mantine
      { species = 117, dex = 117, min = 49, max = 52, weight = 24 }, -- Seadra
      { species = 171, dex = 171, min = 49, max = 52, weight = 20 }, -- Lanturn
      { species = 381, dex = 369, min = 50, max = 53, weight = 6 },  -- Relicanth (very rare)
    } },
    { id = "coral", area = "dp_coral", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 325, dex = 370, min = 43, max = 46, weight = 26 }, -- Luvdisc
      { species = 222, dex = 222, min = 43, max = 46, weight = 24 }, -- Corsola
      { species = 116, dex = 116, min = 43, max = 46, weight = 20 }, -- Horsea
      { species = 118, dex = 118, min = 43, max = 46, weight = 16 }, -- Goldeen
      { species = 120, dex = 120, min = 43, max = 47, weight = 14 }, -- Staryu
    } },
    { id = "glow", area = "dp_glow", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 170, dex = 170, min = 45, max = 48, weight = 46 }, -- Chinchou
      { species = 171, dex = 171, min = 47, max = 50, weight = 26 }, -- Lanturn
      { species = 373, dex = 366, min = 45, max = 48, weight = 18 }, -- Clamperl
      { species = 121, dex = 121, min = 48, max = 50, weight = 10 }, -- Starmie (rare)
    } },
    { id = "village", area = "dp_village", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 72, dex = 72, min = 46, max = 49, weight = 26 }, -- Tentacool
      { species = 73, dex = 73, min = 48, max = 51, weight = 22 }, -- Tentacruel
      { species = 375, dex = 368, min = 47, max = 50, weight = 20 }, -- Gorebyss
      { species = 374, dex = 367, min = 47, max = 50, weight = 20 }, -- Huntail
      { species = 91, dex = 91, min = 49, max = 51, weight = 12 }, -- Cloyster (rare)
    } },
    { id = "cargo", area = "dp_cargo", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 90, dex = 90, min = 45, max = 48, weight = 28 }, -- Shellder
      { species = 211, dex = 211, min = 45, max = 48, weight = 24 }, -- Qwilfish
      { species = 223, dex = 223, min = 45, max = 48, weight = 22 }, -- Remoraid
      { species = 224, dex = 224, min = 47, max = 50, weight = 16 }, -- Octillery
      { species = 331, dex = 319, min = 48, max = 50, weight = 10 }, -- Sharpedo (rare)
    } },
    { id = "spring", area = "dp_spring", method = "dive", time = "any", stage = "M3_cave_1F_1_bf", mons = {
      { species = 118, dex = 118, min = 40, max = 43, weight = 28 }, -- Goldeen
      { species = 60, dex = 60, min = 40, max = 43, weight = 26 }, -- Poliwag
      { species = 323, dex = 339, min = 40, max = 43, weight = 24 }, -- Barboach
      { species = 119, dex = 119, min = 42, max = 45, weight = 14 }, -- Seaking
      { species = 129, dex = 129, min = 38, max = 45, weight = 8 }, -- Magikarp
    } },
    { id = "shade", area = "dp_ravine_floor", method = "static", time = "any", stage = "M3_cave_1F_1_bf", mons = { { species = 226, dex = 226, min = 54, max = 54, weight = 100 } } }, -- Mantine (one-off: THE OLD SHADE)
    { id = "lamp", area = "dp_glow", method = "static", time = "any", stage = "M3_cave_1F_1_bf", mons = { { species = 374, dex = 367, min = 52, max = 52, weight = 100 } } }, -- Huntail (one-off: the lamp in the last hollow)
    { id = "crate", area = "dp_cargo", method = "static", time = "any", stage = "M3_cave_1F_1_bf", mons = { { species = 224, dex = 224, min = 48, max = 48, weight = 100 } } }, -- Octillery (it lived in a crate)
  },
}
