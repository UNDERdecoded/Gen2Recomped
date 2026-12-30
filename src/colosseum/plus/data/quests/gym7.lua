-- COLOSSEUM+ round 11: GYM 7 - the leader's script (battle, badge; the HM is the reward of the main quest hm_dive).
-- Original lines only (text/en/gym7.lua).
return {
  kind = "quest",
  id = "gym7",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Saltwind Ice House",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { credits = true }, { badges = 6 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "plus:saltwind_cove", label = "gym7.where" },
  flags = { "met_maren" },
  speakers = { maren = { name = "maren_name", npc = "maren" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "snow", text = "step_snow", flag = "snow1" }, -- plus14
    { id = "icewalk", text = "step_icewalk", flag = "ice_walk" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_maren", text = "step_maren", flag = "beat_maren" },
  },
  scripts = {
    talk_maren = function(p)
      p.speaker("maren")
      if not p.hasBadge(7) then
        if not p.flag("met_maren") then p.say("maren_intro"); p.setFlag("met_maren") else p.say("maren_again") end
        if not p.yesno("maren_ready") then p.say("maren_later"); return end
        p.say("maren_go")
        local r = p.trainer("maren")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("maren_beaten")
        p.speaker(nil)
        p.giveBadge(7, "badge_name")
        p.speaker("maren")
        p.say("maren_badge")
        p.say("maren_hm")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("maren_rematch_ask") then
          local r = p.trainer("maren", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("maren_after")
    end,
  },
}
