-- COLOSSEUM+ CPLUS-AERIE2-1 (cpaerie2): the hunters' REARGUARD in THE AERIE II's CARGO HOLD (rooms/aerie2_hold.lua). The
-- post-credits band beside THE NORTHREACH (road Lv 48-55, the Deep Rime 54-57): the hold Lv 55-58, HOLD MASTER BRISK 59-60.
-- Their teams are the montage's hunter POKeMON (HOUNDOOM, SKARMORY, TYRANITAR) and the drones' partners (MAGNETON,
-- ELECTRODE). Species by the disc's index; original data.
local HALL = "D1_labo_B1_bf"
return {
  kind = "trainers",
  ns = "cpaerie2",
  list = {
    { id = "vask", name = "cpaerie2.vask_name", model = "pkx_hunter_m_a1", stage = HALL, prize = 8200, intro = "vask_intro", after = "vask_after", beaten = "vask_beaten",
      mons = { { species = 229, level = 55 }, { species = 215, level = 55 }, { species = 82, level = 56 } } },    -- Houndoom, Sneasel, Magneton
    { id = "rhea", name = "cpaerie2.rhea_name", model = "pkx_hunter_f_a2", stage = HALL, prize = 8600, intro = "rhea_intro", after = "rhea_after", beaten = "rhea_beaten",
      mons = { { species = 227, level = 56 }, { species = 101, level = 56 }, { species = 205, level = 57 } } },   -- Skarmory, Electrode, Forretress
    { id = "brisk", name = "cpaerie2.brisk_name", model = "pkx_hunter_m_a1", stage = HALL, prize = 14000, boss = true, ai = 8, after = "brisk_after",
      mons = { { species = 229, level = 58, item = 200 }, { species = 227, level = 58 }, { species = 212, level = 59 }, { species = 248, level = 60, item = 142 } } },  -- Houndoom, Skarmory, Scizor, Tyranitar
    -- cpaerie2b: two STOWAWAYS on the research deck's north gallery (rooms/aerie2_deck.lua) - hunters who hid when the Rangers
    -- came aboard, still guarding the gallery's data stacks (Lv 57-58, between the hold and BRISK)
    { id = "juno", name = "cpaerie2.juno_name", model = "pkx_hunter_f_a2", stage = HALL, prize = 9000, intro = "juno_intro", after = "juno_after", beaten = "juno_beaten",
      mons = { { species = 110, level = 57 }, { species = 168, level = 57 }, { species = 169, level = 58 } } },   -- Weezing, Ariados, Crobat
    { id = "pike", name = "cpaerie2.pike_name", model = "pkx_hunter_m_a1", stage = HALL, prize = 9200, intro = "pike_intro", after = "pike_after", beaten = "pike_beaten",
      mons = { { species = 112, level = 57 }, { species = 76, level = 58 }, { species = 217, level = 58 } } },    -- Rhydon, Golem, Ursaring
  },
}
