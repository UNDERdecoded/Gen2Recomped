-- COLOSSEUM+ round 9: GYM 4 of the ORRE GYM CIRCUIT (COLOSSEUM_PLUS.md 16.2) - original design data.
return {
  kind = "gym",
  id = "gym4",
  order = 4,
  title = "PHENAC PUMP HALL",
  type = "ELECTRIC",
  place = "M1_out",                 -- Phenac City (disc room, by reference): the door is in overlays/M1_out_gym4.lua
  room = "plus:gym4_pumps",
  -- D-G1 (16.2): badge 3 + the Under's lab chain (disc flag 1101, read only; before Realgam)
  gate = { any = { { all = { { badges = 3 }, { discFlag = 1101 } } }, { flag = "hm.circuit_open" } } },
  badge = { name = "gym4.badge_name", color = { 230, 196, 60 } },
  hm = "surf",
  hmQuest = "hm_surf",
  leader = "gym4.ilka",
  trainers = { "gym4.hand1", "gym4.hand2", "gym4.hand3" },
  levels = { 43, 49 },              -- round 9: the plan's 45-48 / 51 eased as gym 2's (playtest)
}
