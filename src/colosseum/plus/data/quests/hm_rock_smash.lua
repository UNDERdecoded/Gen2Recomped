-- COLOSSEUM+ round 7: MAIN QUEST "The Quarry Machine" - how Wes gets the HM for ROCK SMASH
-- (COLOSSEUM_PLUS.md 16.3a; user decision 2026-12-16: HMs come from NPC main quests, never from leaders).
-- Giver: MARA QUILL, the retired miner (section 3.4, I3), now keeping the circuit's machines in the
-- Pyrite Ore Hall's lobby. Round 8 (user decision D-G6): the quest opens once Wes has arrived in Pyrite
-- and its story events are done (the Pyrite Colosseum won: disc flag 1033) - not with the badge; the
-- STRATA BADGE still allows the field USE (G2). Steps: talk to Mara -> find her machine
-- case on the hall's sorting floor -> bring it back -> the HM (and teaching it, if wanted). Original lines.
return {
  kind = "quest",
  id = "hm_rock_smash",
  title = "The Quarry Machine",
  type = "main",
  offer = { all = { { visited = "M2_out" }, { discFlag = 1033 } } }, -- D-G6: arrived in Pyrite + its Colosseum won (disc flag, read only)
  offerHint = "offer_hint",
  where = { room = "plus:gym1_hall", label = "hm_rock_smash.where" },
  giver = "mara",
  flags = { "asked", "found", "done" },
  speakers = { mara = { name = "mara_name", npc = "mara" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "find", text = "step_find", flag = "found" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_mara = function(p)
      p.speaker("mara")
      if p.flag("done") then p.say("mara_after"); return end
      if not p.flag("asked") then
        p.say(p.hasBadge(1) and "mara_ask" or "mara_ask_early")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("found") then p.say("mara_waiting"); return end
      p.say("mara_thanks")
      p.speaker(nil)
      p.giveHm("rock_smash")
      p.speaker("mara")
      p.say("mara_explain")
      p.setFlag("done")
      p.setQuest("done")
      p.say("mara_bag") -- round 8 (user feedback): the HM is an item (HM01), taught from the bag
      p.say("mara_bye")
    end,
    case = function(p)
      if not p.flag("asked") or p.flag("found") then return end
      p.say("case_found")
      p.setFlag("found")
    end,
  },
}
