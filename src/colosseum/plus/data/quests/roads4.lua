-- COLOSSEUM+ OPEN ROAD, ROAD round 4: the scripts of R3 The Dust Road (the Train Wreck camp's rest + save, CIPHER CHECKPOINT
-- #1 - road/RoadEvents stops the bike, this runs on foot - and the Watchtower Mesa turn-off). Not a tracked quest (no
-- offer). Original lines only (text/en/roads4.lua).
return {
  kind = "quest",
  id = "roads4",
  title = "The open road (round 4)",
  placeholder = true,
  flags = { "met_r3_keeper", "r3_block_cleared" },
  speakers = {
    r3_keeper = { name = "r3_keeper_name", npc = "r3_keeper" },
    r3_grunt = { name = "r3_grunt_name", npc = "r3_grunt" },
  },
  scripts = {
    talk_r3_keeper = function(p)
      p.speaker("r3_keeper")
      if not p.flag("met_r3_keeper") then
        p.say("r3_keeper_hello")
        p.setFlag("met_r3_keeper")
      else
        p.say("r3_keeper_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r3_keeper_bye")
    end,
    r3_roadblock = function(p)
      p.speaker("r3_grunt")
      if p.flag("r3_block_cleared") then p.say("r3_grunt_gone"); return end
      p.say("r3_grunt_stop")
      local r = p.trainer("r3_grunt")
      if r == "won" then
        p.say("r3_grunt_beaten")
        p.setFlag("r3_block_cleared")
      else
        p.say("r3_grunt_wins")
      end
    end,
  },
}
