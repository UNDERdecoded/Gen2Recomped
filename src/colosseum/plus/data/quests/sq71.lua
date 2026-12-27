-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26): side quest SQ71 "The Lost Shift" (chapter I9, THE BRIGHTVEIN; plan
-- scratch_claude/cplus/mine1/MINE_PLAN.md 4.7). USER: "Make sure quests are given when the story calls for them by email as
-- well, or when a person talks to the npc that has the side quest" -> it starts only when Wes talks to MINER OLIN again after
-- freeing him in the B1 lamp room (rooms/i9_haulage.lua row sq71_olin): the rest of his shift is still chained below - BETTE
-- (B2), TOMAS DELL (B2 far gallery), REN and GUS (B3). Steps read quest i9's own flags. Back to OLIN (in the lamp room, or in
-- the claim yard once the mine is shut) -> LEFTOVERS.
return {
  kind = "quest",
  id = "sq71",
  title = "The Lost Shift",
  type = "side",
  chapter = "I9",
  offer = { flag = "i9.olin" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i9_haulage", x = -220, z = 170, label = "sq71.where" },
  giver = "olin",
  flags = { "asked", "freed", "done" },
  speakers = { olin = { name = "olin_name", npc = "sq71_olin" } },
  steps = { -- (step flags are this quest's own: OLIN counts quest i9's freed miners when Wes reports back)
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i9_haulage", x = -220, z = 170 } },
    { id = "free", text = "step_free", flag = "freed", where = { room = "plus:i9_seam", x = 196, z = 96 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i9_haulage", x = -220, z = 170 } },
  },
  scripts = {
    talk_olin = function(p)
      p.speaker("olin")
      if p.flag("done") then p.say("olin_done"); return end
      if not p.flag("asked") then p.say("olin_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = 0
      for _, k in ipairs({ "i9.bette", "i9.tomas", "i9.ren", "i9.gus" }) do if p.flag(k) then n = n + 1 end end
      if n < 4 then p.say("olin_wait", { have = n }); return end
      p.setFlag("freed"); p.say("olin_thanks")
      if p.giveItem(200, 1) then -- LEFTOVERS
        p.setFlag("done"); p.setQuest("done")
      else p.say("bag_full") end
    end,
  },
}
