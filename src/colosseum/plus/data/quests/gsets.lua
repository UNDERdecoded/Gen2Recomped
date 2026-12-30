-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): side quest GSETS "The Families' Gifts" (GEMS-1 feature 7). Given by SEFA's P*DA
-- mail when the first family's mural panel wakes on the RESONANCE ALTAR's back wall. A lit panel answers when Wes reads it
-- (rooms/gem_altar's gshrine.panel_* spots, plus/legends/GemCrafts2): the three BIRDS - a wind road to the AERIE II; the
-- three REGIS - their sealed vault opens once; LATIAS + LATIOS - their islet and a gift; GROUDON + KYOGRE + RAYQUAZA - the
-- CALM (a toggle that stills the weather zones). Reading a panel never touches a gem.
local ANY = { any = { { flag = "gshrine.set_birds" }, { flag = "gshrine.set_regis" }, { flag = "gshrine.set_eons" }, { flag = "gshrine.set_weather" } } }
local AT = { room = "plus:gem_altar", x = 0, z = -150 }
return {
  kind = "quest",
  id = "gsets",
  title = "The Families' Gifts",
  type = "side",
  offer = ANY,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:gem_altar", x = 0, z = -150, label = "gsets.where" },
  giver = "sefa",
  flags = { "first", "birds", "regis", "eons", "weather" },
  speakers = { sefa = { name = "i4.sefa_name" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = ANY },
  },
  steps = {
    { id = "first", text = "step_first", flag = "first", where = AT },
    { id = "birds", text = "step_birds", flag = "birds", where = AT },
    { id = "regis", text = "step_regis", flag = "regis", where = AT },
    { id = "eons", text = "step_eons", flag = "eons", where = AT },
    { id = "weather", text = "step_weather", flag = "weather", where = AT },
  },
  scripts = {},
}
