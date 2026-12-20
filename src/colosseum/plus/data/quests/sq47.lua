-- COLOSSEUM+ POSTGAME round 2: SQ47 "Cove Nets / Feebas" (side, E2 / E5; COLOSSEUM_PLUS.md 4). DELLA, a Saltwind Cove
-- netter, lost her net FLOATS the night the squad's boats ran the cove; the squad stripped them for DACE's shack (E2 cell
-- 7, off R1). Wes finds the floats in the shack (once its cell is cracked) and brings them back: her nets go out again and
-- she gives him the FEEBAS that keeps turning up in them - with her notes on raising it into a MILOTIC (a COLlection).
return {
  kind = "quest",
  id = "sq47",
  title = "Cove Nets",
  type = "side",
  chapter = "E2",
  offer = { flag = "e2.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_cove", x = -40, z = -90, label = "sq47.where" },
  giver = "della",
  flags = { "asked", "floats", "done" },
  speakers = { della = { name = "della_name", npc = "sq47_della" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_cove", x = -40, z = -90 } },
    { id = "floats", text = "step_floats", flag = "floats", where = { room = "plus:e2_shack", x = 104, z = 60 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:saltwind_cove", x = -40, z = -90 } },
  },
  scripts = {
    talk_della = function(p)
      p.speaker("della")
      if p.flag("done") then p.say("della_after"); return end
      if p.flag("floats") then
        p.say("della_thanks")
        local got = p.givePokemon(328, 25) -- FEEBAS (the disc's species row; six along: the PC)
        p.speaker(nil); p.say(got and "got_feebas" or "feebas_full")
        if not got then return end
        p.speaker("della"); p.say("della_notes")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if p.flag("asked") then p.say("della_wait"); return end
      p.say("della_ask")
      p.setFlag("asked"); p.setQuest("active")
    end,
    floats = function(p)
      p.speaker(nil)
      if p.flag("floats") then p.say("floats_taken"); return end
      if not p.flag("asked") then p.say("floats_look"); return end
      p.say("floats_found")
      p.setFlag("floats")
    end,
  },
}
