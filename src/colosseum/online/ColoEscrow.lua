-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A TRADE THAT A LOST LINK CANNOT DUPLICATE OR LOSE (online round 3).
--
-- Round 2's trade swapped on both machines when both "OK"s met; a link lost
-- between the two machines' swaps left one swapped and one not (a copy, or
-- a POKeMON gone). Round 3 runs the swap as a two-step commit with a
-- journal on each machine (online/colosseum_trades.json in the save
-- folder, written BEFORE each step), the inviter ("host") as coordinator:
--
--   both OK      host: journal ESCROW (its POKeMON leaves the party into the
--                journal, the field saved) -> c_commit
--   c_commit     guest: journal COMMITTED -> swap -> save -> c_done
--   c_done       host: the guest's POKeMON joins the party -> save ->
--                journal entry removed -> c_fin
--   c_fin        guest: journal entry removed. Traded.
--
-- A lost link:
--   * the guest never got c_commit: nothing changed on its side; the host's
--     POKeMON waits in ESCROW (in neither party: no copy can exist)
--   * the guest got c_commit (COMMITTED), the host never got c_done: the
--     host's POKeMON is still in escrow -- the guest has it, the host does not
--   * the host finished, c_fin was lost: the guest keeps COMMITTED
-- The next time the two players link (any trade or battle, a world invite or
-- a direct code), both send their journal entries for each other (c_resume,
-- matched by each player's own random id) and settle:
--   host ESCROW + guest COMMITTED  -> the host finishes (takes the guest's
--                                     POKeMON), c_fin
--   host ESCROW + no guest entry   -> the guest never swapped: the host's
--                                     POKeMON comes back, c_fin
--   guest COMMITTED + no host entry -> the host had finished: the entry goes
-- Every settle step is idempotent against the party itself (`repair`): a
-- crash between the journal write and the save never leaves a copy behind.
-- No game data in this file.

local Json = require("src.link.Json")

local E = {}
E.PATH = "online/colosseum_trades.json"
E.MAX = 16 -- journal entries kept (a cap against a stuck partner)

local cached

local function fs() return love and love.filesystem end

-- ---- the journal ----------------------------------------------------------------------------
-- A store: { doc() -> { me, trades }, write() -> ok }. E.default keeps the
-- file in the save folder; tests make their own (E.newStore).
local Store = {}
Store.__index = Store
E.Store = Store

function E.newStore(doc, write)
  doc = type(doc) == "table" and doc or {}
  doc.trades = type(doc.trades) == "table" and doc.trades or {}
  return setmetatable({ _doc = doc, _write = write or function() return true end }, Store)
end

function Store:doc() return self._doc end
function Store:save() return self._write(self._doc) end

local function fileStore()
  local st = setmetatable({}, Store)
  function st:doc()
    if self._doc then return self._doc end
    local doc
    local f = fs()
    if f and f.getInfo and f.getInfo(E.PATH) then
      local ok, text = pcall(f.read, E.PATH)
      if ok and type(text) == "string" then
        local okJ, t = pcall(Json.decode, text)
        if okJ and type(t) == "table" then doc = t end
      end
    end
    doc = type(doc) == "table" and doc or {}
    doc.trades = type(doc.trades) == "table" and doc.trades or {}
    if type(doc.me) ~= "string" then doc.me = nil end
    self._doc = doc
    return doc
  end
  function st:save()
    local doc = self:doc()
    local f = fs()
    if not (f and f.write) then return false end
    pcall(f.createDirectory, "online")
    local ok, text = pcall(Json.encode, doc)
    if not ok then return false end
    -- round 9: no disk sync on the frame (ColoOptions.fastWrite: io.* to a .tmp renamed over,
    -- proven once through love.filesystem); love.filesystem.write's fsync took seconds a
    -- write on a busy disk, and a trade writes the journal 2 - 3 times: the world link timed out
    local okF, fast = pcall(function() return require("src.colosseum.online.ColoOptions").fastWrite(f, E.PATH, text) end)
    if okF and fast then return true end
    return (pcall(f.write, E.PATH, text))
  end
  return st
end
E.default = fileStore()

function E.load() return E.default:doc() end
function E.save() return E.default:save() end
function E._reset(doc) E.default._doc = doc end

local function rnd(a, b) local r = (love and love.math and love.math.random) or math.random; return r(a, b) end

-- this player's own id (random, kept in the journal file): how a partner
-- knows it is the same player next time
function Store:playerId()
  local doc = self:doc()
  if not doc.me then
    local t = {}
    for i = 1, 12 do t[i] = ("%x"):format(rnd(0, 15)) end
    doc.me = table.concat(t)
    self:save()
  end
  return doc.me
end

function E.validId(s) return type(s) == "string" and #s >= 4 and #s <= 32 and s:match("^[%w]+$") ~= nil end

function E.newTradeId()
  local t = {}
  for i = 1, 10 do t[i] = ("%x"):format(rnd(0, 15)) end
  return table.concat(t)
end

function Store:entry(tid)
  for i, e in ipairs(self:doc().trades) do if e.tid == tid then return e, i end end
  return nil
end

function Store:put(e)
  local doc = self:doc()
  local _, i = self:entry(e.tid)
  if i then doc.trades[i] = e else doc.trades[#doc.trades + 1] = e end
  while #doc.trades > E.MAX do table.remove(doc.trades, 1) end
  return self:save()
end

function Store:drop(tid)
  local doc = self:doc()
  local _, i = self:entry(tid)
  if i then table.remove(doc.trades, i); self:save() end
end

-- the entries with one partner: { { tid, role, state } } (what c_resume carries)
function Store:with(peer)
  local out = {}
  for _, e in ipairs(self:doc().trades) do
    if e.peer == peer then out[#out + 1] = { tid = e.tid, role = e.role, state = e.state } end
  end
  return out
end

-- ---- POKeMON identity (a packet against a party member) -----------------------------------------
local Codec = require("src.colosseum.online.ColoMonCodec")

local function key(p)
  if type(p) ~= "table" then return nil end
  local iv = type(p.iv) == "table" and table.concat(p.iv, ",") or ""
  -- (not the OT: a packet carries the sender's name where the member has none)
  local ev = type(p.ev) == "table" and table.concat(p.ev, ",") or ""
  return table.concat({ tostring(p.sp), tostring(p.pid), tostring(p.exp), tostring(p.nat), iv, ev }, "|")
end
E.key = key

function E.find(party, packet)
  local k = key(packet)
  for i, m in ipairs(party or {}) do
    local p = Codec.pack(m, {})
    if p and key(p) == k then return i end
  end
  return nil
end

-- make the party match an entry. Two modes:
--   live (enforce = nil): the entry's own flags say what was done already
--     (e.out = the given POKeMON left, e.inn = the received one joined), so
--     two identical POKeMON in a party (a clone) never confuse a step
--   enforce (after a load, repairAll): the party is searched (E.find) and
--     the flags set from what the entry's state requires
-- how: "escrow" (out), "committed" / "finish" (out + in), "abort" (back).
-- Returns true when the party changed.
function E.repair(party, e, how, data, enforce)
  local changed = false
  local function insert(p, at)
    local m = Codec.unpack(p, data, {})
    if not m then return false end
    at = math.max(1, math.min(tonumber(at) or (#party + 1), #party + 1))
    table.insert(party, at, m)
    changed = true
    return true
  end
  local function out()
    if enforce then
      local i = E.find(party, e.give)
      if i then table.remove(party, i); changed = true end
    elseif not e.out then
      local i = E.find(party, e.give)
      if i then table.remove(party, i); changed = true end
    end
    e.out = true
  end
  local function inn()
    if enforce then
      if not E.find(party, e.get) then insert(e.get, e.gi) end
    elseif not e.inn then insert(e.get, e.gi) end
    e.inn = true
  end
  local function back()
    if enforce then
      if not E.find(party, e.give) then insert(e.give, e.gi) end
    elseif e.out then insert(e.give, e.gi) end
    e.out = false
  end
  how = how or e.state
  if how == "escrow" then out()
  elseif how == "committed" or how == "finish" then out(); inn()
  elseif how == "abort" then back() end
  return changed
end

-- every entry applied to the party once (after a load: a crash between a
-- journal write and the field's save)
function Store:repairAll(party, data)
  local changed = false
  for _, e in ipairs(self:doc().trades) do
    if (e.role == "host" and e.state == "escrow") or (e.role == "guest" and e.state == "committed") then
      if E.repair(party, e, nil, data, true) then changed = true end
      self._dirty = true
    end
  end
  if self._dirty then self._dirty = nil; self:save() end -- the flags the repair set
  return changed
end

-- settle with a partner's list (c_resume): returns { { tid, act = "finish" |
-- "abort" | "drop" | "wait" } } and applies them to the party + journal
function Store:settle(peer, theirs, party, data)
  local their = {}
  for _, t in ipairs(type(theirs) == "table" and theirs or {}) do
    if type(t) == "table" and type(t.tid) == "string" then their[t.tid] = t end
  end
  local out, changed = {}, false
  local doc = self:doc()
  for i = #doc.trades, 1, -1 do
    local e = doc.trades[i]
    if e.peer == peer then
      local t = their[e.tid]
      local act
      if e.role == "host" and e.state == "escrow" then
        act = (t and t.state == "committed") and "finish" or "abort"
        if E.repair(party, e, act, data) then changed = true end
        table.remove(doc.trades, i)
      elseif e.role == "guest" and e.state == "committed" then
        if t and t.state == "escrow" then act = "wait" -- the host finishes and sends c_fin
        else act = "drop"; table.remove(doc.trades, i) end
      else
        act = "drop"; table.remove(doc.trades, i)
      end
      out[#out + 1] = { tid = e.tid, act = act }
    end
  end
  self:save()
  return out, changed
end

-- the default store's methods as module functions (ColoOnline's calls)
for _, k in ipairs({ "playerId", "entry", "put", "drop", "with", "repairAll", "settle" }) do
  E[k] = function(...) return E.default[k](E.default, ...) end
end

return E
