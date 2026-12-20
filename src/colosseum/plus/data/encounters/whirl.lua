-- COLOSSEUM+ KYOGRE round 9: the Whirl Shoals' wild POKeMON (LQ08; the DEX plan's "whirl" area, Lv 60-66). Species by the
-- disc's species index (by reference; Hoenn = the GBA internal order), `dex` = national number. Original design data.
return {
  kind = "encounters",
  ns = "whirl",
  tables = {
    { id = "whirl_surf", area = "whirl", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 73, dex = 73, min = 60, max = 63, weight = 1 },   -- Tentacruel
      { species = 314, dex = 321, min = 61, max = 64, weight = 1 }, -- Wailord
      { species = 331, dex = 319, min = 60, max = 63, weight = 1 }, -- Sharpedo
      { species = 226, dex = 226, min = 61, max = 64, weight = 1 }, -- Mantine
    } },
    { id = "whirl_dive", area = "whirl", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 381, dex = 369, min = 62, max = 65, weight = 1 }, -- Relicanth
      { species = 171, dex = 171, min = 62, max = 65, weight = 2 }, -- Lanturn
      { species = 224, dex = 224, min = 62, max = 65, weight = 2 }, -- Octillery
      { species = 148, dex = 148, min = 63, max = 66, weight = 1 }, -- Dragonair
    } },
  },
}
