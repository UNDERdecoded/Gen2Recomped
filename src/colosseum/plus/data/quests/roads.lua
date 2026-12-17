-- COLOSSEUM+ OPEN ROAD, ROAD round 1: the scripts of the new road segments' stops (camps, the oasis rest
-- places: rest + save, 15.3 "Camp") and of R6's CIPHER CHECKPOINT #2 (road/RoadEvents stops the bike, this
-- runs on foot: lines, a + trainer battle, the + flag when cleared). Not a tracked quest (no offer: the
-- JOURNAL does not list it). Original lines only (text/en/roads.lua).
return {
  kind = "quest",
  id = "roads",
  title = "The open road",
  placeholder = true,
  flags = { "met_r4_keeper", "met_r4_well", "met_r5_keeper", "met_r6_keeper", "met_r8_guide", "met_r9_scout", "r6_block_cleared" },
  speakers = {
    r4_keeper = { name = "r4_keeper_name", npc = "r4_keeper" },
    r4_well = { name = "r4_well_name", npc = "r4_well" },
    r5_keeper = { name = "r5_keeper_name", npc = "r5_keeper" },
    r6_keeper = { name = "r6_keeper_name", npc = "r6_keeper" },
    r8_guide = { name = "r8_guide_name", npc = "r8_guide" },
    r9_scout = { name = "r9_scout_name", npc = "r9_scout" },
    r6_grunt = { name = "r6_grunt_name", npc = "r6_grunt" },
  },
  scripts = {
    talk_r4_keeper = function(p)
      p.speaker("r4_keeper")
      if not p.flag("met_r4_keeper") then
        p.say("r4_keeper_hello")
        p.setFlag("met_r4_keeper")
      else
        p.say("r4_keeper_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r4_keeper_bye")
    end,
    talk_r4_well = function(p)
      p.speaker("r4_well")
      if not p.flag("met_r4_well") then
        p.say("r4_well_hello")
        p.setFlag("met_r4_well")
      else
        p.say("r4_well_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r4_well_bye")
    end,
    talk_r5_keeper = function(p)
      p.speaker("r5_keeper")
      if not p.flag("met_r5_keeper") then
        p.say("r5_keeper_hello")
        p.setFlag("met_r5_keeper")
      else
        p.say("r5_keeper_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r5_keeper_bye")
    end,
    talk_r6_keeper = function(p)
      p.speaker("r6_keeper")
      if not p.flag("met_r6_keeper") then
        p.say("r6_keeper_hello")
        p.setFlag("met_r6_keeper")
      else
        p.say("r6_keeper_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r6_keeper_bye")
    end,
    talk_r8_guide = function(p)
      p.speaker("r8_guide")
      if not p.flag("met_r8_guide") then
        p.say("r8_guide_hello")
        p.setFlag("met_r8_guide")
      else
        p.say("r8_guide_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r8_guide_bye")
    end,
    talk_r9_scout = function(p)
      p.speaker("r9_scout")
      if not p.flag("met_r9_scout") then
        p.say("r9_scout_hello")
        p.setFlag("met_r9_scout")
      else
        p.say("r9_scout_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("r9_scout_bye")
    end,
    r6_roadblock = function(p)
      p.speaker("r6_grunt")
      if p.flag("r6_block_cleared") then p.say("r6_grunt_gone"); return end
      p.say("r6_grunt_stop")
      local r = p.trainer("r6_grunt")
      if r == "won" then
        p.say("r6_grunt_beaten")
        p.setFlag("r6_block_cleared")
      else
        p.say("r6_grunt_wins")
      end
    end,
    -- a signpost where a + town's road will branch off (its room is another round's; road/RoadFrame drops
    -- the door until that room exists)
    sign_ranch = function(p)
      p.say("sign_ranch")
    end,
  },
}
