-- COLOSSEUM+ WEATHER round 2 (COLOSSEUM_PLUS.md 15.15b): the wild tables that replace a road's own while its weather zone
-- stands (plus/weather/WeatherZones2 `wild`; RoadZones.biome wrapped by plus/weather/Weather2): HEAT - Fire and sun types,
-- RAIN - Water types (Swift Swim / Rain Dish ones), HAIL - Ice types. Species by the disc's species index (Gen 1-2 = national
-- number; `dex` = the national number), weights and levels are original design data within each road's band (10.4). Per the
-- DEX plan (10.2): no other area's SIGNATURE species is used here (checked by tests/colosseum_weather2_test.lua); species
-- seen earlier than their plan homes are marked rare. `area` = the DEX area id (proposed: the zone's id).
return {
  kind = "encounters",
  ns = "weather2",
  tables = {
    -- R3 THE SCORCH WASH (I3 band 22-28, by day)
    { id = "scorch_day", area = "scorch_wash", method = "walk", time = "day", mons = {
      { species = 77, dex = 77, min = 23, max = 26, weight = 34 },   -- Ponyta
      { species = 27, dex = 27, min = 22, max = 25, weight = 26 },   -- Sandshrew
      { species = 228, dex = 228, min = 23, max = 26, weight = 22 }, -- Houndour
      { species = 74, dex = 74, min = 22, max = 25, weight = 10 },   -- Geodude
      { species = 321, dex = 324, min = 25, max = 28, weight = 8 },  -- Torkoal (rare: early)
    } },
    -- R8 THE GLARE FLATS (I8 band 40-45, by day)
    { id = "glare_day", area = "glare_flats", method = "walk", time = "day", mons = {
      { species = 321, dex = 324, min = 40, max = 43, weight = 30 }, -- Torkoal
      { species = 228, dex = 228, min = 41, max = 44, weight = 22 }, -- Houndour
      { species = 28, dex = 28, min = 40, max = 43, weight = 18 },   -- Sandslash
      { species = 345, dex = 332, min = 41, max = 44, weight = 16 }, -- Cacturne
      { species = 77, dex = 77, min = 40, max = 43, weight = 14 },   -- Ponyta
    } },
    -- R5 THE EMBER RIM (I5 band 28-34, the lava field: day and night)
    { id = "ember_day", area = "ember_rim", method = "walk", time = "day", mons = {
      { species = 321, dex = 324, min = 30, max = 33, weight = 30 }, -- Torkoal
      { species = 77, dex = 77, min = 29, max = 32, weight = 26 },   -- Ponyta
      { species = 228, dex = 228, min = 29, max = 32, weight = 20 }, -- Houndour
      { species = 75, dex = 75, min = 31, max = 34, weight = 14 },   -- Graveler
      { species = 74, dex = 74, min = 28, max = 31, weight = 10 },   -- Geodude
    } },
    { id = "ember_night", area = "ember_rim", method = "walk", time = "night", mons = {
      { species = 228, dex = 228, min = 29, max = 32, weight = 40 }, -- Houndour
      { species = 321, dex = 324, min = 30, max = 33, weight = 30 }, -- Torkoal
      { species = 75, dex = 75, min = 31, max = 34, weight = 20 },   -- Graveler
      { species = 77, dex = 77, min = 29, max = 32, weight = 10 },   -- Ponyta
    } },
    -- R5 THE TOBIN HIGHLANDS (I5 band 28-34, while the showers fall)
    { id = "tobin_rain", area = "tobin_highlands", method = "walk", time = "any", mons = {
      { species = 296, dex = 271, min = 30, max = 33, weight = 22 }, -- Lombre
      { species = 61, dex = 61, min = 30, max = 33, weight = 22 },   -- Poliwhirl
      { species = 183, dex = 183, min = 28, max = 31, weight = 20 }, -- Marill
      { species = 194, dex = 194, min = 28, max = 31, weight = 18 }, -- Wooper
      { species = 54, dex = 54, min = 28, max = 31, weight = 18 },   -- Psyduck
    } },
    -- R4 THE RAINWOOD (I3 band 24-30, always)
    { id = "rainwood_day", area = "rainwood", method = "walk", time = "day", mons = {
      { species = 183, dex = 183, min = 25, max = 28, weight = 26 }, -- Marill
      { species = 60, dex = 60, min = 24, max = 27, weight = 24 },   -- Poliwag
      { species = 43, dex = 43, min = 24, max = 27, weight = 20 },   -- Oddish
      { species = 194, dex = 194, min = 25, max = 28, weight = 16 }, -- Wooper
      { species = 295, dex = 270, min = 25, max = 28, weight = 14 }, -- Lotad
    } },
    { id = "rainwood_night", area = "rainwood", method = "walk", time = "night", mons = {
      { species = 43, dex = 43, min = 24, max = 27, weight = 30 },   -- Oddish
      { species = 60, dex = 60, min = 24, max = 27, weight = 30 },   -- Poliwag
      { species = 194, dex = 194, min = 25, max = 28, weight = 25 }, -- Wooper
      { species = 295, dex = 270, min = 26, max = 29, weight = 15 }, -- Lotad
    } },
    -- THE NORTHREACH: THE HAILFIELD and THE GLACIER TONGUE (post-credits band, as encounters/ice.lua: 50-56)
    { id = "hailfield", area = "hailfield", method = "walk", time = "any", mons = {
      { species = 215, dex = 215, min = 51, max = 54, weight = 32 }, -- Sneasel
      { species = 124, dex = 124, min = 51, max = 54, weight = 26 }, -- Jynx
      { species = 225, dex = 225, min = 51, max = 54, weight = 22 }, -- Delibird
      { species = 87, dex = 87, min = 52, max = 55, weight = 20 },   -- Dewgong
    } },
    { id = "glacier", area = "glacier_tongue", method = "walk", time = "any", mons = {
      { species = 87, dex = 87, min = 52, max = 55, weight = 30 },   -- Dewgong
      { species = 215, dex = 215, min = 52, max = 55, weight = 26 }, -- Sneasel
      { species = 124, dex = 124, min = 52, max = 55, weight = 24 }, -- Jynx
      { species = 225, dex = 225, min = 52, max = 55, weight = 12 }, -- Delibird
      { species = 42, dex = 42, min = 52, max = 55, weight = 8 },    -- Golbat
    } },
  },
}
