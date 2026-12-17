-- COLOSSEUM+ round 11: MAIN QUEST "Wings over Orre" - HM08 FLY (16.3a). Giver: SABLE, the seer of the mesa road (a
-- disc character by reference, D-G7) outside the Highmesa Wind Arena below the old Cipher Lab. D-G6: a post-credits quest.
-- The CREST BADGE allows the field use. Steps: talk to Sable -> deliver her three relay letters by road (Agate's
-- old weaver, Pyrite's mechanic, Phenac's cook) -> back to Sable -> HM08 (FLY: towns and camps, from outdoors).
return {
  kind = "quest",
  id = "hm_fly",
  title = "Wings over Orre",
  type = "main",
  offer = { credits = true },
  offerHint = "offer_hint",
  where = { room = "D1_out", label = "hm_fly.where" },
  giver = "sable",
  flags = { "asked", "agate", "pyrite", "phenac", "done" },
  speakers = { sable = { name = "sable_name", npc = "sable" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "agate", text = "step_agate", flag = "agate" },
    { id = "pyrite", text = "step_pyrite", flag = "pyrite" },
    { id = "phenac", text = "step_phenac", flag = "phenac" },
    { id = "back", text = "step_back", flag = "done" },
  },
  scripts = {
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("done") then
        p.say("sable_after")
        -- plus12 (user 2026-12-16): HM quest givers do not heal the party (the rest offer removed)
        return
      end
      if not p.flag("asked") then p.say("sable_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("agate") and p.flag("pyrite") and p.flag("phenac")) then p.say("sable_waiting"); return end
      p.say("sable_thanks")
      p.speaker(nil)
      p.giveHm("fly")
      p.speaker("sable")
      p.say("sable_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    talk_agate = function(p)
      if not p.flag("asked") then p.say("agate_idle"); return end
      if p.flag("agate") then p.say("agate_after"); return end
      p.say("agate_letter"); p.setFlag("agate")
    end,
    talk_pyrite = function(p)
      if not p.flag("asked") then p.say("pyrite_idle"); return end
      if p.flag("pyrite") then p.say("pyrite_after"); return end
      p.say("pyrite_letter"); p.setFlag("pyrite")
    end,
    talk_phenac = function(p)
      if not p.flag("asked") then p.say("phenac_idle"); return end
      if p.flag("phenac") then p.say("phenac_after"); return end
      p.say("phenac_letter"); p.setFlag("phenac")
    end,
  },
}
