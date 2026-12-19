-- COLOSSEUM+ LEGENDS round 11: side quest SQ39 "Missing Manifest" (INV, chapter I7; COLOSSEUM_PLUS.md 4). Vesk's loaders tore
-- the shipment's MANIFEST up when the train was late; three pages lie about the line (the yard's crates on the platform,
-- the signalwoman's desk in the box, the tray in the second freight car). The first page found starts the quest; all
-- three to HENNICK (a trigger by him on R4) -> he reads where the rest of the shipment went (the "Shadow location": a
-- journal line pointing at the next holder) and gives a RARE CANDY from his tin.
local function page(n)
  return function(p)
    if p.flag("p" .. n) then p.speaker(nil); p.say("page_gone"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("p" .. n); p.speaker(nil); p.say("got_p" .. n)
  end
end
return {
  kind = "quest",
  id = "sq39",
  title = "Missing Manifest",
  type = "side",
  chapter = "I7",
  offer = { flag = "i7.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i7_platform", x = 120, z = 120, label = "sq39.where" },
  giver = "hennick",
  flags = { "asked", "p1", "p2", "p3", "done" },
  speakers = { hennick = { name = "hennick_name", npc = "i7_hennick" } },
  steps = {
    { id = "p1", text = "step_p1", flag = "p1", where = { room = "plus:i7_platform", x = 120, z = 120 } },
    { id = "p2", text = "step_p2", flag = "p2", where = { room = "plus:i7_box", x = 104, z = 70 } },
    { id = "p3", text = "step_p3", flag = "p3", where = { room = "plus:i7_cars", x = -30, z = -30 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r4", x = -370, z = 1960 } },
  },
  roadAdds = {
    room = "plus:road_r4",
    triggers = {
      { id = "sq39_hand_in", x = -372, z = 1976, w = 24, d = 12, script = "sq39.hand_in",
        when = { all = { { flag = "sq39.p1" }, { flag = "sq39.p2" }, { flag = "sq39.p3" }, { flag = "sq39.done", is = false } } } },
    },
  },
  scripts = {
    p1 = page(1), p2 = page(2), p3 = page(3),
    hand_in = function(p)
      if p.flag("done") or not (p.flag("p1") and p.flag("p2") and p.flag("p3")) then return end
      p.speaker("hennick")
      p.say("hennick_pages")
      p.giveItem(68, 1) -- RARE CANDY (the disc's row)
      p.speaker("hennick"); p.say("hennick_where")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
