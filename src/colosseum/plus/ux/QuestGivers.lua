-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-QUESTFLOW-1 (-- cpqflow1): every quest has a real GIVER (user 2026-12-26, verbatim: "Make sure quests
-- are given when the story calls for them by email as well, or when a person talks to the npc that has the side quest etc").
--
-- 1. THE ANNOUNCE MAILS. The quest audit (scratch_claude/cplus/qflow1 NOTES, table) found the quests whose start is not a
--    person's talk and that had no P*DA mail: they began when Wes walked into a room, picked something up or reached a
--    story flag, and showed in the journal with nobody having told him. Each now gets a mail at its story moment (its own
--    `offer`, or `when` here): sender / subject / body in text ns "qflow1" (data/text/en/qflow1.lua), delivered through the
--    quest's own `mails` list (PlusMail: once, at rest in the field, the disc's arrival notice), never once the quest is done.
-- 2. HEARD. A quest that has not started shows in the journal only once it was GIVEN: one of its mails arrived, or Wes talked
--    to a person linked to it (QuestMarkers.questsOf: its giver, a talker / trainer in its namespace, an entity's `quest`).
--    PlusField:startNpc notes the talk (var plus.heard_<quest>); PlusJournal.ctx asks M.heard.
--    The MAIN line by mail as well: every main quest with an offer and no mail gets one from its giver at its story moment
--    (subject = its title, body = its own offer hint), except NO_AUTO (the prologue). An OLD save (quests already under way)
--    migrates once: every offer it could already see counts as given and its mail as sent (no flood) - M.migrate.
-- 3. TALK_TRIGGER: the few quests whose start IS a person speaking at a trigger (JORY at his locker, JORY in the vault pens,
--    CELEBI in the valley) - a giver in the scene, no mail needed.

local M = {}
M.NS = "qflow1"
M.MAIL_ID = "qf_give"

-- quest id -> { when = cond (default: the quest's offer) }; text keys <id>_from / <id>_subj / <id>_body in ns qflow1
M.ANNOUNCE = {
  camp1 = { when = { all = { { discFlag = 1015 }, { discFlag = 2468 } } } }, -- (no offer: I2's story point, the open roads)
  cpaerie2l = {}, cpwreck = {}, dnraid = {}, e13 = {}, e14 = {}, i9 = {},
  lq04 = {}, lq05 = {}, lq07 = {}, lq08 = {}, lq09 = {}, lq10 = {}, lq11 = {}, lq12 = {}, lq14 = {},
  raid = {}, sq04 = {}, sq06 = {}, sq11 = {}, sq16 = {}, sq21 = {}, sq46 = {}, sq50 = {}, sq51 = {}, sq52 = {}, sq57 = {},
}
M.TALK_TRIGGER = { sq01 = "jory", sq48 = "jory", sq60 = "celebi", lboard = "the LIGHT request board in Agate (reading it hands out its requests)" }
M.NO_AUTO = { p1 = true } -- the prologue (Team Snagem's hideout, before the P*DA): no story mail
M.stats = { applied = 0, heardTalks = 0 }

-- at content load (PlusContent.load): the announce mails joined to their quests' `mails`
function M.apply(c)
  for qid, a in pairs(M.ANNOUNCE) do
    local q = c.quests and c.quests[qid]
    if q then
      q.mails = q.mails or {}
      local have = false
      for _, m in ipairs(q.mails) do if m.id == M.MAIL_ID then have = true end end
      if not have then
        q.mails[#q.mails + 1] = { id = M.MAIL_ID, from = M.NS .. "." .. qid .. "_from", subject = M.NS .. "." .. qid .. "_subj",
          body = M.NS .. "." .. qid .. "_body", when = a.when or q.offer, qfSkip = qid }
        M.stats.applied = M.stats.applied + 1
      end
    end
  end
  -- the MAIN story line by mail too ("given when the story calls for them by email"): a main quest with an offer and no mail
  -- gets one at its story moment from its giver (or its first person), the quest's title as the subject, its offer hint as the
  -- body (lines the quest already has; nothing new to write)
  local ids = {}
  for id in pairs(c.quests or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, qid in ipairs(ids) do
    local q = c.quests[qid]
    if q.type == "main" and q.offer ~= nil and type(q.steps) == "table" and #q.steps > 0 and not (q.mails and #q.mails > 0) and not M.NO_AUTO[qid] then
      local bodyKey = (M.textOk(c, qid, q.mailBody) and q.mailBody) or (M.textOk(c, qid, q.offerHint) and q.offerHint) or (M.textOk(c, qid, q.hint) and q.hint) or nil -- cpsavemail1: + q.mailBody (a giver's own mail text: the gym leaders)
      local bodyLit
      if not bodyKey and qid:match("^gym%d$") then -- the gyms have no hint line: the circuit's notice (title + its place line)
        local wl = type(q.where) == "table" and q.where.label
        local place = M.textOk(c, qid, wl) and c.text.en[(wl:match("^([^%.]+)%.") or qid)][wl:match("%.(.+)$") or wl] or nil
        if type(place) == "table" then place = table.concat(place, " ") end
        bodyLit = ("ORRE GYM CIRCUIT: %s%s now takes challengers. Its leader waits inside - beat the hall's trainers, then win the badge."):format(tostring(q.title or qid), place and (" (" .. place .. ")") or "")
        -- cpqflow2: the same notice is the quest's offer hint, so an offered gym's JOURNAL entry and the tracked-quest callout
        -- say what the mail said (they showed no line at all)
        local en = c.text and c.text.en
        if type(en) == "table" and type(en[qid]) == "table" and q.offerHint == nil then en[qid].qf_offer = bodyLit; q.offerHint = "qf_offer" end -- cpqflow2
      end
      if bodyKey or bodyLit then
        local fromKey
        local sp = type(q.speakers) == "table" and q.speakers or {}
        if q.giver and type(sp[q.giver]) == "table" and M.textOk(c, qid, sp[q.giver].name) then fromKey = sp[q.giver].name end
        if not fromKey then
          local ks = {}
          for k in pairs(sp) do if k ~= "rui" then ks[#ks + 1] = k end end
          table.sort(ks)
          for _, k in ipairs(ks) do if type(sp[k]) == "table" and M.textOk(c, qid, sp[k].name) then fromKey = sp[k].name; break end end
        end
        local title = tostring(q.title or qid)
        if #title > 24 then title = title:sub(1, 22) .. ".." end
        q.mails = q.mails or {}
        q.mails[#q.mails + 1] = { id = M.MAIL_ID, from = fromKey, fromLit = (not fromKey) and "P*DA NEWS" or nil, subjectLit = title, body = bodyKey, bodyLit = bodyLit,
          when = q.offer, qfSkip = qid, auto = true }
        M.stats.autoMain = (M.stats.autoMain or 0) + 1
      end
    end
  end
end

-- a text key of quest qid's namespace that has a line
function M.textOk(c, qid, key)
  if type(key) ~= "string" then return false end
  local full = key:find("%.") and key or (qid .. "." .. key)
  local ns, k = full:match("^([^%.]+)%.(.+)$")
  local l = c.text and (c.text.en or {})
  return (l and l[ns] and l[ns][k]) ~= nil
end

-- an old save (quests already under way when this round arrived): every quest it could already see as offered counts as
-- given (it was listed before), and its announce mail as sent - no flood of mails for quests the player already knew.
-- A new game (no quest state yet) migrates nothing. Once per slot (var plus.qflow1_mig).
function M.migrate(session, f)
  local store, c, pf = session.store, session.watcher and session.watcher.content, session.field
  if not (store and c and pf) or store:var("plus.qflow1_mig") then return end
  local old = next(store.doc.quests or {}) ~= nil
  local n = 0
  if old then
    for qid, q in pairs(c.quests or {}) do
      if store:quest(qid) == nil and q.offer ~= nil and pf:cond(q.offer, f) then
        store:setVar("plus.heard_" .. qid, true); n = n + 1
        for _, m in ipairs(q.mails or {}) do if m.id == M.MAIL_ID then store:setVar("plus.mail_" .. qid .. "_" .. m.id, true) end end
      end
    end
  end
  store:setVar("plus.qflow1_mig", true); store.dirty = true
  M.stats.migrated = n
end

-- has quest qid been given to Wes? (started, a mail of it arrived, or he talked to its person)
function M.heard(store, c, qid)
  if store:quest(qid) ~= nil then return true end
  if store:var("plus.heard_" .. qid) then return true end
  local q = c and c.quests and c.quests[qid]
  for _, m in ipairs(q and q.mails or {}) do
    if store:var("plus.mail_" .. qid .. "_" .. tostring(m.id)) then return true end
  end
  return false
end

-- PlusField:startNpc: Wes talks to entity e - every quest it is linked to counts as heard
function M.noteTalk(session, e)
  local c = session and session.watcher and session.watcher.content
  local store = session and session.store
  if not (c and store and type(e) == "table") then return end
  local QM = require("src.colosseum.plus.ux.QuestMarkers")
  for _, qid in ipairs(QM.questsOf(c, e)) do
    if not store:var("plus.heard_" .. qid) then store:setVar("plus.heard_" .. qid, true); store.dirty = true; M.stats.heardTalks = M.stats.heardTalks + 1 end
  end
end

return M
