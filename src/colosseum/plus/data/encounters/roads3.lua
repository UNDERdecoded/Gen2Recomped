-- COLOSSEUM+ OPEN ROAD, ROAD round 3 (COLOSSEUM_PLUS.md 15.17): wild tables of the round-3 places - the SALTWIND SEABED's
-- regions (one connected underwater map), the hidden lagoon, and the world-map BIOMES of R4 / R5 (forest, foothills,
-- the volcanic ground under the volcano). Species by the disc's species index (Hoenn = the GBA internal order), `dex` =
-- national number for readers; tables, weights and levels are original design data. `area` = the DEX area id.
return {
  kind = "encounters",
  ns = "roads3",
  tables = {
    -- the SALTWIND SEABED (DIVE, Lv 40-51; the sea route's band)
    { id = "seabed_cove", area = "seabed_cove", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 170, dex = 170, min = 40, max = 43, weight = 4 }, -- Chinchou
      { species = 116, dex = 116, min = 40, max = 43, weight = 3 }, -- Horsea
      { species = 90, dex = 90, min = 40, max = 43, weight = 2 }, -- Shellder
    } },
    { id = "seabed_coral", area = "seabed_coral", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 222, dex = 222, min = 42, max = 45, weight = 4 }, -- Corsola
      { species = 325, dex = 370, min = 42, max = 45, weight = 3 }, -- Luvdisc
      { species = 120, dex = 120, min = 42, max = 45, weight = 2 }, -- Staryu
      { species = 211, dex = 211, min = 43, max = 46, weight = 1 }, -- Qwilfish
    } },
    { id = "seabed_trench", area = "seabed_trench", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 171, dex = 171, min = 45, max = 48, weight = 4 }, -- Lanturn
      { species = 117, dex = 117, min = 45, max = 48, weight = 3 }, -- Seadra
      { species = 381, dex = 369, min = 46, max = 48, weight = 1 }, -- Relicanth
    } },
    { id = "seabed_kelp", area = "seabed_kelp", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 373, dex = 366, min = 43, max = 46, weight = 4 }, -- Clamperl
      { species = 223, dex = 223, min = 43, max = 46, weight = 3 }, -- Remoraid
      { species = 72, dex = 72, min = 43, max = 46, weight = 2 }, -- Tentacool
      { species = 224, dex = 224, min = 45, max = 47, weight = 1 }, -- Octillery
    } },
    { id = "seabed_drift", area = "seabed_drift", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 313, dex = 320, min = 45, max = 47, weight = 4 }, -- Wailmer
      { species = 374, dex = 367, min = 45, max = 47, weight = 2 }, -- Huntail
      { species = 375, dex = 368, min = 45, max = 47, weight = 2 }, -- Gorebyss
    } },
    { id = "seabed_wreck", area = "seabed_wreck", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 330, dex = 318, min = 46, max = 49, weight = 4 }, -- Carvanha
      { species = 331, dex = 319, min = 47, max = 49, weight = 2 }, -- Sharpedo
      { species = 226, dex = 226, min = 46, max = 49, weight = 2 }, -- Mantine
    } },
    { id = "seabed_ruins", area = "seabed_ruins", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 381, dex = 369, min = 48, max = 51, weight = 3 }, -- Relicanth
      { species = 171, dex = 171, min = 48, max = 51, weight = 3 }, -- Lanturn
      { species = 230, dex = 230, min = 50, max = 51, weight = 1 }, -- Kingdra
    } },
    -- the HIDDEN LAGOON's islet (walk; reached only from the seabed)
    { id = "lagoon_land", area = "hidden_lagoon", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 326, dex = 341, min = 45, max = 48, weight = 4 }, -- Corphish
      { species = 341, dex = 363, min = 45, max = 48, weight = 3 }, -- Spheal
      { species = 79, dex = 79, min = 45, max = 48, weight = 2 }, -- Slowpoke
    } },
    -- R4 The Mine Road (Lv 24-30): foothills, the meadow, the Agate forest, Agate Brook, Mirror Mere
    { id = "r4_hills", area = "r4_foothills", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 77, dex = 77, min = 26, max = 29, weight = 4 }, -- Ponyta
      { species = 231, dex = 231, min = 26, max = 29, weight = 3 }, -- Phanpy
      { species = 66, dex = 66, min = 26, max = 29, weight = 2 }, -- Machop
    } },
    { id = "r4_forest", area = "r4_forest", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 43, dex = 43, min = 27, max = 30, weight = 4 }, -- Oddish
      { species = 204, dex = 204, min = 27, max = 30, weight = 3 }, -- Pineco
      { species = 306, dex = 285, min = 27, max = 30, weight = 2 }, -- Shroomish
      { species = 165, dex = 165, min = 27, max = 30, weight = 2 }, -- Ledyba
    } },
    { id = "r4_forest_night", area = "r4_forest", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 163, dex = 163, min = 27, max = 30, weight = 4 }, -- Hoothoot
      { species = 167, dex = 167, min = 27, max = 30, weight = 3 }, -- Spinarak
      { species = 43, dex = 43, min = 27, max = 30, weight = 2 }, -- Oddish
    } },
    { id = "r4_brook", area = "r4_brook", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 79, dex = 79, min = 27, max = 30, weight = 4 }, -- Slowpoke
      { species = 323, dex = 339, min = 27, max = 30, weight = 3 }, -- Barboach
    } },
    { id = "r4_mere", area = "r4_mere", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 98, dex = 98, min = 27, max = 30, weight = 3 }, -- Krabby
      { species = 326, dex = 341, min = 27, max = 30, weight = 3 }, -- Corphish
      { species = 324, dex = 340, min = 29, max = 30, weight = 1 }, -- Whiscash
    } },
    -- R5 The Valley Road (Lv 28-35): the forest, the foothills, the volcanic ground
    { id = "r5_forest", area = "r5_forest", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 298, dex = 273, min = 29, max = 32, weight = 4 }, -- Seedot
      { species = 46, dex = 46, min = 29, max = 32, weight = 3 }, -- Paras
      { species = 69, dex = 69, min = 29, max = 32, weight = 2 }, -- Bellsprout
      { species = 301, dex = 290, min = 29, max = 32, weight = 2 }, -- Nincada
    } },
    { id = "r5_forest_night", area = "r5_forest", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 48, dex = 48, min = 29, max = 32, weight = 4 }, -- Venonat
      { species = 163, dex = 163, min = 29, max = 32, weight = 3 }, -- Hoothoot
      { species = 47, dex = 47, min = 31, max = 32, weight = 1 }, -- Parasect
    } },
    { id = "r5_foothill", area = "r5_foothills", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 74, dex = 74, min = 30, max = 33, weight = 4 }, -- Geodude
      { species = 382, dex = 304, min = 30, max = 33, weight = 3 }, -- Aron
      { species = 66, dex = 66, min = 30, max = 33, weight = 2 }, -- Machop
      { species = 227, dex = 227, min = 32, max = 33, weight = 1 }, -- Skarmory
    } },
    { id = "r5_foothill_night", area = "r5_foothills", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 228, dex = 228, min = 30, max = 33, weight = 4 }, -- Houndour
      { species = 74, dex = 74, min = 30, max = 33, weight = 3 }, -- Geodude
      { species = 383, dex = 305, min = 32, max = 33, weight = 1 }, -- Lairon
    } },
    { id = "r5_volcanic", area = "r5_volcanic", method = "walk", time = "day", stage = "D2_out_bf", mons = {
      { species = 339, dex = 322, min = 32, max = 35, weight = 4 }, -- Numel
      { species = 218, dex = 218, min = 32, max = 35, weight = 3 }, -- Slugma
      { species = 321, dex = 324, min = 33, max = 35, weight = 2 }, -- Torkoal
    } },
    { id = "r5_volcanic_rock", area = "r5_volcanic", method = "walk", time = "any", stage = "D2_out_bf", mons = {
      { species = 75, dex = 75, min = 33, max = 35, weight = 4 }, -- Graveler
      { species = 219, dex = 219, min = 34, max = 35, weight = 2 }, -- Magcargo
      { species = 126, dex = 126, min = 34, max = 35, weight = 1 }, -- Magmar
    } },
    { id = "r5_volcanic_night", area = "r5_volcanic", method = "walk", time = "night", stage = "D2_out_bf", mons = {
      { species = 228, dex = 228, min = 32, max = 35, weight = 4 }, -- Houndour
      { species = 37, dex = 37, min = 32, max = 35, weight = 3 }, -- Vulpix
      { species = 218, dex = 218, min = 32, max = 35, weight = 2 }, -- Slugma
    } },
  },
}
