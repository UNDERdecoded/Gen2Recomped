-- COLOSSEUM+ round 17: side quest SQ05 "Brigg's Fence" (COL, chapter P2; COLOSSEUM_PLUS.md 4 "Pell's Fence" - the rancher is
-- BRIGG, PELL's name belongs to the HM05 surveyor). The storm blew three of SABLE RANCH's FENCE POSTS out onto the ranch's
-- flats. Wes carries them back; BRIGG gives him one of the ranch's own POKeMON: ZIGZAGOON or SANDSHREW (his choice).
return {
  kind = "quest",
  id = "sq05",
  title = "Brigg's Fence",
  type = "side",
  chapter = "P2",
  offer = { discFlag = 986 },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 560, z = 15250, label = "sq05.where" },
  flags = { "asked", "post1", "post2", "post3", "done" },
  speakers = { brigg = { name = "brigg_name", npc = "sq05_brigg" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r1", x = 560, z = 15250 } },
    { id = "post1", text = "step_post1", flag = "post1", where = { room = "plus:road_r1", x = 430, z = 15760 } },
    { id = "post2", text = "step_post2", flag = "post2", where = { room = "plus:road_r1", x = 360, z = 15330 } },
    { id = "post3", text = "step_post3", flag = "post3", where = { room = "plus:road_r1", x = 330, z = 15640 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r1", x = 560, z = 15250 } },
  },
  scripts = {
    talk_brigg = function(p)
      p.speaker("brigg")
      if p.flag("done") then p.say("brigg_after"); return end
      if p.flag("post1") and p.flag("post2") and p.flag("post3") then
        p.say("brigg_thanks")
        local c = p.ask("brigg_pick", { "pick_zig", "pick_shrew" })
        local sp = c == 2 and 27 or 288 -- SANDSHREW / ZIGZAGOON (the disc's species rows)
        local got = p.givePokemon(sp, 15)
        if not got then p.say("brigg_full"); return end
        p.speaker(nil)
        if c == 2 then p.say("got_shrew") else p.say("got_zig") end
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if p.flag("asked") then p.say("brigg_wait"); return end
      p.say("brigg_ask")
      p.setFlag("asked"); p.setQuest("active")
    end,
    post1 = function(p) if p.flag("asked") and not p.flag("post1") then p.setFlag("post1"); p.speaker(nil); p.say("found_post") end end,
    post2 = function(p) if p.flag("asked") and not p.flag("post2") then p.setFlag("post2"); p.speaker(nil); p.say("found_post") end end,
    post3 = function(p) if p.flag("asked") and not p.flag("post3") then p.setFlag("post3"); p.speaker(nil); p.say("found_post") end end,
  },
}
