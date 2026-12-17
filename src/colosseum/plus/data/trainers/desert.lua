-- COLOSSEUM+ DEEP DESERT, round 1: DUST RIDER VANCE, the Snagem straggler who stole ROSKA's goggle frame (new character; the
-- disc's rider trainer model by reference). Original design data; species = the disc's species index.
return {
  kind = "trainers",
  ns = "desert",
  list = {
    {
      id = "rider",
      name = "desert.rider_name",
      model = "pkx_rider_m_a2",
      stage = "S1_out_bf",
      prize = 1320,
      lose = "continue",
      mons = { { species = 27, level = 32 }, { species = 207, level = 33 }, { species = 344, level = 33 } }, -- Sandshrew, Gligar, Cacnea
    },
  },
}
