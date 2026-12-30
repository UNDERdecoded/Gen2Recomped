-- COLOSSEUM+ OPEN ROAD, ROAD round 1: the trainer of R6 The Lab Track's CIPHER CHECKPOINT #2 (15.3; a
-- story road event, OR2). Original design data; the battle model, stage and species are the player's own
-- disc data by reference.
return {
  kind = "trainers",
  ns = "roads",
  list = {
    {
      id = "r6_grunt",
      name = "r6_grunt_name",
      model = "pkx_agent_m_a1",   -- a disc Cipher peon battle model, by name
      stage = "M1_out_bf",        -- the disc's Phenac battle stage, by name
      double = false,
      prize = 780,
      lose = "continue",          -- a loss heals and the checkpoint stays (ride back and try again)
      mons = {
        { species = 109, level = 26 },  -- Koffing
        { species = 100, level = 27 },  -- Voltorb
        { species = 337, level = 32, shadow = "sh10" }, -- cpdex1: + Shadow ELECTRIKE (roster sh10, "Checkpoint #2 patrol") - the row had no trainer
      },
    },
  },
}
