-- COLOSSEUM+ LIGHT round 2: side quest SQ27 "Grandmother's Wish" (PUR, chapter I4; COLOSSEUM_PLUS.md 4). GRANDMOTHER WYNNE
-- (new character; the disc's old-woman character row by reference) on Agate's green: her grandson's POKeMON was stolen
-- years ago and never came home. She has heard purified POKeMON come back to themselves, and wants to see one with her own
-- eyes before she believes it. Show her a POKeMON Wes purified at the RELIC STONE (in the party) -> her late husband's ABRA
-- (section 4's reward), so it can travel with someone who brings hearts home.
return {
  kind = "quest",
  id = "sq27",
  title = "Grandmother's Wish",
  type = "side",
  chapter = "I4",
  offer = { flag = "light.first_purify" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_out", x = 2, z = 64, label = "sq27.where" },
  giver = "wynne",
  flags = { "asked", "shown", "done" },
  speakers = { wynne = { name = "wynne_name", npc = "sq27_wynne" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_out", x = 2, z = 64 } },
    { id = "show", text = "step_show", flag = "done", where = { room = "M3_out", x = 2, z = 64 } },
  },
  scripts = {
    talk_wynne = function(p)
      p.speaker("wynne")
      if p.flag("done") then p.say("wynne_after"); return end
      if not p.flag("asked") then p.say("wynne_ask"); p.setFlag("asked"); p.setQuest("active") end
      if p.purifiedIn() < 1 then p.say("wynne_wait"); return end
      p.say("wynne_sees")
      local got = p.givePokemon(63, 30) -- ABRA (the disc's species row); six along: the PC
      if not got then p.say("wynne_full"); return end
      p.setFlag("shown")
      p.say(got == "pc" and "abra_pc" or "abra_joined")
      p.lightAward(300, "SQ27 Grandmother's Wish")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
