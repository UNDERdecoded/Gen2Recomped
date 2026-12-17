-- COLOSSEUM+ round 11: MAIN QUEST "Survey Lines" - HM05 ROCK CLIMB (16.3a). Giver: PELL, the Ember Station's
-- geologist (a disc character by reference, D-G7), outside the station at Mt. Battle. D-G6: a post-credits quest -
-- it opens once the credits have rolled and Wes is at Mt. Battle; the CINDER BADGE allows the field use.
-- Steps: talk to Pell -> drive survey stakes at the three marked spots around Mt. Battle's plaza -> back to Pell -> HM05.
return {
  kind = "quest",
  id = "hm_rock_climb",
  title = "Survey Lines",
  type = "main",
  offer = { credits = true },
  offerHint = "offer_hint",
  where = { room = "plus:cinderstep", label = "hm_rock_climb.where" }, -- plus12: PELL moved with the station to CINDERSTEP
  giver = "pell",
  flags = { "asked", "stake1", "stake2", "stake3", "done" },
  speakers = { pell = { name = "pell_name", npc = "pell" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "stake1", text = "step_stake1", flag = "stake1" },
    { id = "stake2", text = "step_stake2", flag = "stake2" },
    { id = "stake3", text = "step_stake3", flag = "stake3" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_pell = function(p)
      p.speaker("pell")
      if p.flag("done") then
        p.say("pell_after")
        -- plus12 (user 2026-12-16): HM quest givers do not heal the party (the rest offer removed)
        return
      end
      if not p.flag("asked") then p.say("pell_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("stake1") and p.flag("stake2") and p.flag("stake3")) then p.say("pell_waiting"); return end
      p.say("pell_thanks")
      p.speaker(nil)
      p.giveHm("rock_climb")
      p.speaker("pell")
      p.say("pell_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    stake1 = function(p) if p.flag("asked") and not p.flag("stake1") then p.say("stake_set"); p.setFlag("stake1") end end,
    stake2 = function(p) if p.flag("asked") and not p.flag("stake2") then p.say("stake_set"); p.setFlag("stake2") end end,
    stake3 = function(p) if p.flag("asked") and not p.flag("stake3") then p.say("stake_set"); p.setFlag("stake3") end end,
  },
}
