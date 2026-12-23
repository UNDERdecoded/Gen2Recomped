-- COLOSSEUM+ KYOGRE round 15: the Saltwind Isles' new waters (rooms/saltwind_isles.lua `kyogre15`; isles_sea's `wildAt`,
-- plus/hm/HmSurf.wildAt): SMUGGLER'S COVE's lagoon, BARNACLE BAR's reef, GULL STACK's water. Species by the disc's species
-- index (by reference; Hoenn = the GBA internal order), `dex` = national number. Original design data (post-E5, Lv 52-58).
return {
  kind = "encounters",
  ns = "isles15",
  tables = {
    { id = "cove_surf", area = "isles15", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 222, dex = 222, min = 52, max = 55, weight = 3 }, -- Corsola
      { species = 120, dex = 120, min = 52, max = 55, weight = 2 }, -- Staryu
      { species = 121, dex = 121, min = 55, max = 57, weight = 1 }, -- Starmie
    } },
    { id = "reef_surf", area = "isles15", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 170, dex = 170, min = 52, max = 55, weight = 3 }, -- Chinchou
      { species = 116, dex = 116, min = 52, max = 55, weight = 2 }, -- Horsea
      { species = 223, dex = 223, min = 53, max = 56, weight = 2 }, -- Remoraid
    } },
    { id = "stack_surf", area = "isles15", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 309, dex = 278, min = 52, max = 55, weight = 3 }, -- Wingull
      { species = 310, dex = 279, min = 55, max = 58, weight = 2 }, -- Pelipper
      { species = 131, dex = 131, min = 56, max = 58, weight = 1 }, -- Lapras
    } },
  },
}
