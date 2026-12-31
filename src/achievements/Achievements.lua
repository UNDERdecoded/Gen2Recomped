-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the one engine every port family feeds (ach1).
--
-- A family needs four calls (Gen 1-5 make them in src/achievements/Gen15.lua):
--   A.begin(game, { save = function() return <live save> end, adapter = {...} })
--   A.saveLoaded()          a save was loaded (or a new one started)
--   A.event(name, payload)  something happened that leaves no trace in a save
--   A.leave()               back to the launcher
-- plus A.casual(reason) when a cheat is used and A.presence(text) if it wants.
--
-- State conditions (Rules.lua) are not hooked into the game at all: one
-- pending achievement is checked per frame, so a list of sixty is gone round
-- once a second and no story script needs editing. When a save is loaded the
-- whole list is checked at once and what is already true is earned "earlier".
--
-- PER SAVE (achsave1): each playthrough earns the list for itself (S.mine, a record of Store's `saves`, picked by
-- adapter.saveKey when a save is loaded); the game's own list keeps what any of them earned. A record made for a save
-- from before this starts with what the file says that save earned.
--
-- Every entry point is guarded: an error here is logged once, and after
-- MAX_ERRORS the feature switches itself off until the next launch. Nothing
-- here writes to a game save.

local Rules = require("src.achievements.Rules")
local Store = require("src.achievements.Store")
local Lists = require("src.achievements.Lists")

local A = { MAX_ERRORS = 5, WRITE_RETRY = 10, OLD_SAVE = 4 }

local S            -- the running session, or nil
local errors = 0
local clock = 0
A.listeners = {}   -- toast(entry, info), many(count, info)

local function log(fmt, ...)
  local ok, L = pcall(require, "src.core.Logger")
  if ok and L.warn then pcall(L.warn, fmt, ...) end
end

local function guard(fn)
  return function(...)
    if errors >= A.MAX_ERRORS then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
    errors = errors + 1
    if errors == 1 or errors == A.MAX_ERRORS then
      log("achievements: %s%s", tostring(a), errors >= A.MAX_ERRORS and " (switched off for this launch)" or "")
    end
    return nil
  end
end

------------------------------------------------------------------ the switch

local enabled
function A.enabled()
  if enabled == nil then
    local ok, o = pcall(function() return require("src.core.SaveData").loadOptions() end)
    enabled = not (ok and type(o) == "table" and o.achievements == false)
  end
  return enabled
end

-- opts: the caller's live options table (it owns saving it)
function A.setEnabled(on, opts)
  enabled = on and true or false
  if type(opts) == "table" then opts.achievements = enabled end
  if S and not enabled and S.channel then S.channel:close(); S.channel = nil end
  if S and enabled then S.needScan = S.active end
end

------------------------------------------------------------------ session

function A.session() return S end

local function saveNow() return S and S.save and S.save() or nil end

-- a short, one-way name for "this playthrough"; no name or id is stored
function A.saveKey(save)
  if not (S and S.adapter.saveKey) then return nil end
  local id = S.adapter.saveKey(save)
  return id and A.hash(id) or nil
end
function A.hash(text)
  local h = 5381
  for i = 1, #text do h = (h * 33 + text:byte(i)) % 4294967296 end
  return ("%08x"):format(h)
end

local function connect()
  if S.channel ~= nil then return end
  S.channel = false
  local T = require("src.achievements.Transport")
  local session = T.session()
  if not session then return end
  local open = T.opener(session)
  if not open then return end
  S.channel = require("src.achievements.Channel").new({
    open = open, game = Lists.fullId(S.game),
    version = tostring(require("src.core.Version").engine or ""),
    now = function() return clock end,
  })
end

A.begin = guard(function(game, opts)
  A.leave()
  if not A.enabled() then return false end
  local list = Lists.get(game)
  if not list then return false end
  S = { game = game, list = list, save = opts.save, adapter = opts.adapter,
        store = Store.load(game), frame = 0, cursor = 0, active = false }
  S.mine = Store.blankSave() -- achsave1: the save being played; a real record once one is loaded
  S.pending, S.on = {}, {}
  for _, e in ipairs(list.achievements) do -- (every event the list knows: the host subscribes to these names)
    if e.on then
      S.on[e.on.event] = S.on[e.on.event] or {}
      table.insert(S.on[e.on.event], e)
    end
  end
  connect()
  return true
end)

