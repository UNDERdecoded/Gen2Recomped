-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26): the trainers of R15 THE CRASH ROAD and THE AERIE WRECK - the AERIE's
-- backers' SALVAGE CREW (they dig the crashed lab for its records) and the road's own travellers. The pre-credits band: after
-- Mt. Battle's story, before the Collector (MEW Lv 41): road Lv 33-36, ruins 36-37, the wreck's hall 37-39, FOREMAN ODELL 40.
-- cpwreck2: lab wing / crew quarters 38-39; the reactor core (after the Collector) 42-43, AGENT SORREL 44-45.
-- Species by the disc's index; original data.
local ROAD = "S1_out_bf"
local HALL = "D1_labo_B1_bf"
return {
  kind = "trainers",
  ns = "cpwreck",
  list = {
    -- R15
    { id = "rook", name = "cpwreck.rook_name", model = "pkx_worker_m_a1", stage = ROAD, prize = 2600, intro = "rook_intro", after = "rook_after", beaten = "rook_beaten",
      mons = { { species = 75, level = 33 }, { species = 95, level = 34 } } },                                   -- Graveler, Onix
    { id = "sefa", name = "cpwreck.sefa_name", model = "pkx_traner_f_a1", stage = ROAD, prize = 2800, intro = "sefa_intro", after = "sefa_after", beaten = "sefa_beaten",
      mons = { { species = 207, level = 34 }, { species = 105, level = 34 }, { species = 28, level = 35 } } },  -- Gligar, Marowak, Sandslash
    { id = "dray", name = "cpwreck.dray_name", model = "pkx_kenkyuin_a1", stage = ROAD, prize = 3000, intro = "dray_intro", after = "dray_after", beaten = "dray_beaten",
      mons = { { species = 82, level = 35 }, { species = 101, level = 36 } } },                                  -- Magneton, Electrode
    -- the ruins field
    { id = "kett", name = "cpwreck.kett_name", model = "pkx_worker_m_a1", stage = ROAD, prize = 3200, intro = "kett_intro", after = "kett_after", beaten = "kett_beaten",
      mons = { { species = 112, level = 36 }, { species = 232, level = 37 } } },                                 -- Rhydon, Donphan
    -- the wreck's TORN HALL
    { id = "imra", name = "cpwreck.imra_name", model = "pkx_kenkyuin_a1", stage = HALL, prize = 3400, intro = "imra_intro", after = "imra_after", beaten = "imra_beaten",
      mons = { { species = 137, level = 37 }, { species = 82, level = 38 } } },                                  -- Porygon, Magneton
    { id = "bask", name = "cpwreck.bask_name", model = "pkx_worker_m_a1", stage = HALL, prize = 3600, intro = "bask_intro", after = "bask_after", beaten = "bask_beaten",
      mons = { { species = 68, level = 38 }, { species = 76, level = 38 } } },                                   -- Machamp, Golem
    { id = "lenn", name = "cpwreck.lenn_name", model = "pkx_traner_f_a1", stage = HALL, prize = 3600, intro = "lenn_intro", after = "lenn_after", beaten = "lenn_beaten",
      mons = { { species = 227, level = 38 }, { species = 101, level = 38 }, { species = 205, level = 39 } } }, -- Skarmory, Electrode, Forretress
    { id = "odell", name = "cpwreck.odell_name", model = "pkx_worker_m_a1", stage = HALL, prize = 6000, boss = true, ai = 8, after = "odell_after",
      mons = { { species = 208, level = 39, item = 142 }, { species = 82, level = 39 }, { species = 248, level = 40, item = 200 } } },  -- Steelix, Magneton, Tyranitar
    -- cpwreck2: the LAB WING and the CREW QUARTERS (pre-Collector band, 38-39)
    { id = "voss", name = "cpwreck.voss_name", model = "pkx_kenkyuin_a1", stage = HALL, prize = 3600, intro = "voss_intro", after = "voss_after", beaten = "voss_beaten",
      mons = { { species = 89, level = 38 }, { species = 110, level = 38 } } },                                  -- Muk, Weezing
    { id = "pira", name = "cpwreck.pira_name", model = "pkx_traner_f_a1", stage = HALL, prize = 3800, intro = "pira_intro", after = "pira_after", beaten = "pira_beaten",
      mons = { { species = 121, level = 38 }, { species = 233, level = 39 } } },                                 -- Starmie, Porygon2
    { id = "juno", name = "cpwreck.juno_name", model = "pkx_traner_f_a1", stage = HALL, prize = 3600, intro = "juno_intro", after = "juno_after", beaten = "juno_beaten",
      mons = { { species = 53, level = 38 }, { species = 215, level = 38 } } },                                  -- Persian, Sneasel
    { id = "tove", name = "cpwreck.tove_name", model = "pkx_worker_m_a1", stage = HALL, prize = 3800, intro = "tove_intro", after = "tove_after", beaten = "tove_beaten",
      mons = { { species = 76, level = 38 }, { species = 82, level = 39 } } },                                   -- Golem, Magneton
    -- cpwreck2: the REACTOR CORE (after the Collector, before VANE's MEWTWO 46: 42-45)
    { id = "hale", name = "cpwreck.hale_name", model = "pkx_kenkyuin_a1", stage = HALL, prize = 4400, intro = "hale_intro", after = "hale_after", beaten = "hale_beaten",
      mons = { { species = 101, level = 42 }, { species = 171, level = 42 }, { species = 82, level = 43 } } },  -- Electrode, Lanturn, Magneton
    { id = "sorrel", name = "cpwreck.sorrel_name", model = "pkx_caster_a_a1", stage = HALL, prize = 8000, boss = true, ai = 8, after = "sorrel_after_talk",
      mons = { { species = 65, level = 44 }, { species = 212, level = 44 }, { species = 229, level = 44 }, { species = 196, level = 45, item = 200 } } },  -- Alakazam, Scizor, Houndoom, Espeon
  },
}
