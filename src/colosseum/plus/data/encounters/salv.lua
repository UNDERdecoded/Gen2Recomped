-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2, user 2026-12-26): the wild POKeMON of chapter SV "SKYFALL" - THE LONG FURROW (the crash
-- gouge's sand and fused glass), the GLASS NARROWS (fulgurite) and the IRON ROOST (the SKARMORY flock nesting in the AERIE's
-- fins: R1 THE THREE FINS' flock battles and the flock leader, quests/salv.lua p.wild). Band Lv 42-48. Species by the disc's
-- index (Gen 1-2 = national number, Hoenn = the GBA internal order; `dex` = national number); original design data.
return {
  kind = "encounters",
  ns = "dex_salv", -- (a dex_ namespace, as dex_i9)
  tables = {
    { id = "trench_sand", area = "salv_trench", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 332, dex = 328, min = 42, max = 45, weight = 26 },  -- Trapinch
      { species = 333, dex = 329, min = 43, max = 46, weight = 20 },  -- Vibrava
      { species = 344, dex = 331, min = 42, max = 45, weight = 20 },  -- Cacnea
      { species = 27, dex = 27, min = 42, max = 45, weight = 20 },    -- Sandshrew
      { species = 318, dex = 343, min = 43, max = 46, weight = 14 },  -- Baltoy
    } },
    { id = "narrows_glass", area = "salv_narrows", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 318, dex = 343, min = 43, max = 46, weight = 28 },  -- Baltoy
      { species = 333, dex = 329, min = 44, max = 46, weight = 24 },  -- Vibrava
      { species = 28, dex = 28, min = 44, max = 46, weight = 22 },    -- Sandslash
      { species = 319, dex = 344, min = 45, max = 47, weight = 14 },  -- Claydol (rare)
      { species = 227, dex = 227, min = 45, max = 46, weight = 12 },  -- Skarmory (strays from the Roost)
    } },
    { id = "roost_flock", area = "salv_roost", method = "static", time = "any", stage = "S1_out_bf", mons = {
      { species = 227, dex = 227, min = 44, max = 46, weight = 100 }, -- Skarmory (the flock)
    } },
    { id = "roost_leader", area = "salv_roost", method = "static", time = "any", stage = "S1_out_bf", mons = {
      { species = 227, dex = 227, min = 48, max = 48, weight = 100 }, -- Skarmory (the flock leader; catchable)
    } },
    -- cpsalv7: THE HUMMING HOLLOW (rooms/salv_hollow.lua) - the static-charged west branch; the CELL RACK's guardian
    { id = "hollow_static", area = "salv_hollow", method = "walk", time = "any", stage = "S1_out_bf", mons = {
      { species = 81, dex = 81, min = 42, max = 45, weight = 26 },    -- Magnemite
      { species = 337, dex = 309, min = 42, max = 45, weight = 24 },  -- Electrike
      { species = 101, dex = 101, min = 43, max = 46, weight = 20 },  -- Electrode
      { species = 82, dex = 82, min = 44, max = 46, weight = 16 },    -- Magneton
      { species = 26, dex = 26, min = 44, max = 46, weight = 14 },    -- Raichu
    } },
    { id = "hollow_guard", area = "salv_hollow", method = "static", time = "any", stage = "S1_out_bf", mons = {
      { species = 338, dex = 310, min = 48, max = 48, weight = 100 }, -- Manectric (the rack's guardian; catchable)
    } },
  },
}
