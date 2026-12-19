-- COLOSSEUM+ round 17: side quest SQ02 "The Quiet Cage" (RES, chapter P1; COLOSSEUM_PLUS.md 4). In the ground floor's east
-- hall a MARILL sits in a cage of scrap bars - "collected" last week and sold to a buyer who comes tomorrow. It has not
-- eaten since. CASK, its keeper, could not care less. Wes takes an ORAN BERRY from the cook's crate in the lounge, feeds it,
-- lifts the latch while CASK snores, and lets it out of the yard's south end into the canyon. Reward: a journal lore page
-- (+ flag `sq02.done`). Nothing kept in the game (the prologue's rule).
return {
  kind = "quest",
  id = "sq02",
  title = "The Quiet Cage",
  type = "side",
  chapter = "P1",
  offer = { flag = "p1.intro" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:p1_bunks", x = 46, z = -110, label = "sq02.where" },
  flags = { "seen", "berry", "fed", "freed", "done" },
  speakers = { cask = { name = "cask_name", npc = "sq02_cask" } },
  steps = {
    { id = "seen", text = "step_seen", flag = "seen", where = { room = "plus:p1_bunks", x = 46, z = -110 } },
    { id = "berry", text = "step_berry", flag = "berry", where = { room = "plus:p1_lounge", x = 70, z = -26 } },
    { id = "fed", text = "step_fed", flag = "fed", where = { room = "plus:p1_bunks", x = 46, z = -110 } },
    { id = "out", text = "step_out", flag = "done", where = { room = "plus:p1_yard", x = 0, z = 300 } },
  },
  scripts = {
    talk_cask = function(p)
      p.speaker("cask")
      if p.flag("freed") then p.say("cask_asleep"); return end
      if p.flag("fed") then p.say("cask_dozing"); return end
      p.say("cask_hello")
      if not p.flag("seen") then p.setFlag("seen"); p.setQuest("active") end
    end,
    -- the cage
    cage = function(p)
      p.speaker(nil)
      if p.flag("freed") then return end
      if not p.flag("seen") then p.say("cage_first"); p.setFlag("seen"); p.setQuest("active"); return end
      if not p.flag("fed") then
        if not p.flag("berry") then p.say("cage_hungry"); return end
        p.say("cage_feed")
        p.setFlag("fed")
        return
      end
      if p.yesno("cage_ask") then
        p.say("cage_open")
        p.setFlag("freed")
      else p.say("cage_wait") end
    end,
    -- the cook's crate in the lounge
    berry = function(p)
      p.speaker(nil)
      if p.flag("berry") then p.say("crate_empty"); return end
      if not p.flag("seen") then p.say("crate_look"); return end
      p.say("crate_berry")
      p.setFlag("berry")
    end,
    -- MARILL at the yard's south end: off into the canyon
    release = function(p)
      if p.flag("done") or not p.flag("freed") then return end
      p.speaker(nil)
      p.say("release")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
