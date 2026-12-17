-- COLOSSEUM+ round 11: MAIN QUEST "Clear Skies" - HM06 DEFOG (16.3a). Giver: OLD TOBIN (I5; a disc character by
-- reference, D-G7) at Mt. Battle (he came up from Agate to watch the valley fog). D-G6: a post-credits quest - it opens once the credits have rolled. The GALE
-- BADGE allows the field use. Steps: talk to Tobin -> find his lost lookout bell -> count the Swablu flock roosting
-- on the hillside -> back to Tobin -> HM06.
return {
  kind = "quest",
  id = "hm_defog",
  title = "Clear Skies",
  type = "main",
  offer = { credits = true },
  offerHint = "offer_hint",
  where = { room = "D2_out", label = "hm_defog.where" },
  giver = "tobin",
  flags = { "asked", "bell", "flock", "done" },
  speakers = { tobin = { name = "tobin_name", npc = "tobin" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "bell", text = "step_bell", flag = "bell" },
    { id = "flock", text = "step_flock", flag = "flock" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_tobin = function(p)
      p.speaker("tobin")
      if p.flag("done") then
        p.say("tobin_after")
        -- plus12 (user 2026-12-16): HM quest givers do not heal the party (the rest offer removed)
        return
      end
      if not p.flag("asked") then p.say("tobin_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("bell") and p.flag("flock")) then p.say("tobin_waiting"); return end
      p.say("tobin_thanks")
      p.speaker(nil)
      p.giveHm("defog")
      p.speaker("tobin")
      p.say("tobin_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    bell = function(p) if p.flag("asked") and not p.flag("bell") then p.say("bell_found"); p.setFlag("bell") end end,
    flock = function(p) if p.flag("asked") and not p.flag("flock") then p.say("flock_counted"); p.setFlag("flock") end end,
  },
}
