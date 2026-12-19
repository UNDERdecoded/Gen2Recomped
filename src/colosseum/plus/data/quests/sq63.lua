-- COLOSSEUM+ UMBRAL round 3: side quest SQ63 "After the Gold" (chapter E17; COLOSSEUM_PLUS.md 4 / 21.8). Once the Works have
-- fallen (and her pages are dealt with, or were never found), TAMSIN wants to see where the light the Works were broken with
-- comes from: AGATE's RELIC STONE. Meet her at the stone (overlays/M3_shrine_1F_e17.lua): she thanks the POKeMON that
-- glowed - a GLOW GIFT of 500 to every LIGHT POKeMON in the party (plus/light/LightField.award through p.lightAward, LIGHT's
-- own write call; read through p.lightTiers).
return {
  kind = "quest",
  id = "sq63",
  title = "After the Gold",
  type = "side",
  chapter = "E17",
  offer = { flag = "e17.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = -16, z = 34, label = "sq63.where" },
  giver = "tamsin",
  flags = { "asked", "done" },
  speakers = { tamsin = { name = "tamsin_name", npc = "sq63_tamsin" }, tamsin_stone = { name = "tamsin_name", npc = "sq63_tamsin_stone" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D1_out", x = 122, z = 230 } },
    { id = "stone", text = "step_stone", flag = "done", where = { room = "M3_shrine_1F", x = -16, z = 34 } },
  },
  scripts = {
    -- TAMSIN on the mesa: the ask
    talk_tamsin = function(p)
      p.speaker("tamsin")
      if p.flag("asked") then p.say("tamsin_go"); return end
      p.say("tamsin_ask")
      p.setFlag("asked"); p.setQuest("active")
      p.say("tamsin_go")
    end,
    -- TAMSIN at the Relic Stone: the Glow gift to every LIGHT POKeMON in the party
    talk_stone = function(p)
      p.speaker("tamsin_stone")
      if p.flag("done") then p.say("stone_after"); return end
      p.say("stone_hello")
      local tiers = p.lightTiers and p.lightTiers() or {}
      local n = 0
      for i, t in ipairs(tiers) do
        if t >= 1 then
          local got = p.lightAward and p.lightAward(500, "sq63", i) or 0
          if (got or 0) > 0 then n = n + 1 end
        end
      end
      p.speaker(nil)
      p.say(n > 0 and "gift" or "gift_none", { n = n })
      p.speaker("tamsin_stone"); p.say("stone_thanks")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
