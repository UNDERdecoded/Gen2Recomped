-- COLOSSEUM+ LEGENDS round 17: side quest SQ59 "Pump Signature" (chapter E10 - the FOUNDING; COLOSSEUM_PLUS.md 3.6 / 4). With
-- PHENAC's FIRST PUMP drawing at last, ORVAL - the young engineer, ILKA's grandfather - asks the stranger who fixed it to
-- leave a mark on the maker's plate ("a pump should know who woke it"). Wes cuts the hourglass in a ring of leaves: CELEBI's
-- shape and the TIME GROVE's - the mark I2's ILKA found on the old pump and could never place (the I2 loop closed; nothing
-- in a main-story room changes). ORVAL's thanks: a rare item. (ORVAL's own talk is e10's: once the pump draws he asks for
-- the mark; the plate trigger opens then.)
return {
  kind = "quest",
  id = "sq59",
  title = "Pump Signature",
  type = "side",
  chapter = "E10",
  offer = { flag = "e10.valve" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e10_ranch", x = 26, z = -56, label = "sq59.where" },
  giver = "orval",
  flags = { "asked", "marked", "done" },
  speakers = { orval = { name = "orval_name", npc = "e10_orval" } },
  steps = {
    { id = "mark", text = "step_mark", flag = "marked", where = { room = "plus:e10_ranch", x = 0, z = -8 } },
  },
  scripts = {
    -- the maker's plate (ORVAL asks for the mark once the pump draws - e10's talk_orval): the mark, ORVAL's thanks, the item
    plate = function(p)
      p.speaker(nil)
      if p.flag("marked") then p.say("plate_marked"); return end
      p.say("plate_look")
      if not p.yesno("plate_ask") then return end
      p.setFlag("asked"); p.setFlag("marked")
      if p.scenePlay then
        p.scenePlay(nil, {
          { on = "rn_pump", frame = "close", from = 0, elev = 8, secs = 1.6, say = "plate_cut" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_mark", who = "rui" },
        })
      else p.say("plate_cut") end
      p.speaker("orval")
      p.say("orval_thanks")
      p.giveItem(200, 1) -- LEFTOVERS
      p.setFlag("done"); p.setQuest("done")
      p.say("orval_keep")
    end,
  },
}
