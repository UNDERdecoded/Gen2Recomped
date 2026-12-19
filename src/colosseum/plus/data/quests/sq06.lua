-- COLOSSEUM+ round 17: side quest SQ06 "Trail Marks" (COL, chapter P2; COLOSSEUM_PLUS.md 4). Old drivers' CAIRNS stand
-- beside the Long Road - stacked stones with a painted cap, one at the dry wash, one on the flats, one on the high ground
-- past the ranch turn. CORRA says her old courier's TRAIL MAP was drawn from them; reading all three, Wes has it too
-- (+ flag `sq06.done` - the TRAIL MAP page of the journal: where the cairns stand, the relay hut, the ranch, the drift).
return {
  kind = "quest",
  id = "sq06",
  title = "Trail Marks",
  type = "side",
  chapter = "P2",
  offer = { flag = "p2.met_corra" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 410, z = 8960, label = "sq06.where" },
  flags = { "cairn1", "cairn2", "cairn3", "done" },
  steps = {
    { id = "cairn1", text = "step_cairn1", flag = "cairn1", where = { room = "plus:road_r1", x = 752, z = 5200 } },
    { id = "cairn2", text = "step_cairn2", flag = "cairn2", where = { room = "plus:road_r1", x = 851, z = 7000 } },
    { id = "cairn3", text = "step_cairn3", flag = "cairn3", where = { room = "plus:road_r1", x = -888, z = 11400 } },
  },
  scripts = {
    cairn1 = function(p) p.speaker(nil); if p.flag("cairn1") then p.say("cairn_read"); return end; p.setFlag("cairn1"); p.say("cairn1"); if p.quest() ~= "active" and not p.flag("done") then p.setQuest("active") end; if p.flag("cairn1") and p.flag("cairn2") and p.flag("cairn3") and not p.flag("done") then p.say("got_map"); p.setFlag("done"); p.setQuest("done") end end,
    cairn2 = function(p) p.speaker(nil); if p.flag("cairn2") then p.say("cairn_read"); return end; p.setFlag("cairn2"); p.say("cairn2"); if p.quest() ~= "active" and not p.flag("done") then p.setQuest("active") end; if p.flag("cairn1") and p.flag("cairn2") and p.flag("cairn3") and not p.flag("done") then p.say("got_map"); p.setFlag("done"); p.setQuest("done") end end,
    cairn3 = function(p) p.speaker(nil); if p.flag("cairn3") then p.say("cairn_read"); return end; p.setFlag("cairn3"); p.say("cairn3"); if p.quest() ~= "active" and not p.flag("done") then p.setQuest("active") end; if p.flag("cairn1") and p.flag("cairn2") and p.flag("cairn3") and not p.flag("done") then p.say("got_map"); p.setFlag("done"); p.setQuest("done") end end,
  },
}
