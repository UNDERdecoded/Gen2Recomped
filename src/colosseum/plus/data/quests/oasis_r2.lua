-- COLOSSEUM+ round 8: the wash-bend oasis's rest spot (a camp's rest + save, COLOSSEUM_PLUS.md 15.13). Not a
-- chapter: no offer, so the JOURNAL does not list it. Original lines only.
return {
  kind = "quest",
  id = "oasis_r2",
  title = "Wash-Bend Oasis",
  placeholder = true,
  flags = { "met_keeper" },
  speakers = { keeper = { name = "keeper_name", npc = "oasis_keeper" } },
  scripts = {
    talk_keeper = function(p)
      p.speaker("keeper")
      if not p.flag("met_keeper") then p.say("keeper_hello"); p.setFlag("met_keeper") else p.say("keeper_again") end
      if p.yesno("keeper_rest") then p.heal(); p.say("keeper_rested") end
      if p.yesno("keeper_save") then if p.save() then p.say("keeper_saved") else p.say("keeper_not_saved") end end
    end,
  },
}
