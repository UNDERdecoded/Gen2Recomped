-- COLOSSEUM+ LEGENDS round 8: side quest SQ07 "Courier's Errand" (DEL, chapter I1; COLOSSEUM_PLUS.md 4). ODELL, Phenac's
-- postmaster (new character; a disc character row by reference), kept CORRA's ROUTE BOOK when her cart came in from the
-- Outskirt Stand - she left it on his counter in the fuss over the stolen crate. Carried back to CORRA (a trigger round her,
-- as SQ21's hand-in) she marks her run - Outskirt Stand, Phenac, Pyrite - in Wes's journal ("Corra's route") and pays with
-- two SUPER POTIONS.
return {
  kind = "quest",
  id = "sq07",
  title = "Courier's Errand",
  type = "side",
  chapter = "I1",
  offer = { flag = "i1.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -110, z = 200, label = "sq07.where" },
  giver = "odell",
  flags = { "asked", "book", "route", "done" },
  speakers = { odell = { name = "odell_name", npc = "sq07_odell" }, corra = { name = "corra_name", npc = "i1_corra" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = -110, z = 200 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = 116, z = 296 } },
  },
  scripts = {
    talk_odell = function(p)
      p.speaker("odell")
      if p.flag("done") then p.say("odell_after"); return end
      if p.flag("book") then p.say("odell_wait"); return end
      p.say("odell_ask")
      p.setFlag("asked"); p.setFlag("book"); p.setQuest("active")
      p.speaker(nil); p.say("got_book")
    end,
    -- at CORRA with the book (overlays/M1_out_i1.lua's trigger round her)
    hand_in = function(p)
      if p.flag("done") or not p.flag("book") then return end
      p.speaker("corra")
      p.say("corra_book")
      p.setFlag("route")
      p.speaker(nil); p.say("got_route")
      p.giveItem(22, 2) -- SUPER POTION x2 (the disc's row)
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
