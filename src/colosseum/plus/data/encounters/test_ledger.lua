-- TEST ENCOUNTER TABLE for COLOSSEUM+ foundation round 2 (placeholder).
-- Wild POKeMON as real battles; species by the disc's species numbers.
return {
  kind = "encounters",
  ns = "test_ledger",
  tables = {
    {
      id = "sand",
      stage = "M1_out_bf",
      double = false,
      mons = {
        { species = 27, min = 5, max = 7, weight = 3 },
        { species = 50, min = 5, max = 6, weight = 2 },
      },
    },
  },
}
