-- COLOSSEUM+ round 9: GYM 3 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2) - original design data.
return {
  kind = "gym",
  id = "gym3",
  order = 3,
  title = "UNDER LAMP HALL",
  type = "GHOST",
  place = "M4_out",                 -- The Under (disc room, by reference): the door is in overlays/M4_out.lua
  room = "plus:gym3_hall",
  -- D-G1 (16.2): badge 2 + The Under visited (disc flag 1086, read only); hm.circuit_open still opens it for tests
  gate = { any = { { all = { { badges = 2 }, { discFlag = 1086 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym3.badge_name", color = { 120, 96, 168 } },
  hm = "flash",
  hmQuest = "hm_flash",
  leader = "gym3.odile",
  trainers = { "gym3.hand1", "gym3.hand2", "gym3.hand3" },
  levels = { 38, 44 },              -- round 9: the plan's 40-43 / 46 eased as gym 2's (playtest)
}
