-- COLOSSEUM+ CPLUS-HOMECOMING-1 (-- cphome1): THE SIXTEEN GEMS (side quest; plus/legends/LegendGems). Every legendary the
-- hunters held leaves a GEM where it was snagged (a hidden sparkle at the capture spot, there once the legendary is snagged
-- or gone). DR. ISCA (the AERIE II's research deck) gives the quest after the credits, her P*DA mail first. JIRACHI's dome
-- and CELEBI's grove only open with the other legendaries' gems + area keys the player already earns (LegendGems.NEED);
-- every other hunt, key quest and giver is unchanged. The finds, the scenes and the gates are LegendGems' (plain Lua); this
-- file carries the journal, the mails and the sealed doors' lines.
local POST = { credits = true }
local function step(lq) return { id = lq, text = "step_" .. lq, flag = lq, where = { room = "plus:aerie2_deck" } } end
return {
  kind = "quest",
  id = "lgem",
  title = "The Sixteen Gems",
  type = "side",
  offer = { all = { POST, { flag = "lgem.can_find" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:aerie2_deck", x = 42, z = 12, label = "lgem.where" },
  giver = "isca",
  flags = { "asked", "can_find", "migrated", "j_open", "c_open", "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09",
    "lq10", "lq11", "lq12", "lq13", "lq14", "lq15", "lq16", "lq17", "lq18" },
  speakers = { isca = { name = "cpaerie2.isca_name", npc = "a2_isca" }, rui = { name = "rui_name" } },
  mails = {
    { id = "gems", from = "isca_from", subject = "mail_gems_subject", body = "mail_gems_body", when = { all = { POST, { flag = "lgem.can_find" } } } },
    { id = "jirachi", from = "isca_from", subject = "mail_j_subject", body = "mail_j_body", when = { all = { POST, { flag = "lgem.j_open" } } } },
    { id = "celebi", from = "isca_from", subject = "mail_c_subject", body = "mail_c_body", when = { all = { POST, { flag = "lgem.c_open" } } } },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:aerie2_deck", x = 42, z = 12 } },
    step("lq17"), step("lq18"), step("lq01"), step("lq02"), step("lq03"), step("lq04"), step("lq05"), step("lq06"), step("lq07"), step("lq08"),
    step("lq09"), step("lq10"), step("lq11"), step("lq12"), step("lq16"),
    { id = "jirachi", text = "step_j", flag = "j_open", where = { room = "plus:e8_grounds" } },
    step("lq13"), step("lq14"),
    { id = "celebi", text = "step_c", flag = "c_open", where = { room = "plus:e9_shift" } },
    step("lq15"),
  },
  scripts = {
    -- the sealed doors (LegendGems.apply adds the trigger only while Wes holds the hunt's own key but the gate is shut)
    sealed_j = function(p) p.speaker(nil); p.say("sealed_j", { n = tostring(p.var("count") or 0) }) end,
    sealed_c = function(p) p.speaker(nil); p.say("sealed_c", { n = tostring(p.var("count") or 0) }) end,
  },
}
