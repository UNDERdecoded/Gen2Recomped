-- ROADS-KIT (roadkit1): side quest "The Guest in the Shrine" (R5): ODELL of THE OLD ORCHARD tells of a shrine behind a waterfall and the guest in it
-- (a one-off DRAGONAIR behind the Ridge Falls). Seen it: he gives MYSTIC WATER's cousin, a LUCKY find: TM11 (SUNNY DAY) for his trees' sake.
return {
  kind = "quest", id = "rk3", title = "The Guest in the Shrine", type = "side",
  where = { room = "plus:road_r5", x = 2720, z = 14860, label = "rk3.where" },
  giver = "odell",
  flags = { "asked", "seen", "guest", "guest_rest", "done" },
  speakers = { odell = { name = "odell_name", npc = "rk_r5_odell" } },
  steps = {
    { id = "see", text = "step_see", flag = "seen" },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r5", x = 2720, z = 14860 } },
  },
  scripts = {
    talk_odell = function(p)
      p.speaker("odell")
      if p.flag("done") then p.say("odell_done"); return end
      if not p.flag("asked") then p.say("odell_ask"); p.setFlag("asked"); p.setQuest("active"); if not p.flag("seen") then return end end
      if not p.flag("seen") then p.say("odell_wait"); return end
      p.say("odell_thanks")
      if p.giveItem(288 + 11, 1) then p.setFlag("done"); p.setQuest("done") else p.say("bag_full") end
    end,
    guest = function(p)
      if p.flag("guest") then return end
      p.speaker(nil)
      if p.flag("guest_rest") then p.say("guest_gone"); p.setFlag("guest_rest", false); return end
      p.say("guest_see"); p.setFlag("seen")
      if not p.yesno("guest_ask") then return end
      local r = p.wild("roadkit.r5_guest")
      p.speaker(nil)
      if r == "caught" then p.setFlag("guest"); p.say("guest_joined"); return end
      p.setFlag("guest_rest"); p.say("guest_left")
    end,
  },
}
