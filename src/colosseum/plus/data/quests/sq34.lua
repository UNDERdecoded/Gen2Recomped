-- COLOSSEUM+ LEGENDS round 10: side quest SQ34 "Static on the Line" (INV, chapter I6; COLOSSEUM_PLUS.md 4). JUNO has been
-- logging Cipher's "static" for weeks: three groups of it repeat. Inside the relay station three CODE RACKS still print
-- the day's code word (the hall, the cable vault, the mast tower); reading the first starts the quest, all three back to
-- JUNO (a trigger beside her on R3: her talk is the chapter's) -> she cracks the cipher: the RADIO CODES (the journal's
-- note) and a PP MAX "for an ear like yours".
local GATE = { flag = "i6.asked" }
local function rack(n)
  return function(p)
    if p.flag("c" .. n) then p.speaker(nil); p.say("rack_read"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("c" .. n); p.speaker(nil); p.say("got_c" .. n)
  end
end
return {
  kind = "quest",
  id = "sq34",
  title = "Static on the Line",
  type = "side",
  chapter = "I6",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i6_hall", x = -90, z = -40, label = "sq34.where" },
  giver = "juno",
  flags = { "asked", "c1", "c2", "c3", "done" },
  speakers = { juno = { name = "juno_name", npc = "i6_juno" } },
  steps = {
    { id = "c1", text = "step_c1", flag = "c1", where = { room = "plus:i6_hall", x = -90, z = -40 } },
    { id = "c2", text = "step_c2", flag = "c2", where = { room = "plus:i6_vault", x = 100, z = 40 } },
    { id = "c3", text = "step_c3", flag = "c3", where = { room = "plus:i6_tower", x = -70, z = 40 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r3", x = 260, z = 11150 } },
  },
  roadAdds = {
    room = "plus:road_r3",
    triggers = {
      { id = "sq34_hand_in", x = 262, z = 11134, w = 24, d = 12, script = "sq34.hand_in",
        when = { all = { { flag = "sq34.c1" }, { flag = "sq34.c2" }, { flag = "sq34.c3" }, { flag = "sq34.done", is = false } } } },
    },
  },
  scripts = {
    c1 = rack(1), c2 = rack(2), c3 = rack(3),
    hand_in = function(p)
      if p.flag("done") or not (p.flag("c1") and p.flag("c2") and p.flag("c3")) then return end
      p.speaker("juno")
      p.say("juno_codes")
      p.giveItem(71, 1) -- PP MAX (the disc's row)
      p.say("juno_codes2")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
