-- COLOSSEUM+ LEGENDS round 8: side quest SQ11 "Second Egg" (RES, chapter I1; COLOSSEUM_PLUS.md 4). CORRA's crate at DACE's
-- camp holds one egg; small drag marks run west from it to an ANTLION PIT where the second egg rolled. A GROUND-type
-- POKeMON digs it out (TYPE PUZZLE `sand_mound`, plus:i1_camp's obstacle "pit"; the ORRE RANGERS' loan POKeMON otherwise)
-- -> the egg (PICHU) is Wes's (plus/legends/LegendEgg's p.giveEgg; with six along it waits in the pit).
return {
  kind = "quest",
  id = "sq11",
  title = "Second Egg",
  type = "side",
  chapter = "I1",
  offer = { flag = "i1.crate" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i1_camp", x = -120, z = -150, label = "sq11.where" },
  flags = { "dug", "done" },
  steps = {
    { id = "dig", text = "step_dig", flag = "dug", where = { room = "plus:i1_camp", x = -120, z = -150 } },
    { id = "egg", text = "step_egg", flag = "done", where = { room = "plus:i1_camp", x = -120, z = -150 } },
  },
  scripts = {
    -- the egg in the dug-out pit
    egg = function(p)
      if p.flag("done") or not p.flag("dug") then return end
      p.speaker(nil)
      local got = p.giveEgg(172) -- PICHU (the disc's species row)
      if got ~= "party" then p.say("egg_full"); return end
      p.say("got_egg")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
