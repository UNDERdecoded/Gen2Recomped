-- COLOSSEUM+ LEGENDS round 28: side quest SQ13 "Ilka's Brother" (NPC, chapter I2; COLOSSEUM_PLUS.md 4 - Phenac, reward "trade:
-- Wingull"). ILKA's brother TOMAS keeps the Waterworks running now the pumps are back (I2 done): the cistern's grilles need a
-- POKeMON that swims. He trades his WINGULL "SKIPPER" for any WATER-type POKeMON of Lv 15 or more - the first IN-FIELD TRADE
-- (plus/trade/FieldTrade: p.trade; the WINGULL arrives as TOMAS's POKeMON, an outsider for the badge caps). Until Wes leaves
-- the room he can trade back (p.tradeUndo).
local TRADE = { id = "sq13_wingull", species = 309, level = 18, nickname = "SKIPPER", ot = "TOMAS", otId = 0x7E13,
  want = { type = "WATER", minLv = 15 }, pick = "pick", ask = "ask",
  lines = { last = "no_last", shadow = "no_shadow", egg = "no_egg", want = "no_want" } }
return {
  kind = "quest",
  id = "sq13",
  title = "Ilka's Brother",
  type = "side",
  chapter = "I2",
  TRADE = TRADE,
  offer = { flag = "i2.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i2_intake", x = 30, z = 144, label = "sq13.where" },
  giver = "tomas",
  flags = { "asked", "done" },
  speakers = { tomas = { name = "tomas_name", npc = "sq13_tomas" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i2_intake", x = 30, z = 144 } },
    { id = "trade", text = "step_trade", flag = "done", where = { room = "plus:i2_intake", x = 30, z = 144 } },
  },
  scripts = {
    talk_tomas = function(p)
      p.speaker("tomas")
      if p.flag("done") then
        -- a trade back while Wes is still in the room (the undo window)
        if p.tradeCanUndo and p.tradeCanUndo(TRADE.id) and p.yesno("undo_ask") then
          if p.tradeUndo(TRADE.id) then p.say("undone"); p.setFlag("done", false); p.setQuest("active"); return end
        end
        p.say("tomas_after"); return
      end
      if not p.flag("asked") then
        p.say("tomas_1"); p.say("tomas_2")
        p.setFlag("asked"); p.setQuest("active")
      end
      if not p.trade then p.say("tomas_wait"); return end
      p.say("tomas_offer")
      local r, m = p.trade(TRADE)
      if r == "traded" then
        p.speaker(nil); p.say("traded", { mon = "SKIPPER" })
        p.speaker("tomas"); p.say("tomas_thanks")
        p.setFlag("done"); p.setQuest("done")
      elseif r == "none" then
        p.say("tomas_wait")
      end
    end,
  },
}