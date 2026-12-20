-- COLOSSEUM+ LEGENDS round 14: side quest SQ67 "Skyfall Hunter" (COL, chapter E8; COLOSSEUM_PLUS.md 4). METEOR HUNTER DUSTIN
-- camps by STARFALL BASIN's dry wash and wants proof of the old fall for his collection: three METEORITES lie where they
-- came down - the basin's north-west scrub, the dry wash's east bank (plus:e8_basin) and the rim's raised east shoulder in
-- THE SCAR (plus:e8_scar). A chip of each (A at the stone) back to DUSTIN -> a MOON STONE and a STAR PIECE.
local function rock(n)
  return function(p)
    p.speaker(nil)
    if p.flag("m" .. n) then p.say("m_done"); return end
    p.say("m_look")
    if not p.yesno("m_ask") then return end
    p.setFlag("m" .. n)
    p.say("got_m" .. n)
  end
end
return {
  kind = "quest",
  id = "sq67",
  title = "Skyfall Hunter",
  type = "side",
  chapter = "E8",
  offer = { flag = "e8.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e8_basin", x = 80, z = 196, label = "sq67.where" },
  giver = "dustin",
  flags = { "asked", "m1", "m2", "m3", "done" },
  speakers = { dustin = { name = "dustin_name", npc = "sq67_dustin" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e8_basin", x = 80, z = 196 } },
    { id = "m1", text = "step_m1", flag = "m1", where = { room = "plus:e8_basin", x = -200, z = 170 } },
    { id = "m2", text = "step_m2", flag = "m2", where = { room = "plus:e8_basin", x = 212, z = 120 } },
    { id = "m3", text = "step_m3", flag = "m3", where = { room = "plus:e8_scar", x = 100, z = -26 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:e8_basin", x = 80, z = 196 }, npc = "sq67_dustin" },
  },
  scripts = {
    m1 = rock(1), m2 = rock(2), m3 = rock(3),
    talk_dustin = function(p)
      p.speaker("dustin")
      if p.flag("done") then p.say("dustin_after"); return end
      if not p.flag("asked") then
        p.say("dustin_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("m1") and p.flag("m2") and p.flag("m3") then
        p.say("dustin_thanks")
        p.giveItem(94, 1)  -- MOON STONE
        p.giveItem(109, 1) -- STAR PIECE
        p.setFlag("done"); p.setQuest("done")
        return
      end
      p.say("dustin_wait")
    end,
  },
}
