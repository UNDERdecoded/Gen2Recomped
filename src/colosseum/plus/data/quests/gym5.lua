-- COLOSSEUM+ round 11: GYM 5 - the leader's script (battle, badge; the HM is the reward of the main quest hm_rock_climb).
-- Original lines only (text/en/gym5.lua).
return {
  kind = "quest",
  id = "gym5",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Ember Station",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { credits = true }, { badges = 4 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "plus:cinderstep", label = "gym5.where" }, -- plus12: moved from Mt. Battle to CINDERSTEP
  flags = { "met_tamar" },
  speakers = { tamar = { name = "tamar_name", npc = "tamar" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_tamar", text = "step_tamar", flag = "beat_tamar" },
  },
  scripts = {
    talk_tamar = function(p)
      p.speaker("tamar")
      if not p.hasBadge(5) then
        if not p.flag("met_tamar") then p.say("tamar_intro"); p.setFlag("met_tamar") else p.say("tamar_again") end
        if not p.yesno("tamar_ready") then p.say("tamar_later"); return end
        p.say("tamar_go")
        local r = p.trainer("tamar")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("tamar_beaten")
        p.speaker(nil)
        p.giveBadge(5, "badge_name")
        p.speaker("tamar")
        p.say("tamar_badge")
        p.say("tamar_hm")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("tamar_rematch_ask") then
          local r = p.trainer("tamar", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("tamar_after")
    end,
  },
}
