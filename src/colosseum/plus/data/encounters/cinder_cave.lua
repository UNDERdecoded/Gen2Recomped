-- COLOSSEUM+ round 13 (COLOSSEUM_PLUS.md 16.18): the wild tables of EMBER CAVE under CINDERSTEP. Species by the disc's
-- species index (Gen 1-2: national numbers; Gen 3: the disc's index, `dex` = the national number), by reference;
-- original design data. DEX area "ember_cave" (the mouth .. the basalt steps: Mt. Battle's stretch of the story, levels
-- in step with R5's 28-33) and "inner_volcano" (reached by ROCK CLIMB, HM05: after the credits, 50-55).
return {
  kind = "encounters",
  ns = "cinder_cave",
  tables = {
    { id = "cave1", area = "ember_cave", method = "walk", time = "any", stage = "D2_magma_1_bf", mons = {
      { species = 218, dex = 218, min = 30, max = 33, weight = 4 }, -- Slugma
      { species = 74, dex = 74, min = 30, max = 33, weight = 3 },   -- Geodude
      { species = 41, dex = 41, min = 30, max = 32, weight = 2 },   -- Zubat
      { species = 339, dex = 322, min = 31, max = 33, weight = 1 }, -- Numel
    } },
    { id = "cave2", area = "ember_cave", method = "walk", time = "any", stage = "D2_magma_1_bf", mons = {
      { species = 218, dex = 218, min = 32, max = 35, weight = 3 }, -- Slugma
      { species = 75, dex = 75, min = 32, max = 35, weight = 3 },   -- Graveler
      { species = 228, dex = 228, min = 32, max = 34, weight = 2 }, -- Houndour
      { species = 42, dex = 42, min = 33, max = 35, weight = 1 },   -- Golbat
      { species = 321, dex = 324, min = 33, max = 35, weight = 1 }, -- Torkoal
    } },
    { id = "cave3", area = "ember_cave", method = "walk", time = "any", stage = "D2_magma_1_bf", mons = {
      { species = 75, dex = 75, min = 34, max = 37, weight = 3 },   -- Graveler
      { species = 228, dex = 228, min = 34, max = 36, weight = 2 }, -- Houndour
      { species = 111, dex = 111, min = 34, max = 37, weight = 2 }, -- Rhyhorn
      { species = 126, dex = 126, min = 35, max = 37, weight = 1 }, -- Magmar
      { species = 321, dex = 324, min = 35, max = 37, weight = 1 }, -- Torkoal
    } },
    { id = "core", area = "inner_volcano", method = "walk", time = "any", stage = "D2_magma_1_bf", mons = {
      { species = 219, dex = 219, min = 50, max = 54, weight = 3 }, -- Magcargo
      { species = 340, dex = 323, min = 50, max = 54, weight = 2 }, -- Camerupt
      { species = 229, dex = 229, min = 51, max = 54, weight = 2 }, -- Houndoom
      { species = 126, dex = 126, min = 51, max = 55, weight = 2 }, -- Magmar
      { species = 76, dex = 76, min = 52, max = 55, weight = 1 },   -- Golem
      { species = 78, dex = 78, min = 52, max = 55, weight = 1 },   -- Rapidash
    } },
  },
}
