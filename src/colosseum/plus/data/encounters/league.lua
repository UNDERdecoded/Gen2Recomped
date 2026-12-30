-- COLOSSEUM+ CPLUS-LEAGUE-1 (COLOSSEUM_PLUS.md 50.3): the wild tables of VICTORY ROAD. Species by the disc's species
-- index (Gen 1-2: national numbers), by reference; original design data. DEX area "victory_road" (after the 8th badge:
-- Lv 60-66, under the trainers' 75-79). league4: re-curved - VR1 65-68 rising to VR6 74-77 (gym 8's ace is Lv 65, the E4
-- open at 80), each room's trainers 2-3 levels over its wild band; late-stage species only.
return {
  kind = "encounters",
  ns = "league",
  tables = {
    { id = "vr1", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve (user: levels / species that fit after gym 8's Lv 65 ace, before the E4's 80): VR1 65-68
      { species = 75, dex = 75, min = 65, max = 67, weight = 4 },   -- Graveler
      { species = 42, dex = 42, min = 65, max = 68, weight = 3 },   -- Golbat
      { species = 208, dex = 208, min = 66, max = 68, weight = 2 }, -- Steelix (was Onix: no base stage this deep)
      { species = 67, dex = 67, min = 66, max = 68, weight = 2 },   -- Machoke
      { species = 105, dex = 105, min = 66, max = 68, weight = 1 }, -- Marowak
    } },
    { id = "vr2", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve: VR2 67-70
      { species = 75, dex = 75, min = 67, max = 69, weight = 3 },   -- Graveler
      { species = 42, dex = 42, min = 67, max = 70, weight = 3 },   -- Golbat
      { species = 28, dex = 28, min = 67, max = 69, weight = 2 },   -- Sandslash
      { species = 68, dex = 68, min = 68, max = 70, weight = 1 },   -- Machamp
      { species = 67, dex = 67, min = 68, max = 70, weight = 1 },   -- Machoke
      { species = 208, dex = 208, min = 68, max = 70, weight = 1 }, -- Steelix
    } },
    { id = "vr3", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve: VR3 69-72
      { species = 42, dex = 42, min = 69, max = 71, weight = 3 },   -- Golbat
      { species = 169, dex = 169, min = 70, max = 72, weight = 2 }, -- Crobat
      { species = 93, dex = 93, min = 69, max = 71, weight = 2 },   -- Haunter
      { species = 94, dex = 94, min = 70, max = 72, weight = 1 },   -- Gengar
      { species = 75, dex = 75, min = 69, max = 72, weight = 2 },   -- Graveler
      { species = 247, dex = 247, min = 70, max = 72, weight = 1 }, -- Pupitar
    } },
    -- league3: VR 4 the UNDERLAKE (surf), VR 5 the DROWNED GALLERY (dive), VR 6 the WELLSPRING (walk)
    { id = "vr4", area = "victory_road", method = "surf", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve: VR4 71-73
      { species = 42, dex = 42, min = 71, max = 73, weight = 3 },   -- Golbat
      { species = 55, dex = 55, min = 71, max = 73, weight = 3 },   -- Golduck
      { species = 195, dex = 195, min = 71, max = 73, weight = 2 }, -- Quagsire
      { species = 171, dex = 171, min = 72, max = 73, weight = 1 }, -- Lanturn
    } },
    { id = "vr5", area = "victory_road", method = "dive", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve: VR5 72-74
      { species = 222, dex = 222, min = 72, max = 74, weight = 3 }, -- Corsola
      { species = 224, dex = 224, min = 72, max = 74, weight = 3 }, -- Octillery (was Remoraid: no base stage this deep)
      { species = 171, dex = 171, min = 72, max = 74, weight = 2 }, -- Lanturn
      { species = 139, dex = 139, min = 73, max = 74, weight = 1 }, -- Omastar
    } },
    { id = "vr6", area = "victory_road", method = "walk", time = "any", stage = "M2_cave_3F_1_bf", mons = {
      -- league4 curve: VR6 (the WELLSPRING and the EXIT) 74-77
      { species = 169, dex = 169, min = 74, max = 77, weight = 2 }, -- Crobat
      { species = 75, dex = 75, min = 74, max = 76, weight = 3 },   -- Graveler
      { species = 232, dex = 232, min = 74, max = 77, weight = 2 }, -- Donphan
      { species = 208, dex = 208, min = 75, max = 77, weight = 1 }, -- Steelix
      { species = 247, dex = 247, min = 75, max = 77, weight = 1 }, -- Pupitar (was Larvitar: no base stage this deep)
    } },
  },
}
