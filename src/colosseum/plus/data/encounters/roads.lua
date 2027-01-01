-- COLOSSEUM+ OPEN ROAD, ROAD round 1: wild POKeMON of the new road segments (R4 The Mine Road, R5 The
-- Valley Road, R6 The Lab Track, R8 The Tower Road, R9 The Canyon Road, RU The Under Spur) - off the bike
-- only (decision OR3), their oasis pools and river SURF sections (hm/HmSurf, off the bike). Species by the
-- disc's species numbers (Gen 1-2 range only: the same numbers in the disc's tables), by reference; the
-- tables and levels are original design data (levels follow the story's party where each road opens).
return {
  kind = "encounters",
  ns = "roads",
  tables = {
    -- R4 Pyrite -> Agate: canyon and mesas, then scrub; the Old Well oasis
    { id = "r4_dunes", stage = "M2_out_bf", mons = {
      { species = 27, min = 24, max = 27, weight = 4 },   -- Sandshrew
      { species = 104, min = 24, max = 27, weight = 3 },  -- Cubone
      { species = 77, min = 25, max = 28, weight = 2 },   -- Ponyta
    } },
    { id = "r4_flats", stage = "M2_out_bf", mons = {
      { species = 231, min = 24, max = 27, weight = 3 },  -- Phanpy
      { species = 66, min = 24, max = 27, weight = 3 },   -- Machop
      { species = 50, min = 24, max = 26, weight = 2 },   -- Diglett
    } },
    { id = "r4_rocks", stage = "M2_out_bf", mons = {
      { species = 74, min = 25, max = 28, weight = 4 },   -- Geodude
      { species = 111, min = 26, max = 29, weight = 2 },  -- Rhyhorn
      { species = 246, min = 26, max = 28, weight = 1 },  -- Larvitar
    } },
    { id = "r4_night", stage = "M2_out_bf", mons = {
      { species = 41, min = 24, max = 27, weight = 4 },   -- Zubat
      { species = 92, min = 25, max = 28, weight = 2 },   -- Gastly
      { species = 228, min = 25, max = 28, weight = 2 },  -- Houndour
    } },
    { id = "r4_oasis", stage = "M3_out_bf", mons = {
      { species = 43, min = 24, max = 27, weight = 3 },   -- Oddish
      { species = 187, min = 24, max = 27, weight = 3 },  -- Hoppip
      { species = 191, min = 24, max = 26, weight = 2 },  -- Sunkern
      { species = 54, min = 25, max = 27, weight = 2 },   -- Psyduck
    } },
    { id = "r4_well", stage = "M3_out_bf", mons = {
      { species = 60, min = 24, max = 27, weight = 4 },   -- Poliwag
      { species = 118, min = 24, max = 27, weight = 3 },  -- Goldeen
      { species = 183, min = 25, max = 28, weight = 2 },  -- Marill
    } },
    -- R5 Agate -> Mt. Battle: scrub foothills and the Tobin River
    { id = "r5_scrub", stage = "M3_out_bf", mons = {
      { species = 216, min = 28, max = 31, weight = 3 },  -- Teddiursa
      { species = 56, min = 28, max = 31, weight = 3 },   -- Mankey
      { species = 187, min = 28, max = 30, weight = 2 },  -- Hoppip
      { species = 193, min = 29, max = 31, weight = 1 },  -- Yanma
    } },
    { id = "r5_flats", stage = "M3_out_bf", mons = {
      { species = 231, min = 28, max = 31, weight = 3 },  -- Phanpy
      { species = 77, min = 28, max = 31, weight = 3 },   -- Ponyta
      { species = 203, min = 29, max = 31, weight = 1 },  -- Girafarig
    } },
    { id = "r5_rocks", stage = "M3_out_bf", mons = {
      { species = 74, min = 29, max = 32, weight = 4 },   -- Geodude
      { species = 227, min = 30, max = 32, weight = 1 },  -- Skarmory
      { species = 95, min = 30, max = 33, weight = 1 },   -- Onix
    } },
    { id = "r5_night", stage = "M3_out_bf", mons = {
      { species = 163, min = 28, max = 31, weight = 4 },  -- Hoothoot
      { species = 167, min = 28, max = 31, weight = 3 },  -- Spinarak
      { species = 200, min = 30, max = 32, weight = 1 },  -- Misdreavus
    } },
    { id = "r5_shore", stage = "M3_out_bf", mons = {
      { species = 54, min = 28, max = 31, weight = 3 },   -- Psyduck
      { species = 194, min = 28, max = 31, weight = 3 },  -- Wooper
      { species = 79, min = 29, max = 31, weight = 2 },   -- Slowpoke
    } },
    { id = "r5_river", stage = "M3_out_bf", mons = {
      { species = 118, min = 28, max = 31, weight = 4 },  -- Goldeen
      { species = 60, min = 28, max = 31, weight = 3 },   -- Poliwag
      { species = 183, min = 29, max = 32, weight = 2 },  -- Marill
      { species = 130, min = 31, max = 33, weight = 1 },  -- Gyarados
    } },
    { id = "r5_spring", stage = "M3_out_bf", mons = {
      { species = 183, min = 28, max = 31, weight = 4 },  -- Marill
      { species = 194, min = 28, max = 30, weight = 3 },  -- Wooper
      { species = 186, min = 31, max = 33, weight = 1 },  -- Politoed
    } },
    -- R6 Phenac -> the Laboratory: a salt pan behind wire fences
    { id = "r6_salt", stage = "M1_out_bf", mons = {
      { species = 27, min = 30, max = 33, weight = 3 },   -- Sandshrew
      { species = 109, min = 30, max = 33, weight = 3 },  -- Koffing
      { species = 81, min = 31, max = 33, weight = 2 },   -- Magnemite
    } },
    { id = "r6_rocks", stage = "M1_out_bf", mons = {
      { species = 74, min = 31, max = 34, weight = 3 },   -- Geodude
      { species = 207, min = 31, max = 34, weight = 2 },  -- Gligar
      { species = 100, min = 31, max = 33, weight = 2 },  -- Voltorb
    } },
    { id = "r6_night", stage = "M1_out_bf", mons = {
      { species = 92, min = 30, max = 33, weight = 3 },   -- Gastly
      { species = 198, min = 31, max = 34, weight = 2 },  -- Murkrow
      { species = 228, min = 31, max = 34, weight = 2 },  -- Houndour
    } },
    -- R8 Phenac -> Realgam Tower: the paved tower highway (fix-plus 1: Lv 28-32, the user meets it right after Phenac)
    { id = "r8_sand", stage = "M1_out_bf", mons = {
      { species = 37, min = 28, max = 31, weight = 3 },   -- Vulpix
      { species = 58, min = 28, max = 31, weight = 3 },   -- Growlithe
      { species = 28, min = 28, max = 31, weight = 2 },   -- Sandslash
    } },
    { id = "r8_water", stage = "M1_out_bf", mons = { -- road8b: the oasis, the Long Tank, the farm pond
      { species = 183, min = 28, max = 31, weight = 3 },  -- Marill
      { species = 118, min = 28, max = 31, weight = 3 },  -- Goldeen
      { species = 194, min = 28, max = 30, weight = 2 },  -- Wooper
      { species = 55, min = 30, max = 32, weight = 1 },   -- Golduck
    } },
    { id = "r8_rocks", stage = "M1_out_bf", mons = {
      { species = 75, min = 28, max = 31, weight = 3 },   -- Graveler
      { species = 207, min = 28, max = 31, weight = 2 },  -- Gligar
    } },
    { id = "r8_night", stage = "M1_out_bf", mons = {
      { species = 93, min = 28, max = 31, weight = 3 },   -- Haunter
      { species = 229, min = 28, max = 30, weight = 1 },  -- Houndoom
      { species = 42, min = 28, max = 31, weight = 3 },   -- Golbat
    } },
    -- R9 Outskirt Stand -> the Snagem hideout: the deep canyon
    { id = "r9_sand", stage = "S1_out_bf", mons = {
      { species = 28, min = 40, max = 43, weight = 3 },   -- Sandslash
      { species = 105, min = 40, max = 43, weight = 2 },  -- Marowak
      { species = 22, min = 40, max = 43, weight = 2 },   -- Fearow
    } },
    { id = "r9_rocks", stage = "S1_out_bf", mons = {
      { species = 75, min = 41, max = 44, weight = 3 },   -- Graveler
      { species = 247, min = 41, max = 43, weight = 1 },  -- Pupitar
      { species = 95, min = 42, max = 45, weight = 2 },   -- Onix
    } },
    { id = "r9_night", stage = "S1_out_bf", mons = {
      { species = 42, min = 40, max = 43, weight = 3 },   -- Golbat
      { species = 200, min = 41, max = 43, weight = 1 },  -- Misdreavus
      { species = 93, min = 40, max = 43, weight = 3 },   -- Haunter
    } },
    -- RU Pyrite -> the Under: the mine spur
    { id = "ru_sand", stage = "M2_out_bf", mons = {
      { species = 50, min = 25, max = 28, weight = 3 },   -- Diglett
      { species = 27, min = 25, max = 28, weight = 3 },   -- Sandshrew
      { species = 109, min = 26, max = 28, weight = 2 },  -- Koffing
    } },
    { id = "ru_rocks", stage = "M2_out_bf", mons = {
      { species = 74, min = 26, max = 29, weight = 4 },   -- Geodude
      { species = 81, min = 26, max = 28, weight = 2 },   -- Magnemite
    } },
  },
}
