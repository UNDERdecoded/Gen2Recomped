-- COLOSSEUM+ POSTGAME round 1: chapter E1 "After the Tower" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E1). Short: it wakes
-- the post-game up and hands Wes to E2.
-- Gate: the credits have rolled (the disc's post-game flag, READ ONLY - PlusCond { credits = true }).
-- The beats: (1) SABLE's MAIL arrives (the signals officer who turned informant, I6; a stranger's voice if I6 was never
-- played - his lines never assume it); (2) at the OUTSKIRT STAND, where it all started, the diner's RADIO tells Orre
-- that Cipher has fallen, and RUI hears the part the radio leaves out; (3) SABLE himself, by the Stand's old fuel tanks:
-- the survivors call themselves the RECOVERY SQUAD, BRASK (I3) leads them, and they are collecting every Shadow POKeMON
-- Wes missed. His count is the real one (plus/postgame/Recovery through p.pgMissing). Five ULTRA BALLS "for the ones
-- you will have to snag twice". E1 DONE -> E2 RECOVERY SQUAD opens with the same man (quests/e2.lua).
-- Side: SQ44 (not built this round).
local OFFER = { credits = true }
return {
  kind = "quest",
  id = "e1",
  title = "After the Tower",
  type = "main",
  chapter = "E1",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S1_out", x = 150, z = 44, label = "e1.where" },
  giver = "sable",
  flags = { "radio", "met", "done" },
  speakers = {
    sable = { name = "sable_name", npc = "e1_sable" },
    rui = { name = "rui_name" },
  },
  mails = {
    { id = "tower", from = "sable_name", subject = "mail_tower_subject", body = "mail_tower_body", when = OFFER },
  },
  steps = {
    { id = "radio", text = "step_radio", flag = "radio", where = { room = "S1_out", x = 150, z = 44 } },
    { id = "meet", text = "step_meet", flag = "done", where = { room = "S1_out", x = 150, z = 44 } },
  },
  scripts = {
    -- walking up to the Stand's diner: the radio (once)
    radio = function(p)
      if p.flag("radio") then return end
      p.setQuest("active")
      p.setFlag("radio")
      p.speaker(nil); p.say("radio_news")
      p.speaker("rui"); p.say("rui_radio")
    end,
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("done") then p.say("sable_after"); return end
      if not p.flag("radio") then p.setFlag("radio"); p.setQuest("active") end
      p.say("sable_intro")
      local n, names = p.pgMissing()
      if n > 0 then p.say("sable_count", { n = n, names = names }) else p.say("sable_count_none") end
      p.say("sable_brask")
      p.speaker("rui"); p.say("rui_sable")
      p.speaker("sable"); p.say("sable_gift")
      p.giveItem(2, 5) -- ULTRA BALL x5 (the disc's row)
      p.setFlag("met")
      p.setFlag("done"); p.setQuest("done")
      p.say("sable_next")
    end,
  },
}
