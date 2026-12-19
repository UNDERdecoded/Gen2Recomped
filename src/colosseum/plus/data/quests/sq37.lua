-- COLOSSEUM+ LEGENDS round 10: side quest SQ37 "Signal Boost" (COL, chapter I6; COLOSSEUM_PLUS.md 4). The old MESA
-- OBSERVATORY's caretaker left a note on the station's notice board: the observatory's dome motor runs off the station's
-- spare RELAY FUSES, and Cipher scattered them. Three fuses lie in the station (the yard's spare-parts bin, the vault's
-- workbench, the roof's junction box); the first one found starts the quest; all three to JUNO (a trigger by her: she
-- knows the caretaker) -> the OBSERVATORY KEY (+ key item, row 0x7E68 by LegendKeys' pattern - owned = sq37.key) for the
-- dome at Starfall (chapter E8, not built yet).
local function fuse(n)
  return function(p)
    if p.flag("f" .. n) then p.speaker(nil); p.say("fuse_gone"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("f" .. n); p.speaker(nil); p.say("got_f" .. n)
  end
end
return {
  kind = "quest",
  id = "sq37",
  title = "Signal Boost",
  type = "side",
  chapter = "I6",
  offer = { flag = "i6.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i6_yard", x = -140, z = 60, label = "sq37.where" },
  giver = "juno",
  flags = { "asked", "f1", "f2", "f3", "key", "done" },
  speakers = { juno = { name = "juno_name", npc = "i6_juno" } },
  legendKey = { item = "observatory_key", row = 0x7E68, quest = "sq37", keep = {} },
  steps = {
    { id = "f1", text = "step_f1", flag = "f1", where = { room = "plus:i6_yard", x = -140, z = 60 } },
    { id = "f2", text = "step_f2", flag = "f2", where = { room = "plus:i6_vault", x = 110, z = -100 } },
    { id = "f3", text = "step_f3", flag = "f3", where = { room = "plus:i6_roof", x = -120, z = -40 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r3", x = 260, z = 11150 } },
  },
  roadAdds = {
    room = "plus:road_r3",
    triggers = {
      { id = "sq37_hand_in", x = 262, z = 11166, w = 24, d = 12, script = "sq37.hand_in",
        when = { all = { { flag = "sq37.f1" }, { flag = "sq37.f2" }, { flag = "sq37.f3" }, { flag = "sq37.done", is = false } } } },
    },
  },
  scripts = {
    f1 = fuse(1), f2 = fuse(2), f3 = fuse(3),
    hand_in = function(p)
      if p.flag("done") or not (p.flag("f1") and p.flag("f2") and p.flag("f3")) then return end
      p.speaker("juno")
      p.say("juno_fuses")
      p.setFlag("key")
      p.speaker(nil); p.say("got_key")
      p.speaker("juno"); p.say("juno_fuses2")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
