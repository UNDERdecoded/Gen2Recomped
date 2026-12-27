-- COLOSSEUM+ CPLUS-GEMS-1 (-- cpgems1): side quest GCUT "A Sliver of Light" - HOSK THE GEM CUTTER in Pyrite (overlays/
-- M2_out_gcut.lua). USER 2026-12-26 (verbatim): "Add all of this for the gem cutter explain it's only taking a small piece and
-- you can keep the stone so they're still usable". Given by HOSK's P*DA mail after the credits once Wes holds a legendary gem
-- (and by talking to him). He takes ONLY A SLIVER off a gem - the gem goes straight back to Wes, whole and still usable for
-- every other thing (the Jirachi / Celebi seals, the altar...) - and cuts a CHARM Wes can wear in the field (one per gem;
-- which one is worn is chosen at his stall). The talk itself is plus/legends/GemCrafts' (it replaces talk_hosk at content load).
local POST = { credits = true }
return {
  kind = "quest",
  id = "gcut",
  title = "A Sliver of Light",
  type = "side",
  offer = { all = { POST, { flag = "gcut.gem_held" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 30, z = 196, label = "gcut.where" },
  giver = "hosk",
  flags = { "asked", "first", "all", "gem_held","lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq13", "lq14",
    "lq15", "lq16", "lq17", "lq18" },
  speakers = { hosk = { name = "hosk_name", npc = "gcut_hosk" } },
  mails = {
    { id = "hosk", from = "hosk_from", subject = "mail_subject", body = "mail_body", when = { all = { POST, { flag = "gcut.gem_held" } } } },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 30, z = 196 } },
    { id = "first", text = "step_first", flag = "first", where = { room = "M2_out", x = 30, z = 196 } },
    { id = "all", text = "step_all", flag = "all", where = { room = "M2_out", x = 30, z = 196 } },
  },
  scripts = {
    -- (stand-in until GemCrafts installs the real talk on the first field tick)
    talk_hosk = function(p) p.speaker("hosk"); p.say("busy") end,
  },
}
