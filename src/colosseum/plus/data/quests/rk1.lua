-- ROADS-KIT (roadkit1): side quest "The Light Friend" (R1, THE GREEN BOWL): JORUN the hermit's HOPPIP blew over the wall in a storm; it sits behind
-- the Verge Falls. Bring word to it and it floats home. Reward: TM19 (GIGA DRAIN), found nowhere else.
return {
  kind = "quest",
  id = "rk1",
  title = "The Light Friend",
  type = "side",
  where = { room = "plus:road_r1", x = -2700, z = 8384, label = "rk1.where" },
  giver = "jorun",
  flags = { "asked", "home", "done" },
  speakers = { jorun = { name = "jorun_name", npc = "rk_r1_jorun" } },
  steps = {
    { id = "find", text = "step_find", flag = "home" },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r1", x = -2700, z = 8384 } },
  },
  scripts = {
    talk_jorun = function(p)
      p.speaker("jorun")
      if p.flag("done") then p.say("jorun_done"); return end
      if not p.flag("asked") then p.say("jorun_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("home") then p.say("jorun_wait"); return end
      p.say("jorun_thanks")
      if p.giveItem(288 + 19, 1) then p.setFlag("done"); p.setQuest("done") else p.say("bag_full") end
    end,
    friend = function(p)
      if p.flag("home") then return end
      p.speaker(nil)
      p.say("friend_see")
      if not p.yesno("friend_ask") then return end
      p.setFlag("home")
      p.say("friend_go")
    end,
  },
}
