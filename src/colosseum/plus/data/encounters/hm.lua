-- COLOSSEUM+ round 7: wild POKeMON that can tumble out of a smashed rock (test room; original design data).
return {
  kind = "encounters",
  ns = "hm",
  tables = {
    { id = "rock_bits", stage = "M2_out_bf", mons = {
      { species = 74, min = 12, max = 15, weight = 5 },   -- Geodude
      { species = 213, min = 12, max = 15, weight = 1 },  -- Shuckle
    } },
  },
}
