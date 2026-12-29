-- COLOSSEUM+ CPLUS-GEMS-1 (-- cpgems1): side quest GSHRINE "The Resonance Altar" (rooms/gem_altar.lua, off the RELIC CIRCLE).
-- USER 2026-12-26: all nine gem ideas; this is item 1 (SHRINE PEDESTALS) + item 2 (the signature CHARMS). Given by SEFA's P*DA
-- mail after the credits once Wes holds a legendary gem (her archive found the altar's record) and by the altar itself on the
-- first visit. Offering a gem at its pedestal lights its socket: the altar takes only a RESONANCE IMPRINT - the gem stays in
-- the bag - a statue of that legendary rises, its story is read, and its CHARM is given (works whenever that legendary battles
-- for Wes; no held-item slot). All eighteen lit -> the HEART OF ORRE CREST. The scripts are plus/legends/GemCrafts' (they
-- replace the stand-ins below at content load).
local POST = { credits = true }
local scripts = {
  enter = function(p) p.speaker(nil); p.say("busy") end,
  altar = function(p) p.speaker(nil); p.say("busy") end,
}
local LQS = { "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq13", "lq14", "lq15", "lq16", "lq17", "lq18" }
local flags = { "asked", "first", "crest", "lit6", "lit12", "lit18", "set_birds", "set_regis", "set_eons", "set_stars", "set_weather", "set_bells", "set_mew" }
for _, lq in ipairs(LQS) do
  scripts["ped_" .. lq] = function(p) p.speaker(nil); p.say("busy") end
  flags[#flags + 1] = lq
end
-- cpgems2: the lit mural panels' gifts (quest gsets; plus/legends/GemCrafts2 replaces these stand-ins)
for _, id in ipairs({ "birds", "regis", "eons", "weather" }) do scripts["panel_" .. id] = function(p) p.speaker(nil); p.say("busy") end end
return {
  kind = "quest",
  id = "gshrine",
  title = "The Resonance Altar",
  type = "side",
  offer = { all = { POST, { flag = "gcut.gem_held" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:gem_altar", x = 0, z = -8, label = "gshrine.where" },
  giver = "sefa",
  flags = flags,
  speakers = { sefa = { name = "i4.sefa_name" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = { all = { POST, { flag = "gcut.gem_held" } } } },
    -- cpqflow2: SEFA's "Eighteen lights" mail arrived in the same breath as her gcrest mail (two mails, one sender, one
    -- moment): its lines now open gcrest's mail "Mt. Battle is calling" (text/en/gcrest.lua mail_body), the one mail that
    -- gives THE HEART OF ORRE. (Was: { id = "crest", ..., when = { flag = "gshrine.crest" } }.)
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:relic_circle", x = -170, z = 4 } },
    { id = "first", text = "step_first", flag = "first", where = { room = "plus:gem_altar", x = 0, z = -8 } },
    { id = "crest", text = "step_crest", flag = "crest", where = { room = "plus:gem_altar", x = 0, z = -8 } },
  },
  scripts = scripts,
}