local function flush(force)
  if not S then return end
  local ok, why
  if Store.busy() then -- the write on the thread: did it land?
    if force then ok, why = Store.wait() else ok, why = Store.poll() end
    if ok == nil then return end
    if ok == false then S.dirty = true end
  end
  if ok ~= false or force then
    if not S.dirty then return end
    if not force and clock < (S.nextWrite or 0) then return end
    if not force and Store.saveAsync(S.store) then S.dirty = nil return end
    ok, why = Store.save(S.store)
  end
  if ok then S.dirty = nil
  else
    S.nextWrite = clock + A.WRITE_RETRY
    if not S.writeWarned then S.writeWarned = true; log("achievements: not saved yet: %s", tostring(why)) end
  end
end

A.leave = guard(function()
  if not S then return end
  flush(true)
  if S.channel then S.channel:close() end
  S = nil
end)

local function notify(name, ...)
  local fn = A.listeners[name]
  if fn then pcall(fn, ...) end
end

local function sendCasual(reason)
  if S.casualSent then return end
  S.casualSent = true
  if S.channel then S.channel:push({ t = "casual", reason = reason }) end
end

-- info: earlier / silent. The channel is told even when our own file already
-- has it: it keeps its own record, and a repeat is harmless there.
local function unlock(e, info)
  info = info or {}
  if S.channel then
    S.channel:push({ t = "event", name = e.key, frame = S.frame, earlier = info.earlier or nil })
  end
  local all, had = S.store.unlocked[e.key], S.mine.unlocked[e.key]
  local casual = S.casual and true or nil
  if all and all.casual and not casual then all.casual, S.dirty = nil, true end -- done again without cheats: the mark goes
  if had then
    if had.casual and not casual then had.casual, S.dirty = nil, true end
    return false
  end
  S.mine.unlocked[e.key] = { t = os.time(), earlier = info.earlier or nil, casual = casual }
  S.mine.counters[e.key] = nil
  if not all then
    S.store.unlocked[e.key] = { t = os.time(), earlier = info.earlier or nil, casual = casual, save = S.saveKeyNow }
    info.first = true
  end
  S.dirty = true
  if not info.silent then notify("toast", e, { casual = S.casual ~= nil }) end
  return true
end

A.unlock = guard(function(key, info)
  if not S then return false end
  local e = S.list.byKey[key]
  return e and unlock(e, info) or false
end)

