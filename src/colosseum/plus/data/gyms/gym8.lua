-- COLOSSEUM+ round 11: GYM 8 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2 / 16.16) - original design data.
return {
  kind = "gym",
  id = "gym8",
  order = 8,
  title = "HIGHMESA WIND ARENA",
  type = "DRAGON",
  place = "D1_out",                 -- the Cipher Lab's mesa (disc room D1_out, by reference): the door is in overlays/D1_out_gym8.lua
  room = "plus:gym8_arena",
  -- D-G1 (16.2): gyms 5-8 open AFTER THE CREDITS; this one once the credits have rolled and badge 7 is held
  -- (credits + badge 7). `hm.circuit_open` (round 7's test flag) still opens it for tests.
  gate = { any = { { all = { { credits = true }, { badges = 7 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym8.badge_name", color = { 150, 110, 220 } },
  hm = "fly",                  -- the HM whose FIELD USE this badge allows; the HM itself is the reward of hm_fly
  hmQuest = "hm_fly",
  leader = "gym8.sayre",
  trainers = { "gym8.hand1", "gym8.hand2", "gym8.hand3", "gym8.hand4" },
  levels = { 67, 74 },
}
