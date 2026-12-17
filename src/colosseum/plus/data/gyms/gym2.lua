-- COLOSSEUM+ round 9: GYM 2 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2) - original design data.
return {
  kind = "gym",
  id = "gym2",
  order = 2,
  title = "STAND RAIL YARD",
  type = "STEEL",
  place = "S1_out",                 -- Outskirt Stand (disc room, by reference): the door is in overlays/S1_out.lua
  room = "plus:gym2_yard",
  -- user decision D-G1 (16.2): gyms 1-4 open during the journey; gym 2 once badge 1 is held and Wes has reached
  -- Mt. Battle (disc flag 1071, read only). `hm.circuit_open` (round 7's test flag) still opens it for tests.
  gate = { any = { { all = { { badges = 1 }, { discFlag = 1071 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym2.badge_name", color = { 120, 132, 150 } },
  hm = "strength",                  -- the HM whose FIELD USE this badge allows; the HM itself is OLD HENNICK's quest reward
  hmQuest = "hm_strength",
  leader = "gym2.hollis",
  trainers = { "gym2.hand1", "gym2.hand2", "gym2.hand3" },
  levels = { 28, 34 },              -- round 9 playtest (16.2's plan was 33-39): trainers 28-31, leader ace 34
}
