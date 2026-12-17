-- COLOSSEUM+ DEX round 2 (user decision D-DEX3, 2026-12-16): the EVOLVED-FORM AREAS. The 56 evolution-only species
-- keep evolution as their primary method (COLOSSEUM_PLUS.md 10.8); 33 of them ALSO roam wild here, in four new late,
-- harder areas (section 9 #29-#32), so a trainer who missed a line can still meet its grown form. The starter lines,
-- the fossil lines, the Eevee stones and Shedinja stay evolution-only. Species by the disc's species index (by
-- reference), `dex` = national number; original design data. Each evolved species lives in ONE area (its signature).
return {
  kind = "encounters",
  ns = "dex_evo",
  tables = {
    -- Bloomvale Basin (E6, Lv 58-64, planned): a hidden green basin under the Highmesa's north rim (ROCK CLIMB down)
    { id = "bloomvale_meadow", area = "bloomvale", method = "walk", time = "day", stage = "M3_out_bf", mons = {
      { species = 12, dex = 12, min = 58, max = 61, weight = 2 }, -- Butterfree
      { species = 45, dex = 45, min = 60, max = 63, weight = 2 }, -- Vileplume
      { species = 189, dex = 189, min = 59, max = 62, weight = 2 }, -- Jumpluff
      { species = 307, dex = 286, min = 60, max = 63, weight = 2 }, -- Breloom
      { species = 70, dex = 70, min = 58, max = 61, weight = 2 }, -- Weepinbell
      { species = 71, dex = 71, min = 62, max = 65, weight = 1 }, -- Victreebel
      { species = 291, dex = 266, min = 58, max = 60, weight = 1 }, -- Silcoon
    } },
    { id = "bloomvale_canopy", area = "bloomvale", method = "walk", time = "night", stage = "M3_out_bf", mons = {
      { species = 15, dex = 15, min = 60, max = 63, weight = 2 }, -- Beedrill
      { species = 293, dex = 268, min = 58, max = 60, weight = 1 }, -- Cascoon
      { species = 300, dex = 275, min = 61, max = 64, weight = 2 }, -- Shiftry
      { species = 302, dex = 291, min = 60, max = 63, weight = 2 }, -- Ninjask
    } },
    { id = "bloomvale_pond", area = "bloomvale", method = "surf", time = "any", stage = "M3_out_bf", mons = {
      { species = 297, dex = 272, min = 60, max = 64, weight = 1 }, -- Ludicolo
    } },
    -- Ember Steppe (E4, Lv 54-60, planned): scorched grass flats between R10 and the caldera, hot springs
    { id = "embersteppe_flats", area = "embersteppe", method = "walk", time = "day", stage = "S1_out_bf", mons = {
      { species = 59, dex = 59, min = 56, max = 59, weight = 2 }, -- Arcanine
      { species = 38, dex = 38, min = 56, max = 59, weight = 2 }, -- Ninetales
      { species = 34, dex = 34, min = 58, max = 61, weight = 1 }, -- Nidoking
      { species = 31, dex = 31, min = 58, max = 61, weight = 1 }, -- Nidoqueen
      { species = 366, dex = 289, min = 58, max = 62, weight = 1 }, -- Slaking
    } },
    { id = "embersteppe_night", area = "embersteppe", method = "walk", time = "night", stage = "S1_out_bf", mons = {
      { species = 26, dex = 26, min = 56, max = 59, weight = 2 }, -- Raichu
      { species = 372, dex = 295, min = 57, max = 60, weight = 2 }, -- Exploud
      { species = 34, dex = 34, min = 58, max = 61, weight = 1 }, -- Nidoking
      { species = 31, dex = 31, min = 58, max = 61, weight = 1 }, -- Nidoqueen
    } },
    { id = "embersteppe_springs", area = "embersteppe", method = "surf", time = "any", stage = "S1_out_bf", mons = {
      { species = 62, dex = 62, min = 56, max = 60, weight = 1 }, -- Poliwrath
    } },
    -- Tidewrack Atoll (E5 done, Lv 60-66, planned): a ring of reef and wreckage beyond the Whirl Shoals (SURF)
    { id = "tidewrack_beach", area = "tidewrack", method = "walk", time = "day", stage = "M1_out_bf", mons = {
      { species = 40, dex = 40, min = 60, max = 63, weight = 2 }, -- Wigglytuff
      { species = 316, dex = 301, min = 60, max = 63, weight = 2 }, -- Delcatty
      { species = 181, dex = 181, min = 61, max = 64, weight = 2 }, -- Ampharos
      { species = 242, dex = 242, min = 62, max = 65, weight = 1 }, -- Blissey
    } },
    { id = "tidewrack_night", area = "tidewrack", method = "walk", time = "night", stage = "M1_out_bf", mons = {
      { species = 121, dex = 121, min = 61, max = 64, weight = 2 }, -- Starmie
      { species = 169, dex = 169, min = 62, max = 65, weight = 2 }, -- Crobat
    } },
    { id = "tidewrack_surf", area = "tidewrack", method = "surf", time = "any", stage = "M1_out_bf", mons = {
      { species = 91, dex = 91, min = 61, max = 64, weight = 2 }, -- Cloyster
      { species = 343, dex = 365, min = 62, max = 66, weight = 2 }, -- Walrein
      { species = 121, dex = 121, min = 61, max = 64, weight = 1 }, -- Starmie
    } },
    -- Dragonspine Rift (after E14, Lv 68-74, planned): a crystal fault beyond the Glass Flats, the hardest wild area
    { id = "dragonspine_floor", area = "dragonspine", method = "walk", time = "any", stage = "D1_out_bf", mons = {
      { species = 396, dex = 372, min = 68, max = 71, weight = 3 }, -- Shelgon
      { species = 399, dex = 375, min = 68, max = 71, weight = 3 }, -- Metang
      { species = 394, dex = 282, min = 70, max = 73, weight = 2 }, -- Gardevoir
      { species = 397, dex = 373, min = 72, max = 75, weight = 1 }, -- Salamence
      { species = 149, dex = 149, min = 72, max = 75, weight = 1 }, -- Dragonite
    } },
  },
}
