-- COLOSSEUM+ round 17: the trainers of chapter P2 "The Long Road" (new characters). P2's band 16-26 (10.4) against the
-- party after the opening (ESPEON 25 / UMBREON 26): 18-21. Stage: the disc's Outskirt Stand battle field (R1's own).
return {
  kind = "trainers",
  ns = "p2",
  list = {
    { id = "rider", name = "rider_name", model = "pkx_rider_m_a1", stage = "S1_out_bf", prize = 720, lose = "whiteout",
      intro = "rider_intro", after = "rider_lose", beaten = "rider_beaten",
      mons = { { species = 66, level = 19 }, { species = 74, level = 19 }, { species = 111, level = 20 } } },
    { id = "hiker", name = "hiker_name", model = "pkx_thief_m_a2", stage = "S1_out_bf", prize = 760, lose = "whiteout",
      intro = "hiker_intro", after = "hiker_lose", beaten = "hiker_beaten",
      mons = { { species = 27, level = 20 }, { species = 50, level = 20 }, { species = 104, level = 21 } } },
  },
}
