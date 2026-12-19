-- COLOSSEUM+ LEGENDS round 9: side quest SQ33 "Valley Mail" (DEL, chapter I5; COLOSSEUM_PLUS.md 4). Once the old trail is
-- walked, OLD TOBIN gives Wes a letter for MARGIT in Agate Village - an old trail friend he hasn't written to in years
-- (a trigger at his spot: his talk is the chapter's). Deliver it (overlays/M3_out_sq33.lua) -> she pays the courier's fee
-- the old way, with a NUGGET.
return {
  kind = "quest",
  id = "sq33",
  title = "Valley Mail",
  type = "side",
  chapter = "I5",
  offer = { flag = "i5.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_out", x = -122, z = 150, label = "sq33.where" },
  giver = "tobin",
  flags = { "asked", "done" },
  speakers = { tobin = { name = "tobin_name", npc = "i5_tobin" }, margit = { name = "margit_name", npc = "sq33_margit" } },
  steps = {
    { id = "letter", text = "step_letter", flag = "asked", where = { room = "D2_out", x = 60, z = -116 } },
    { id = "margit", text = "step_margit", flag = "done", where = { room = "M3_out", x = -122, z = 150 } },
  },
  scripts = {
    offer = function(p)
      if p.flag("asked") then return end
      p.speaker("tobin")
      p.say("tobin_letter")
      p.setFlag("asked"); p.setQuest("active")
      p.speaker(nil); p.say("got_letter")
    end,
    talk_margit = function(p)
      p.speaker("margit")
      if p.flag("done") then p.say("margit_after"); return end
      if not p.flag("asked") then p.say("margit_hello"); return end
      p.say("margit_letter")
      p.giveItem(110, 1) -- NUGGET (the disc's row)
      p.say("margit_reply")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
