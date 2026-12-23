-- COLOSSEUM+ POSTGAME round 13: the trainers of R7 THE RAIL LINE (COLOSSEUM_PLUS.md 10.4: R7 36-42). Three roadside trainers who
-- spot Wes on foot (new characters; the lookout is one of KILNER's Snagem smugglers, LQ03). Species by the disc's index
-- (Gen 1-2 = dex numbers; Hoenn = the GBA internal order: LOUDRED 371? - none used here). No Shadows.
local STAGE = "M2_out_bf"
return {
  kind = "trainers",
  ns = "r7",
  list = {
    { id = "worker", name = "r7.worker_name", model = "pkx_worker_m_a1", stage = STAGE, prize = 3600,
      intro = "worker_intro", after = "worker_after", beaten = "worker_beaten",
      mons = { { species = 67, level = 36 }, { species = 75, level = 37 }, { species = 95, level = 38 } } },   -- Machoke, Graveler, Onix
    { id = "hiker", name = "r7.hiker_name", model = "pkx_mania_a1", stage = STAGE, prize = 3900,
      intro = "hiker_intro", after = "hiker_after", beaten = "hiker_beaten",
      mons = { { species = 111, level = 38 }, { species = 28, level = 39 }, { species = 76, level = 40 } } },  -- Rhyhorn, Sandslash, Golem
    { id = "lookout", name = "r7.lookout_name", model = "pkx_snach_zako_a1", stage = STAGE, prize = 4200,
      intro = "lookout_intro", after = "lookout_after", beaten = "lookout_beaten",
      mons = { { species = 20, level = 40 }, { species = 110, level = 41 }, { species = 101, level = 42 } } }, -- Raticate, Weezing, Electrode
  },
}
