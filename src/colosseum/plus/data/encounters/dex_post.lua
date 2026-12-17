-- COLOSSEUM+ DEX round 1: the wild POKeMON of the post-game areas (E4-E14, the eras; COLOSSEUM_PLUS.md 10.5).
-- Species by the disc's species index (by reference), `dex` = national number; original design data.
return {
  kind = "encounters",
  ns = "dex_post",
  tables = {
    -- Sunscar Caldera (Groudon) (E4, Lv 56-62, planned): vent fields, a lava rim
    { id = "caldera_vents", area = "caldera", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 126, dex = 126, min = 56, max = 59, weight = 2 }, -- Magmar
      { species = 219, dex = 219, min = 58, max = 61, weight = 2 }, -- Magcargo
      { species = 340, dex = 323, min = 58, max = 61, weight = 2 }, -- Camerupt
      { species = 321, dex = 324, min = 56, max = 59, weight = 2 }, -- Torkoal
      { species = 76, dex = 76, min = 60, max = 63, weight = 2 }, -- Golem
      { species = 4, dex = 4, min = 57, max = 60, weight = 1 }, -- Charmander
    } },
    { id = "caldera_smash", area = "caldera", method = "smash", time = "any", stage = "M2_out_bf", mons = {
      { species = 76, dex = 76, min = 60, max = 63, weight = 2 }, -- Golem
      { species = 219, dex = 219, min = 59, max = 62, weight = 1 }, -- Magcargo
    } },
    -- Saltwind Isles (Latias, Latios) (E5, Lv 52-58, planned): outer isles, reefs
    { id = "isles_land", area = "isles", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 103, dex = 103, min = 54, max = 57, weight = 2 }, -- Exeggutor
      { species = 80, dex = 80, min = 54, max = 57, weight = 2 }, -- Slowbro
      { species = 99, dex = 99, min = 54, max = 57, weight = 2 }, -- Kingler
      { species = 341, dex = 363, min = 52, max = 55, weight = 2 }, -- Spheal
    } },
    { id = "isles_night", area = "isles", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 86, dex = 86, min = 52, max = 55, weight = 2 }, -- Seel
      { species = 342, dex = 364, min = 54, max = 57, weight = 2 }, -- Sealeo
      { species = 120, dex = 120, min = 52, max = 55, weight = 2 }, -- Staryu
      { species = 55, dex = 55, min = 55, max = 58, weight = 1 }, -- Golduck
    } },
    { id = "isles_surf", area = "isles", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 73, dex = 73, min = 54, max = 57, weight = 3 }, -- Tentacruel
      { species = 310, dex = 279, min = 54, max = 57, weight = 2 }, -- Pelipper
      { species = 342, dex = 364, min = 54, max = 57, weight = 2 }, -- Sealeo
      { species = 226, dex = 226, min = 52, max = 55, weight = 2 }, -- Mantine
    } },
    { id = "isles_fish", area = "isles", method = "fish", time = "any", stage = "M1_out_bf", mons = {
      { species = 130, dex = 130, min = 55, max = 58, weight = 1 }, -- Gyarados
      { species = 331, dex = 319, min = 54, max = 57, weight = 2 }, -- Sharpedo
      { species = 119, dex = 119, min = 54, max = 57, weight = 2 }, -- Seaking
      { species = 224, dex = 224, min = 54, max = 57, weight = 2 }, -- Octillery
    } },
    -- Saltwind Deep (Kyogre) (E5, Lv 56-62, planned): a tide sea cave
    { id = "deep_dive", area = "deep", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 373, dex = 366, min = 56, max = 59, weight = 3 }, -- Clamperl
      { species = 170, dex = 170, min = 56, max = 59, weight = 2 }, -- Chinchou
      { species = 171, dex = 171, min = 58, max = 61, weight = 2 }, -- Lanturn
      { species = 374, dex = 367, min = 59, max = 62, weight = 1 }, -- Huntail
      { species = 375, dex = 368, min = 59, max = 62, weight = 1 }, -- Gorebyss
      { species = 381, dex = 369, min = 57, max = 60, weight = 1 }, -- Relicanth
    } },
    { id = "deep_cave", area = "deep", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 42, dex = 42, min = 58, max = 61, weight = 2 }, -- Golbat
      { species = 117, dex = 117, min = 58, max = 61, weight = 2 }, -- Seadra
      { species = 199, dex = 199, min = 59, max = 62, weight = 1 }, -- Slowking
      { species = 87, dex = 87, min = 59, max = 62, weight = 1 }, -- Dewgong
    } },
    { id = "deep_surf", area = "deep", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 117, dex = 117, min = 58, max = 61, weight = 2 }, -- Seadra
      { species = 230, dex = 230, min = 61, max = 64, weight = 1 }, -- Kingdra
      { species = 329, dex = 350, min = 59, max = 62, weight = 1 }, -- Milotic
      { species = 171, dex = 171, min = 58, max = 61, weight = 2 }, -- Lanturn
    } },
    -- Highmesa plateau (E6, Lv 58-64, planned): a grass plateau
    { id = "highmesa_grass", area = "highmesa", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 369, dex = 357, min = 58, max = 61, weight = 2 }, -- Tropius
      { species = 359, dex = 334, min = 60, max = 63, weight = 2 }, -- Altaria
      { species = 115, dex = 115, min = 59, max = 62, weight = 1 }, -- Kangaskhan
      { species = 352, dex = 326, min = 60, max = 63, weight = 2 }, -- Grumpig
      { species = 85, dex = 85, min = 60, max = 63, weight = 2 }, -- Dodrio
    } },
    { id = "highmesa_night", area = "highmesa", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 164, dex = 164, min = 60, max = 63, weight = 2 }, -- Noctowl
      { species = 178, dex = 178, min = 60, max = 63, weight = 2 }, -- Xatu
      { species = 36, dex = 36, min = 61, max = 64, weight = 1 }, -- Clefable
    } },
    -- Highmesa Spire (Rayquaza) (E6, Lv 62-66, planned): a wind tower
    { id = "spire_floors", area = "spire", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 411, dex = 358, min = 62, max = 65, weight = 3 }, -- Chimecho
      { species = 359, dex = 334, min = 64, max = 67, weight = 2 }, -- Altaria
      { species = 22, dex = 22, min = 64, max = 67, weight = 2 }, -- Fearow
      { species = 18, dex = 18, min = 66, max = 69, weight = 1 }, -- Pidgeot
    } },
    -- Ice Vault (Regice) (E7, Lv 62-66, planned): ice-slide floors
    { id = "icevault_floor", area = "icevault", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 221, dex = 221, min = 64, max = 67, weight = 2 }, -- Piloswine
      { species = 347, dex = 362, min = 64, max = 67, weight = 2 }, -- Glalie
      { species = 87, dex = 87, min = 64, max = 67, weight = 2 }, -- Dewgong
      { species = 124, dex = 124, min = 62, max = 65, weight = 2 }, -- Jynx
      { species = 215, dex = 215, min = 62, max = 65, weight = 2 }, -- Sneasel
    } },
    -- Rock Vault (Regirock) (E7, Lv 60-64, planned): boulder rooms
    { id = "rockvault_floor", area = "rockvault", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 383, dex = 305, min = 62, max = 65, weight = 2 }, -- Lairon
      { species = 320, dex = 299, min = 60, max = 63, weight = 2 }, -- Nosepass
      { species = 319, dex = 344, min = 62, max = 65, weight = 2 }, -- Claydol
      { species = 208, dex = 208, min = 63, max = 66, weight = 1 }, -- Steelix
    } },
    { id = "rockvault_smash", area = "rockvault", method = "smash", time = "any", stage = "S1_out_bf", mons = {
      { species = 75, dex = 75, min = 62, max = 65, weight = 3 }, -- Graveler
      { species = 76, dex = 76, min = 64, max = 67, weight = 1 }, -- Golem
    } },
    -- Rustgate Deep Lab (Registeel) (E7, Lv 62-66, planned): a hidden lab
    { id = "deeplab_floor", area = "deeplab", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 82, dex = 82, min = 64, max = 67, weight = 2 }, -- Magneton
      { species = 101, dex = 101, min = 64, max = 67, weight = 2 }, -- Electrode
      { species = 89, dex = 89, min = 64, max = 67, weight = 2 }, -- Muk
      { species = 110, dex = 110, min = 64, max = 67, weight = 2 }, -- Weezing
      { species = 384, dex = 306, min = 66, max = 69, weight = 1 }, -- Aggron
    } },
    -- Starfall Basin (Deoxys) (E8, Lv 60-65, planned): a meteor crater
    { id = "starfall_day", area = "starfall", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 349, dex = 338, min = 60, max = 63, weight = 3 }, -- Solrock
      { species = 319, dex = 344, min = 62, max = 65, weight = 2 }, -- Claydol
      { species = 75, dex = 75, min = 62, max = 65, weight = 2 }, -- Graveler
    } },
    { id = "starfall_night", area = "starfall", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 348, dex = 337, min = 60, max = 63, weight = 3 }, -- Lunatone
      { species = 35, dex = 35, min = 60, max = 63, weight = 2 }, -- Clefairy
      { species = 36, dex = 36, min = 63, max = 66, weight = 1 }, -- Clefable
    } },
    -- Relic Depths, upper (E9, Lv 60-65, planned): shifting rooms
    { id = "depths_up_floor", area = "depths_up", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 201, dex = 201, min = 60, max = 63, weight = 3 }, -- Unown
      { species = 64, dex = 64, min = 62, max = 65, weight = 2 }, -- Kadabra
      { species = 202, dex = 202, min = 60, max = 63, weight = 2 }, -- Wobbuffet
      { species = 378, dex = 354, min = 62, max = 65, weight = 2 }, -- Banette
      { species = 362, dex = 356, min = 62, max = 65, weight = 2 }, -- Dusclops
      { species = 47, dex = 47, min = 63, max = 66, weight = 1 }, -- Parasect
    } },
    -- Time Grove (Celebi) (E9, Lv 62-66, planned): a hidden grove
    { id = "timegrove_grove", area = "timegrove", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 393, dex = 281, min = 64, max = 67, weight = 2 }, -- Kirlia
      { species = 317, dex = 352, min = 62, max = 65, weight = 2 }, -- Kecleon
      { species = 364, dex = 287, min = 62, max = 65, weight = 2 }, -- Slakoth
      { species = 113, dex = 113, min = 63, max = 66, weight = 1 }, -- Chansey
      { species = 182, dex = 182, min = 66, max = 69, weight = 1 }, -- Bellossom
    } },
    { id = "timegrove_night", area = "timegrove", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 163, dex = 163, min = 62, max = 65, weight = 2 }, -- Hoothoot
      { species = 49, dex = 49, min = 64, max = 67, weight = 2 }, -- Venomoth
      { species = 294, dex = 269, min = 66, max = 69, weight = 1 }, -- Dustox
      { species = 292, dex = 267, min = 66, max = 69, weight = 1 }, -- Beautifly
    } },
    -- Green Age valley (past) (E10, Lv 50-58, planned): forest, meadow, a river
    { id = "greenage_forest", area = "greenage", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 10, dex = 10, min = 50, max = 53, weight = 3 }, -- Caterpie
      { species = 13, dex = 13, min = 50, max = 53, weight = 3 }, -- Weedle
      { species = 290, dex = 265, min = 50, max = 53, weight = 3 }, -- Wurmple
      { species = 306, dex = 285, min = 50, max = 53, weight = 2 }, -- Shroomish
      { species = 204, dex = 204, min = 50, max = 53, weight = 2 }, -- Pineco
      { species = 1, dex = 1, min = 51, max = 54, weight = 1 }, -- Bulbasaur
      { species = 123, dex = 123, min = 51, max = 54, weight = 1 }, -- Scyther
    } },
    { id = "greenage_meadow", area = "greenage", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 69, dex = 69, min = 50, max = 53, weight = 3 }, -- Bellsprout
      { species = 165, dex = 165, min = 50, max = 53, weight = 3 }, -- Ledyba
      { species = 44, dex = 44, min = 52, max = 55, weight = 2 }, -- Gloom
      { species = 299, dex = 274, min = 52, max = 55, weight = 2 }, -- Nuzleaf
      { species = 114, dex = 114, min = 50, max = 53, weight = 2 }, -- Tangela
      { species = 108, dex = 108, min = 51, max = 54, weight = 1 }, -- Lickitung
    } },
    { id = "greenage_night", area = "greenage", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 48, dex = 48, min = 50, max = 53, weight = 3 }, -- Venonat
      { species = 301, dex = 290, min = 50, max = 53, weight = 2 }, -- Nincada
      { species = 167, dex = 167, min = 50, max = 53, weight = 2 }, -- Spinarak
      { species = 14, dex = 14, min = 53, max = 56, weight = 1 }, -- Kakuna
      { species = 11, dex = 11, min = 53, max = 56, weight = 1 }, -- Metapod
    } },
    { id = "greenage_pond", area = "greenage", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 295, dex = 270, min = 50, max = 53, weight = 3 }, -- Lotad
      { species = 312, dex = 284, min = 52, max = 55, weight = 2 }, -- Masquerain
      { species = 60, dex = 60, min = 50, max = 53, weight = 2 }, -- Poliwag
    } },
    { id = "greenage_river", area = "greenage", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 61, dex = 61, min = 52, max = 55, weight = 2 }, -- Poliwhirl
      { species = 184, dex = 184, min = 53, max = 56, weight = 1 }, -- Azumarill
      { species = 118, dex = 118, min = 50, max = 53, weight = 2 }, -- Goldeen
      { species = 54, dex = 54, min = 50, max = 53, weight = 2 }, -- Psyduck
    } },
    -- Founding-era ranch (past) (E10, Lv 50-58, planned): a frontier ranch
    { id = "founding_ranch", area = "founding", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 16, dex = 16, min = 50, max = 53, weight = 3 }, -- Pidgey
      { species = 128, dex = 128, min = 50, max = 53, weight = 2 }, -- Tauros
      { species = 179, dex = 179, min = 50, max = 53, weight = 2 }, -- Mareep
      { species = 77, dex = 77, min = 50, max = 53, weight = 2 }, -- Ponyta
      { species = 315, dex = 300, min = 50, max = 53, weight = 2 }, -- Skitty
      { species = 78, dex = 78, min = 53, max = 56, weight = 1 }, -- Rapidash
      { species = 133, dex = 133, min = 51, max = 54, weight = 1 }, -- Eevee
    } },
    { id = "founding_night", area = "founding", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 19, dex = 19, min = 50, max = 53, weight = 2 }, -- Rattata
      { species = 52, dex = 52, min = 50, max = 53, weight = 2 }, -- Meowth
      { species = 163, dex = 163, min = 50, max = 53, weight = 2 }, -- Hoothoot
    } },
    -- Relic Depths, lower (E11, Lv 66-70, planned): the deepest halls
    { id = "depths_low_floor", area = "depths_low", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 94, dex = 94, min = 70, max = 73, weight = 2 }, -- Gengar
      { species = 362, dex = 356, min = 68, max = 71, weight = 2 }, -- Dusclops
      { species = 378, dex = 354, min = 68, max = 71, weight = 2 }, -- Banette
      { species = 97, dex = 97, min = 68, max = 71, weight = 2 }, -- Hypno
      { species = 202, dex = 202, min = 67, max = 70, weight = 1 }, -- Wobbuffet
    } },
    -- Mt. Battle Summit (Ho-Oh) (E12, Lv 66-72, planned): the summit ridge
    { id = "summit_ridge", area = "summit", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 68, dex = 68, min = 70, max = 73, weight = 2 }, -- Machamp
      { species = 336, dex = 297, min = 68, max = 71, weight = 2 }, -- Hariyama
      { species = 357, dex = 308, min = 68, max = 71, weight = 2 }, -- Medicham
      { species = 57, dex = 57, min = 68, max = 71, weight = 2 }, -- Primeape
    } },
    -- Glass Labyrinth (Mewtwo) (E14, Lv 70-75, planned): mirror rooms
    { id = "glasslab_floor", area = "glasslab", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 132, dex = 132, min = 70, max = 73, weight = 2 }, -- Ditto
      { species = 122, dex = 122, min = 70, max = 73, weight = 2 }, -- Mr.Mime
      { species = 97, dex = 97, min = 72, max = 75, weight = 2 }, -- Hypno
      { species = 65, dex = 65, min = 75, max = 78, weight = 1 }, -- Alakazam
    } },
  },
}
