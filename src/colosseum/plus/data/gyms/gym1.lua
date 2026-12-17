-- COLOSSEUM+ round 7: GYM 1 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2) - original design data.
return {
  kind = "gym",
  id = "gym1",
  order = 1,
  title = "PYRITE ORE HALL",
  type = "ROCK",
  place = "M2_out",                 -- Pyrite Town (disc room, by reference): the door is in overlays/M2_out.lua
  room = "plus:gym1_hall",
  -- round 8 (user decision D-G1): gyms 1-4 open BEFORE the credits, during the interludes; gym 1 once Wes has
  -- arrived in Pyrite and won the Pyrite Colosseum (disc flag 1033, chapter I3; read only - the story POINT stops at 1002 in a played save). `hm.circuit_open` (round 7's
  -- fixture flag) still opens it for tests.
  gate = { any = { { all = { { visited = "M2_out" }, { discFlag = 1033 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym1.badge_name", color = { 178, 96, 62 } },
  hm = "rock_smash",                -- the HM whose FIELD USE this badge allows; the HM itself is the main quest's reward
  hmQuest = "hm_rock_smash",        -- (user decision 2026-12-16: leaders never give HMs)
  leader = "gym1.brant",
  trainers = { "gym1.hand1", "gym1.hand2", "gym1.hand3" },
  levels = { 26, 32 },              -- round 8: before the credits (the party at Pyrite is about Lv 25-30)
}
