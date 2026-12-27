-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): side quest GTUTOR "The Old Moves" (GEMS-1 feature 3). Given by DR. ISCA's P*DA mail
-- after the first legendary homecoming (home1.<lq>). Bring a purified legendary back to its capture spot again with its gem
-- in the bag: the place and the gem make it remember a move it can't learn in Gen 3 (plus/legends/GemCrafts2 M.TUTOR),
-- taught there - once per legendary. The gem stays whole in the bag.
local ANY = { any = {
  { flag = "home1.lq01" }, { flag = "home1.lq02" }, { flag = "home1.lq03" }, { flag = "home1.lq04" }, { flag = "home1.lq05" }, { flag = "home1.lq06" },
  { flag = "home1.lq07" }, { flag = "home1.lq08" }, { flag = "home1.lq09" }, { flag = "home1.lq10" }, { flag = "home1.lq11" }, { flag = "home1.lq12" },
  { flag = "home1.lq13" }, { flag = "home1.lq14" }, { flag = "home1.lq15" }, { flag = "home1.lq16" }, { flag = "home1.lq17" }, { flag = "home1.lq18" },
} }
local LQS = { "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq13", "lq14", "lq15", "lq16", "lq17", "lq18" }
local flags = { "first" }
for _, lq in ipairs(LQS) do flags[#flags + 1] = lq end
return {
  kind = "quest",
  id = "gtutor",
  title = "The Old Moves",
  type = "side",
  offer = ANY,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "isca",
  flags = flags,
  speakers = { isca = { name = "gtutor.isca_name" } },
  mails = {
    { id = "isca", from = "isca_from", subject = "mail_subject", body = "mail_body", when = ANY },
  },
  steps = {
    { id = "first", text = "step_first", flag = "first", dest = false },
  },
  scripts = {},
}
