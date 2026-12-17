-- COLOSSEUM+ round 11: GYM 5 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2 / 16.16) - original design data.
return {
  kind = "gym",
  id = "gym5",
  order = 5,
  title = "EMBER STATION",
  type = "FIRE",
  place = "plus:cinderstep",        -- plus12: CINDERSTEP, the volcano town past Mt. Battle (rooms/cinderstep.lua: the building on its own terrace)
  room = "plus:gym5_ember",
  -- D-G1 (16.2): gyms 5-8 open AFTER THE CREDITS; this one once the credits have rolled and badge 4 is held
  -- (credits (disc flag 1144, PlusCond) + badge 4). `hm.circuit_open` (round 7's test flag) still opens it for tests.
  gate = { any = { { all = { { credits = true }, { badges = 4 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym5.badge_name", color = { 226, 96, 40 } },
  hm = "rock_climb",                  -- the HM whose FIELD USE this badge allows; the HM itself is the reward of hm_rock_climb
  hmQuest = "hm_rock_climb",
  leader = "gym5.tamar",
  trainers = { "gym5.hand1", "gym5.hand2", "gym5.hand3" },
  levels = { 58, 64 },
}
