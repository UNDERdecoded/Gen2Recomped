-- COLOSSEUM+ CPLUS-HOMECOMING-1 (-- cphome1): HOMECOMING (side quest; plus/legends/LegendGems). User 2026-12-26: "In the post
-- game if you catch purify and take them back to the locations they were captured you should get a special item".
-- Given by DR. ISCA (the AERIE II's research deck) after the credits, once a purified legendary has been in the party (her
-- P*DA mail first). Then: a PURIFIED legendary in the party brought back to where it was snagged steps out, remembers, and
-- finds something for Wes (an item + full friendship), once per legendary. The scene and the trigger are LegendGems'.
local POST = { credits = true }
local function step(lq) return { id = lq, text = "step_" .. lq, flag = lq } end
return {
  kind = "quest",
  id = "home1",
  title = "Homecoming",
  type = "side",
  offer = { all = { POST, { flag = "home1.seen_pure" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:aerie2_deck", x = 42, z = 12, label = "home1.where" },
  giver = "isca",
  flags = { "asked", "seen_pure", "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12",
    "lq13", "lq14", "lq15", "lq16", "lq17", "lq18" },
  speakers = { isca = { name = "cpaerie2.isca_name", npc = "a2_isca" }, rui = { name = "rui_name" } },
  mails = {
    { id = "home", from = "isca_from", subject = "mail_subject", body = "mail_body", when = { all = { POST, { flag = "home1.seen_pure" }, { flag = "home2.heard", is = false } } } }, -- cphome2: the calls heard first -> home2's "heard" mail instead
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:aerie2_deck", x = 42, z = 12 } },
    step("lq01"), step("lq02"), step("lq03"), step("lq04"), step("lq05"), step("lq06"), step("lq07"), step("lq08"),
    step("lq09"), step("lq10"), step("lq11"), step("lq12"), step("lq13"), step("lq14"), step("lq15"), step("lq16"), step("lq17"), step("lq18"),
  },
  scripts = {},
}
