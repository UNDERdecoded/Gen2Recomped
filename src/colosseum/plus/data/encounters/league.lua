-- COLOSSEUM+ CPLUS-LEAGUE-1 (COLOSSEUM_PLUS.md 50.3): the wild tables of VICTORY ROAD. Species by the disc's species
-- index (Gen 1-2: national numbers), by reference; original design data. DEX area "victory_road" (after the 8th badge:
-- Lv 60-66, under the trainers' 75-79).
return {
  kind = "encounters",
  ns = "league",
  tables = {
    { id = "vr1", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 75, dex = 75, min = 60, max = 63, weight = 4 },   -- Graveler
      { species = 42, dex = 42, min = 60, max = 63, weight = 3 },   -- Golbat
      { species = 95, dex = 95, min = 60, max = 62, weight = 2 },   -- Onix
      { species = 67, dex = 67, min = 61, max = 63, weight = 2 },   -- Machoke
      { species = 105, dex = 105, min = 61, max = 64, weight = 1 }, -- Marowak
    } },
    { id = "vr2", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 75, dex = 75, min = 61, max = 64, weight = 3 },   -- Graveler
      { species = 42, dex = 42, min = 61, max = 64, weight = 3 },   -- Golbat
      { species = 28, dex = 28, min = 61, max = 63, weight = 2 },   -- Sandslash
      { species = 67, dex = 67, min = 62, max = 64, weight = 2 },   -- Machoke
      { species = 208, dex = 208, min = 62, max = 64, weight = 1 }, -- Steelix
    } },
    { id = "vr3", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      { species = 42, dex = 42, min = 62, max = 65, weight = 4 },   -- Golbat
      { species = 169, dex = 169, min = 63, max = 65, weight = 1 }, -- Crobat
      { species = 93, dex = 93, min = 62, max = 64, weight = 2 },   -- Haunter
      { species = 75, dex = 75, min = 62, max = 65, weight = 2 },   -- Graveler
      { species = 247, dex = 247, min = 63, max = 66, weight = 1 }, -- Pupitar
    } },
  },
}
