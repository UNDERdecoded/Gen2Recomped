-- COLOSSEUM+ round 11: MAIN QUEST "The Sunken Net" - HM07 DIVE (16.3a). Giver: CORA, a Saltwind diver (a disc
-- character by reference, D-G7) on the cove's jetty. D-G6: a post-credits quest. The FLOE BADGE allows the field use.
-- Steps: talk to Cora -> gather three pieces of her torn net washed up around the cove -> beat the net thief who
-- took the rest -> back to Cora -> HM07.
return {
  kind = "quest",
  id = "hm_dive",
  title = "The Sunken Net",
  type = "main",
  offer = { credits = true },
  offerHint = "offer_hint",
  where = { room = "plus:saltwind_cove", label = "hm_dive.where" },
  giver = "cora",
  flags = { "asked", "net1", "net2", "net3", "done" },
  speakers = { cora = { name = "cora_name", npc = "cora" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "net1", text = "step_net1", flag = "net1" },
    { id = "net2", text = "step_net2", flag = "net2" },
    { id = "net3", text = "step_net3", flag = "net3" },
    { id = "thief", text = "step_thief", flag = "beat_thief" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_cora = function(p)
      p.speaker("cora")
      if p.flag("done") then
        p.say("cora_after")
        -- plus12 (user 2026-12-16): HM quest givers do not heal the party (the rest offer removed)
        return
      end
      if not p.flag("asked") then p.say("cora_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("net1") and p.flag("net2") and p.flag("net3") and p.flag("beat_thief")) then p.say("cora_waiting"); return end
      p.say("cora_thanks")
      p.speaker(nil)
      p.giveHm("dive")
      p.speaker("cora")
      p.say("cora_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    net1 = function(p) if p.flag("asked") and not p.flag("net1") then p.say("net_found"); p.setFlag("net1") end end,
    net2 = function(p) if p.flag("asked") and not p.flag("net2") then p.say("net_found"); p.setFlag("net2") end end,
    net3 = function(p) if p.flag("asked") and not p.flag("net3") then p.say("net_found"); p.setFlag("net3") end end,
  },
}
