-- COLOSSEUM+ round 9: MAIN QUEST "The Last Ferry" - HM04 SURF (16.3a). Giver: JOSS, Ilka's brother (a disc character
-- by reference, D-G7), at Phenac's reservoir edge. D-G6: it opens once Phenac's story reaches the Under's lab chain
-- (disc flag 1101, the same point as gym 4), not with the badge; the CURRENT BADGE allows the field use.
-- Steps: talk to Joss -> find the ferry POKeMON's whistle -> open the reservoir valve -> back to Joss: one ride -> HM04.
return {
  kind = "quest",
  id = "hm_surf",
  title = "The Last Ferry",
  type = "main",
  offer = { all = { { visited = "M1_out" }, { discFlag = 1101 } } },
  offerHint = "offer_hint",
  where = { room = "M1_out", label = "hm_surf.where" },
  giver = "joss",
  flags = { "asked", "whistle", "valve", "done" },
  speakers = { joss = { name = "joss_name", npc = "joss" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "whistle", text = "step_whistle", flag = "whistle" },
    { id = "valve", text = "step_valve", flag = "valve" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_joss = function(p)
      p.speaker("joss")
      if p.flag("done") then p.say("joss_after"); return end
      if not p.flag("asked") then p.say("joss_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("whistle") then p.say("joss_whistle"); return end
      if not p.flag("valve") then p.say("joss_valve"); return end
      p.say("joss_ride")
      p.speaker(nil)
      p.giveHm("surf")
      p.speaker("joss")
      p.say("joss_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    whistle = function(p) if p.flag("whistle") or not p.flag("asked") then return end; p.say("whistle_found"); p.setFlag("whistle") end,
    valve = function(p)
      if p.flag("valve") or not p.flag("asked") then return end
      if not p.flag("whistle") then p.say("valve_stuck"); return end
      if p.yesno("valve_ask") then p.say("valve_open"); p.setFlag("valve") end
    end,
  },
}
