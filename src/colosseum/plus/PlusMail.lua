-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MAILS (foundation round 3): quest givers write to Wes's P*DA.
--
-- A quest lists `mails = { { id, from, subject, body = "text keys", when = cond } }`.
-- When a mail's condition holds (checked at rest in the field, once a second) it
-- ARRIVES through the port's own e-mail code: field/Mail27.receive (the received
-- list + unread mark, saved beside the field save - so inside the + slot) and
-- field/Mail28.notify (the arrival notice and tone). The P*DA's e-mail screens
-- then show it like a disc mail: Mail27.row answers for + mail ids with a row
-- whose subject / sender / body are + message ids, and GameWindows' text lookup
-- answers for those ids with the + lines. Both wrappers pass every other id
-- through and do nothing outside a COLOSSEUM+ run.
--   ids: + mails 0xF000.. (disc mails are < 0x200), kept per slot in the + state
--   (doc.mailIds: "quest.mail" -> id) so a content change never renumbers a
--   received mail; message ids 0x7F0000 + 4 x n (+0 subject, +1 sender, +2 body).

local Content = require("src.colosseum.plus.PlusContent")

local M = {}
M.FIRST_ID = 0xF000
M.MSG_BASE = 0x7F0000
M.LINE = 40           -- body characters per line (the e-mail page's width)
M.CHECK = 1.0         -- seconds between checks
M.stats = { sent = 0, rows = 0, texts = 0 }

local function active()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end

-- ---- ids (pure: tests) ------------------------------------------------------------------------
function M.idFor(doc, ref)
  doc.mailIds = doc.mailIds or {}
  local id = doc.mailIds[ref]
  if id then return id, false end
  local top = M.FIRST_ID - 1
  for _, v in pairs(doc.mailIds) do if v > top then top = v end end
  doc.mailIds[ref] = top + 1
  return top + 1, true
end

function M.refOf(doc, id)
  for ref, v in pairs(doc and doc.mailIds or {}) do if v == id then return ref end end
  return nil
end

function M.isPlusId(id) return type(id) == "number" and id >= M.FIRST_ID and id < M.FIRST_ID + 0x1000 end
function M.msgIds(id)
  local n = (id - M.FIRST_ID) * 4
  return M.MSG_BASE + n, M.MSG_BASE + n + 1, M.MSG_BASE + n + 2
end

-- the mail record of "quest.mail"
function M.mailOf(c, ref)
  local qid, mid = tostring(ref):match("^([^%.]+)%.(.+)$")
  local q = qid and c.quests[qid]
  for _, m in ipairs(q and q.mails or {}) do if m.id == mid then return m, q end end
  return nil
end

-- word wrap a body into lines joined with the game's line break (0x01 0x00)
function M.bodyText(lines)
  local out = {}
  for _, s in ipairs(type(lines) == "table" and lines or { lines }) do
    local cur = ""
    for w in tostring(s):gmatch("%S+") do
      if cur == "" then cur = w elseif #cur + 1 + #w <= M.LINE then cur = cur .. " " .. w else out[#out + 1] = cur; cur = w end
    end
    if cur ~= "" then out[#out + 1] = cur end
  end
  return table.concat(out, "\1\0")
end

-- the text of a + message id (nil when not one)
function M.text(c, doc, msgId, playerName)
  if type(msgId) ~= "number" or msgId < M.MSG_BASE or msgId >= M.MSG_BASE + 0x4000 then return nil end
  local n = msgId - M.MSG_BASE
  local id, part = M.FIRST_ID + math.floor(n / 4), n % 4
  local ref = M.refOf(doc, id)
  if not ref then return nil end
  local m, q = M.mailOf(c, ref)
  if not m then return nil end
  local key = part == 0 and m.subject or (part == 1 and m.from or m.body)
  local lit = (part == 0 and m.subjectLit) or (part == 1 and m.fromLit) or nil -- cpqflow1: a literal subject / sender (the MAIN quests' mails: their title)
  if lit then return (tostring(lit):gsub("{player}", playerName or "WES")) end -- cpqflow1
  if part == 2 and m.bodyLit then return (M.bodyText(m.bodyLit):gsub("{player}", playerName or "WES")) end -- cpqflow1: a literal body (the gyms' circuit mails)
  local s = Content.text(c, q.id, key, "en")
  if s == nil then return "[" .. tostring(key) .. "]" end
  if part == 2 then s = M.bodyText(s) elseif type(s) == "table" then s = table.concat(s, " ") end
  return (s:gsub("{player}", playerName or "WES"))
end

-- ---- the wrappers (once) ----------------------------------------------------------------------
function M.install()
  local okM, M27 = pcall(require, "src.colosseum.field.Mail27")
  local okW, GW = pcall(require, "src.colosseum.field.GameWindows")
  if okM and type(M27) == "table" and not M27._plusMail then
    M27._plusMail = true
    local oRow = M27.row
    M27.row = function(f, id, ...)
      local s = active()
      if s and M.isPlusId(id) and M.refOf(s.store.doc, id) then
        M.stats.rows = M.stats.rows + 1
        local sub, from, body = M.msgIds(id)
        return { subject = sub, sender = from, body = body, flag = 0, plus = true }
      end
      return oRow(f, id, ...)
    end
  end
  if okW and type(GW) == "table" and not GW._plusMail then
    GW._plusMail = true
    local oText = GW.text
    GW.text = function(w, id, ...)
      local s = active()
      if s and type(id) == "number" and id >= M.MSG_BASE and id < M.MSG_BASE + 0x4000 then
        local name
        pcall(function() name = require("src.colosseum.field.FieldNames").get(w.f).player end)
        local t = M.text(s.watcher.content, s.store.doc, id, name)
        if t then M.stats.texts = M.stats.texts + 1; return t end
      end
      return oText(w, id, ...)
    end
  end
end

-- ---- delivery (PlusField at rest) ----------------------------------------------------------------
function M.update(session, f, dt)
  session.mailT = (session.mailT or 0) + dt
  if session.mailT < M.CHECK then return end
  session.mailT = 0
  local c, store, pf = session.watcher.content, session.store, session.field
  pcall(function() require("src.colosseum.plus.ux.QuestGivers").migrate(session, f) end) -- cpqflow1: an old save's known offers count as given (once; no mail flood)
  local M27 = require("src.colosseum.field.Mail27")
  local due = {}
  for qid, q in pairs(c.quests or {}) do
    for _, m in ipairs(q.mails or {}) do
      local ref = qid .. "." .. m.id
      local sentKey = "plus.mail_" .. qid .. "_" .. m.id
      if not store:var(sentKey) and not (m.qfSkip and store:quest(m.qfSkip) == "done") and pf:cond(m.when, f) then due[#due + 1] = { ref = ref, key = sentKey } end -- cpqflow1: (an announce mail never arrives for a quest already done: ux/QuestGivers)
    end
  end
  table.sort(due, function(a, b) return a.ref < b.ref end)
  for _, d in ipairs(due) do
    local id, fresh = M.idFor(store.doc, d.ref)
    -- cpqflow1: a fresh id the P*DA's list already holds (the list saves at once, the + state with the game save: a quit in
    -- between left old ids in the list) moves up past them - else the new mail was refused as "already received"
    if fresh and M27.state and M27.has then
      local st27 = M27.state(f)
      local guard = 0
      while st27 and M27.has(st27, id) and guard < 0x1000 do id = id + 1; guard = guard + 1 end
      store.doc.mailIds[d.ref] = id
    end
    local ok = M27.receive(f, id)
    store:setVar(d.key, true)
    store.dirty = true
    if ok then
      M.stats.sent = M.stats.sent + 1
      M.last = { ref = d.ref, id = id }
      pcall(function() require("src.colosseum.field.Mail28").notify(f) end)
    end
    return -- one arrival at a time (the notice shows one)
  end
end

return M
