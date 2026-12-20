-- COLOSSEUM+ POSTGAME round 2: SQ48 "Jory's Way Out" (side, E3; COLOSSEUM_PLUS.md 4 / 3.5 E3). Freed from the vault pens,
-- JORY asks one more thing: his GO-BAG, stuffed in his old locker in the hideout's bunk room (the locker of P1's SQ01). In it:
-- the gang's LEDGER - what SNAGEM stole and from where, three sealed vaults among it (the lead into E7 THE GOLEM VAULTS).
return {
  kind = "quest",
  id = "sq48",
  title = "Jory's Way Out",
  type = "side",
  chapter = "E3",
  offer = { flag = "e3.jory_free" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e3_hall", x = 34, z = -122, label = "sq48.where" },
  giver = "jory",
  flags = { "asked", "bag", "done" },
  speakers = { jory = { name = "jory_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e3_vault", x = -4, z = 30 } },
    { id = "bag", text = "step_bag", flag = "bag", where = { room = "plus:e3_hall", x = 34, z = -122 } },
  },
  scripts = {
    ask = function(p)
      if p.flag("asked") then return end
      p.speaker("jory"); p.say("jory_ask")
      p.setFlag("asked"); p.setQuest("active")
    end,
    locker = function(p)
      p.speaker(nil)
      if p.flag("bag") then return end
      p.say("locker")
      p.setFlag("bag")
      p.say("ledger")
      p.giveItem(110, 1) -- NUGGET (JORY's savings: "keep it")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
