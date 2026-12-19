-- COLOSSEUM+ LEGENDS round 7: side quest SQ20 "Missing Officer" (RES, chapter I3; COLOSSEUM_PLUS.md 4). Found, not given:
-- DEPUTY RHEA of the Pyrite police (new character; the police assistant's disc character row by reference) went down the
-- RUSTGATE MINE after the missing POKeMON three days ago and never came back. She is locked in a cell at the HOLDING
-- CELLS; GRAVEL's cell keys (he drops them when beaten) open her door. Freed, she goes up to report - "the police's
-- favour": a FULL RESTORE now and the + flag sq20.favour (a later chapter's police scenes can read it).
return {
  kind = "quest",
  id = "sq20",
  title = "Missing Officer",
  type = "side",
  chapter = "I3",
  offer = { flag = "i3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i3_cells", x = 124, z = 40, label = "sq20.where" },
  flags = { "found", "freed", "favour", "done" },
  speakers = { rhea = { name = "rhea_name", npc = "sq20_rhea" } },
  steps = {
    { id = "found", text = "step_found", flag = "found", where = { room = "plus:i3_cells", x = 124, z = 40 } },
    { id = "freed", text = "step_freed", flag = "done", where = { room = "plus:i3_cells", x = 124, z = 40 } },
  },
  scripts = {
    -- walking past her cell: found
    find = function(p)
      if p.flag("found") then return end
      p.setFlag("found"); p.setQuest("active")
      p.speaker("rhea"); p.say("found")
    end,
    talk_rhea = function(p)
      p.speaker("rhea")
      if p.flag("done") then p.say("rhea_after"); return end
      if not p.flag("found") then p.setFlag("found"); p.setQuest("active") end
      if not p.flag("i3.beat_gravel") then p.say("rhea_locked"); return end
      p.say("rhea_freed")
      p.giveItem(19, 1) -- FULL RESTORE
      p.setFlag("freed"); p.setFlag("favour")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
