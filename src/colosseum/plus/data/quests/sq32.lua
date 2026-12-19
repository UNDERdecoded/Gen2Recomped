-- COLOSSEUM+ LEGENDS round 9: side quest SQ32 "Lost Climber" (RES, chapter I5; COLOSSEUM_PLUS.md 4). LARK, a climber, went
-- over to the shelf east of Echo Ridge's meadow on her old rope - the rope gave way and the gully between is too wide to
-- jump. A FLYING-type POKeMON carries a new rope across (TYPE PUZZLE `rope_line`, the gully obstacle in rooms/i5_ridge.lua;
-- the loan POKeMON otherwise) -> she crosses back and gives Wes her spare ESCAPE ROPES ("you never know").
return {
  kind = "quest",
  id = "sq32",
  title = "Lost Climber",
  type = "side",
  chapter = "I5",
  offer = { flag = "i5.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i5_ridge", x = 150, z = 80, label = "sq32.where" },
  giver = "lark",
  flags = { "asked", "rope", "rescued", "done" },
  speakers = { lark = { name = "lark_name", npc = "sq32_lark" } },
  steps = {
    { id = "hear", text = "step_hear", flag = "asked", where = { room = "plus:i5_ridge", x = 100, z = 80 } },
    { id = "rope", text = "step_rope", flag = "rope", where = { room = "plus:i5_ridge", x = 116, z = 80 } },
    { id = "lark", text = "step_lark", flag = "done", where = { room = "plus:i5_ridge", x = 166, z = 92 } },
  },
  scripts = {
    -- her call across the gully (a trigger on the meadow side)
    call = function(p)
      if p.flag("asked") or p.flag("done") then return end
      p.setFlag("asked"); p.setQuest("active")
      p.speaker("lark"); p.say("lark_call")
    end,
    talk_lark = function(p)
      if p.flag("done") then return end
      p.speaker("lark")
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.say("lark_thanks")
      p.giveItem(85, 3) -- ESCAPE ROPE x3 (the disc's row)
      p.say("lark_off")
      p.setFlag("rescued"); p.setFlag("done"); p.setQuest("done")
    end,
  },
}
