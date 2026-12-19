-- COLOSSEUM+ LEGENDS round 7: side quest SQ21 "Duking's Ledger" (INV, chapter I3; COLOSSEUM_PLUS.md 4). WHIT says DUKING
-- wants Cipher's books from the mine. BRASK leaves his LEDGER on the deep lab's desk when he runs: where every POKeMON
-- went, and which Shadows his couriers carry about again. Back to WHIT -> DUKING has it copied into a map of Cipher's
-- courier runs: the RE-SNAG MAP (a key item: + row 0x7E62 through plus/legends/LegendKeys' key-item pattern). Its line is
-- the 3.7 rule in the player's hands: a Shadow knocked out instead of snagged turns up ONCE more with a later courier.
return {
  kind = "quest",
  id = "sq21",
  title = "Duking's Ledger",
  type = "side",
  chapter = "I3",
  offer = { flag = "i3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i3_lab", x = -104, z = -128, label = "sq21.where" },
  flags = { "ledger", "key", "done" },
  speakers = { whit = { name = "whit_name", npc = "i3_whit" } },
  legendKey = { item = "resnag_map", row = 0x7E62, quest = "sq21", keep = {} },
  steps = {
    { id = "ledger", text = "step_ledger", flag = "ledger", where = { room = "plus:i3_lab", x = -104, z = -128 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = -14, z = 196 } },
  },
  scripts = {
    -- BRASK's desk, once he has run
    ledger = function(p)
      if p.flag("ledger") then return end
      p.speaker(nil)
      if not p.flag("i3.beat_brask") then p.say("desk_locked"); return end
      p.setFlag("ledger"); p.setQuest("active")
      p.say("ledger_found")
    end,
    -- WHIT takes it to DUKING: a trigger round WHIT (overlays/M2_out_i3.lua) while the ledger is held
    hand_in = function(p)
      if p.flag("done") or not p.flag("ledger") then return end
      p.speaker("whit")
      p.say("whit_ledger")
      p.setFlag("key")
      p.say("got_map")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
