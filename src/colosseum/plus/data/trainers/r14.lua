-- COLOSSEUM+ POSTGAME round 15: the trainers of R14 THE GLASS FLATS (COLOSSEUM_PLUS.md 10.4: R14 66-72). Three roadside trainers who
-- spot Wes on foot (new characters: the retrieval team's people and a storm chaser). Species by the disc's index (Gen 1-2 = their
-- dex numbers). Item rows: 141 LUM, 142 SITRUS. No Shadows (E14's stand in the labyrinth).
local STAGE = "S1_out_bf"
return {
  kind = "trainers",
  ns = "r14",
  list = {
    { id = "vale", name = "r14.vale_name", model = "pkx_kenkyuin_a1", stage = STAGE, prize = 7000,
      intro = "vale_intro", after = "vale_after", beaten = "vale_beaten",
      mons = { { species = 65, level = 66 }, { species = 203, level = 67 }, { species = 196, level = 68, item = 142 } } },  -- Alakazam, Girafarig, Espeon
    { id = "osk", name = "r14.osk_name", model = "pkx_worker_m_a1", stage = STAGE, prize = 7300,
      intro = "osk_intro", after = "osk_after", beaten = "osk_beaten",
      mons = { { species = 76, level = 69 }, { species = 112, level = 69 }, { species = 208, level = 70, item = 141 } } },  -- Golem, Rhydon, Steelix
    { id = "lyra", name = "r14.lyra_name", model = "pkx_traner_f_a1", stage = STAGE, prize = 7600,
      intro = "lyra_intro", after = "lyra_after", beaten = "lyra_beaten",
      mons = { { species = 97, level = 70 }, { species = 199, level = 71 }, { species = 103, level = 72, item = 142 } } }, -- Hypno, Slowking, Exeggutor
  },
}
