-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26): the wild POKeMON of R15 THE CRASH ROAD and THE AERIE WRECK's ruins
-- field (the crash site of the floating lab from the opening cinematic, deep in the desert west of R1). The pre-credits band
-- (Mt. Battle's story -> the Collector -> the labyrinth: Lv 32-40). Species by the disc's species index (Gen 1-2 = national
-- number; `dex` = national number); tables, weights and levels are original design data. Signature of the crash site:
-- MAGNEMITE / MAGNETON / VOLTORB drawn to the wreck's live cells, PORYGON (a lab program loose in the wreckage, rare).
return {
  kind = "encounters",
  ns = "dex_cpwreck", -- (a dex_ namespace: road biome refs must route to dex_ tables - tests/colosseum_dex1)
  tables = {
    -- R15 THE CRASH ROAD (sand and the fused-glass scar the crash left)
    { id = "r15_sand", area = "r15", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 27, dex = 27, min = 32, max = 35, weight = 30 },   -- Sandshrew
      { species = 28, dex = 28, min = 34, max = 36, weight = 18 },   -- Sandslash
      { species = 51, dex = 51, min = 33, max = 36, weight = 22 },   -- Dugtrio
      { species = 207, dex = 207, min = 33, max = 36, weight = 20 }, -- Gligar
      { species = 81, dex = 81, min = 32, max = 35, weight = 10 },   -- Magnemite (nearer the crash)
    } },
    { id = "r15_night", area = "r15", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 42, dex = 42, min = 33, max = 36, weight = 36 },   -- Golbat
      { species = 207, dex = 207, min = 33, max = 36, weight = 24 }, -- Gligar
      { species = 100, dex = 100, min = 32, max = 35, weight = 24 }, -- Voltorb
      { species = 81, dex = 81, min = 32, max = 35, weight = 16 },   -- Magnemite
    } },
    -- THE AERIE WRECK: the ruins field round the hull
    { id = "ruins_floor", area = "aerie_wreck", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 81, dex = 81, min = 35, max = 38, weight = 34 },   -- Magnemite
      { species = 100, dex = 100, min = 35, max = 38, weight = 26 }, -- Voltorb
      { species = 82, dex = 82, min = 37, max = 39, weight = 18 },   -- Magneton
      { species = 227, dex = 227, min = 36, max = 39, weight = 14 }, -- Skarmory (nests in the torn ring)
      { species = 137, dex = 137, min = 38, max = 40, weight = 8 },  -- Porygon (rare)
    } },
  },
}
