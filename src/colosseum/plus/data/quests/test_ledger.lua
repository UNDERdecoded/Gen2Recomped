-- TEST QUEST "The Water Ledger" (placeholder for COLOSSEUM+ foundation round 1).
-- Proves the pipeline end to end: a + NPC in a disc room (Phenac City), original
-- dialogue, a choice, a + flag and a reward item. Not part of any chapter; story
-- chapters start after the base story is finished.
return {
  kind = "quest",
  id = "test_ledger",
  title = "TEST: The Water Ledger",
  type = "side", -- cpqflow1: every quest with steps names its journal tab (it was the default "side")
  placeholder = true,
  flags = { "met", "helped", "declined", "beat_corwin", "beat_brask" },
  giver = "tamsin",
  place = "Phenac City",
  hint = "quest_hint",
  -- round 3: listed in the JOURNAL from the arrival in Phenac on (before Tamsin is met),
  -- with where her people stand (journal + world map marker) and her mails
  offer = { story = 995 },
  -- cpqflow2: a TEST quest never reaches a player's journal, map or P*DA (as polish6 did for its annex door): listed only on a
  -- developer install (PlusJournal reads `journal`, PlusCond { dev = true }: colosseum_plus/dev/editor.txt)
  journal = { dev = true }, -- cpqflow2
  offerHint = "offer_hint",
  where = { room = "M1_out", x = -62, z = 92, label = "where_plaza" },
  steps = {
    { id = "meet", text = "hello", title = "step_meet", flag = "met", where = { room = "M1_out", x = -62, z = 92 } },
    { id = "help", text = "ask", title = "step_help", flag = "helped" },
    { id = "corwin", title = "step_corwin", flag = "beat_corwin", where = { room = "M1_out", x = -40, z = 120 } },
  },
  mails = {
    { id = "invite", from = "tamsin_name", subject = "mail_invite_subject", body = "mail_invite_body", when = { all = { { story = 995 }, { dev = true } } } }, -- cpqflow2: dev only
    { id = "thanks", from = "tamsin_name", subject = "mail_thanks_subject", body = "mail_thanks_body", when = { all = { { flag = "test_ledger.helped" }, { dev = true } } } }, -- cpqflow2: dev only
  },
  speakers = {
    tamsin = { name = "tamsin_name", npc = "tamsin" },
  },
  scripts = {
    -- Tamsin, by the Phenac plaza
    talk_tamsin = function(p)
      if p.flag("helped") then
        p.say("later")
        return
      end
      if not p.flag("met") then
        p.say("hello")
        p.setFlag("met")
        p.setQuest("active")
      end
      local yes = p.yesno(p.flag("declined") and "again" or "ask")
      if yes then
        p.say("yes")
        p.giveItem(13, 1) -- a disc item by id (the bag shows the disc's own name)
        p.setFlag("helped")
        p.setQuest("done")
      else
        p.say("no")
        p.setFlag("declined")
      end
    end,
    -- the storeroom's shelf (a trigger inside the + room)
    annex_shelf = function(p)
      p.say("sign_annex")
    end,
    annex_hint = function(p)
      p.say("door_hint")
    end,
  },
}
