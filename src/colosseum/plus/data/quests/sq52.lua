-- COLOSSEUM+ GROUDON round 2: side quest SQ52 "Kessit's Notes" (COL; chapter E4; COLOSSEUM_PLUS.md 4, 26.5). Three pages
-- of KESSIT's working notes left about his lab: the HEAT INTAKE's north deck, the CONVERTER CORE's landing, the RIG's
-- control machinery. Together they tell how the rig SEALED GROUDON's heart (the sealed-heart lore, 7.7: why three RADIANT
-- POKeMON are needed - one for each of the crown's three bands). Reward on the third: MAX REVIVE.
local function note(n)
  return function(p)
    p.speaker(nil)
    if p.flag("n" .. n) then p.say("read_again" .. n); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("n" .. n)
    p.say("note" .. n)
    local c = 0
    for i = 1, 3 do if p.flag("n" .. i) then c = c + 1 end end
    if c < 3 then p.say("count", { n = c }); return end
    p.say("all")
    p.giveItem(25, 1)
    p.setFlag("done")
    p.setQuest("done")
  end
end
return {
  kind = "quest",
  id = "sq52",
  title = "Kessit's Notes",
  type = "side",
  chapter = "E4",
  offer = { flag = "lq04.seen_lab" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq04_lab", x = -80, z = -214, label = "sq52.where" },
  flags = { "asked", "n1", "n2", "n3", "done" },
  steps = {
    { id = "n1", text = "step_n1", flag = "n1", where = { room = "plus:lq04_lab", x = -80, z = -214 } },
    { id = "n2", text = "step_n2", flag = "n2", where = { room = "plus:lq04_core", x = -130, z = -220 } },
    { id = "n3", text = "step_n3", flag = "n3", where = { room = "plus:lq04_rig", x = 90, z = -276 } },
  },
  scripts = { note_lab = note(1), note_core = note(2), note_rig = note(3) },
}
