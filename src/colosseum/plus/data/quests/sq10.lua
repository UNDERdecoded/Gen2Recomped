-- COLOSSEUM+ LEGENDS round 8: side quest SQ10 "Dace Again" (TRN, chapter I1; COLOSSEUM_PLUS.md 4). Once the chapter is done
-- DACE turns up at the outskirts trail's foot again, sure he only lost because of the sand. A rematch (ordinary POKeMON:
-- trainers/sq10.lua) -> he hands over a SOOTHE BELL he "found" (and wanders off, still recurring: E2).
return {
  kind = "quest",
  id = "sq10",
  title = "Dace Again",
  type = "side",
  chapter = "I1",
  offer = { flag = "i1.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i1_trail", x = -60, z = 150, label = "sq10.where" },
  giver = "dace",
  flags = { "met", "won", "done" },
  speakers = { dace = { name = "dace_name", npc = "sq10_dace" } },
  steps = {
    { id = "dace", text = "step_dace", flag = "done", where = { room = "plus:i1_trail", x = -60, z = 150 } },
  },
  scripts = {
    talk_dace = function(p)
      if p.flag("done") then return end
      p.speaker("dace")
      if not p.flag("met") then p.setFlag("met"); p.setQuest("active"); p.say("dace_back") else p.say("dace_again") end
      local r = p.trainer("dace2")
      if r ~= "won" then return end
      p.setFlag("won")
      p.speaker("dace")
      p.say("dace_bell")
      p.giveItem(184, 1) -- SOOTHE BELL (the disc's row)
      p.say("dace_off")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
