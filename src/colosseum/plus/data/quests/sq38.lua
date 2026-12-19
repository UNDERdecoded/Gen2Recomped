-- COLOSSEUM+ LEGENDS round 11: side quest SQ38 "Under Market Debts" (NPC, chapter I7; COLOSSEUM_PLUS.md 4). MERRIT, who keeps
-- the books for the Under's back-street market, waits on the freight platform: FENN, a porter who ran up a slate at every
-- stall, stowed away on Vesk's freight to skip town. Wes finds him hiding in the cars' second car (plus:i7_cars); he gives
-- up the money he still has; back to MERRIT -> the MARKET CARD (a + key item, row 0x7E6C by plus/legends/LegendKeys'
-- pattern - owned = sq38.card; the stallholders' "friend of the market" card: its line in the bag, no shop discount
-- system yet) and a NUGGET.
return {
  kind = "quest",
  id = "sq38",
  title = "Under Market Debts",
  type = "side",
  chapter = "I7",
  offer = { flag = "i7.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i7_platform", x = -100, z = 150, label = "sq38.where" },
  giver = "merrit",
  flags = { "asked", "found", "card", "done" },
  speakers = { merrit = { name = "merrit_name", npc = "sq38_merrit" }, fenn = { name = "fenn_name", npc = "sq38_fenn" } },
  legendKey = { item = "market_card", row = 0x7E6C, quest = "sq38", keep = {} },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i7_platform", x = -100, z = 150 } },
    { id = "fenn", text = "step_fenn", flag = "found", where = { room = "plus:i7_cars", x = 34, z = -110 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i7_platform", x = -100, z = 150 } },
  },
  scripts = {
    talk_merrit = function(p)
      p.speaker("merrit")
      if p.flag("done") then p.say("merrit_after"); return end
      if p.flag("found") then
        p.say("merrit_paid")
        p.setFlag("card")
        p.speaker(nil); p.say("got_card")
        p.giveItem(110, 1) -- NUGGET (the disc's row)
        p.speaker("merrit"); p.say("merrit_bye")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("merrit_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      p.say("merrit_wait")
    end,
    talk_fenn = function(p)
      p.speaker("fenn")
      if not p.flag("asked") then p.say("fenn_shoo"); return end
      p.say("fenn_caught")
      p.setFlag("found")
      p.speaker(nil); p.say("fenn_pays")
    end,
  },
}
