-- COLOSSEUM+ POSTGAME round 2: SQ44 "Rebuilding Phenac" (side, E1; COLOSSEUM_PLUS.md 4 / 3.5 E1). After the tower, Orre
-- rebuilds: FOREMAN BEMAN in Pyrite's north yard has a crate of SPAN BOLTS for Phenac's canal bridge that nobody will carry
-- past the squad's patrols. Wes takes it to MASON ODA by Phenac's canal and brings back her receipt (a DELivery).
return {
  kind = "quest",
  id = "sq44",
  title = "Rebuilding Phenac",
  type = "side",
  chapter = "E1",
  offer = { flag = "e1.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 20, z = -250, label = "sq44.where" },
  giver = "beman",
  flags = { "asked", "delivered", "done" },
  speakers = { beman = { name = "beman_name", npc = "sq44_beman" }, oda = { name = "oda_name", npc = "sq44_oda" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 20, z = -250 } },
    { id = "deliver", text = "step_deliver", flag = "delivered", where = { room = "M1_out", x = 44, z = 280 } }, -- townfit2: follows ODA (was -10,300)
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = 20, z = -250 } },
  },
  scripts = {
    talk_beman = function(p)
      p.speaker("beman")
      if p.flag("done") then p.say("beman_after"); return end
      if p.flag("delivered") then
        p.say("beman_paid")
        p.giveItem(110, 2) -- NUGGET x2 (the bridge fund's pay)
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if p.flag("asked") then p.say("beman_wait"); return end
      p.say("beman_ask")
      if not p.yesno("beman_yesno") then p.say("beman_no"); return end
      p.setFlag("asked"); p.setQuest("active")
      p.speaker(nil); p.say("got_crate")
    end,
    talk_oda = function(p)
      p.speaker("oda")
      if p.flag("delivered") then p.say("oda_after"); return end
      if not p.flag("asked") then p.say("oda_idle"); return end
      p.say("oda_got")
      p.setFlag("delivered")
    end,
  },
}
