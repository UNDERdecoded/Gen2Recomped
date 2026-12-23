-- COLOSSEUM+ round 17: side quest SQ03 "Dig Them Out" (RES, chapter P2; COLOSSEUM_PLUS.md 4). At the SABLE DRIFT on R1
-- two more of the convoy's vehicles are buried to the axles - NESS's van and old TOMAS's water cart. Wes digs both out
-- (their sand drifts: walk up + YES). Reward: POTION x3 (TOMAS). The lead truck is the main quest's (p2.dug).
return {
  kind = "quest",
  id = "sq03",
  title = "Dig Them Out",
  type = "side",
  chapter = "P2",
  offer = { flag = "p2.drift" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 40, z = 2560, label = "sq03.where" },
  flags = { "van", "cart", "done" },
  speakers = { ness = { name = "ness_name", npc = "sq03_ness" }, tomas = { name = "tomas_name", npc = "sq03_tomas" } },
  steps = {
    { id = "van", text = "step_van", flag = "van", where = { room = "plus:road_r1", x = 81, z = 2442 } }, -- sanddig1: the marker on the van's drift
    { id = "cart", text = "step_cart", flag = "cart", where = { room = "plus:road_r1", x = -32, z = 2622 } }, -- sanddig1: the marker on the cart's drift
    { id = "done", text = "step_done", flag = "done", where = { room = "plus:road_r1", x = -52, z = 2566 } }, -- sanddig1: at TOMAS
  },
  scripts = {
    talk_ness = function(p)
      p.speaker("ness")
      if p.flag("van") then p.say("ness_after") else p.say("ness_help"); if p.quest() ~= "active" then p.setQuest("active") end end
    end,
    talk_tomas = function(p)
      p.speaker("tomas")
      if p.flag("done") then p.say("tomas_after"); return end
      if p.flag("van") and p.flag("cart") then
        p.say("tomas_thanks")
        p.speaker(nil); p.giveItem(13, 3)
        p.setFlag("done"); p.setQuest("done")
        return
      end
      p.say("tomas_help")
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
    dig_van = function(p)
      if p.flag("van") then return end
      p.speaker(nil)
      if not p.yesno("dig_ask") then return end
      p.lock()
      if p.dig then p.dig("p2_drift_ness") end -- sanddig1: Wes digs, the mound sinks away (plus/desert/SandDrift1)
      p.setFlag("van")
      p.say("dig_van")
      p.unlock()
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
    dig_cart = function(p)
      if p.flag("cart") then return end
      p.speaker(nil)
      if not p.yesno("dig_ask") then return end
      p.lock()
      if p.dig then p.dig("p2_drift_tomas") end -- sanddig1: Wes digs, the mound sinks away (plus/desert/SandDrift1)
      p.setFlag("cart")
      p.say("dig_cart")
      p.unlock()
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
  },
}
