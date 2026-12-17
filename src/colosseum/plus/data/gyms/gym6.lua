-- COLOSSEUM+ round 11: GYM 6 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2 / 16.16) - original design data.
return {
  kind = "gym",
  id = "gym6",
  order = 6,
  title = "WINDWARD GYM",
  type = "FLYING",
  place = "D2_out",                 -- Mt. Battle (disc room, by reference; 16.2 "Mt. Battle side trail"): the door is in overlays/D2_out_gym6.lua
  room = "plus:gym6_wind",
  -- D-G1 (16.2): gyms 5-8 open AFTER THE CREDITS; this one once the credits have rolled and badge 5 is held
  -- (credits + badge 5). `hm.circuit_open` (round 7's test flag) still opens it for tests.
  gate = { any = { { all = { { credits = true }, { badges = 5 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym6.badge_name", color = { 120, 180, 230 } },
  hm = "defog",                  -- the HM whose FIELD USE this badge allows; the HM itself is the reward of hm_defog
  hmQuest = "hm_defog",
  leader = "gym6.wren",
  trainers = { "gym6.hand1", "gym6.hand2", "gym6.hand3" },
  levels = { 61, 67 },
}
