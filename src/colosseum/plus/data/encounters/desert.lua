-- COLOSSEUM+ DEEP DESERT, round 1 (COLOSSEUM_PLUS.md 15.22 / 10.5): the wild tables found ONLY inside the two storm zones
-- (reached with the DUST GOGGLES: gate three badges, the I6 band) and the Sunken Shrine. Species by the disc's species index
-- (Gen 1-2 = national number; `dex` = the national number), weights and levels are original design data. `area` = the DEX
-- area id. Signature (proposed to DEX): SUDOWOODO in the SABLE DEEP (a dead tree that walks in the storm), DUNSPARCE in the
-- SALTGLARE DEEP (it burrows under the salt crust); rare: VIBRAVA (early), SKARMORY, CLAYDOL.
return {
  kind = "encounters",
  ns = "desert",
  tables = {
    -- SABLE DEEP (east of R1, Lv 33-39)
    { id = "sable_sand", area = "deep_r1", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 332, dex = 328, min = 33, max = 36, weight = 30 }, -- Trapinch
      { species = 344, dex = 331, min = 33, max = 36, weight = 24 }, -- Cacnea
      { species = 27, dex = 27, min = 33, max = 36, weight = 16 },   -- Sandshrew
      { species = 318, dex = 343, min = 34, max = 37, weight = 12 }, -- Baltoy
      { species = 207, dex = 207, min = 34, max = 37, weight = 8 },  -- Gligar
      { species = 333, dex = 329, min = 36, max = 38, weight = 6 },  -- Vibrava (rare)
      { species = 185, dex = 185, min = 36, max = 39, weight = 4 },  -- Sudowoodo (signature, rare)
    } },
    { id = "sable_night", area = "deep_r1", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 318, dex = 343, min = 34, max = 37, weight = 30 }, -- Baltoy
      { species = 345, dex = 332, min = 35, max = 38, weight = 22 }, -- Cacturne
      { species = 28, dex = 28, min = 35, max = 38, weight = 20 },   -- Sandslash
      { species = 332, dex = 328, min = 33, max = 36, weight = 18 }, -- Trapinch
      { species = 185, dex = 185, min = 36, max = 39, weight = 6 },  -- Sudowoodo (signature)
      { species = 319, dex = 344, min = 38, max = 39, weight = 4 },  -- Claydol (rare)
    } },
    { id = "sable_rock", area = "deep_r1", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 75, dex = 75, min = 34, max = 37, weight = 32 },   -- Graveler
      { species = 207, dex = 207, min = 34, max = 37, weight = 28 }, -- Gligar
      { species = 320, dex = 299, min = 34, max = 37, weight = 18 }, -- Nosepass
      { species = 227, dex = 227, min = 36, max = 39, weight = 14 }, -- Skarmory (rare)
      { species = 333, dex = 329, min = 36, max = 38, weight = 8 },  -- Vibrava (rare)
    } },
    -- SALTGLARE DEEP (west of R6, Lv 34-40)
    { id = "saltglare_sand", area = "deep_r6", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 27, dex = 27, min = 34, max = 37, weight = 26 },   -- Sandshrew
      { species = 318, dex = 343, min = 34, max = 37, weight = 22 }, -- Baltoy
      { species = 332, dex = 328, min = 34, max = 37, weight = 20 }, -- Trapinch
      { species = 207, dex = 207, min = 35, max = 38, weight = 14 }, -- Gligar
      { species = 206, dex = 206, min = 35, max = 38, weight = 10 }, -- Dunsparce (signature)
      { species = 333, dex = 329, min = 37, max = 39, weight = 5 },  -- Vibrava (rare)
      { species = 227, dex = 227, min = 37, max = 40, weight = 3 },  -- Skarmory (rare)
    } },
    { id = "saltglare_night", area = "deep_r6", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 28, dex = 28, min = 35, max = 38, weight = 28 },   -- Sandslash
      { species = 318, dex = 343, min = 34, max = 37, weight = 26 }, -- Baltoy
      { species = 345, dex = 332, min = 35, max = 38, weight = 22 }, -- Cacturne
      { species = 206, dex = 206, min = 35, max = 38, weight = 14 }, -- Dunsparce (signature)
      { species = 319, dex = 344, min = 38, max = 40, weight = 10 }, -- Claydol (rare)
    } },
    { id = "saltglare_rock", area = "deep_r6", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 227, dex = 227, min = 36, max = 39, weight = 30 }, -- Skarmory
      { species = 207, dex = 207, min = 35, max = 38, weight = 28 }, -- Gligar
      { species = 75, dex = 75, min = 35, max = 38, weight = 26 },   -- Graveler
      { species = 383, dex = 305, min = 36, max = 39, weight = 16 }, -- Lairon
    } },
    -- the SUNKEN SHRINE (plus:desert_ruin)
    { id = "shrine_floor", area = "deep_shrine", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 318, dex = 343, min = 35, max = 38, weight = 44 }, -- Baltoy
      { species = 320, dex = 299, min = 35, max = 38, weight = 26 }, -- Nosepass
      { species = 28, dex = 28, min = 36, max = 38, weight = 20 },   -- Sandslash
      { species = 319, dex = 344, min = 38, max = 40, weight = 10 }, -- Claydol (rare)
    } },
  },
}
