-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): side quest GSPIRIT "Spirits of the Altar" (GEMS-1 feature 6). Given by SEFA's P*DA
-- mail at six lit sockets. At a lit pedestal of the RESONANCE ALTAR Wes may call that legendary's spirit: a battle against
-- it at full power (Lv 70, not a Shadow, never caught - encounters/gems2 spirit_*), once a day each; the first win of each
-- spirit gives a PP MAX, later wins a RARE CANDY (plus/legends/GemCrafts2). The gem only answers - it is never used up.
local AT = { room = "plus:gem_altar", x = 0, z = -30 }
return {
  kind = "quest",
  id = "gspirit",
  title = "Spirits of the Altar",
  type = "side",
  offer = { flag = "gshrine.lit6" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:gem_altar", x = 0, z = -30, label = "gspirit.where" },
  giver = "sefa",
  flags = { "first", "all" },
  speakers = { sefa = { name = "i4.sefa_name" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = { flag = "gshrine.lit6" } },
  },
  steps = {
    { id = "first", text = "step_first", flag = "first", where = AT },
    { id = "all", text = "step_all", flag = "all", where = AT },
  },
  scripts = {},
}