-- everything a loaded save already did
local function scan()
  local save = saveNow()
  if type(save) ~= "table" then return end
  S.needScan = nil
  local got, left = 0, {}
  local mine = S.mine
  -- a reset save: what it has already done is noted, not handed back. One the file has never seen, after the whole game
  -- was reset, is treated the same when it is plainly an old one (a few things done already, not a fresh start)
  local note = mine.base
  if not note and S.unseen and S.store.resetAt then
    local n = 0
    for _, e in ipairs(S.list.achievements) do
      if e.when then local ok, done = pcall(Rules.done, e.when, save, S.adapter); if ok and done then n = n + 1 end end
    end
    note = n >= A.OLD_SAVE
  end
  S.unseen, mine.base = nil, nil
  if note then
    mine.skip = mine.skip or {}
    for _, e in ipairs(S.list.achievements) do
      if e.when then local ok, done = pcall(Rules.done, e.when, save, S.adapter); if ok and done then mine.skip[e.key] = true end end
    end
    S.dirty = true
  end
  for _, e in ipairs(S.list.achievements) do
    local had = mine.unlocked[e.key]
    local ok, done = true, false
    if mine.skip and mine.skip[e.key] and not had then done = false
    elseif e.when then ok, done = pcall(Rules.done, e.when, save, S.adapter)
    -- an event leaves no trace in the save: repeat it to the launcher only
    -- when this same playthrough earned it
    elseif had and not had.casual then done = true end
    if ok and done then
      local info = { earlier = true, silent = true }
      if unlock(e, info) and info.first then got = got + 1 end -- (the popup counts what is new to the game's list)
    elseif e.when and not had and not (mine.skip and mine.skip[e.key]) then left[#left + 1] = e end
  end
  S.pending, S.cursor = left, 0
  flush(true)
  if got > 0 then notify("many", got, { casual = S.casual ~= nil }) end
  return got
end

A.saveLoaded = guard(function(isNew)
  if not S then return end
  local save = saveNow()
  S.saveKeyNow = type(save) == "table" and A.saveKey(save) or nil
  S.fresh = isNew and true or nil
  A._record(save, isNew)
  S.casual = S.sessionCasual or (S.saveKeyNow and S.store.casual[S.saveKeyNow]) or nil
  S.active = true
  if S.casual then sendCasual(S.casual) end
  if S.channel and not isNew then S.channel:push({ t = "save_loaded", frame = S.frame }) end
  return scan()
end)

-- achsave1: the record of the save that is open. One from before `saves` existed starts with what the file knows of it
function A._record(save, isNew)
  local st, key = S.store, S.saveKeyNow
  local rec = key and st.saves[key]
  S.unseen = nil
  if not rec then
    rec = Store.blankSave()
    if key then
      st.saves[key] = rec
      if not isNew then
        S.unseen = true
        for k, u in pairs(st.unlocked) do if u.save == key then rec.unlocked[k] = { t = u.t, earlier = u.earlier, casual = u.casual } end end
      end
    end
  end
  if not isNew and next(st.counters) then -- the counts of the time before: they go on in the save played first
    for k, n in pairs(st.counters) do if not rec.unlocked[k] then rec.counters[k] = math.max(rec.counters[k] or 0, n) end end
    st.counters = {}
  end
  S.mine = rec
  A._name(save)
end

function A._name(save)
  local rec = S.mine
  rec.t = os.time()
  if S.adapter.saveName and type(save) == "table" then
    local ok, slot = pcall(S.adapter.saveName, save) -- the slot only: no player name goes into the file
    if ok and type(slot) == "string" and slot ~= "" then rec.slot = slot:sub(1, 80) end
  end
  if next(rec.unlocked) or next(rec.counters) then S.dirty = true end -- (nothing earned yet: nothing to write)
end

-- a new game is keyed before the player has typed a name: the record moves to the save's final key
local function rekey(save)
  local key = A.saveKey(save)
  if not key or key == S.saveKeyNow then return end
  local st, old = S.store, S.saveKeyNow
  if st.saves[key] then return end
  if old then
    st.saves[old] = nil
    if st.casual[old] then st.casual[key] = st.casual[old]; st.casual[old] = nil end
    for _, u in pairs(st.unlocked) do if u.save == old then u.save = key end end
  end
  st.saves[key], S.saveKeyNow = S.mine, key
  A._name(save)
end

-- RESET, from the launcher. key = one save's record, nil = the whole game. The running game (if any) is told
A.reset = guard(function(game, key)
  if not Lists.get(game) then return false end
  if S and S.game == game then return false end -- never under a game that is being played
  return Store.save(Store.reset(Store.load(game), key)) and true or false
end)

-- "count what this save has already done" again after a reset
A.recheck = guard(function(game, key)
  local t = Store.load(game)
  local r = t.saves[key]
  if not r or S and S.game == game then return false end
  r.base, r.skip = nil, nil
  return Store.save(t) and true or false
end)

-- a cheat / dev tool was used: this playthrough's unlocks carry the mark
A.casual = guard(function(reason)
  if not S then return end
  reason = tostring(reason or "cheats")
  S.sessionCasual = S.sessionCasual or reason
  if S.casual then return end
  S.casual = reason
  if S.saveKeyNow then S.store.casual[S.saveKeyNow] = reason; S.dirty = true end
  sendCasual(reason)
end)

-- the save editor and the importers: mark a save that is not being played.
-- id: the same text the family's adapter.saveKey gives for it
A.markSave = guard(function(game, id, reason)
  if not (Lists.get(game) and id) then return end
  local t = (S and S.game == game) and S.store or Store.load(game)
  local key = A.hash(id)
  if t.casual[key] then return end
  t.casual[key] = tostring(reason)
  return Store.save(t)
end)

A.event = guard(function(name, payload)
  if not (S and S.active and enabled) then return end
  local list = S.on[name]
  if not list then return end
  local save = saveNow()
  for i = #list, 1, -1 do
    local e = list[i]
    if S.mine.unlocked[e.key] then -- (earned in this save; another save may still want it, so it stays on the list)
    elseif not e.on.where or e.on.where(payload or {}, save, S.adapter) then
      local want = e.on.count or 1
      local n = want > 1 and (S.mine.counters[e.key] or 0) + 1 or 1
      if n >= want then unlock(e)
      else
        S.mine.counters[e.key] = n
        S.dirty, S.nextWrite = true, math.max(S.nextWrite or 0, clock + 5) -- a count can wait a moment
      end
    end
  end
end)

A.presence = guard(function(text)
  if S and S.channel then S.channel:presence(text) end
end)

A.leaderboard = guard(function(id, value)
  if S and S.channel then S.channel:push({ t = "lboard", id = id, value = math.floor(value), frame = S.frame }) end
end)

-- the launcher shows its own toast
function A.quiet() return S ~= nil and S.channel ~= nil and S.channel ~= false and S.channel.quiet end

A.tick = guard(function(dt)
  clock = clock + math.min(0.25, math.max(0, dt or 0))
  if not S or not enabled then return end
  S.frame = S.frame + 1
  if S.needScan then scan() end
  if S.fresh and S.active and S.frame % 120 == 0 then local save = saveNow(); if type(save) == "table" then rekey(save) end end
  local n = #S.pending
  if S.active and n > 0 then
    local save = saveNow()
    if type(save) == "table" then
      S.cursor = S.cursor % n + 1
      local e = S.pending[S.cursor]
      if S.mine.unlocked[e.key] then table.remove(S.pending, S.cursor)
      else
        local ok, done = pcall(Rules.done, e.when, save, S.adapter)
        if not ok or done then table.remove(S.pending, S.cursor) end
        if ok and done then unlock(e) elseif not ok then error(done, 0) end
      end
    end
  end
  if S.dirty or Store.busy() then flush() end
  if S.channel then S.channel:tick() end
end)

------------------------------------------------------------------ for the pages

-- one game's standing: rows + totals. live = also show how far along the
-- running save is, for that save alone. saveKey = one save's record (nil = everything the player earned) -- achsave1
function A.summary(game, live, saveKey)
  local list = Lists.get(game)
  if not list then return nil end
  local running = S and S.game == game
  local file = running and S.store or Store.load(game)
  local store = file
  if live and running and S.active then store = S.mine elseif saveKey then store = file.saves[saveKey] or Store.blankSave() end
  local out = { game = game, name = list.name, rows = {}, points = 0, maxPoints = 0, got = 0, total = 0, percent = 0 }
  local beaten, win, mastered = true, false, true
  local save = live and running and S.active and saveNow() or nil
  for _, e in ipairs(list.achievements) do
    local u = store.unlocked[e.key]
    local row = { e = e, u = u, skip = not u and store.skip and store.skip[e.key] or nil }
    out.total, out.maxPoints = out.total + 1, out.maxPoints + e.points
    if u then out.got, out.points = out.got + 1, out.points + e.points end
    if e.type == "progression" and not u then beaten = false end
    if e.type == "win" and u then win = true end
    if not e.bonus and not u then mastered = false end
    if not u and save and e.when then
      local ok, cur, want = pcall(Rules.progress, e.when, save, S.adapter)
      if ok and want > 1 then row.cur, row.want = cur, want end
    elseif not u and e.on and e.on.count then row.cur, row.want = store.counters[e.key] or 0, e.on.count end
    out.rows[#out.rows + 1] = row
  end
  out.saves = {} -- the saves this game has records of, the last played first
  for key, r in pairs(file.saves) do if not (r.base and next(r.unlocked) == nil) then out.saves[#out.saves + 1] = { key = key, slot = r.slot, t = r.t or 0, skip = r.skip ~= nil } end end
  table.sort(out.saves, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
  out.beaten, out.mastered = beaten and win, mastered and out.total > 0
  out.percent = out.total > 0 and out.got / out.total or 0
  return out
end

-- "earned / total" for an OPTIONS row: the save being played
function A.count()
  if not S then return nil end
  local n = 0
  for _ in pairs((S.active and S.mine or S.store).unlocked) do n = n + 1 end
  return ("%d/%d"):format(n, #S.list.achievements)
end

function A._reset() S, errors, clock, enabled = nil, 0, 0, nil end -- tests
function A._errors() return errors end

return A
