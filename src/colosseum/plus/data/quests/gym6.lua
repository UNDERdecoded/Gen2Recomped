-- COLOSSEUM+ round 11: GYM 6 - the leader's script (battle, badge; the HM is the reward of the main quest hm_defog).
-- Original lines only (text/en/gym6.lua).
return {
  kind = "quest",
  id = "gym6",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Windward Gym",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { credits = true }, { badges = 5 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "D2_out", label = "gym6.where" },
  flags = { "met_wren" },
  speakers = { wren = { name = "wren_name", npc = "wren" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "rope", text = "step_rope", flag = "rope" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_wren", text = "step_wren", flag = "beat_wren" },
  },
  scripts = {
    talk_wren = function(p)
      p.speaker("wren")
      if not p.hasBadge(6) then
        if not p.flag("met_wren") then p.say("wren_intro"); p.setFlag("met_wren") else p.say("wren_again") end
        if not p.yesno("wren_ready") then p.say("wren_later"); return end
        p.say("wren_go")
        local r = p.trainer("wren")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("wren_beaten")
        p.speaker(nil)
        p.giveBadge(6, "badge_name")
        p.speaker("wren")
        p.say("wren_badge")
        p.say("wren_hm")
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("wren_rematch_ask") then
          local r = p.trainer("wren", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("wren_after")
    end,
  },
}
