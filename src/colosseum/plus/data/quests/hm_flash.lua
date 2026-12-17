-- COLOSSEUM+ round 9: MAIN QUEST "Lamps of the Under" - HM03 FLASH (16.3a; user decision 2026-12-16). Giver: TAM, the
-- lamplighter's apprentice (a disc character by reference, D-G7), in the Under's market. D-G6: it opens when Wes
-- arrives in the Under (visited + disc flag 1086), not with the badge; the LANTERN BADGE allows the field use.
-- Steps: talk to Tam -> relight four dead lamps (A on each) -> find the stolen lamp oil (a peon's stash) -> back to Tam.
local ASKED = { flag = "hm_flash.asked" }
return {
  kind = "quest",
  id = "hm_flash",
  title = "Lamps of the Under",
  type = "main",
  offer = { discFlag = 1086 }, -- round 10: M4_out is never "visited" (not a world-map place); the Under's story flag alone
  offerHint = "offer_hint",
  where = { room = "M4_out", label = "hm_flash.where" },
  giver = "tam",
  flags = { "asked", "lamp1", "lamp2", "lamp3", "lamp4", "lamps", "oil", "done" },
  speakers = { tam = { name = "tam_name", npc = "tam" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "lamps", text = "step_lamps", flag = "lamps" },
    { id = "oil", text = "step_oil", flag = "oil" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_tam = function(p)
      p.speaker("tam")
      if p.flag("done") then p.say("tam_after"); return end
      if not p.flag("asked") then p.say("tam_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("lamps") and p.flag("oil")) then p.say(p.flag("lamps") and "tam_oil" or "tam_waiting"); return end
      p.say("tam_thanks")
      p.speaker(nil)
      p.giveHm("flash")
      p.speaker("tam")
      p.say("tam_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    lamp1 = function(p) if p.flag("lamp1") then return end; p.say("lamp_lit"); p.setFlag("lamp1"); if p.flag("lamp2") and p.flag("lamp3") and p.flag("lamp4") then p.setFlag("lamps"); p.say("lamps_all") end end,
    lamp2 = function(p) if p.flag("lamp2") then return end; p.say("lamp_lit"); p.setFlag("lamp2"); if p.flag("lamp1") and p.flag("lamp3") and p.flag("lamp4") then p.setFlag("lamps"); p.say("lamps_all") end end,
    lamp3 = function(p) if p.flag("lamp3") then return end; p.say("lamp_lit"); p.setFlag("lamp3"); if p.flag("lamp1") and p.flag("lamp2") and p.flag("lamp4") then p.setFlag("lamps"); p.say("lamps_all") end end,
    lamp4 = function(p) if p.flag("lamp4") then return end; p.say("lamp_lit"); p.setFlag("lamp4"); if p.flag("lamp1") and p.flag("lamp2") and p.flag("lamp3") then p.setFlag("lamps"); p.say("lamps_all") end end,
    oil = function(p) if p.flag("oil") or not p.flag("asked") then return end; p.say("oil_found"); p.setFlag("oil") end,
  },
}
