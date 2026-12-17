-- COLOSSEUM+ DEX round 1: the wild POKeMON of the areas and stops opened BEFORE the credits (oases, caves,
-- interlude areas, the Cove and its isle; COLOSSEUM_PLUS.md 10.5). Species by the disc's species index (by
-- reference), `dex` = national number; tables and levels are original design data.
return {
  kind = "encounters",
  ns = "dex_areas",
  tables = {
    -- Wash-Bend Oasis (R2) (I1, Lv 20-26, built): oasis shore and pool
    { id = "oasis_r2_shore", area = "oasis_r2", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 311, dex = 283, min = 20, max = 23, weight = 3 }, -- Surskit
      { species = 43, dex = 43, min = 20, max = 23, weight = 3 }, -- Oddish
      { species = 295, dex = 270, min = 20, max = 23, weight = 3 }, -- Lotad
    } },
    { id = "oasis_r2_night", area = "oasis_r2", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 163, dex = 163, min = 20, max = 23, weight = 3 }, -- Hoothoot
      { species = 167, dex = 167, min = 20, max = 23, weight = 3 }, -- Spinarak
      { species = 43, dex = 43, min = 20, max = 23, weight = 2 }, -- Oddish
    } },
    { id = "oasis_r2_surf", area = "oasis_r2", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 295, dex = 270, min = 20, max = 23, weight = 4 }, -- Lotad
      { species = 54, dex = 54, min = 20, max = 23, weight = 3 }, -- Psyduck
      { species = 118, dex = 118, min = 20, max = 23, weight = 2 }, -- Goldeen
    } },
    { id = "oasis_r2_fish", area = "oasis_r2", method = "fish", time = "any", stage = "M1_out_bf", mons = {
      { species = 129, dex = 129, min = 20, max = 23, weight = 6 }, -- Magikarp
      { species = 118, dex = 118, min = 20, max = 23, weight = 3 }, -- Goldeen
      { species = 323, dex = 339, min = 21, max = 24, weight = 1 }, -- Barboach
    } },
    -- Wash-Bend Spring (DIVE) (I1, Lv 24-30, built): an underwater spring
    { id = "oasis_r2_deep_dive", area = "oasis_r2_deep", method = "dive", time = "any", stage = "M1_out_bf", mons = {
      { species = 323, dex = 339, min = 24, max = 27, weight = 4 }, -- Barboach
      { species = 60, dex = 60, min = 24, max = 27, weight = 3 }, -- Poliwag
      { species = 324, dex = 340, min = 27, max = 30, weight = 1 }, -- Whiscash
    } },
    -- The Train Wreck (R3 stop) (I3, Lv 24-30, planned): three wrecked cars
    { id = "wreck_day", area = "wreck", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 19, dex = 19, min = 24, max = 27, weight = 4 }, -- Rattata
      { species = 81, dex = 81, min = 24, max = 27, weight = 2 }, -- Magnemite
      { species = 100, dex = 100, min = 25, max = 28, weight = 1 }, -- Voltorb
    } },
    { id = "wreck_night", area = "wreck", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 377, dex = 353, min = 24, max = 27, weight = 4 }, -- Shuppet
      { species = 361, dex = 355, min = 24, max = 27, weight = 3 }, -- Duskull
      { species = 92, dex = 92, min = 24, max = 27, weight = 2 }, -- Gastly
    } },
    -- Old Well Cave (R4 stop) (I3, Lv 28-32, planned): a dark well cave
    { id = "oldwell_cave_floor", area = "oldwell_cave", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 46, dex = 46, min = 28, max = 31, weight = 3 }, -- Paras
      { species = 41, dex = 41, min = 28, max = 31, weight = 3 }, -- Zubat
      { species = 74, dex = 74, min = 28, max = 31, weight = 2 }, -- Geodude
    } },
    -- Quarry Trail (behind gym 1) (I3, Lv 28-32, planned): quarry tiers
    { id = "quarry_rock", area = "quarry", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 74, dex = 74, min = 28, max = 31, weight = 4 }, -- Geodude
      { species = 320, dex = 299, min = 28, max = 31, weight = 2 }, -- Nosepass
      { species = 213, dex = 213, min = 29, max = 32, weight = 1 }, -- Shuckle
    } },
    { id = "quarry_smash", area = "quarry", method = "smash", time = "any", stage = "M2_out_bf", mons = {
      { species = 74, dex = 74, min = 28, max = 31, weight = 5 }, -- Geodude
      { species = 213, dex = 213, min = 28, max = 31, weight = 2 }, -- Shuckle
      { species = 320, dex = 299, min = 29, max = 32, weight = 1 }, -- Nosepass
    } },
    -- Phenac Waterworks (I2, Lv 28-32, planned): old pump halls, channels
    { id = "waterworks_floor", area = "waterworks", method = "walk", time = "any", stage = "M1_out_bf", mons = {
      { species = 88, dex = 88, min = 28, max = 31, weight = 3 }, -- Grimer
      { species = 367, dex = 316, min = 28, max = 31, weight = 3 }, -- Gulpin
      { species = 109, dex = 109, min = 28, max = 31, weight = 2 }, -- Koffing
      { species = 19, dex = 19, min = 28, max = 31, weight = 2 }, -- Rattata
    } },
    { id = "waterworks_surf", area = "waterworks", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 326, dex = 341, min = 28, max = 31, weight = 3 }, -- Corphish
      { species = 54, dex = 54, min = 28, max = 31, weight = 3 }, -- Psyduck
      { species = 118, dex = 118, min = 28, max = 31, weight = 2 }, -- Goldeen
    } },
    { id = "waterworks_fish", area = "waterworks", method = "fish", time = "any", stage = "M1_out_bf", mons = {
      { species = 129, dex = 129, min = 28, max = 31, weight = 5 }, -- Magikarp
      { species = 326, dex = 341, min = 28, max = 31, weight = 2 }, -- Corphish
    } },
    -- Rustgate Mine (I3, Lv 30-34, planned): mine shafts
    { id = "rustgate_floor", area = "rustgate", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 382, dex = 304, min = 30, max = 33, weight = 3 }, -- Aron
      { species = 322, dex = 302, min = 30, max = 33, weight = 2 }, -- Sableye
      { species = 41, dex = 41, min = 30, max = 33, weight = 2 }, -- Zubat
      { species = 74, dex = 74, min = 30, max = 33, weight = 2 }, -- Geodude
    } },
    { id = "rustgate_deep", area = "rustgate", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 75, dex = 75, min = 32, max = 35, weight = 3 }, -- Graveler
      { species = 51, dex = 51, min = 32, max = 35, weight = 2 }, -- Dugtrio
      { species = 95, dex = 95, min = 30, max = 33, weight = 2 }, -- Onix
      { species = 371, dex = 294, min = 33, max = 36, weight = 1 }, -- Loudred
    } },
    { id = "rustgate_smash", area = "rustgate", method = "smash", time = "any", stage = "M2_out_bf", mons = {
      { species = 75, dex = 75, min = 32, max = 35, weight = 3 }, -- Graveler
      { species = 74, dex = 74, min = 30, max = 33, weight = 2 }, -- Geodude
    } },
    -- Relic Hollow (I4, Lv 32-36, planned): ruins behind the shrine
    { id = "relic_hollow_day", area = "relic_hollow", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 201, dex = 201, min = 32, max = 35, weight = 4 }, -- Unown
      { species = 63, dex = 63, min = 32, max = 35, weight = 2 }, -- Abra
      { species = 392, dex = 280, min = 32, max = 35, weight = 2 }, -- Ralts
      { species = 318, dex = 343, min = 32, max = 35, weight = 2 }, -- Baltoy
    } },
    { id = "relic_hollow_night", area = "relic_hollow", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 201, dex = 201, min = 32, max = 35, weight = 3 }, -- Unown
      { species = 96, dex = 96, min = 32, max = 35, weight = 3 }, -- Drowzee
      { species = 200, dex = 200, min = 32, max = 35, weight = 2 }, -- Misdreavus
    } },
    -- Mt. Battle side trails (I5, Lv 34-40, planned): mountain trails
    { id = "mtb_trails_day", area = "mtb_trails", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 17, dex = 17, min = 36, max = 39, weight = 3 }, -- Pidgeotto
      { species = 57, dex = 57, min = 36, max = 39, weight = 2 }, -- Primeape
      { species = 67, dex = 67, min = 36, max = 39, weight = 2 }, -- Machoke
      { species = 365, dex = 288, min = 36, max = 39, weight = 2 }, -- Vigoroth
      { species = 106, dex = 106, min = 35, max = 38, weight = 1 }, -- Hitmonlee
      { species = 107, dex = 107, min = 35, max = 38, weight = 1 }, -- Hitmonchan
    } },
    { id = "mtb_trails_night", area = "mtb_trails", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 42, dex = 42, min = 36, max = 39, weight = 3 }, -- Golbat
      { species = 30, dex = 30, min = 36, max = 39, weight = 2 }, -- Nidorina
      { species = 33, dex = 33, min = 36, max = 39, weight = 2 }, -- Nidorino
      { species = 200, dex = 200, min = 34, max = 37, weight = 2 }, -- Misdreavus
    } },
    -- Frostvein Hollow (Articuno) (I5, Lv 38-44, planned): an ice cave above the trails
    { id = "frostvein_floor", area = "frostvein", method = "walk", time = "any", stage = "M3_out_bf", mons = {
      { species = 220, dex = 220, min = 38, max = 41, weight = 3 }, -- Swinub
      { species = 346, dex = 361, min = 38, max = 41, weight = 3 }, -- Snorunt
      { species = 215, dex = 215, min = 38, max = 41, weight = 2 }, -- Sneasel
      { species = 124, dex = 124, min = 39, max = 42, weight = 1 }, -- Jynx
    } },
    -- Watchtower Mesa (Zapdos) (I6, Lv 38-44, planned): a mesa top, the relay mast
    { id = "mesa_day", area = "mesa", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 25, dex = 25, min = 38, max = 41, weight = 2 }, -- Pikachu
      { species = 354, dex = 312, min = 38, max = 41, weight = 2 }, -- Minun
      { species = 178, dex = 178, min = 40, max = 43, weight = 2 }, -- Xatu
      { species = 352, dex = 326, min = 40, max = 43, weight = 2 }, -- Grumpig
    } },
    { id = "mesa_night", area = "mesa", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 35, dex = 35, min = 38, max = 41, weight = 3 }, -- Clefairy
      { species = 81, dex = 81, min = 38, max = 41, weight = 2 }, -- Magnemite
      { species = 125, dex = 125, min = 39, max = 42, weight = 1 }, -- Electabuzz
    } },
    { id = "mesa_rock", area = "mesa", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 75, dex = 75, min = 40, max = 43, weight = 3 }, -- Graveler
      { species = 82, dex = 82, min = 40, max = 43, weight = 2 }, -- Magneton
      { species = 125, dex = 125, min = 39, max = 42, weight = 1 }, -- Electabuzz
    } },
    -- Ironhollow Rail Depot + Under B4 (Moltres) (I7, Lv 38-44, planned): a depot yard, deep tunnels
    { id = "ironhollow_yard", area = "ironhollow", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 52, dex = 52, min = 38, max = 41, weight = 3 }, -- Meowth
      { species = 110, dex = 110, min = 40, max = 43, weight = 2 }, -- Weezing
      { species = 82, dex = 82, min = 40, max = 43, weight = 2 }, -- Magneton
      { species = 89, dex = 89, min = 41, max = 44, weight = 1 }, -- Muk
      { species = 101, dex = 101, min = 41, max = 44, weight = 1 }, -- Electrode
    } },
    { id = "ironhollow_b4", area = "ironhollow", method = "walk", time = "any", stage = "M2_out_bf", mons = {
      { species = 368, dex = 317, min = 40, max = 43, weight = 2 }, -- Swalot
      { species = 371, dex = 294, min = 40, max = 43, weight = 2 }, -- Loudred
      { species = 42, dex = 42, min = 40, max = 43, weight = 2 }, -- Golbat
      { species = 20, dex = 20, min = 40, max = 43, weight = 2 }, -- Raticate
    } },
    -- Canyon Slot Cave (R9 stop) (I8, Lv 40-45, planned): a slot canyon cave
    { id = "slot_cave_floor", area = "slot_cave", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 355, dex = 303, min = 40, max = 43, weight = 2 }, -- Mawile
      { species = 322, dex = 302, min = 40, max = 43, weight = 2 }, -- Sableye
      { species = 383, dex = 305, min = 42, max = 45, weight = 2 }, -- Lairon
      { species = 51, dex = 51, min = 42, max = 45, weight = 2 }, -- Dugtrio
    } },
    -- Saltwind Cove (I8, Lv 40-46, built): a fishing hamlet, beach, sea
    { id = "cove_beach", area = "cove", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 309, dex = 278, min = 40, max = 43, weight = 4 }, -- Wingull
      { species = 98, dex = 98, min = 40, max = 43, weight = 3 }, -- Krabby
      { species = 326, dex = 341, min = 40, max = 43, weight = 2 }, -- Corphish
    } },
    { id = "cove_night", area = "cove", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 120, dex = 120, min = 40, max = 43, weight = 3 }, -- Staryu
      { species = 98, dex = 98, min = 40, max = 43, weight = 2 }, -- Krabby
      { species = 309, dex = 278, min = 41, max = 44, weight = 1 }, -- Wingull
    } },
    { id = "cove_surf", area = "cove", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 72, dex = 72, min = 40, max = 43, weight = 4 }, -- Tentacool
      { species = 116, dex = 116, min = 40, max = 43, weight = 2 }, -- Horsea
      { species = 309, dex = 278, min = 40, max = 43, weight = 2 }, -- Wingull
      { species = 222, dex = 222, min = 41, max = 44, weight = 1 }, -- Corsola
    } },
    { id = "cove_fish", area = "cove", method = "fish", time = "any", stage = "M1_out_bf", mons = {
      { species = 129, dex = 129, min = 40, max = 43, weight = 4 }, -- Magikarp
      { species = 72, dex = 72, min = 40, max = 43, weight = 2 }, -- Tentacool
      { species = 116, dex = 116, min = 40, max = 43, weight = 2 }, -- Horsea
      { species = 223, dex = 223, min = 40, max = 43, weight = 2 }, -- Remoraid
    } },
    -- Driftwood Isle (the island town's isle) (I8, Lv 42-50, planned): a palm isle
    { id = "isle1_land", area = "isle1", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 102, dex = 102, min = 42, max = 45, weight = 3 }, -- Exeggcute
      { species = 99, dex = 99, min = 44, max = 47, weight = 2 }, -- Kingler
      { species = 309, dex = 278, min = 42, max = 45, weight = 2 }, -- Wingull
      { species = 7, dex = 7, min = 43, max = 46, weight = 1 }, -- Squirtle
    } },
    { id = "isle1_night", area = "isle1", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 120, dex = 120, min = 42, max = 45, weight = 3 }, -- Staryu
      { species = 98, dex = 98, min = 42, max = 45, weight = 2 }, -- Krabby
      { species = 163, dex = 163, min = 43, max = 46, weight = 1 }, -- Hoothoot
    } },
  },
}
