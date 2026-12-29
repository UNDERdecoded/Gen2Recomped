-- COLOSSEUM+ round 11: GYM 8 - the leader's script (battle, badge; the HM is the reward of the main quest hm_fly).
-- Original lines only (text/en/gym8.lua).
return {
  kind = "quest",
  id = "gym8",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Highmesa Wind Arena",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { credits = true }, { badges = 7 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "D1_out", label = "gym8.where" },
  flags = { "met_sayre" },
  speakers = { sayre = { name = "sayre_name", npc = "sayre" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "trial", text = "step_trial", flag = "trial" }, -- plus14
    { id = "seal", text = "step_seal", flag = "seal" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_hand4", text = "step_hand4", flag = "beat_hand4" },
    { id = "beat_sayre", text = "step_sayre", flag = "beat_sayre" },
  },
  scripts = {
    talk_sayre = function(p)
      p.speaker("sayre")
      if not p.hasBadge(8) then
        if not p.flag("met_sayre") then p.say("sayre_intro"); p.setFlag("met_sayre") else p.say("sayre_again") end
        if not p.yesno("sayre_ready") then p.say("sayre_later"); return end
        p.say("sayre_go")
        local r = p.trainer("sayre")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("sayre_beaten")
        p.speaker(nil)
        p.giveBadge(8, "badge_name")
        p.speaker("sayre")
        p.say("sayre_badge")
        p.say("sayre_hm")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("sayre_rematch_ask") then
          local r = p.trainer("sayre", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("sayre_after")
    end,
  },
}
