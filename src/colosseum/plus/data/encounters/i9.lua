-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): the wild POKeMON of chapter I9 "THE BRIGHTVEIN" - R16 THE BRIGHTVEIN
-- CUT (a box canyon off R4, violet tailings), B1 THE OLD WORKINGS (40-year-old timbered drifts) and B2 THE GLOWING
-- GALLERIES (gold light-crystal caverns). The 1117 band, Lv 43-49. Species by the disc's index (Gen 1-2 = national number,
-- Hoenn = the GBA internal order; `dex` = national number); tables, weights and levels are original design data.
-- Signature of the galleries: the crystal-drawn psychics and ghosts (LUNATONE / CHIMECHO / SABLEYE, rare).
return {
  kind = "encounters",
  ns = "dex_i9", -- (a dex_ namespace: road biome refs must route to dex_ tables - tests/colosseum_dex1)
  tables = {
    { id = "r16_rock", area = "r16", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 75, dex = 75, min = 43, max = 46, weight = 30 },   -- Graveler
      { species = 28, dex = 28, min = 43, max = 46, weight = 22 },   -- Sandslash
      { species = 345, dex = 332, min = 44, max = 46, weight = 22 }, -- Cacturne
      { species = 105, dex = 105, min = 44, max = 46, weight = 16 }, -- Marowak
      { species = 227, dex = 227, min = 45, max = 46, weight = 10 }, -- Skarmory (rare)
    } },
    { id = "r16_night", area = "r16", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 42, dex = 42, min = 44, max = 46, weight = 40 },   -- Golbat
      { species = 345, dex = 332, min = 44, max = 46, weight = 30 }, -- Cacturne
      { species = 75, dex = 75, min = 43, max = 46, weight = 30 },   -- Graveler
    } },
    { id = "b1_drift", area = "i9_workings", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 75, dex = 75, min = 44, max = 47, weight = 28 },   -- Graveler
      { species = 42, dex = 42, min = 44, max = 47, weight = 26 },   -- Golbat
      { species = 95, dex = 95, min = 45, max = 47, weight = 18 },   -- Onix
      { species = 383, dex = 305, min = 45, max = 47, weight = 18 }, -- Lairon
      { species = 320, dex = 299, min = 45, max = 47, weight = 10 }, -- Nosepass (rare)
    } },
    { id = "b2_gallery", area = "i9_galleries", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 42, dex = 42, min = 46, max = 49, weight = 26 },   -- Golbat
      { species = 320, dex = 299, min = 46, max = 48, weight = 22 }, -- Nosepass
      { species = 383, dex = 305, min = 46, max = 49, weight = 20 }, -- Lairon
      { species = 348, dex = 337, min = 47, max = 49, weight = 12 }, -- Lunatone (rare)
      { species = 322, dex = 302, min = 47, max = 49, weight = 10 }, -- Sableye (rare)
      { species = 411, dex = 358, min = 47, max = 49, weight = 10 }, -- Chimecho (rare; the crystals' hum)
    } },
    -- cpmine3: THE FAR GALLERY (plus:i9_gallery2) - the fossil seam's floor and the FLOODED SEAM (SURF)
    { id = "b2_far", area = "i9_gallery2", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 42, dex = 42, min = 47, max = 49, weight = 30 },   -- Golbat
      { species = 383, dex = 305, min = 47, max = 49, weight = 24 }, -- Lairon
      { species = 320, dex = 299, min = 47, max = 49, weight = 20 }, -- Nosepass
      { species = 322, dex = 302, min = 47, max = 49, weight = 14 }, -- Sableye
      { species = 348, dex = 337, min = 48, max = 49, weight = 12 }, -- Lunatone (rare)
    } },
    { id = "b2_seam", area = "i9_gallery2", method = "surf", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 323, dex = 339, min = 45, max = 48, weight = 36 }, -- Barboach
      { species = 324, dex = 340, min = 47, max = 49, weight = 28 }, -- Whiscash
      { species = 195, dex = 195, min = 46, max = 49, weight = 22 }, -- Quagsire
      { species = 55, dex = 55, min = 47, max = 49, weight = 14 },   -- Golduck
    } },
    -- cpmine4: B3 THE DROWNED SEAM (plus:i9_seam) - the wet drifts, and the flooded STOPE (SURF)
    { id = "b3_seam", area = "i9_seam", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 42, dex = 42, min = 48, max = 50, weight = 28 },   -- Golbat
      { species = 75, dex = 75, min = 48, max = 50, weight = 22 },   -- Graveler
      { species = 195, dex = 195, min = 48, max = 50, weight = 20 }, -- Quagsire
      { species = 383, dex = 305, min = 48, max = 50, weight = 18 }, -- Lairon
      { species = 208, dex = 208, min = 49, max = 50, weight = 12 }, -- Steelix (rare)
    } },
    { id = "b3_surf", area = "i9_seam", method = "surf", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 324, dex = 340, min = 48, max = 50, weight = 34 }, -- Whiscash
      { species = 73, dex = 73, min = 48, max = 50, weight = 26 },   -- Tentacruel
      { species = 99, dex = 99, min = 48, max = 50, weight = 22 },   -- Kingler
      { species = 171, dex = 171, min = 49, max = 50, weight = 18 }, -- Lanturn
    } },
    -- cpmine4: B4 THE WORKS (plus:i9_press / i9_cradles) - the machine halls' strays
    { id = "b4_works", area = "i9_press", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 82, dex = 82, min = 49, max = 51, weight = 30 },   -- Magneton
      { species = 101, dex = 101, min = 49, max = 51, weight = 24 }, -- Electrode
      { species = 219, dex = 219, min = 49, max = 51, weight = 20 }, -- Magcargo
      { species = 322, dex = 302, min = 49, max = 51, weight = 16 }, -- Sableye
      { species = 349, dex = 338, min = 50, max = 51, weight = 10 }, -- Solrock (rare)
    } },
  },
}
