-- COLOSSEUM+ RANGER round 4: the HEAD RANGER of RANGER SPOT 8's quest (ranger_rs8) - the CREST battle. Original name, lines
-- and team (the partners of every post); the battle model and stage are disc assets by reference. After gym 8.
return {
  kind = "trainers",
  ns = "ranger_rs8",
  list = {
    { id = "audra", name = "audra_name", model = "pkx_hunter_f_a2", stage = "S1_out_bf", prize = 6400, lose = "continue",
      intro = "audra_intro", after = "audra_beaten", beaten = "audra_after_battle",
      mons = { { species = 18, level = 63 }, { species = 112, level = 63 }, { species = 181, level = 64 }, { species = 230, level = 64 }, { species = 227, level = 66 } } },   -- Pidgeot, Rhydon, Ampharos, Kingdra, Skarmory
  },
}