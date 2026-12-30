-- COLOSSEUM+ round 9: GYM 2 - the leader's script (battle, RIVET BADGE; the STRENGTH HM is NOT his: it is
-- the reward of OLD HENNICK's main quest hm_strength, user decision 2026-12-16). The three yard workers use
-- the generic + trainer flow (their beat flags open the leader's barrier). Original lines only.
return {
  kind = "quest",
  id = "gym2",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Stand Rail Yard",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { badges = 1 }, { discFlag = 1071 } } }, { flag = "hm.circuit_open" } } },
  where = { room = "S1_out", label = "gym2.where" },
  flags = { "met_hollis", "cache" },
  speakers = { hollis = { name = "hollis_name", npc = "hollis" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "plate", text = "step_plate", flag = "plate" }, -- plus14
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_hollis", text = "step_hollis", flag = "beat_hollis" },
  },
  scripts = {
    talk_hollis = function(p)
      p.speaker("hollis")
      if not p.hasBadge(2) then
        if not p.flag("met_hollis") then p.say("hollis_intro"); p.setFlag("met_hollis") else p.say("hollis_again") end
        if not p.yesno("hollis_ready") then p.say("hollis_later"); return end
        p.say("hollis_go")
        local r = p.trainer("hollis")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("hollis_beaten")
        p.speaker(nil)
        p.giveBadge(2, "badge_name")
        p.speaker("hollis")
        p.say("hollis_badge")
        p.say("hollis_hennick") -- leaders give badges only; STRENGTH is OLD HENNICK's quest reward (hm_strength)
        p.setQuest("done")
        return
      end
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("hollis_rematch_ask") then
          local r = p.trainer("hollis", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("hollis_after")
    end,
    -- the tool chest behind the STRENGTH boulder (a METAL COAT, once)
    cache = function(p)
      if p.flag("cache") then p.say("cache_empty"); return end
      p.say("cache_found")
      p.giveItem(199, 1)
      p.setFlag("cache")
    end,
  },
}
