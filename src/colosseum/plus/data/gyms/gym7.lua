-- COLOSSEUM+ round 11: GYM 7 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2 / 16.16) - original design data.
return {
  kind = "gym",
  id = "gym7",
  order = 7,
  title = "SALTWIND ICE HOUSE",
  type = "ICE",
  place = "plus:saltwind_cove",                 -- Saltwind Cove (a + town of the asset library): the building is added to rooms/saltwind_cove.lua by round 11
  room = "plus:gym7_ice",
  -- D-G1 (16.2): gyms 5-8 open AFTER THE CREDITS; this one once the credits have rolled and badge 6 is held
  -- (credits + badge 6). `hm.circuit_open` (round 7's test flag) still opens it for tests.
  gate = { any = { { all = { { credits = true }, { badges = 6 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym7.badge_name", color = { 160, 220, 240 } },
  hm = "dive",                  -- the HM whose FIELD USE this badge allows; the HM itself is the reward of hm_dive
  hmQuest = "hm_dive",
  leader = "gym7.maren",
  trainers = { "gym7.hand1", "gym7.hand2", "gym7.hand3" },
  levels = { 64, 70 },
}
