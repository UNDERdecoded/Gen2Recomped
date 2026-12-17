-- COLOSSEUM+ round 9: MAIN QUEST "Off the Rails" - how Wes gets HM02 STRENGTH (COLOSSEUM_PLUS.md 16.3a; user
-- decision 2026-12-16: HMs come from NPC main quests, never from leaders). Giver: OLD HENNICK, the Stand rail
-- yard's retired machinist (a disc character by reference, D-G7). D-G6: the quest opens once Wes is at Outskirt
-- Stand after its story has reached Mt. Battle (disc flag 1071) - not with the badge; the RIVET BADGE (gym 2)
-- still allows the field USE (G2). Steps: talk to Hennick -> three track bolts from three crates around the
-- Stand -> beat the scrap thief who wants them -> back to Hennick: the handcar goes back on its rails -> HM02.
return {
  kind = "quest",
  id = "hm_strength",
  title = "Off the Rails",
  type = "main",
  offer = { all = { { visited = "S1_out" }, { discFlag = 1071 } } },
  offerHint = "offer_hint",
  where = { room = "S1_out", label = "hm_strength.where" },
  giver = "hennick",
  flags = { "asked", "bolt1", "bolt2", "bolt3", "bolts", "done" },
  speakers = { hennick = { name = "hennick_name", npc = "hennick" }, thief = { name = "thief_name", npc = "scrap_thief" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "bolts", text = "step_bolts", flag = "bolts" },
    { id = "thief", text = "step_thief", flag = "beat_thief" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_hennick = function(p)
      p.speaker("hennick")
      if p.flag("done") then
        p.say("hennick_after")
        -- plus12 (user 2026-12-16): HM quest givers do not heal the party (the rest offer removed)
        return
      end
      if not p.flag("asked") then
        p.say("hennick_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("bolts") then
        local n = (p.flag("bolt1") and 1 or 0) + (p.flag("bolt2") and 1 or 0) + (p.flag("bolt3") and 1 or 0)
        p.say("hennick_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_thief") then p.say("hennick_thief"); return end
      p.say("hennick_thanks")
      p.say("hennick_rerail")
      p.speaker(nil)
      p.giveHm("strength")
      p.speaker("hennick")
      p.say("hennick_explain")
      p.setFlag("done")
      p.setQuest("done")
      p.say("hennick_bag") -- plus12 (user 2026-12-16): no heal from an HM quest giver (the shed rest removed)
    end,
    bolt1 = function(p) if p.flag("bolt1") then return end; p.say("bolt_found"); p.setFlag("bolt1"); if p.flag("bolt2") and p.flag("bolt3") then p.setFlag("bolts"); p.say("bolts_all") end end,
    bolt2 = function(p) if p.flag("bolt2") then return end; p.say("bolt_found"); p.setFlag("bolt2"); if p.flag("bolt1") and p.flag("bolt3") then p.setFlag("bolts"); p.say("bolts_all") end end,
    bolt3 = function(p) if p.flag("bolt3") then return end; p.say("bolt_found"); p.setFlag("bolt3"); if p.flag("bolt1") and p.flag("bolt2") then p.setFlag("bolts"); p.say("bolts_all") end end,
  },
}
