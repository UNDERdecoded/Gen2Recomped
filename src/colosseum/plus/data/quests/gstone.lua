-- COLOSSEUM+ CPLUS-GEMS-3 (-- cpgems3): side quest GSTONE "The Weather Stones" (GEMS-1 feature 4). Given by SEFA's P*DA mail
-- after the credits once Wes holds a legendary gem (or by the first stone he reads - the quest starts there too). Seven
-- old standing stones at road stops each hold ONE legendary's gem in a hollow: set it and that stretch of road takes the
-- legendary's weather or hour (KYOGRE rain, GROUDON sun, ZAPDOS storm, ARTICUNO hail, HO-OH dawn, CELEBI night, JIRACHI
-- clear skies) and a hidden spot opens; lift it and the road is as it was. The gem is never taken - the stone keeps only
-- its light. Wake all seven + make one stone's find = done. Scripts: plus/legends/GemCrafts3 (the stand-ins below until
-- its content pass puts the real talks in).
local POST = { credits = true }
-- cpqflow2: SEFA's third mail - after the radar's first find (or six lit sockets for a player who skips the radar), so her
-- mails arrive one story beat at a time: altar -> radar -> stones. The first stone read still starts it any time.
local GIVE = { all = { POST, { flag = "gcut.gem_held" }, { any = { { flag = "gradar.found1" }, { flag = "gshrine.lit6" } } } } } -- cpqflow2
local scripts = {}
for _, id in ipairs({ "tide", "magma", "storm", "rime", "dawn", "hours", "wish" }) do
  scripts["stone_" .. id] = function(p) p.speaker(nil); p.say("busy") end
end
return {
  kind = "quest",
  id = "gstone",
  title = "The Weather Stones",
  type = "side",
  offer = GIVE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "sefa",
  flags = { "woke1", "found1", "all", "all_said",
    "woke_tide", "woke_magma", "woke_storm", "woke_rime", "woke_dawn", "woke_hours", "woke_wish" },
  speakers = { sefa = { name = "i4.sefa_name" } },
  mails = {
    { id = "sefa", from = "sefa_from", subject = "mail_subject", body = "mail_body", when = GIVE },
  },
  steps = {
    { id = "woke1", text = "step_woke1", flag = "woke1", dest = false },
    { id = "found1", text = "step_found1", flag = "found1", dest = false },
    { id = "all", text = "step_all", flag = "all", dest = false },
  },
  scripts = scripts,
}
