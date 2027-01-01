-- ROADS-KIT (roadkit1): side quest "The Courier's Boat" (R5): MARL's boat broke loose and drifted into DRIFT HOLLOW, a place only the river
-- reaches (SURF). Bring his mail bag back. Reward: TM18 (RAIN DANCE) and a NUGGET.
return {
  kind = "quest", id = "rk2", title = "The Courier's Boat", type = "side",
  where = { room = "plus:road_r5", x = -1960, z = 11720, label = "rk2.where" },
  giver = "marl",
  flags = { "asked", "bag", "paid", "done" },
  speakers = { marl = { name = "marl_name", npc = "rk_r5_marl" } },
  steps = {
    { id = "find", text = "step_find", flag = "bag" },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r5", x = -1960, z = 11720 } },
  },
  scripts = {
    talk_marl = function(p)
      p.speaker("marl")
      if p.flag("done") then p.say("marl_done"); return end
      if not p.flag("asked") then p.say("marl_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("bag") then p.say("marl_wait"); return end
      p.say("marl_thanks")
      if not p.flag("paid") then if p.giveItem(288 + 18, 1) then p.setFlag("paid") else p.say("bag_full"); return end end
      if p.giveItem(110, 1) then p.setFlag("done"); p.setQuest("done") else p.say("bag_full") end
    end,
    bag = function(p)
      if p.flag("bag") then return end
      p.speaker(nil); p.say("bag_found"); p.setFlag("bag")
    end,
  },
}
