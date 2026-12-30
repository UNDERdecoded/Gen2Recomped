-- COLOSSEUM+ round 9: GYM 3 - the leader's script (battle, LANTERN BADGE; FLASH is the reward of the lamplighter's
-- apprentice's main quest hm_flash). Original lines only.
return {
  kind = "quest",
  id = "gym3",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Under Lamp Hall",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { badges = 2 }, { discFlag = 1086 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "M4_out", label = "gym3.where" },
  flags = { "met_odile" },
  speakers = { odile = { name = "odile_name", npc = "odile" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "crystals", text = "step_crystals", flag = "cr_c" }, -- plus14
    { id = "ghost", text = "step_ghost", flag = "ghost_path" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_odile", text = "step_odile", flag = "beat_odile" },
  },
  scripts = {
    talk_odile = function(p)
      p.speaker("odile")
      if not p.hasBadge(3) then
        if not p.flag("met_odile") then p.say("odile_intro"); p.setFlag("met_odile") else p.say("odile_again") end
        if not p.yesno("odile_ready") then p.say("odile_later"); return end
        p.say("odile_go")
        local r = p.trainer("odile")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("odile_beaten")
        p.speaker(nil)
        p.giveBadge(3, "badge_name")
        p.speaker("odile")
        p.say("odile_badge")
        p.say("odile_apprentice")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("odile_rematch_ask") then
          local r = p.trainer("odile", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("odile_after")
    end,
  },
}
