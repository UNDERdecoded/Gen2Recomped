-- COLOSSEUM+ LEGENDS round 10: side quest SQ35 "Lost Hiker" (RES, chapter I6; COLOSSEUM_PLUS.md 4). DUNN, a mesa hiker, came
-- down the cliff path into the relay station's yard to shelter from a dust storm and is stuck on the east LEDGE: the
-- maintenance catwalk to it rusted through (TYPE PUZZLE: STEEL - a STEEL-type POKeMON braces a plate across; the ORRE
-- RANGERS' loan MAGNEMITE otherwise). Reached, he thanks Wes with the SWABLU that kept him company up there (a gift: party,
-- or the PC when the party is full).
return {
  kind = "quest",
  id = "sq35",
  title = "Lost Hiker",
  type = "side",
  chapter = "I6",
  offer = { flag = "i6.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i6_yard", x = 150, z = -60, label = "sq35.where" },
  giver = "dunn",
  flags = { "asked", "plate", "done" },
  speakers = { dunn = { name = "dunn_name", npc = "sq35_dunn" } },
  steps = {
    { id = "call", text = "step_call", flag = "asked", where = { room = "plus:i6_yard", x = 100, z = -20 } },
    { id = "plate", text = "step_plate", flag = "plate", where = { room = "plus:i6_yard", x = 120, z = -60 } },
    { id = "dunn", text = "step_dunn", flag = "done", where = { room = "plus:i6_yard", x = 160, z = -70 } },
  },
  typePuzzles = {
    { id = "ledge", wired = true, obstacle = "sq35_plate", type = "STEEL", room = "plus:i6_yard", at = "the rusted catwalk to the yard's east ledge",
      what = "a STEEL-type POKeMON braces a steel plate across the gap: the ledge is in reach", alt = "no STEEL type: the loan POKeMON" },
  },
  scripts = {
    -- DUNN's call from the ledge (the yard side)
    call = function(p)
      if p.flag("asked") then return end
      p.setFlag("asked"); p.setQuest("active")
      p.speaker("dunn"); p.say("dunn_call")
    end,
    talk_dunn = function(p)
      p.speaker("dunn")
      if p.flag("done") then p.say("dunn_after"); return end
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.say("dunn_thanks")
      local ok = p.givePokemon(358, 30) -- SWABLU (the disc's species row; to the PC when the party is full)
      p.speaker(nil)
      p.say(ok == false and "got_swablu_pc" or "got_swablu")
      p.setFlag("done"); p.setQuest("done")
      p.speaker("dunn"); p.say("dunn_bye")
    end,
  },
}
