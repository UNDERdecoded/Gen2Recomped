-- COLOSSEUM+ DEX round 1: the wild POKeMON of every ROAD segment (built and planned) and the sea route
-- (COLOSSEUM_PLUS.md 10.5 / 15.4). One table per segment x method x time; every segment has species no
-- other area has. Species by the disc's species index (by reference; Hoenn = the GBA internal order), `dex` =
-- national number for readers and tests; tables, weights and levels are original design data.
return {
  kind = "encounters",
  ns = "dex_roads",
  tables = {
    -- R1 The Long Road (P2, Lv 16-22, built): dunes, hardpan, a dry wash
    { id = "r1_sand", area = "r1", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 27, dex = 27, min = 16, max = 19, weight = 4 }, -- Sandshrew
      { species = 332, dex = 328, min = 16, max = 19, weight = 3 }, -- Trapinch
      { species = 50, dex = 50, min = 16, max = 19, weight = 2 }, -- Diglett
    } },
    { id = "r1_hardpan", area = "r1", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 288, dex = 263, min = 16, max = 19, weight = 4 }, -- Zigzagoon
      { species = 304, dex = 276, min = 16, max = 19, weight = 3 }, -- Taillow
      { species = 177, dex = 177, min = 16, max = 19, weight = 2 }, -- Natu
      { species = 231, dex = 231, min = 17, max = 20, weight = 1 }, -- Phanpy
    } },
    { id = "r1_rock", area = "r1", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 74, dex = 74, min = 16, max = 19, weight = 5 }, -- Geodude
      { species = 104, dex = 104, min = 16, max = 19, weight = 2 }, -- Cubone
      { species = 95, dex = 95, min = 17, max = 20, weight = 1 }, -- Onix
    } },
    { id = "r1_night", area = "r1", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 41, dex = 41, min = 16, max = 19, weight = 4 }, -- Zubat
      { species = 286, dex = 261, min = 16, max = 19, weight = 3 }, -- Poochyena
      { species = 27, dex = 27, min = 16, max = 19, weight = 2 }, -- Sandshrew
    } },
    { id = "r1_spring", area = "r1", method = "surf", time = "any", stage = "S1_out_bf", mons = {
      { species = 183, dex = 183, min = 16, max = 19, weight = 4 }, -- Marill
      { species = 194, dex = 194, min = 16, max = 19, weight = 3 }, -- Wooper
      { species = 54, dex = 54, min = 16, max = 19, weight = 2 }, -- Psyduck
    } },
    -- R2 The Wash Road (I1, Lv 20-26, built): a wash curve, a dry wash, palms
    { id = "r2_sand", area = "r2", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 37, dex = 37, min = 20, max = 23, weight = 3 }, -- Vulpix
      { species = 344, dex = 331, min = 20, max = 23, weight = 3 }, -- Cacnea
      { species = 27, dex = 27, min = 20, max = 23, weight = 2 }, -- Sandshrew
    } },
    { id = "r2_hardpan", area = "r2", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 58, dex = 58, min = 20, max = 23, weight = 3 }, -- Growlithe
      { species = 84, dex = 84, min = 20, max = 23, weight = 2 }, -- Doduo
      { species = 289, dex = 264, min = 22, max = 25, weight = 2 }, -- Linoone
      { species = 50, dex = 50, min = 20, max = 23, weight = 2 }, -- Diglett
    } },
    { id = "r2_rock", area = "r2", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 74, dex = 74, min = 20, max = 23, weight = 4 }, -- Geodude
      { species = 318, dex = 343, min = 20, max = 23, weight = 2 }, -- Baltoy
      { species = 207, dex = 207, min = 20, max = 23, weight = 2 }, -- Gligar
    } },
    { id = "r2_night", area = "r2", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 228, dex = 228, min = 20, max = 23, weight = 3 }, -- Houndour
      { species = 198, dex = 198, min = 20, max = 23, weight = 3 }, -- Murkrow
      { species = 41, dex = 41, min = 20, max = 23, weight = 2 }, -- Zubat
    } },
    { id = "r2_pool", area = "r2", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 194, dex = 194, min = 20, max = 23, weight = 3 }, -- Wooper
      { species = 54, dex = 54, min = 20, max = 23, weight = 3 }, -- Psyduck
      { species = 323, dex = 339, min = 20, max = 23, weight = 2 }, -- Barboach
    } },
    -- R3 The Dust Road (I3, Lv 22-28, planned): canyon, mesa, the train wreck
    { id = "r3_sand", area = "r3", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 308, dex = 327, min = 22, max = 25, weight = 3 }, -- Spinda
      { species = 23, dex = 23, min = 22, max = 25, weight = 3 }, -- Ekans
      { species = 27, dex = 27, min = 22, max = 25, weight = 2 }, -- Sandshrew
    } },
    { id = "r3_hardpan", area = "r3", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 21, dex = 21, min = 22, max = 25, weight = 4 }, -- Spearow
      { species = 161, dex = 161, min = 22, max = 25, weight = 3 }, -- Sentret
      { species = 84, dex = 84, min = 23, max = 26, weight = 1 }, -- Doduo
    } },
    { id = "r3_rock", area = "r3", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 351, dex = 325, min = 22, max = 25, weight = 3 }, -- Spoink
      { species = 318, dex = 343, min = 22, max = 25, weight = 3 }, -- Baltoy
      { species = 74, dex = 74, min = 22, max = 25, weight = 2 }, -- Geodude
    } },
    { id = "r3_night", area = "r3", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 92, dex = 92, min = 22, max = 25, weight = 3 }, -- Gastly
      { species = 163, dex = 163, min = 22, max = 25, weight = 3 }, -- Hoothoot
      { species = 41, dex = 41, min = 22, max = 25, weight = 2 }, -- Zubat
    } },
    -- RU The Under Spur (I7, Lv 26-30, built): a mine cutting
    { id = "ru_sand", area = "ru", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 50, dex = 50, min = 26, max = 29, weight = 3 }, -- Diglett
      { species = 109, dex = 109, min = 26, max = 29, weight = 3 }, -- Koffing
      { species = 52, dex = 52, min = 26, max = 29, weight = 2 }, -- Meowth
    } },
    { id = "ru_rock", area = "ru", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 74, dex = 74, min = 26, max = 29, weight = 3 }, -- Geodude
      { species = 370, dex = 293, min = 26, max = 29, weight = 2 }, -- Whismur
      { species = 81, dex = 81, min = 26, max = 29, weight = 2 }, -- Magnemite
    } },
    { id = "ru_night", area = "ru", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 20, dex = 20, min = 28, max = 31, weight = 3 }, -- Raticate
      { species = 92, dex = 92, min = 26, max = 29, weight = 2 }, -- Gastly
      { species = 41, dex = 41, min = 26, max = 29, weight = 2 }, -- Zubat
    } },
    -- R4 The Mine Road (I3, Lv 24-30, built): a canyon, mesas, a dry wash
    { id = "r4_sand", area = "r4", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 104, dex = 104, min = 24, max = 27, weight = 3 }, -- Cubone
      { species = 77, dex = 77, min = 24, max = 27, weight = 3 }, -- Ponyta
      { species = 27, dex = 27, min = 24, max = 27, weight = 2 }, -- Sandshrew
    } },
    { id = "r4_hardpan", area = "r4", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 66, dex = 66, min = 24, max = 27, weight = 3 }, -- Machop
      { species = 301, dex = 290, min = 24, max = 27, weight = 2 }, -- Nincada
      { species = 231, dex = 231, min = 24, max = 27, weight = 2 }, -- Phanpy
    } },
    { id = "r4_rock", area = "r4", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 74, dex = 74, min = 24, max = 27, weight = 3 }, -- Geodude
      { species = 111, dex = 111, min = 24, max = 27, weight = 3 }, -- Rhyhorn
      { species = 246, dex = 246, min = 25, max = 28, weight = 1 }, -- Larvitar
    } },
    { id = "r4_night", area = "r4", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 92, dex = 92, min = 24, max = 27, weight = 3 }, -- Gastly
      { species = 228, dex = 228, min = 24, max = 27, weight = 2 }, -- Houndour
      { species = 198, dex = 198, min = 24, max = 27, weight = 2 }, -- Murkrow
    } },
    { id = "r4_green", area = "r4", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 43, dex = 43, min = 24, max = 27, weight = 3 }, -- Oddish
      { species = 298, dex = 273, min = 24, max = 27, weight = 3 }, -- Seedot
      { species = 191, dex = 191, min = 24, max = 27, weight = 2 }, -- Sunkern
      { species = 187, dex = 187, min = 24, max = 27, weight = 2 }, -- Hoppip
    } },
    { id = "r4_green_night", area = "r4", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 167, dex = 167, min = 24, max = 27, weight = 3 }, -- Spinarak
      { species = 43, dex = 43, min = 24, max = 27, weight = 2 }, -- Oddish
      { species = 163, dex = 163, min = 24, max = 27, weight = 2 }, -- Hoothoot
    } },
    { id = "r4_well", area = "r4", method = "surf", time = "any", stage = "M2_out_bf", mons = {
      { species = 60, dex = 60, min = 24, max = 27, weight = 3 }, -- Poliwag
      { species = 118, dex = 118, min = 24, max = 27, weight = 3 }, -- Goldeen
      { species = 183, dex = 183, min = 24, max = 27, weight = 2 }, -- Marill
    } },
    { id = "r4_fish", area = "r4", method = "fish", time = "any", stage = "M2_out_bf", mons = {
      { species = 129, dex = 129, min = 24, max = 27, weight = 5 }, -- Magikarp
      { species = 60, dex = 60, min = 24, max = 27, weight = 3 }, -- Poliwag
      { species = 118, dex = 118, min = 24, max = 27, weight = 2 }, -- Goldeen
    } },
    -- R5 The Valley Road (I5, Lv 28-34, built): green scrub, foothills, the Tobin River
    { id = "r5_sand", area = "r5", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 216, dex = 216, min = 28, max = 31, weight = 3 }, -- Teddiursa
      { species = 56, dex = 56, min = 28, max = 31, weight = 3 }, -- Mankey
      { species = 39, dex = 39, min = 28, max = 31, weight = 2 }, -- Jigglypuff
      { species = 193, dex = 193, min = 29, max = 32, weight = 1 }, -- Yanma
    } },
    { id = "r5_hardpan", area = "r5", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 29, dex = 29, min = 28, max = 31, weight = 3 }, -- Nidoran F
      { species = 32, dex = 32, min = 28, max = 31, weight = 3 }, -- Nidoran M
      { species = 231, dex = 231, min = 28, max = 31, weight = 2 }, -- Phanpy
      { species = 203, dex = 203, min = 29, max = 32, weight = 1 }, -- Girafarig
    } },
    { id = "r5_rock", area = "r5", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 74, dex = 74, min = 28, max = 31, weight = 3 }, -- Geodude
      { species = 75, dex = 75, min = 30, max = 33, weight = 2 }, -- Graveler
      { species = 227, dex = 227, min = 29, max = 32, weight = 1 }, -- Skarmory
    } },
    { id = "r5_night", area = "r5", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 163, dex = 163, min = 28, max = 31, weight = 3 }, -- Hoothoot
      { species = 167, dex = 167, min = 28, max = 31, weight = 3 }, -- Spinarak
      { species = 43, dex = 43, min = 28, max = 31, weight = 2 }, -- Oddish
      { species = 200, dex = 200, min = 29, max = 32, weight = 1 }, -- Misdreavus
    } },
    { id = "r5_shore", area = "r5", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 54, dex = 54, min = 28, max = 31, weight = 3 }, -- Psyduck
      { species = 194, dex = 194, min = 28, max = 31, weight = 3 }, -- Wooper
      { species = 79, dex = 79, min = 28, max = 31, weight = 2 }, -- Slowpoke
      { species = 296, dex = 271, min = 31, max = 34, weight = 1 }, -- Lombre
    } },
    { id = "r5_river", area = "r5", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 118, dex = 118, min = 28, max = 31, weight = 3 }, -- Goldeen
      { species = 61, dex = 61, min = 30, max = 33, weight = 2 }, -- Poliwhirl
      { species = 183, dex = 183, min = 28, max = 31, weight = 2 }, -- Marill
      { species = 296, dex = 271, min = 30, max = 33, weight = 2 }, -- Lombre
    } },
    { id = "r5_fish", area = "r5", method = "fish", time = "any", stage = "M3_out_bf", mons = {
      { species = 129, dex = 129, min = 28, max = 31, weight = 5 }, -- Magikarp
      { species = 323, dex = 339, min = 28, max = 31, weight = 3 }, -- Barboach
      { species = 119, dex = 119, min = 31, max = 34, weight = 1 }, -- Seaking
      { species = 328, dex = 349, min = 29, max = 32, weight = 1 }, -- Feebas
    } },
    { id = "r5_spring", area = "r5", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 363, dex = 315, min = 28, max = 31, weight = 3 }, -- Roselia
      { species = 183, dex = 183, min = 28, max = 31, weight = 3 }, -- Marill
      { species = 186, dex = 186, min = 33, max = 36, weight = 1 }, -- Politoed
    } },
    -- R6 The Lab Track (I6, Lv 30-35, built): a salt pan, wire fences
    { id = "r6_sand", area = "r6", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 337, dex = 309, min = 30, max = 33, weight = 3 }, -- Electrike
      { species = 23, dex = 23, min = 30, max = 33, weight = 2 }, -- Ekans
      { species = 81, dex = 81, min = 30, max = 33, weight = 2 }, -- Magnemite
    } },
    { id = "r6_rock", area = "r6", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 100, dex = 100, min = 30, max = 33, weight = 3 }, -- Voltorb
      { species = 207, dex = 207, min = 30, max = 33, weight = 2 }, -- Gligar
      { species = 74, dex = 74, min = 30, max = 33, weight = 2 }, -- Geodude
    } },
    { id = "r6_night", area = "r6", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 96, dex = 96, min = 30, max = 33, weight = 2 }, -- Drowzee
      { species = 198, dex = 198, min = 30, max = 33, weight = 2 }, -- Murkrow
      { species = 228, dex = 228, min = 30, max = 33, weight = 2 }, -- Houndour
    } },
    -- R7 The Rail Line (I7, Lv 36-42, planned): rail embankment, trestle, tunnel
    { id = "r7_hardpan", area = "r7", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 20, dex = 20, min = 38, max = 41, weight = 3 }, -- Raticate
      { species = 289, dex = 264, min = 38, max = 41, weight = 2 }, -- Linoone
      { species = 338, dex = 310, min = 39, max = 42, weight = 1 }, -- Manectric
    } },
    { id = "r7_rock", area = "r7", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 75, dex = 75, min = 38, max = 41, weight = 3 }, -- Graveler
      { species = 371, dex = 294, min = 38, max = 41, weight = 2 }, -- Loudred
      { species = 95, dex = 95, min = 36, max = 39, weight = 2 }, -- Onix
    } },
    { id = "r7_night", area = "r7", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 42, dex = 42, min = 38, max = 41, weight = 3 }, -- Golbat
      { species = 93, dex = 93, min = 38, max = 41, weight = 2 }, -- Haunter
      { species = 287, dex = 262, min = 38, max = 41, weight = 2 }, -- Mightyena
    } },
    -- R8 The Tower Road (I8; fix-plus 1: Lv 28-32 - the user plays it right after Phenac, built): a paved desert highway
    { id = "r8_sand", area = "r8", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 28, dex = 28, min = 29, max = 32, weight = 3 }, -- Sandslash
      { species = 209, dex = 209, min = 28, max = 31, weight = 3 }, -- Snubbull
      { species = 24, dex = 24, min = 29, max = 32, weight = 2 }, -- Arbok
    } },
    { id = "r8_rock", area = "r8", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 75, dex = 75, min = 29, max = 32, weight = 3 }, -- Graveler
      { species = 207, dex = 207, min = 28, max = 31, weight = 2 }, -- Gligar
      { species = 383, dex = 305, min = 29, max = 32, weight = 1 }, -- Lairon
    } },
    { id = "r8_night", area = "r8", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 53, dex = 53, min = 29, max = 32, weight = 2 }, -- Persian
      { species = 93, dex = 93, min = 29, max = 32, weight = 2 }, -- Haunter
      { species = 42, dex = 42, min = 29, max = 32, weight = 2 }, -- Golbat
    } },
    -- R9 The Canyon Road (I8, Lv 40-45, built): a deep canyon
    { id = "r9_sand", area = "r9", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 22, dex = 22, min = 42, max = 45, weight = 3 }, -- Fearow
      { species = 105, dex = 105, min = 42, max = 45, weight = 2 }, -- Marowak
      { species = 28, dex = 28, min = 42, max = 45, weight = 2 }, -- Sandslash
    } },
    { id = "r9_rock", area = "r9", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 75, dex = 75, min = 42, max = 45, weight = 3 }, -- Graveler
      { species = 95, dex = 95, min = 40, max = 43, weight = 2 }, -- Onix
      { species = 247, dex = 247, min = 43, max = 46, weight = 1 }, -- Pupitar
    } },
    { id = "r9_night", area = "r9", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 287, dex = 262, min = 42, max = 45, weight = 3 }, -- Mightyena
      { species = 42, dex = 42, min = 42, max = 45, weight = 2 }, -- Golbat
      { species = 200, dex = 200, min = 41, max = 44, weight = 1 }, -- Misdreavus
    } },
    -- Saltwind Sea Route (I8, Lv 42-50, planned): open sea, a reef
    { id = "sea1_surf", area = "sea1", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 72, dex = 72, min = 42, max = 45, weight = 3 }, -- Tentacool
      { species = 310, dex = 279, min = 44, max = 47, weight = 2 }, -- Pelipper
      { species = 330, dex = 318, min = 42, max = 45, weight = 2 }, -- Carvanha
      { species = 313, dex = 320, min = 42, max = 45, weight = 2 }, -- Wailmer
      { species = 226, dex = 226, min = 43, max = 46, weight = 1 }, -- Mantine
    } },
    { id = "sea1_fish", area = "sea1", method = "fish", time = "any", stage = "M1_out_bf", mons = {
      { species = 129, dex = 129, min = 42, max = 45, weight = 4 }, -- Magikarp
      { species = 211, dex = 211, min = 42, max = 45, weight = 2 }, -- Qwilfish
      { species = 90, dex = 90, min = 42, max = 45, weight = 2 }, -- Shellder
      { species = 325, dex = 370, min = 42, max = 45, weight = 2 }, -- Luvdisc
      { species = 223, dex = 223, min = 42, max = 45, weight = 2 }, -- Remoraid
    } },
    { id = "sea1_dive", area = "sea1", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 170, dex = 170, min = 42, max = 45, weight = 3 }, -- Chinchou
      { species = 222, dex = 222, min = 42, max = 45, weight = 2 }, -- Corsola
      { species = 325, dex = 370, min = 42, max = 45, weight = 2 }, -- Luvdisc
    } },
    { id = "sea1_swarm", area = "sea1", method = "swarm", time = "any", stage = "M1_out_bf", mons = {
      { species = 131, dex = 131, min = 43, max = 46, weight = 1 }, -- Lapras
    } },
    -- R10 The Caldera Road (E4, Lv 52-58, planned): lava rock, vents
    { id = "r10_sand", area = "r10", method = "walk", time = "day", stage = "M2_out_bf", mons = {
      { species = 339, dex = 322, min = 52, max = 55, weight = 3 }, -- Numel
      { species = 232, dex = 232, min = 54, max = 57, weight = 2 }, -- Donphan
      { species = 321, dex = 324, min = 52, max = 55, weight = 2 }, -- Torkoal
    } },
    { id = "r10_rock", area = "r10", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 75, dex = 75, min = 54, max = 57, weight = 3 }, -- Graveler
      { species = 112, dex = 112, min = 54, max = 57, weight = 2 }, -- Rhydon
      { species = 218, dex = 218, min = 52, max = 55, weight = 2 }, -- Slugma
    } },
    { id = "r10_night", area = "r10", method = "walk", time = "night", stage = "M2_out_bf", mons = {
      { species = 229, dex = 229, min = 55, max = 58, weight = 1 }, -- Houndoom
      { species = 287, dex = 262, min = 54, max = 57, weight = 2 }, -- Mightyena
      { species = 42, dex = 42, min = 54, max = 57, weight = 2 }, -- Golbat
    } },
    -- R11 The Coast Road (E5, Lv 50-56, planned): dunes, a salt marsh, a beach
    { id = "r11_sand", area = "r11", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 83, dex = 83, min = 50, max = 53, weight = 2 }, -- Farfetch'd
      { species = 289, dex = 264, min = 52, max = 55, weight = 2 }, -- Linoone
      { species = 385, dex = 351, min = 51, max = 54, weight = 1 }, -- Castform
    } },
    { id = "r11_shore", area = "r11", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 327, dex = 342, min = 52, max = 55, weight = 2 }, -- Crawdaunt
      { species = 312, dex = 284, min = 52, max = 55, weight = 2 }, -- Masquerain
      { species = 195, dex = 195, min = 52, max = 55, weight = 2 }, -- Quagsire
      { species = 296, dex = 271, min = 52, max = 55, weight = 2 }, -- Lombre
    } },
    { id = "r11_night", area = "r11", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 386, dex = 313, min = 50, max = 53, weight = 2 }, -- Volbeat
      { species = 387, dex = 314, min = 50, max = 53, weight = 2 }, -- Illumise
      { species = 164, dex = 164, min = 53, max = 56, weight = 1 }, -- Noctowl
    } },
    { id = "r11_lagoon", area = "r11", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 55, dex = 55, min = 52, max = 55, weight = 2 }, -- Golduck
      { species = 119, dex = 119, min = 52, max = 55, weight = 2 }, -- Seaking
      { species = 296, dex = 271, min = 52, max = 55, weight = 2 }, -- Lombre
      { species = 323, dex = 339, min = 51, max = 54, weight = 1 }, -- Barboach
    } },
    { id = "r11_static", area = "r11", method = "static", time = "any", stage = "M1_out_bf", mons = {
      { species = 143, dex = 143, min = 51, max = 54, weight = 1 }, -- Snorlax
    } },
    -- Whirl Shoals (Lugia) (E5, Lv 60-66, planned): shoals and whirlpools
    { id = "whirl_surf", area = "whirl", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 73, dex = 73, min = 62, max = 65, weight = 2 }, -- Tentacruel
      { species = 314, dex = 321, min = 62, max = 65, weight = 2 }, -- Wailord
      { species = 331, dex = 319, min = 62, max = 65, weight = 2 }, -- Sharpedo
      { species = 226, dex = 226, min = 60, max = 63, weight = 2 }, -- Mantine
    } },
    { id = "whirl_dive", area = "whirl", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 381, dex = 369, min = 61, max = 64, weight = 1 }, -- Relicanth
      { species = 171, dex = 171, min = 62, max = 65, weight = 2 }, -- Lanturn
      { species = 224, dex = 224, min = 62, max = 65, weight = 2 }, -- Octillery
      { species = 148, dex = 148, min = 63, max = 66, weight = 1 }, -- Dragonair
    } },
    -- R12 The Highmesa Climb (E6, Lv 56-62, planned): switchbacks up a mesa
    { id = "r12_rock", area = "r12", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 380, dex = 335, min = 56, max = 59, weight = 2 }, -- Zangoose
      { species = 305, dex = 277, min = 58, max = 61, weight = 2 }, -- Swellow
      { species = 57, dex = 57, min = 58, max = 61, weight = 2 }, -- Primeape
      { species = 227, dex = 227, min = 57, max = 60, weight = 1 }, -- Skarmory
    } },
    { id = "r12_night", area = "r12", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 376, dex = 359, min = 57, max = 60, weight = 1 }, -- Absol
      { species = 164, dex = 164, min = 58, max = 61, weight = 2 }, -- Noctowl
      { species = 42, dex = 42, min = 58, max = 61, weight = 2 }, -- Golbat
    } },
    -- R13 The Star Trail (E8, Lv 58-63, planned): open desert under the sky
    { id = "r13_sand", area = "r13", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 379, dex = 336, min = 58, max = 61, weight = 2 }, -- Seviper
      { species = 24, dex = 24, min = 60, max = 63, weight = 2 }, -- Arbok
      { species = 28, dex = 28, min = 60, max = 63, weight = 2 }, -- Sandslash
    } },
    { id = "r13_night", area = "r13", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 345, dex = 332, min = 60, max = 63, weight = 3 }, -- Cacturne
      { species = 287, dex = 262, min = 60, max = 63, weight = 2 }, -- Mightyena
      { species = 42, dex = 42, min = 60, max = 63, weight = 2 }, -- Golbat
    } },
    -- R14 The Glass Flats (E14, Lv 66-72, planned): glass sand, shard fields
    { id = "r14_sand", area = "r14", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 334, dex = 330, min = 70, max = 73, weight = 2 }, -- Flygon
      { species = 333, dex = 329, min = 68, max = 71, weight = 2 }, -- Vibrava
      { species = 28, dex = 28, min = 68, max = 71, weight = 2 }, -- Sandslash
    } },
    { id = "r14_night", area = "r14", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 345, dex = 332, min = 68, max = 71, weight = 2 }, -- Cacturne
      { species = 378, dex = 354, min = 68, max = 71, weight = 2 }, -- Banette
      { species = 42, dex = 42, min = 68, max = 71, weight = 2 }, -- Golbat
    } },
  },
}
