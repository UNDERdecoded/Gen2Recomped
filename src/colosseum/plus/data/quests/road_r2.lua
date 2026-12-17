-- COLOSSEUM+ OPEN ROAD, round 6: the scripts of road R2 - its camp stop (rest + save) and the
-- first STORY ROAD EVENT, a Cipher roadblock (road/RoadEvents stops the bike, this script runs
-- on foot: lines, a + trainer battle through PlusBattle, the + flag when it is cleared).
-- A prototype, not a chapter: no offer, so the JOURNAL does not list it. Original lines only.
return {
  kind = "quest",
  id = "road_r2",
  title = "R2 The Wash Road",
  placeholder = true,
  flags = { "met_camper", "block_cleared" },
  speakers = {
    camper = { name = "camper_name", npc = "wash_camper" },
    grunt = { name = "grunt_name", npc = "block_grunt" },
  },
  scripts = {
    talk_camper = function(p)
      p.speaker("camper")
      if not p.flag("met_camper") then
        p.say("camper_hello")
        p.setFlag("met_camper")
      else
        p.say("camper_again")
      end
      if p.yesno("camper_rest") then
        p.heal()
        p.say("camper_rested")
      end
      if p.yesno("camper_save") then
        if p.save() then p.say("camper_saved") else p.say("camper_not_saved") end
      end
      if not p.flag("block_cleared") then p.say("camper_warn") end
    end,
    roadblock = function(p)
      p.speaker("grunt")
      if p.flag("block_cleared") then p.say("grunt_gone"); return end
      p.say("grunt_stop")
      local r = p.trainer("cipher_grunt")
      if r == "won" then
        p.say("grunt_beaten")
        p.setFlag("block_cleared")
      else
        p.say("grunt_wins")
      end
    end,
  },
}
