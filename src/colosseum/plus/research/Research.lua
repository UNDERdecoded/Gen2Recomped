-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 30: FIELD RESEARCH (COLOSSEUM_PLUS.md 19.42l; the idea list the user approved, "add those good ideas").
--
-- PROF. HALDANE's research camp on CINDERSTEP's T1 (rooms/cinderstep.lua, quests/research.lua) hands out FIELD RESEARCH:
--   * DAILY tasks: three a day from M.DAILY, rotating by the GAME DAY (daynight/DayClock: its day index - NORMAL 3-hour days
--     or the REAL CLOCK - not the calendar), progress reset when the day turns;
--   * LONG-FORM tasks (M.LONG): always open, counted across days.
--   Events come from the field: a wild POKeMON caught (its types; at night too), a wild POKeMON met at night, a wild win, a
--   hidden item dug up with the DOWSING MACHINE, Battle Hall wins and sets, Elite wins and clears, gym leader rematch wins.
--   A finished task pops a banner; its reward is CLAIMED at the camp (BP into the Hall's points, items, research LEADS -
--   a lead = one encounter with a RARE RESEARCH POKeMON, encounters/research.lua, rotating by the game day).
--   * the DOWSING MACHINE (the flag research.dowser, from the PROF.): while held, a panel pings faster as Wes nears a hidden
--     item in this room that is still there.
--   * the JOURNAL's RESEARCH tab (PlusJournal's "-- legends30" lines): today's tasks, the long-form ones, leads, BP.
-- State lives in the + store's own vars / flags (ns "research"; saved with the + state, nothing to whitelist):
--   research.day, research.daily ("id,id,id"), research.pd_<id> (today's count), research.pl_<id> (long count),
--   research.done_<id> / research.claim_<id> (long-form flags), research.dd_<id> / research.dc_<id> (a daily task: the day it was done /
--   claimed), research.leads, research.dailyDone.
-- Hooks (one tagged line each): PlusBattle.finish (M.onBattle), PlusField host (M.host: the dowsing find hook), PlusField draw
-- (M.draw), PlusScript (M.script: p.research*), PlusJournal (the tab + M.drawJournal).

local M = {}
M.NS = "research"
M.stats = { events = 0, completed = 0, claimed = 0, finds = 0, pings = 0 }
M.popups = {}

-- ---- the tasks ----------------------------------------------------------------------------------------------------------
-- { id, ev, key? (event key; nil = any), n, text, reward = { bp?, item?, n?, lead? } }
M.DAILY = {
  { id = "d_water", ev = "catch", key = "WATER", n = 2, text = "Catch 2 WATER-type POKeMON", reward = { bp = 3 } },
  { id = "d_grass", ev = "catch", key = "GRASS", n = 2, text = "Catch 2 GRASS-type POKeMON", reward = { bp = 3 } },
  { id = "d_fire", ev = "catch", key = "FIRE", n = 2, text = "Catch 2 FIRE-type POKeMON", reward = { bp = 3 } },
  { id = "d_rock", ev = "catch", key = "ROCK", n = 2, text = "Catch 2 ROCK-type POKeMON", reward = { bp = 3 } },
  { id = "d_bug", ev = "catch", key = "BUG", n = 2, text = "Catch 2 BUG-type POKeMON", reward = { bp = 3 } },
  { id = "d_any", ev = "catch", n = 3, text = "Catch any 3 wild POKeMON", reward = { item = 4, n = 5 } },          -- POKe BALL x5
  { id = "d_night", ev = "night_seen", n = 2, text = "Meet 2 wild POKeMON at night", reward = { item = 3, n = 3 } }, -- GREAT BALL x3
  { id = "d_nightc", ev = "night_catch", n = 1, text = "Catch a wild POKeMON at night", reward = { item = 2, n = 2 } }, -- ULTRA BALL x2
  { id = "d_dowse", ev = "dowse", n = 1, text = "Dig up a hidden item with the DOWSING MCHN", reward = { bp = 4 } },
  { id = "d_wild", ev = "wild_win", n = 4, text = "Win 4 battles against wild POKeMON", reward = { item = 21, n = 2 } }, -- HYPER POTION
  { id = "d_hall", ev = "hall_win", n = 3, text = "Win 3 battles in the BATTLE HALL", reward = { bp = 5 } },
  { id = "d_rematch", ev = "rematch_win", n = 1, text = "Beat a GYM LEADER in a rematch", reward = { item = 68, n = 1 } }, -- RARE CANDY
}
M.LONG = {
  { id = "l_catch", ev = "catch", n = 15, text = "Catch 15 wild POKeMON", reward = { item = 110, n = 1, lead = 1 } },    -- NUGGET
  { id = "l_night", ev = "night_catch", n = 5, text = "Catch 5 POKeMON at night", reward = { item = 2, n = 5, lead = 1 } },
  { id = "l_dowse", ev = "dowse", n = 5, text = "Dig up 5 hidden items", reward = { item = 71, n = 1 } },                -- PP MAX
  { id = "l_set", ev = "hall_set", n = 1, text = "Clear a set of seven in the BATTLE HALL", reward = { bp = 10 } },
  { id = "l_elite", ev = "elite_clear", n = 1, text = "Clear the REALGAM ELITE", reward = { item = 200, n = 1, lead = 1 } }, -- LEFTOVERS
  { id = "l_daily", ev = "daily_done", n = 10, text = "Finish 10 daily research tasks", reward = { item = 68, n = 3, lead = 2 } },
}
M.BY_ID = {}
for _, t in ipairs(M.DAILY) do t.kind = "daily"; M.BY_ID[t.id] = t end
for _, t in ipairs(M.LONG) do t.kind = "long"; M.BY_ID[t.id] = t end
M.PER_DAY = 3
M.RARE = { "rare_1", "rare_2", "rare_3", "rare_4" } -- encounters/research.lua tables (by the game day)

-- ---- the game day (DayClock) --------------------------------------------------------------------------------------------
-- DayClock.dayIndex() (asked of DAYNIGHT: NORMAL 3-hour days / the real clock) > DayClock.day() > the calendar day
function M.dayIndex()
  if M.forceDay then return M.forceDay end
  local ok, DC = pcall(require, "src.colosseum.plus.daynight.DayClock")
  if ok and type(DC) == "table" then
    if type(DC.dayIndex) == "function" then local okD, d = pcall(DC.dayIndex); if okD and tonumber(d) then return math.floor(tonumber(d)) end end
    if type(DC.day) == "function" then local okD, d = pcall(DC.day); if okD and tonumber(d) then return math.floor(tonumber(d)) end end
  end
  return math.floor(os.time() / 86400)
end
function M.isNight()
  if M.forceNight ~= nil then return M.forceNight end
  local ok, DC = pcall(require, "src.colosseum.plus.daynight.DayClock")
  if ok and type(DC) == "table" and DC.isNight and DC.minute then local okN, n = pcall(function() return DC.isNight(DC.minute()) end); if okN then return n and true or false end end
  return false
end

-- pure: today's three daily ids for day d (a fixed stride through the pool, no repeats inside a day)
function M.dailiesFor(d)
  local n = #M.DAILY
  local out, seen = {}, {}
  local i = (d * 7) % n
  while #out < M.PER_DAY do
    i = i % n + 1
    local t = M.DAILY[i]
    if not seen[t.id] then seen[t.id] = true; out[#out + 1] = t.id end
    i = i + (d % 3) + 2
  end
  return out
end
function M.rareFor(d) return M.RARE[(d % #M.RARE) + 1] end

-- ---- the state (the + store) ---------------------------------------------------------------------------------------------
local function k(s) return M.NS .. "." .. s end
local function var(store, s) return store:var(k(s)) end
local function setVar(store, s, v) store:setVar(k(s), v); store.dirty = true end
local function flag(store, s) return store:flag(k(s)) and true or false end
local function setFlag(store, s, v) store:setFlag(k(s), v ~= false); store.dirty = true end

-- the day turned: today's tasks drawn, their counts reset
function M.roll(store)
  local d = M.dayIndex()
  if tonumber(var(store, "day")) ~= d then
    setVar(store, "day", d)
    local ids = M.dailiesFor(d)
    setVar(store, "daily", table.concat(ids, ","))
    for _, t in ipairs(M.DAILY) do setVar(store, "pd_" .. t.id, 0) end
  end
  return d
end
function M.today(store)
  local d = M.roll(store)
  local out = {}
  for id in tostring(var(store, "daily") or ""):gmatch("[%w_]+") do if M.BY_ID[id] then out[#out + 1] = M.BY_ID[id] end end
  return out, d
end
-- done / claimed: a long-form task = the flags research.done_<id> / claim_<id>; a daily one = the vars research.dd_<id> /
-- dc_<id> holding the day it was done / claimed (no flag per day piling up in the save)
function M.count(store, t) return tonumber(var(store, (t.kind == "daily" and "pd_" or "pl_") .. t.id)) or 0 end
function M.isDone(store, t, d)
  if t.kind == "daily" then return tonumber(var(store, "dd_" .. t.id)) == (d or M.roll(store)) end
  return flag(store, "done_" .. t.id)
end
function M.isClaimed(store, t, d)
  if t.kind == "daily" then return tonumber(var(store, "dc_" .. t.id)) == (d or M.roll(store)) end
  return flag(store, "claim_" .. t.id)
end
local function markDone(store, t, d) if t.kind == "daily" then setVar(store, "dd_" .. t.id, d) else setFlag(store, "done_" .. t.id) end end
local function markClaimed(store, t, d) if t.kind == "daily" then setVar(store, "dc_" .. t.id, d) else setFlag(store, "claim_" .. t.id) end end

function M.pop(text, kind) M.popups[#M.popups + 1] = { text = text, kind = kind or "step", t0 = nil, life = kind == "done" and 3.2 or 1.8 } end

local function bump(store, t, d, n)
  if M.isDone(store, t, d) then return end
  local c = math.min(t.n, M.count(store, t) + n)
  setVar(store, (t.kind == "daily" and "pd_" or "pl_") .. t.id, c)
  if c >= t.n then
    markDone(store, t, d)
    M.stats.completed = M.stats.completed + 1
    M.pop("RESEARCH COMPLETE: " .. t.text, "done")
    if t.kind == "daily" then
      setVar(store, "dailyDone", (tonumber(var(store, "dailyDone")) or 0) + 1)
      M.event(store, "daily_done", nil, 1)
    end
  else
    M.pop(("RESEARCH  %s  %d/%d"):format(t.text, c, t.n), "step")
  end
end

-- an event: ev, key (a type name, a species ...), n
function M.event(store, ev, key, n)
  if not store then return end
  n = n or 1
  M.stats.events = M.stats.events + 1
  local today, d = M.today(store)
  for _, t in ipairs(today) do if t.ev == ev and (t.key == nil or t.key == key) then bump(store, t, d, n) end end
  for _, t in ipairs(M.LONG) do if t.ev == ev and (t.key == nil or t.key == key) then bump(store, t, d, n) end end
end

-- the claimable rewards (done, not claimed): { { task, day } }
function M.claimable(store)
  local today, d = M.today(store)
  local out = {}
  for _, t in ipairs(today) do if M.isDone(store, t, d) and not M.isClaimed(store, t, d) then out[#out + 1] = t end end
  for _, t in ipairs(M.LONG) do if M.isDone(store, t, d) and not M.isClaimed(store, t, d) then out[#out + 1] = t end end
  return out, d
end
-- claim one: BP straight into the Hall's points, leads counted; the item is the caller's (p.giveItem) - returns the reward
function M.claim(store, id)
  local t = M.BY_ID[id]
  if not t then return nil end
  local d = M.roll(store)
  if not M.isDone(store, t, d) or M.isClaimed(store, t, d) then return nil end
  markClaimed(store, t, d)
  local r = t.reward or {}
  if r.bp then store:setVar("bt.bp", (tonumber(store:var("bt.bp")) or 0) + r.bp) end
  if r.lead then setVar(store, "leads", (tonumber(var(store, "leads")) or 0) + r.lead) end
  M.stats.claimed = M.stats.claimed + 1
  return r
end

-- ---- the battle hook (PlusBattle.finish's "-- legends30" line) -------------------------------------------------------------
local function typesOf(f, sp)
  local out = {}
  pcall(function()
    local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
    for _, t in ipairs(TP.speciesTypes(f, sp) or {}) do out[#out + 1] = TP.typeName(t) end
  end)
  return out
end
M.typesOf = typesOf
function M.onBattle(store, spec, result, battle, f)
  if not (store and spec) then return end
  local night = M.isNight()
  if spec.kind == "wild" then
    if night then M.event(store, "night_seen", nil, 1) end
    if result == "won" then M.event(store, "wild_win", nil, 1) end
    if result == "caught" then
      local sp = battle and battle.plusCaught and battle.plusCaught.species
      local types = sp and (M.typesFor or typesOf)(f, sp) or {}
      M.catch(store, types, night)
    end
    return
  end
  if result ~= "won" then return end
  if spec.ns == "bt" then
    M.event(store, "hall_win", nil, 1)
    if spec.id == "cs" or spec.id == "cd" or spec.id == "cr" then M.event(store, "hall_set", nil, 1) end
  elseif spec.ns == "elite" then
    M.event(store, "elite_win", nil, 1)
    if tostring(spec.id):match("^e4_") then M.event(store, "elite_clear", nil, 1) end
  end
  if spec.rematch then M.event(store, "rematch_win", nil, 1) end
end
-- a catch: each type's task once, the any-type task once, the night task
function M.catch(store, types, night)
  local today, d = M.today(store)
  local hit = {}
  for _, ty in ipairs(types or {}) do hit[ty] = true end
  local function each(list)
    for _, t in ipairs(list) do
      if t.ev == "catch" and (t.key == nil or hit[t.key]) then bump(store, t, d, 1) end
    end
  end
  each(today); each(M.LONG)
  if night then M.event(store, "night_catch", nil, 1) end
end

-- ---- the DOWSING MACHINE ---------------------------------------------------------------------------------------------------
function M.hasDowser(store) return store and flag(store, "dowser") or false end
-- the hidden finds of a + room still there: { { x, z, id } }
function M.hiddenHere(s, f)
  do local okH, HF = pcall(require, "src.colosseum.plus.finds.FindSparkle"); if okH and type(HF) == "table" and HF.liveHidden and s and s.field then local okL, l = pcall(HF.liveHidden, s, f); if okL and type(l) == "table" then return l end end end -- hidfx1: the ONE hidden-find registry (world units on roads; the sparkle / A / dowsing agree)
  local def = f and f.rec and f.rec.plusRoom
  if not (s and def) then return {} end
  local list = {}
  for _, e in ipairs(def.finds or {}) do list[#list + 1] = e end
  local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  local pl = okP and PI.placement and PI.placement()
  for _, e in ipairs(pl and pl.finds and pl.finds[def.id] or {}) do list[#list + 1] = e end
  local okR, RF = pcall(require, "src.colosseum.plus.road.RoadFinds")
  local out = {}
  for _, e in ipairs(list) do
    if e.hidden and e.x and e.z and not (okR and s.store:flag(RF.flag(e.id))) then out[#out + 1] = e end
  end
  return out
end
-- pure: the ping for the nearest (distance d u): strength 0..4 and the beep period (s)
M.DOWSE_RANGE = 140
function M.ping(d)
  if not d or d > M.DOWSE_RANGE then return 0, nil end
  local s = d < 16 and 4 or (d < 40 and 3 or (d < 80 and 2 or 1))
  return s, ({ 1.4, 0.9, 0.5, 0.22 })[s]
end
function M.nearest(list, x, z)
  local best, bd
  for _, e in ipairs(list or {}) do
    local d = math.sqrt((e.x - x) ^ 2 + (e.z - z) ^ 2)
    if not bd or d < bd then best, bd = e, d end
  end
  return best, bd
end

-- PlusField host (its "-- legends30" line): a hidden find taken while the DOWSING MCHN is held = a dowse
function M.host(h, F, pf)
  if h and not h.store then h.store = function() return pf and pf.s and pf.s.store end end
  local okR, RF = pcall(require, "src.colosseum.plus.road.RoadFinds")
  if not (okR and type(RF) == "table" and RF.pressA and RF.pick) or RF._research then return end
  RF._research = true
  local pick = RF.pick
  RF.pick = function(list, p, taken)
    local e, done = pick(list, p, taken)
    M._lastPick, M._lastDone = e, done
    return e, done
  end
  local press = RF.pressA
  RF.pressA = function(s, f, set)
    M._lastPick, M._lastDone = nil, nil
    local r = press(s, f, set)
    local e = M._lastPick
    if r and e and e.hidden and not M._lastDone and s and s.store and M.hasDowser(s.store) then
      M.stats.finds = M.stats.finds + 1
      M.event(s.store, "dowse", nil, 1)
    end
    return r
  end
end

-- ---- the script calls (PlusScript's "-- legends30" line) -------------------------------------------------------------------
function M.script(p, host)
  if type(p) ~= "table" or p.researchToday then return end
  local function store() return host and host.store and host.store() or M._store end
  -- today's tasks + the long-form: { { id, text, n, need, done, claimed, kind } }
  function p.researchToday()
    local st = store(); if not st then return {} end
    local today, d = M.today(st)
    local out = {}
    for _, t in ipairs(today) do out[#out + 1] = { id = t.id, text = t.text, n = M.count(st, t), need = t.n, done = M.isDone(st, t, d), claimed = M.isClaimed(st, t, d), kind = "daily" } end
    for _, t in ipairs(M.LONG) do out[#out + 1] = { id = t.id, text = t.text, n = M.count(st, t), need = t.n, done = M.isDone(st, t, d), claimed = M.isClaimed(st, t, d), kind = "long" } end
    return out
  end
  -- the rewards waiting: { { id, text, bp, item, n, lead } }
  function p.researchClaimable()
    local st = store(); if not st then return {} end
    local out = {}
    for _, t in ipairs(M.claimable(st)) do local r = t.reward or {}; out[#out + 1] = { id = t.id, text = t.text, bp = r.bp, item = r.item, n = r.n, lead = r.lead } end
    return out
  end
  function p.researchClaim(id) local st = store(); return st and M.claim(st, id) or nil end
  function p.researchLeads() local st = store(); return st and (tonumber(st:var(k("leads"))) or 0) or 0 end
  function p.researchUseLead() local st = store(); if not st then return nil end; local n = tonumber(st:var(k("leads"))) or 0; if n <= 0 then return nil end; st:setVar(k("leads"), n - 1); st.dirty = true; return M.rareFor(M.dayIndex()) end
  function p.researchDay() return M.dayIndex() end
  -- legends31: the RESEARCH BOARD panel (plus/research/ResearchBoard); the script waits while it is open
  function p.researchBoard()
    local st = store(); if not st then return false end
    local B = package.loaded["src.colosseum.plus.PlusBoot"]
    local sess = B and B.active
    local okF, f = pcall(function() return sess and sess.field and sess.field:field() end)
    local RB = require("src.colosseum.plus.research.ResearchBoard")
    RB.open(st, okF and f or nil)
    local guard = 0
    while RB.isOpen() and guard < 36000 do if p.wait then p.wait(1 / 30) else break end; guard = guard + 1 end
    return true
  end
end

-- ---- drawing: the banners, the DOWSING panel (PlusField draw's "-- legends30" line) ----------------------------------------
function M.draw(s, f, L)
  if not (f and L and love and love.graphics) or f.battle then return end
  local g = love.graphics
  local now = love.timer and love.timer.getTime() or 0
  local u = L.u or 1
  g.push("all")
  -- the DOWSING MCHN
  if s and s.store and M.hasDowser(s.store) and not (f.events and (f.events.box or f.events.choiceBox)) then
    local list = M.hiddenHere(s, f)
    local _, d = M.nearest(list, f.player.x, f.player.z)
    local str, period = M.ping(d)
    local fnt = f:font(13 * u); g.setFont(fnt)
    local w, h = 150 * u, 40 * u
    local x, y = L.view.x + 12 * u, L.view.y + 12 * u
    g.setColor(0.05, 0.07, 0.06, 0.78); g.rectangle("fill", x, y, w, h, 6, 6)
    g.setColor(0.45, 0.95, 0.6, 0.9); g.setLineWidth(1.5); g.rectangle("line", x, y, w, h, 6, 6)
    g.print("DOWSING MCHN", x + 8 * u, y + 4 * u)
    local blink = period and ((now % period) < period * 0.45)
    for i = 1, 4 do
      local on = i <= str
      g.setColor(on and (blink and 0.6 or 0.3) or 0.18, on and (blink and 1 or 0.7) or 0.22, on and (blink and 0.65 or 0.4) or 0.2, 1)
      g.rectangle("fill", x + 8 * u + (i - 1) * 22 * u, y + 22 * u + (4 - i) * 2.5 * u, 18 * u, (6 + i * 2.5) * u - (4 - i) * 0)
    end
    if str > 0 and blink then M.stats.pings = M.stats.pings + 1 end
    if str == 0 then g.setColor(0.6, 0.7, 0.65, 0.9); g.print("- - -", x + 100 * u, y + 22 * u) end
  end
  -- the banners
  local keep, row = {}, 0
  for _, p in ipairs(M.popups) do
    p.t0 = p.t0 or now
    local t = now - p.t0
    if t < p.life then
      keep[#keep + 1] = p
      local a = math.min(1, (p.life - t) / 0.4, t / 0.12)
      local fnt = f:font((p.kind == "done" and 17 or 14) * u); g.setFont(fnt)
      local w = math.min(L.view.w - 40 * u, fnt:getWidth(p.text) + 40 * u)
      local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + L.view.h * 0.14 + row * 40 * u
      g.setColor(0.06, 0.07, 0.09, 0.85 * a); g.rectangle("fill", x, y, w, 32 * u, 7, 7)
      if p.kind == "done" then g.setColor(1, 0.84, 0.35, a) else g.setColor(0.6, 0.85, 1, a) end
      g.setLineWidth(2); g.rectangle("line", x, y, w, 32 * u, 7, 7)
      g.printf(p.text, x, y + (32 * u - fnt:getHeight()) / 2, w, "center")
      row = row + 1
    end
  end
  M.popups = keep
  g.pop()
end

-- ---- the JOURNAL's RESEARCH tab (PlusJournal's "-- legends30" lines) --------------------------------------------------------
function M.drawJournal(session, f, ui, a, th)
  if not (session and session.store and ui) then return false end
  local st = session.store
  local GREEN, DIM, GOLD, WHITE = { 0.12, 0.94, 0, a }, { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }, { 1, 1, 1, a }
  local today, d = M.today(st)
  local y = 150
  ui:text(1, ("FIELD RESEARCH   day %d   leads %d   BP %d"):format(d, tonumber(st:var(k("leads"))) or 0, tonumber(st:var("bt.bp")) or 0), 42, y, { color = GREEN }); y = y + th + 8
  ui:text(1, "TODAY", 42, y, { color = GOLD }); y = y + th + 2
  local function row(t)
    local done, claimed = M.isDone(st, t, d), M.isClaimed(st, t, d)
    local mark = claimed and "[x]" or (done and "[!]" or "[ ]")
    ui:text(1, ("%s %s  %d/%d"):format(mark, t.text, M.count(st, t), t.n), 42, y, { color = done and (claimed and DIM or GOLD) or WHITE }); y = y + th + 3
  end
  for _, t in ipairs(today) do row(t) end
  y = y + 4
  ui:text(1, "LONG-FORM", 42, y, { color = GOLD }); y = y + th + 2
  for _, t in ipairs(M.LONG) do if y < 412 then row(t) end end
  ui:text(1, "[!] = a reward waiting at the camp (CINDERSTEP)", 42, math.min(424, y + 2), { color = DIM })
  return true
end

return M
