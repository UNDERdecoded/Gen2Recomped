-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): side quest GRADAR "Gem Resonance" (GEMS-1 feature 5). Given by SEFA's P*DA mail
-- after the credits once Wes holds a legendary gem: she tuned his P*DA to the gems' hum. While the quest runs, the gems he
-- carries ping when a hidden find is near (the P*DA notice gives its bearing and distance; more gems = longer reach -
-- plus/legends/GemCrafts2 over finds/FindSparkle's registry). Three finds made with the radar's help complete it; the
-- radar keeps working after.
local POST = { credits = true }
-- cpqflow2: SEFA's mail says she "measured it in the Hollow" - it comes after Wes's first offering at the RESONANCE ALTAR
-- (gshrine.first), not in the same breath as her altar mail + HOSK's mail (4 mails at once before).
local GIVE = { all = { POST, { flag = "gcut.gem_held" }, { flag = "gshrine.first" } } } -- cpqflow2
return {
  kind = "quest",
  id = "gradar",
  title = "Gem Resonance",
  type = "side",
  offer = GIVE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "sefa",
  flags = { "found1", "found3" },
  speakers = { sefa = { name = "i4.sefa_name" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = GIVE },
  },
  steps = {
    { id = "found1", text = "step_found1", flag = "found1", dest = false },
    { id = "found3", text = "step_found3", flag = "found3", dest = false },
  },
  scripts = {},
}
