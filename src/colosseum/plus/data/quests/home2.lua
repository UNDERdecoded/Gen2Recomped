-- COLOSSEUM+ CPLUS-HOMECOMING-2 (-- cphome2): A DISTANT CALL (side quest; plus/legends/Homecoming2). USER 2026-12-27: "After
-- purifying them it should tell you return to his home or something along them lines mysterious".
-- Given by the legendary itself: right after a quest legendary (LegendGems.GEMS) is purified - before or after the credits -
-- the screen dims, a faint glow, and it "looks toward" where it was held, as a riddle (never the room's name). The riddle goes
-- into this quest as a step (shown only once heard: Homecoming2 filters the journal); the step ticks when that legendary's
-- HOMECOMING (home1) is done. If the calls were heard before DR. ISCA's HOMECOMING idea, her mail below says so.
local POST = { credits = true }
local function step(lq) return { id = lq, text = "step_" .. lq, flag = "home_" .. lq, heard = "heard_" .. lq } end
return {
  kind = "quest",
  id = "home2",
  title = "A Distant Call",
  type = "side",
  hint = "hint",
  doneHint = "done_hint",
  giver = "call",
  flags = { "heard", "heard_lq01", "heard_lq02", "heard_lq03", "heard_lq04", "heard_lq05", "heard_lq06", "heard_lq07", "heard_lq08",
    "heard_lq09", "heard_lq10", "heard_lq11", "heard_lq12", "heard_lq13", "heard_lq14", "heard_lq15", "heard_lq16", "heard_lq17",
    "heard_lq18", "home_lq01", "home_lq02", "home_lq03", "home_lq04", "home_lq05", "home_lq06", "home_lq07", "home_lq08",
    "home_lq09", "home_lq10", "home_lq11", "home_lq12", "home_lq13", "home_lq14", "home_lq15", "home_lq16", "home_lq17", "home_lq18" },
  speakers = { call = { name = "giver_name" }, isca = { name = "isca_from", npc = "a2_isca" } },
  mails = {
    { id = "heard", from = "isca_from", subject = "mail_subject", body = "mail_body",
      when = { all = { POST, { flag = "home1.seen_pure" }, { flag = "home2.heard" }, { flag = "home1.asked", is = false } } } },
  },
  steps = {
    step("lq01"), step("lq02"), step("lq03"), step("lq04"), step("lq05"), step("lq06"), step("lq07"), step("lq08"), step("lq09"),
    step("lq10"), step("lq11"), step("lq12"), step("lq13"), step("lq14"), step("lq15"), step("lq16"), step("lq17"), step("lq18"),
  },
  scripts = {},
}
