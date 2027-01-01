-- COLOSSEUM+ DA1 (user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests that need to be done, etc special caves
-- and rare pokemon in there"): the wild POKeMON aboard THE LONG MERCY; `kecleon` is the one-off fight at the cabin door.
-- Species by the disc's species index (`dex` = the national number); `area` = the DEX area id. Original design data.
return {
  kind = "encounters",
  ns = "da3",
  tables = {
    { id = "hold", area = "da_ship", method = "walk", time = "any", stage = "S2_building_1F_2_bf", mons = {
      { species = 377, dex = 353, min = 34, max = 37, weight = 32 }, -- Shuppet
      { species = 361, dex = 355, min = 34, max = 37, weight = 28 }, -- Duskull
      { species = 20, dex = 20, min = 35, max = 38, weight = 20 }, -- Raticate
      { species = 200, dex = 200, min = 36, max = 38, weight = 12 }, -- Misdreavus
      { species = 378, dex = 354, min = 37, max = 39, weight = 8 }, -- Banette (rare)
    } },
    { id = "kecleon", area = "da_ship", method = "static", time = "any", stage = "S2_building_1F_2_bf", mons = {
      { species = 317, dex = 352, min = 42, max = 42, weight = 100 }, -- Kecleon (one-off: the thing nobody can see)
    } },
  },
}
