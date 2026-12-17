-- COLOSSEUM+ OPEN ROAD, round 6: the trainer of road R2's Cipher roadblock (original design data;
-- the battle model, stage and species are the player's own disc data by reference).
return {
  kind = "trainers",
  ns = "road_r2",
  list = {
    {
      id = "cipher_grunt",
      name = "grunt_name",
      model = "pkx_agent_m_a1",   -- a disc Cipher peon battle model, by name
      stage = "M2_out_bf",        -- the disc's Pyrite battle stage, by name
      double = false,
      prize = 640,
      lose = "continue",          -- a loss heals and the block stays (ride back and try again)
      mons = {
        { species = 228, level = 23 },  -- Houndour
        { species = 109, level = 24 },  -- Koffing
      },
    },
  },
}
