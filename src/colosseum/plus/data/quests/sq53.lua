-- COLOSSEUM+ KYOGRE round 6: SQ53 "Lighthouse Keeper" (COLOSSEUM_PLUS.md 4: NPC, E5, the Saltwind Isles - a Lati trial hint).
-- KEEPER BRAM's lamp has been dark since the raiders smashed his lens stand and turned his mirrors; he asks Wes to set the
-- lamp room right (E5's PUZZLE 1 - the same mirrors). Lit: his thanks, a reward, and the hint the plan gives him - on the
-- far isle, two winged POKeMON that answer only light (the Lati trials, LQ06 / LQ07 later). Gate: E5 asked (the raiders).
return {
  kind = "quest",
  id = "sq53",
  title = "Lighthouse Keeper",
  type = "side",
  chapter = "E5",
  offer = { flag = "e5.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_light", x = -36, z = 30, label = "sq53.where" },
  giver = "bram",
  flags = { "asked", "done" },
  speakers = { bram = { name = "bram_name", npc = "sq53_bram" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_light", x = -36, z = 30 } },
    { id = "lamp", text = "step_lamp", flag = "done", where = { room = "plus:saltwind_light", x = 0, z = -116 } },
  },
  scripts = {
    talk_bram = function(p)
      p.speaker("bram")
      if p.flag("done") then p.say("bram_after"); return end
      if p.flag("e5.lit") then
        p.say("bram_thanks")
        p.giveItem(25, 1)   -- MAX REVIVE
        p.giveItem(109, 2)  -- STAR PIECE x2
        p.setFlag("done")
        if p.quest() ~= "done" then p.setQuest("done") end
        p.say("bram_hint")
        return
      end
      if not p.flag("asked") then
        p.say("bram_intro")
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      p.say("bram_wait")
    end,
  },
}
