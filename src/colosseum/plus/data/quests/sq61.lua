-- COLOSSEUM+ UMBRAL round 3: side quest SQ61 "Dosing Tables" (chapter E17; COLOSSEUM_PLUS.md 4 / 21.8). TAMSIN wrote the
-- Works' dosing tables before she walked out - how much concentrate, how fast, for which POKeMON - and tore the pages up
-- on her way out. Three of the torn pages are still down there: the B2 CONTROL ROOM's staff lockers, the B3 CONTAINMENT
-- CORE's tech desk and DIRECTOR THANE's desk (triggers in rooms/e17_control / e17_core / e17_chamber). The first page
-- found starts it; once the Works have fallen, TAMSIN on the mesa takes the pages and burns them (a FULL RESTORE).
local function page(p, n)
  p.speaker(nil)
  if p.flag("page" .. n) then return end
  p.setFlag("page" .. n)
  p.say("page" .. n)
  if p.quest() ~= "active" and not p.flag("done") then p.setQuest("active"); p.say("started") end
  local got = (p.flag("page1") and 1 or 0) + (p.flag("page2") and 1 or 0) + (p.flag("page3") and 1 or 0)
  p.say(got >= 3 and "all_pages" or "more_pages", { n = got })
end
return {
  kind = "quest",
  id = "sq61",
  title = "Dosing Tables",
  type = "side",
  chapter = "E17",
  offer = { flag = "e17.b2_report" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e17_control", x = -128, z = -40, label = "sq61.where" },
  giver = "tamsin",
  flags = { "page1", "page2", "page3", "done" },
  speakers = { tamsin = { name = "tamsin_name", npc = "sq61_tamsin" } },
  steps = {
    { id = "page1", text = "step_page1", flag = "page1", where = { room = "plus:e17_control", x = -128, z = -40 } },
    { id = "page2", text = "step_page2", flag = "page2", where = { room = "plus:e17_core", x = -150, z = 126 } },
    { id = "page3", text = "step_page3", flag = "page3", where = { room = "plus:e17_chamber", x = -90, z = -186 } },
    { id = "burn", text = "step_burn", flag = "done", where = { room = "D1_out", x = 122, z = 230 } },
  },
  scripts = {
    page1 = function(p) page(p, 1) end,
    page2 = function(p) page(p, 2) end,
    page3 = function(p) page(p, 3) end,
    -- TAMSIN on the mesa once the Works have fallen (she stands where the chapter's TAMSIN stood)
    talk_tamsin = function(p)
      p.speaker("tamsin")
      if p.flag("done") then p.say("tamsin_after"); return end
      local got = (p.flag("page1") and 1 or 0) + (p.flag("page2") and 1 or 0) + (p.flag("page3") and 1 or 0)
      if got < 3 then p.say("tamsin_some", { n = got }); return end
      p.say("tamsin_pages")
      p.speaker(nil); p.say("burn")
      p.speaker("tamsin"); p.say("tamsin_thanks")
      p.giveItem(19, 1) -- FULL RESTORE (the disc's row)
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
