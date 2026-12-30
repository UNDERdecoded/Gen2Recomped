-- COLOSSEUM+ LEGENDS round 14: side quest SQ66 "The Lost Lenses" (COL, chapter E8; COLOSSEUM_PLUS.md 4). OREN, IDA's
-- assistant, ran when VESK's men took the dome and dropped the great telescope's three spare LENS ELEMENTS on the way:
-- one in the grounds' scrub bay (plus:e8_grounds), one on the STAR TRAIL's scree shelf (plus:e8_trail), one by the rim in
-- STARFALL BASIN (plus:e8_basin). All three back to OREN -> a SCOPE LENS.
local function lens(n)
  return function(p)
    p.speaker(nil)
    if p.flag("l" .. n) then p.say("lens_gone"); return end
    p.setFlag("l" .. n)
    p.say("got_l" .. n)
  end
end
return {
  kind = "quest",
  id = "sq66",
  title = "The Lost Lenses",
  type = "side",
  chapter = "E8",
  offer = { flag = "e8.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e8_grounds", x = -150, z = 0, label = "sq66.where" },
  giver = "oren",
  flags = { "asked", "l1", "l2", "l3", "done" },
  speakers = { oren = { name = "oren_name", npc = "sq66_oren" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e8_grounds", x = -150, z = 0 } },
    { id = "l1", text = "step_l1", flag = "l1", where = { room = "plus:e8_grounds", x = 150, z = 130 } }, -- cpmap5: at the lens (was 70 u north of it, off the walk)
    { id = "l2", text = "step_l2", flag = "l2", where = { room = "plus:e8_trail", x = -160, z = 40 } },
    { id = "l3", text = "step_l3", flag = "l3", where = { room = "plus:e8_basin", x = -210, z = 120 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:e8_grounds", x = -150, z = 0 }, npc = "sq66_oren" },
  },
  scripts = {
    l1 = lens(1), l2 = lens(2), l3 = lens(3),
    talk_oren = function(p)
      p.speaker("oren")
      if p.flag("done") then p.say("oren_after"); return end
      if not p.flag("asked") then
        p.say("oren_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("l1") and p.flag("l2") and p.flag("l3") then
        p.say("oren_thanks")
        p.giveItem(198, 1) -- SCOPE LENS
        p.setFlag("done"); p.setQuest("done")
        p.say("oren_look")
        return
      end
      p.say("oren_wait")
    end,
  },
}
