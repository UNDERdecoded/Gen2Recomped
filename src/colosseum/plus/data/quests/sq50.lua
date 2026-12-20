-- COLOSSEUM+ GROUDON round 2: side quest SQ50 "Dry Wells" (DEL; chapter E4; COLOSSEUM_PLUS.md 4, 26.5). KESSIT's drain had
-- three main lines up to the wells of three towns (PHENAC, PYRITE, AGATE) - each with its own reversal valve at the
-- containment hall's pumps. Once the hall is taken over (lq04.takeover), opening the three valves sends the heat (and the
-- water behind it) back up each line; the survey radio reports each town's well rising. Reward on the third: RARE CANDY x2.
-- Valves turned before the takeover only answer with the board's warning (never a lock).
local function valve(n, town)
  return function(p)
    p.speaker(nil)
    if p.flag("v" .. n) then p.say("valve_open", { town = town }); return end
    if not p.flag("lq04.takeover") then p.say("valve_locked", { town = town }); return end
    if not p.yesno("valve_ask", { town = town }) then return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("v" .. n)
    p.say("valve_turned", { town = town })
    local c = 0
    for i = 1, 3 do if p.flag("v" .. i) then c = c + 1 end end
    if c < 3 then p.say("valve_count", { n = c }); return end
    p.say("wells_rising")
    p.giveItem(68, 2)
    p.setFlag("done")
    p.setQuest("done")
  end
end
return {
  kind = "quest",
  id = "sq50",
  title = "Dry Wells",
  type = "side",
  chapter = "E4",
  offer = { flag = "lq04.takeover" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq04_rig", x = -150, z = -86, label = "sq50.where" },
  flags = { "asked", "v1", "v2", "v3", "done" },
  steps = {
    { id = "v1", text = "step_v1", flag = "v1", where = { room = "plus:lq04_rig", x = -150, z = -86 } },
    { id = "v2", text = "step_v2", flag = "v2", where = { room = "plus:lq04_rig", x = 150, z = -100 } },
    { id = "v3", text = "step_v3", flag = "v3", where = { room = "plus:lq04_rig", x = 40, z = -250 } },
  },
  scripts = { valve_a = valve(1, "PHENAC"), valve_b = valve(2, "PYRITE"), valve_c = valve(3, "AGATE") },
}
