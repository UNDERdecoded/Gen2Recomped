-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): MAIN quest GCREST "The Heart of Orre" - the HEART OF ORRE CREST's true ending
-- (GEMS-1 feature 8). Given by SEFA's P*DA mail the moment the eighteenth socket of the RESONANCE ALTAR lights (flag
-- gshrine.crest) and by SEFA herself on MT. BATTLE's plaza (overlays/D2_out_gcrest). With her, Wes climbs to THE CROWN:
-- every legendary he freed gathers round him, the crest wakes, and MEWTWO and MEW step out for one last challenge (two
-- spirit battles, encounters/gems2 final_*). Every gem is still in the bag. The scripts are plus/legends/GemCrafts2's
-- (they replace the stand-in below at content load).
local CREST = { flag = "gshrine.crest" }
return {
  kind = "quest",
  id = "gcrest",
  title = "The Heart of Orre",
  type = "main",
  offer = CREST,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D2_out", x = -20, z = 40, label = "gcrest.where" },
  giver = "sefa",
  flags = { "asked", "seen", "beat_lq18", "beat_lq17", "done" },
  speakers = { sefa = { name = "i4.sefa_name", npc = "gcrest_sefa" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = CREST },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D2_out", x = -20, z = 40 } },
    { id = "seen", text = "step_seen", flag = "seen", where = { room = "plus:e12_crown", x = 0, z = -186 } },
    { id = "mewtwo", text = "step_mewtwo", flag = "beat_lq18", where = { room = "plus:e12_crown", x = 0, z = -186 } },
    { id = "mew", text = "step_mew", flag = "beat_lq17", where = { room = "plus:e12_crown", x = 0, z = -186 } },
  },
  scripts = {
    talk_sefa = function(p) p.speaker("sefa"); p.say("busy") end,
  },
}
