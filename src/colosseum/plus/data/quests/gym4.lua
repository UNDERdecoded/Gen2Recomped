-- COLOSSEUM+ round 9: GYM 4 - the leader's script (battle, CURRENT BADGE; SURF is the reward of her brother's main
-- quest hm_surf). Original lines only.
return {
  kind = "quest",
  id = "gym4",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Phenac Pump Hall",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { badges = 3 }, { discFlag = 1101 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "M1_out", label = "gym4.where" },
  flags = { "met_ilka" },
  speakers = { ilka = { name = "ilka_name", npc = "ilka" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "generator", text = "step_generator", flag = "power" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_ilka", text = "step_ilka", flag = "beat_ilka" },
  },
  scripts = {
    talk_ilka = function(p)
      p.speaker("ilka")
      if not p.hasBadge(4) then
        if not p.flag("met_ilka") then p.say("ilka_intro"); p.setFlag("met_ilka") else p.say("ilka_again") end
        if not p.yesno("ilka_ready") then p.say("ilka_later"); return end
        p.say("ilka_go")
        local r = p.trainer("ilka")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("ilka_beaten")
        p.speaker(nil)
        p.giveBadge(4, "badge_name")
        p.speaker("ilka")
        p.say("ilka_badge")
        p.say("ilka_brother")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("ilka_rematch_ask") then
          local r = p.trainer("ilka", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("ilka_after")
    end,
  },
}
