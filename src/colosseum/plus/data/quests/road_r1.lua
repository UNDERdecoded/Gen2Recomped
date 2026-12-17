-- COLOSSEUM+ OPEN ROAD, round 5: the scripts of road R1's relay-hut stop (a rest
-- and save point, 15.3 "Camp"). Not a quest the player tracks: it has no offer
-- and is never started, so the JOURNAL does not list it. Original lines only.
return {
  kind = "quest",
  id = "road_r1",
  title = "R1 The Long Road",
  placeholder = true,
  flags = { "met_keeper" },
  speakers = { keeper = { name = "keeper_name", npc = "relay_keeper" } },
  scripts = {
    talk_keeper = function(p)
      p.speaker("keeper")
      if not p.flag("met_keeper") then
        p.say("keeper_hello")
        p.setFlag("met_keeper")
      else
        p.say("keeper_again")
      end
      if p.yesno("keeper_rest") then
        p.heal()
        p.say("keeper_rested")
      end
      if p.yesno("keeper_save") then
        if p.save() then p.say("keeper_saved") else p.say("keeper_not_saved") end
      end
      p.say("keeper_bye")
    end,
  },
}
