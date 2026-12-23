-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 6: chapter E16 "Orre Survey" - the survey's ENGINE (COLOSSEUM_PLUS.md 3.5 E16, SQ54).
-- The survey itself (regions, tasks, ranks, the sites, the lines) is data: quests/e16.lua (`survey` = the book) and
-- quests/sq54.lua. This module answers the questions a data file cannot (it reads the save, read only):
--   p.surveyEval(book) -> { counts = { seen, caught, purified, light, radiant, quests, owed }, tasks = { [id] = { met,
--                          have, need } }, points, rank, reported }   (added to a quest script's `p` from
--                          postgame/PostScript's "-- postgame6" line)
--   p.surveyDaily(book) -> the day's three DAILY sites (ids; the same for everyone on one real date)
--   p.surveyRankOk(book, ev, i) -> ok, why    p.surveyRibbon(name) -> the lead POKeMON's ribbon (member.ribbons + 1, its survey record) -> its name or nil
--   * seen / caught: the P*DA STRATEGY MEMO's record (field/Memo2: seen = met in battle, caught = ever caught) and the
--     party / PC now; purified: party + PC members with `purified`; LIGHT / RADIANT: umbral/LightSeam.owned; quests:
--     the + store's quests marked done; owed: postgame/Recovery's missing list (3.7: knocked out once, still out there).
--   * THE SURVEY LENS (SQ54's key item, owned = + flag sq54.key): an extra shiny roll (1 / M.LENS_ODDS) for every wild
--     POKeMON of a + battle (the trails: runmodes/Shiny1.wild wrapped) and every DAY-CARE egg as it is made
--     (daycare/DayCarePlus.newEgg wrapped) - on top of the OPTIONS dial, in a + run only. Wrapped once, here.
-- Pure parts (eval, daily, rank) take a plain context so the tests run them. Original code, no disc data.

local M = {}
M.LENS_ODDS = 512
M.stats = { evals = 0, lensWild = 0, lensEggs = 0, ribbons = 0, installed = 0 }
local floor = math.floor

-- rank 1 is E16's (LINDE), ranks 2.. SQ54's (the SURVEY BOARD); a task's report is either quest's own flag
function M.rankFlag(i) return i == 1 and "e16.rank1" or ("sq54.rank" .. i) end

-- ---- pure --------------------------------------------------------------------------------------------------------
local function count(list, set)
  local n = 0
  for _, s in ipairs(list or {}) do if set[s] then n = n + 1 end end
  return n
end

-- ctx = { seen = { [species] = true }, caught = { ... }, flag = fn(name) -> bool, counts = { purified, light, radiant,
--          quests, owed } }
function M.evalTask(book, t, ctx)
  local reg = t.region and book.regions[t.region] or nil
  local have, need = 0, t.need or 1
  if t.kind == "seen" then have = count(reg and reg.species, ctx.seen)
  elseif t.kind == "caught" then have = count(reg and reg.species, ctx.caught)
  elseif t.kind == "rare" then have = (reg and (ctx.seen[reg.rare] or ctx.caught[reg.rare])) and 1 or 0; need = 1
  elseif t.kind == "shadow" then
    for _, id in ipairs(reg and reg.shadows or {}) do if ctx.flag("shadow.snag_" .. id) then have = have + 1 end end
    need = math.min(t.need or 99, #(reg and reg.shadows or {}))
  elseif t.kind == "owed" then have = (ctx.counts.owed or 99) == 0 and 1 or 0; need = 1
  elseif t.kind == "site" then have = ctx.flag(t.flag or ("e16.site_" .. t.id)) and 1 or 0; need = 1
  elseif t.kind == "count" then have = ctx.counts[t.what] or 0
  end
  return { met = have >= need and need > 0, have = have, need = need }
end

function M.eval(book, ctx)
  local out = { counts = ctx.counts, tasks = {}, points = 0, reported = 0, rank = 0 }
  for _, t in ipairs(book.tasks or {}) do
    local r = M.evalTask(book, t, ctx)
    r.reported = (ctx.flag("e16.rep_" .. t.id) or ctx.flag("sq54.rep_" .. t.id)) and true or false
    out.tasks[t.id] = r
    if r.reported then out.points = out.points + (t.points or 1); out.reported = out.reported + 1 end
  end
  out.points = out.points + (ctx.counts.daily or 0)
  for i in ipairs(book.ranks or {}) do if ctx.flag(M.rankFlag(i)) then out.rank = i end end
  M.stats.evals = M.stats.evals + 1
  return out
end

-- a rank's requirements against an eval: { ok, why = { "text keys" } }
function M.rankOk(book, ev, i)
  local rk = book.ranks[i]
  if not rk then return false, {} end
  local why = {}
  if ev.points < (rk.points or 0) then why[#why + 1] = "points" end
  for k, v in pairs(rk.counts or {}) do if (ev.counts[k] or 0) < v then why[#why + 1] = k end end
  for _, id in ipairs(rk.tasks or {}) do if not (ev.tasks[id] and ev.tasks[id].reported) then why[#why + 1] = "task:" .. id end end
  return #why == 0, why
end

-- the day's three sites: a hash of the date picks them (no two the same)
function M.daily(book, date, n)
  local sites = {}
  for _, t in ipairs(book.tasks or {}) do if t.kind == "site" then sites[#sites + 1] = t.id end end
  table.sort(sites)
  local h = 0
  for i = 1, #(date or "") do h = (h * 31 + (date:byte(i) or 0)) % 2147483647 end
  local out, used = {}, {}
  for k = 1, math.min(n or 3, #sites) do
    local i = (h + k * 7919) % #sites + 1
    while used[i] do i = i % #sites + 1 end
    used[i] = true
    out[#out + 1] = sites[i]
    h = (h * 1103515245 + 12345) % 2147483647
  end
  return out
end

-- ---- the save (read only) ---------------------------------------------------------------------------------------
local function session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active or nil
end
function M.context(p, host)
  local seen, caught = {}, {}
  pcall(function()
    local r = require("src.colosseum.field.Memo2").load()
    for k, v in pairs(r.seen or {}) do if v then seen[k] = true end end
    for k, v in pairs(r.caught or {}) do if v then caught[k] = true; seen[k] = true end end
  end)
  local party = host and host.umbralParty and host.umbralParty() or {}
  local boxes, side = {}, {}
  if host and host.umbralBoxes then boxes, side = host.umbralBoxes() end
  local purified = 0
  local function one(m)
    if type(m) ~= "table" or not m.species or m.egg then return end
    caught[m.species] = true; seen[m.species] = true
    if m.purified then purified = purified + 1 end
  end
  for _, m in ipairs(party) do one(m) end
  for _, box in pairs(boxes or {}) do if type(box) == "table" then for _, m in pairs(box) do one(m) end end end
  for _, m in ipairs(side or {}) do one(m) end
  local light, radiant = 0, 0
  pcall(function()
    local o = require("src.colosseum.plus.umbral.LightSeam").owned(party, boxes, side)
    light, radiant = o.light or 0, o.radiant or 0
  end)
  local quests = 0
  pcall(function()
    local s = session()
    for _, st in pairs(s and s.store and s.store.doc and s.store.doc.quests or {}) do if st == "done" then quests = quests + 1 end end
  end)
  local owed = 0
  pcall(function() owed = p.pgMissing and select(1, p.pgMissing()) or 0 end)
  local nSeen, nCaught = 0, 0
  for _ in pairs(seen) do nSeen = nSeen + 1 end
  for _ in pairs(caught) do nCaught = nCaught + 1 end
  return { seen = seen, caught = caught, flag = function(k) return p.flag(k) end,
    counts = { seen = nSeen, caught = nCaught, purified = purified, light = light, radiant = radiant, quests = quests, owed = owed,
      daily = tonumber(p.var and p.var("e16.daily_points")) or 0 } }
end

-- ---- the lead's ribbon ------------------------------------------------------------------------------------------------
function M.ribbon(host, name)
  local party = host and host.umbralParty and host.umbralParty() or {}
  for _, m in ipairs(party) do
    if type(m) == "table" and not m.egg then
      m.ribbons = (m.ribbons or 0) + 1
      m.surveyRib = m.surveyRib or {}
      m.surveyRib[#m.surveyRib + 1] = tostring(name)
      M.stats.ribbons = M.stats.ribbons + 1
      return (host.umbralName and host.umbralName(m)) or tostring(m.name or "")
    end
  end
  return nil
end

-- ---- the script calls (postgame/PostScript) ------------------------------------------------------------------------
-- the survey book: quests/e16.lua's `survey` (SQ54's scripts pass nil: the loaded content's)
M.BOOK = nil
function M.book(book)
  if type(book) == "table" then return book end
  if M.BOOK then return M.BOOK end
  local s = session()
  local c = s and ((s.watcher and s.watcher.content) or s.content)
  local q = c and c.quests and c.quests.e16
  return q and q.survey or { regions = {}, tasks = {}, ranks = {} }
end
function M.script(p, host)
  function p.surveyBook(book) return M.book(book) end
  function p.surveyEval(book) return M.eval(M.book(book), M.context(p, host)) end
  function p.surveyRankOk(book, ev, i) return M.rankOk(M.book(book), ev, i) end
  function p.surveyDaily(book) return M.daily(M.book(book), p.today and p.today() or os.date("%Y-%m-%d"), 3) end
  function p.surveyRibbon(name) return M.ribbon(host, name) end
  return p
end

-- ---- the SURVEY LENS -------------------------------------------------------------------------------------------------
function M.lensOn()
  local s = session()
  local st = s and s.store
  if not st then return false end
  local ok, v = pcall(st.flag, st, "sq54.key")
  return ok and v and true or false
end
function M.install()
  local okS, S = pcall(require, "src.colosseum.runmodes.Shiny1")
  if okS and type(S) == "table" and not rawget(S, "_e16lens") then
    rawset(S, "_e16lens", true)
    local oWild = S.wild
    S.wild = function(app, ...)
      local n = oWild(app, ...)
      if M.lensOn() and app and app.b and app.b.sides and app.b.sides[2] then
        local ids
        for _, m in ipairs(app.b.sides[2].party or {}) do
          if not m.shadowId and type(m.pid) == "number" and not S.isShiny(m) then
            ids = ids or S.ids(app.f)
            if ids and S.rollFoe(app.f, m, M.LENS_ODDS, nil, ids) then n = (n or 0) + 1; M.stats.lensWild = M.stats.lensWild + 1 end
          end
        end
      end
      return n
    end
    M.stats.installed = M.stats.installed + 1
  end
  local okD, D = pcall(require, "src.colosseum.plus.daycare.DayCarePlus")
  if okD and type(D) == "table" and not rawget(D, "_e16lens") then
    rawset(D, "_e16lens", true)
    local oEgg = D.newEgg
    D.newEgg = function(f, ...)
      local egg = oEgg(f, ...)
      if egg and M.lensOn() and okS then
        if S.rollMember(f, egg, M.LENS_ODDS) then M.stats.lensEggs = M.stats.lensEggs + 1 end
      end
      return egg
    end
    M.stats.installed = M.stats.installed + 1
  end
  return true
end

return M
