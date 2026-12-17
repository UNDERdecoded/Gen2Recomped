-- COLOSSEUM+ NORTHERN ICE REGION, round 1 (COLOSSEUM_PLUS.md 15.23 / 10.5): the wild tables of THE NORTHREACH (R15 THE FROSTLINE
-- ROAD north of Agate, its frozen lakes, the RIMEGLASS CAVERN and THE DEEP RIME). Post-credits (the main quest's gate): the
-- band sits with the post-credits gyms (52-65) - Lv 48-57. Species by the disc's species index (Gen 1-2 = national number;
-- `dex` = the national number), weights and levels are original design data; `area` = the DEX area id (proposed:
-- r15_forest, r15_snow, r15_crags, r15_lake, rimeglass, deep_rime). Battle stages by reference: Agate's green for the forest,
-- Mt. Battle's pale cloud summit (D2_cloud_1) for the snow, the lakes and the crags, its valley rock for the caverns. Signatures proposed to DEX (10.2 rule 2): SPHEAL / SEALEO
-- flopping on the FROZEN LAKES (today only the isles), DELIBIRD wild in the snowfields (today only the disc's Shadow).
return {
  kind = "encounters",
  ns = "ice",
  tables = {
    -- the pine forest below the snowline (R15 z 0-5,600)
    { id = "forest", area = "r15_forest", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 204, dex = 204, min = 48, max = 51, weight = 30 },  -- Pineco
      { species = 220, dex = 220, min = 48, max = 51, weight = 24 },  -- Swinub
      { species = 346, dex = 361, min = 48, max = 51, weight = 20 },  -- Snorunt
      { species = 225, dex = 225, min = 49, max = 52, weight = 14 },  -- Delibird (signature)
      { species = 215, dex = 215, min = 50, max = 52, weight = 8 },   -- Sneasel
      { species = 227, dex = 227, min = 50, max = 52, weight = 4 },   -- Skarmory (rare)
    } },
    { id = "forest_night", area = "r15_forest", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 215, dex = 215, min = 49, max = 52, weight = 30 },  -- Sneasel
      { species = 164, dex = 164, min = 49, max = 52, weight = 26 },  -- Noctowl
      { species = 346, dex = 361, min = 48, max = 51, weight = 24 },  -- Snorunt
      { species = 200, dex = 200, min = 50, max = 52, weight = 12 },  -- Misdreavus
      { species = 225, dex = 225, min = 49, max = 52, weight = 8 },   -- Delibird
    } },
    -- the snowfields (R15 past the snowline)
    { id = "snowfield", area = "r15_snow", method = "walk", time = "day", stage = "D2_cloud_1_bf", mons = {
      { species = 220, dex = 220, min = 50, max = 53, weight = 28 },  -- Swinub
      { species = 346, dex = 361, min = 50, max = 53, weight = 24 },  -- Snorunt
      { species = 225, dex = 225, min = 50, max = 53, weight = 18 },  -- Delibird (signature)
      { species = 215, dex = 215, min = 51, max = 54, weight = 14 },  -- Sneasel
      { species = 221, dex = 221, min = 52, max = 54, weight = 10 },  -- Piloswine (rare)
      { species = 376, dex = 359, min = 52, max = 54, weight = 6 },   -- Absol (rare: it walks before the blizzards)
    } },
    { id = "snow_night", area = "r15_snow", method = "walk", time = "night", stage = "D2_cloud_1_bf", mons = {
      { species = 215, dex = 215, min = 51, max = 54, weight = 28 },  -- Sneasel
      { species = 346, dex = 361, min = 50, max = 53, weight = 24 },  -- Snorunt
      { species = 124, dex = 124, min = 51, max = 54, weight = 18 },  -- Jynx
      { species = 221, dex = 221, min = 52, max = 54, weight = 14 },  -- Piloswine
      { species = 376, dex = 359, min = 52, max = 54, weight = 10 },  -- Absol
      { species = 347, dex = 362, min = 53, max = 55, weight = 6 },   -- Glalie (rare)
    } },
    -- the icy crags (rock: steel and rock)
    { id = "crags", area = "r15_crags", method = "walk", time = "any", stage = "D2_cloud_1_bf", mons = {
      { species = 383, dex = 305, min = 50, max = 53, weight = 28 },  -- Lairon
      { species = 227, dex = 227, min = 50, max = 53, weight = 24 },  -- Skarmory
      { species = 82, dex = 82, min = 50, max = 53, weight = 20 },    -- Magneton
      { species = 75, dex = 75, min = 50, max = 53, weight = 18 },    -- Graveler
      { species = 208, dex = 208, min = 53, max = 55, weight = 10 },  -- Steelix (rare)
    } },
    -- the FROZEN LAKES (GLASSWATER, the little tarn): walking the ice
    { id = "lake", area = "r15_lake", method = "walk", time = "any", stage = "D2_cloud_1_bf", mons = {
      { species = 341, dex = 363, min = 49, max = 52, weight = 34 },  -- Spheal (signature)
      { species = 86, dex = 86, min = 49, max = 52, weight = 26 },    -- Seel
      { species = 342, dex = 364, min = 51, max = 54, weight = 18 },  -- Sealeo (signature)
      { species = 87, dex = 87, min = 52, max = 54, weight = 14 },    -- Dewgong
      { species = 131, dex = 131, min = 53, max = 55, weight = 8 },   -- Lapras (rare: under the ice holes)
    } },
    -- the RIMEGLASS CAVERN
    { id = "cave", area = "rimeglass", method = "walk", time = "any", stage = "D2_valley_1_bf", mons = {
      { species = 346, dex = 361, min = 51, max = 54, weight = 26 },  -- Snorunt
      { species = 215, dex = 215, min = 52, max = 55, weight = 22 },  -- Sneasel
      { species = 42, dex = 42, min = 52, max = 55, weight = 20 },    -- Golbat
      { species = 220, dex = 220, min = 51, max = 54, weight = 16 },  -- Swinub
      { species = 124, dex = 124, min = 52, max = 55, weight = 10 },  -- Jynx
      { species = 383, dex = 305, min = 53, max = 55, weight = 6 },   -- Lairon
    } },
    -- THE DEEP RIME
    { id = "deep", area = "deep_rime", method = "walk", time = "any", stage = "D2_valley_1_bf", mons = {
      { species = 347, dex = 362, min = 54, max = 57, weight = 24 },  -- Glalie
      { species = 221, dex = 221, min = 54, max = 57, weight = 22 },  -- Piloswine
      { species = 215, dex = 215, min = 54, max = 56, weight = 18 },  -- Sneasel
      { species = 124, dex = 124, min = 54, max = 56, weight = 14 },  -- Jynx
      { species = 342, dex = 364, min = 54, max = 57, weight = 12 },  -- Sealeo
      { species = 208, dex = 208, min = 55, max = 57, weight = 10 },  -- Steelix
    } },
  },
}
