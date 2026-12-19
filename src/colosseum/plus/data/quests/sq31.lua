-- COLOSSEUM+ LEGENDS round 9: side quest SQ31 "Zone Breaker" (TRN, chapter I5; COLOSSEUM_PLUS.md 4). CASS trains on Echo
-- Ridge's high meadow to break Mt. Battle's zone record - she'll only take on the stadium after beating "the pair who
-- walked through DAKIM". One battle (trainers/sq31.lua) -> PROTEIN.
return {
  kind = "quest",
  id = "sq31",
  title = "Zone Breaker",
  type = "side",
  chapter = "I5",
  offer = { flag = "i5.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i5_ridge", x = -120, z = -196, label = "sq31.where" },
  giver = "cass",
  flags = { "asked", "won", "done" },
  speakers = { cass = { name = "cass_name", npc = "sq31_cass" } },
  steps = {
    { id = "cass", text = "step_cass", flag = "done", where = { room = "plus:i5_ridge", x = -120, z = -196 } },
  },
  scripts = {
    talk_cass = function(p)
      if p.flag("done") then return end
      p.speaker("cass")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active"); p.say("cass_hi") else p.say("cass_again") end
      if not p.yesno("cass_ready") then p.say("cass_later"); return end
      local r = p.trainer("cass")
      if r ~= "won" then return end
      p.setFlag("won")
      p.speaker("cass")
      p.say("cass_prize")
      p.giveItem(64, 1) -- PROTEIN (the disc's row)
      p.say("cass_off")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
