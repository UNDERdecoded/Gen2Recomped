-- COLOSSEUM+ round 7: GYM 1 - the leader's script (battle, STRATA BADGE; the ROCK SMASH HM is NOT his:
-- it is the reward of the main quest hm_rock_smash, user decision 2026-12-16). The three quarry hands use the generic + trainer flow (their beat flags open the hall's
-- barriers). Original lines only.
return {
  kind = "quest",
  id = "gym1",
  offerHint = "offer_hint", mailBody = "mail_open", -- cpsavemail1: hand-written journal/tracker line + the leader's own mail (was the generic circuit notice)
  title = "Pyrite Ore Hall",
  type = "main", -- cpqflow1: the League (main, 8 badges) needs every gym - story-required = MAIN tab (was "side")
  offer = { any = { { all = { { visited = "M2_out" }, { discFlag = 1033 } } }, { flag = "hm.circuit_open" } } }, -- cpsavemail1: the hall's own gate (gyms/gym1.lua; was the test flag only - gym 1 was never offered, so BRANT's mail never came)
  where = { room = "M2_out", label = "gym1.where" },
  flags = { "met_brant" },
  speakers = { brant = { name = "brant_name", npc = "brant" } },
  steps = {
    { id = "beat_hand1", text = "step_hand1", flag = "beat_hand1" },
    { id = "cavein", text = "step_cavein", flag = "cavein" }, -- plus14: the TYPE PUZZLE (ROCK) - the journal names the type
    { id = "beat_hand2", text = "step_hand2", flag = "beat_hand2" },
    { id = "beat_hand3", text = "step_hand3", flag = "beat_hand3" },
    { id = "beat_brant", text = "step_brant", flag = "beat_brant" },
  },
  scripts = {
    talk_brant = function(p)
      p.speaker("brant")
      if not p.hasBadge(1) then
        if not p.flag("met_brant") then p.say("brant_intro"); p.setFlag("met_brant") else p.say("brant_again") end
        if not p.yesno("brant_ready") then p.say("brant_later"); return end
        p.say("brant_go")
        local r = p.trainer("brant")
        if r ~= "won" then return end
        p.setQuest("active")
        p.say("brant_beaten")
        p.speaker(nil)
        p.giveBadge(1, "badge_name")
        p.speaker("brant")
        p.say("brant_badge")
        p.say("brant_mara") -- user decision 2026-12-16: leaders give badges only; the HM is a quest reward (hm_rock_smash)
        p.setQuest("done")
        return
      end
      -- after the badge: a daily rematch once the whole circuit is beaten
      if p.badges() >= 8 and p.var("rematch_day") ~= p.today() then
        if p.yesno("brant_rematch_ask") then
          local r = p.trainer("brant", { rematch = true })
          if r == "won" then p.setVar("rematch_day", p.today()) end
        end
        return
      end
      p.say("brant_after")
    end,
  },
}
