-- COLOSSEUM+ round 17: P2's encounter table - the OLD WILD TRAIL behind the relay hut (3.4 P2 "a first wild-trail
-- encounter (Zigzagoon or Sandshrew)"). Species by the disc's index (ZIGZAGOON 288, SANDSHREW 27). Band 14-16.
return {
  kind = "encounters",
  ns = "p2",
  tables = {
    { id = "trail", stage = "S1_out_bf", mons = { { species = 288, min = 14, max = 16, weight = 50 }, { species = 27, min = 14, max = 16, weight = 50 } } },
  },
}
