-- COLOSSEUM+ round 17: side quest SQ01 "Bunk Inspection" (NPC, chapter P1; COLOSSEUM_PLUS.md 4). JORY - the gang's youngest,
-- who looks up to Wes - has an inspection tonight and his CAP, his ID TAG and his card DECK are scattered over the hideout
-- (the barracks, the yard, the lounge). Wes finds the three and drops them in JORY's locker. Reward: JORY's trust
-- (+ flag `sq01.done`, read by E3 "Snagem Regroups" when it is built). Nothing kept in the game (the prologue's rule).
return {
  kind = "quest",
  id = "sq01",
  title = "Bunk Inspection",
  type = "side",
  chapter = "P1",
  offer = { flag = "p1.intro" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:p1_bunks", x = -80, z = 50, label = "sq01.where" },
  flags = { "asked", "cap", "tag", "deck", "done" },
  speakers = { jory = { name = "jory_name", npc = "p1_jory" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:p1_bunks", x = -80, z = 50 } },
    { id = "cap", text = "step_cap", flag = "cap", where = { room = "plus:p1_bunks", x = 40, z = -56 } },
    { id = "tag", text = "step_tag", flag = "tag", where = { room = "plus:p1_yard", x = 60, z = 260 } },
    { id = "deck", text = "step_deck", flag = "deck", where = { room = "plus:p1_lounge", x = 100, z = 22 } },
    { id = "locker", text = "step_locker", flag = "done", where = { room = "plus:p1_bunks", x = -80, z = 50 } },
  },
  scripts = {
    -- JORY's locker in the barracks: the ask, then the hand-in
    locker = function(p)
      if p.flag("done") then p.speaker(nil); p.say("locker_done"); return end
      if not p.flag("asked") then
        p.speaker("jory")
        p.say("jory_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("cap") and p.flag("tag") and p.flag("deck") then
        p.speaker(nil); p.say("locker_put")
        p.speaker("jory"); p.say("jory_thanks")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      p.speaker(nil); p.say("locker_wait")
    end,
    cap = function(p) if not p.flag("cap") then p.setFlag("cap"); p.speaker(nil); p.say("found_cap") end end,
    tag = function(p) if not p.flag("tag") then p.setFlag("tag"); p.speaker(nil); p.say("found_tag") end end,
    deck = function(p) if not p.flag("deck") then p.setFlag("deck"); p.speaker(nil); p.say("found_deck") end end,
  },
}
