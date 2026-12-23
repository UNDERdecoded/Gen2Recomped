-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 28: IN-FIELD TRADES (COLOSSEUM_PLUS.md 19.42i / 19.42j) - an NPC trades one of his POKeMON for one
-- of Wes's. + data scripts run in the content sandbox, so they reach it through the script api:
--   p.trade(spec)       -> "traded", the new member | "refused", why | "none"
--     spec = { id = "<unique trade id>", species = row, level = n, nickname = "..", ot = "<the NPC's name>", otId = n?,
--              want = { species = row? | type = "WATER"? , minLv = n? }, eggs = bool?,
--              pick = "<text key: who to offer>", ask = "<text key: yes/no, {mine} {theirs}>",
--              lines = { last = key, shadow = key, egg = key, want = key }? }   (text keys in the calling quest's ns)
--   p.tradeUndo(id)     -> true when the trade `id` was the last one and is undone (same room, the new member still in the
--                          party and never battled away: it goes back, Wes's POKeMON returns)
--   p.tradeCanUndo(id)  -> would p.tradeUndo(id) work now (the same visit, the new member still in the party)
--   p.traded(id)        -> the log entry of trade `id` (or nil)
-- The rules (pure, tested):
--   * never the last party member able to fight, never a Shadow POKeMON, an EGG only when spec.eggs;
--   * spec.want: a species row, or a type (HmCore.TYPES name) and a minimum level;
--   * the new member is built as p.givePokemon builds a gift (FieldParty.member + Gift26.fill), then marked as a trade:
--     `ot` / `otId` the NPC's, `traded = true`, `nickname` - so PlusObey treats it as an OUTSIDER (the badge caps);
--   * the LOG (the + state's doc.trades: the outgoing member kept whole, the new one's uid) is written FIRST (pending), then
--     the party (the field save), then the entry is settled: a crash between the two leaves a pending entry that M.recover
--     settles on the next trade call (the new member in the party: done; not there: the field save never landed - failed,
--     the party still holds Wes's POKeMON). Nothing is lost either way (played r28: the field save keeps only its own fields,
--     so the log lives in the + state). Never deleted: an undone trade keeps its entry.
-- Pure parts take plain tables; the host parts (M.host) need the live field's shop.

local M = {}
M.stats = { trades = 0, refused = 0, undos = 0 }
-- the undo window: the room VISIT a trade happened in (the + field's warp count + the room record; never saved: after a
-- reload, a warp or a walk out and back the window is closed)
M.visit = {}

local function isShadow(m)
  if not m then return false end
  local ok, R = pcall(require, "src.colosseum.plus.light.LightRules")
  if ok and R and R.isShadow then local ok2, v = pcall(R.isShadow, m); if ok2 then return v and true or false end end
  return (m.shadow ~= nil and m.shadow ~= false and not m.purified) or false
end
M.isShadow = isShadow

local function able(m) return m and not m.egg and (m.hp or 1) > 0 end

-- pure: may party[i] go in this trade? nil = yes, else "last" | "shadow" | "egg" | "want"
function M.canGive(party, i, spec, typesOf)
  local m = party and party[i]
  if not m then return "want" end
  if m.egg and not (spec and spec.eggs) then return "egg" end
  if isShadow(m) then return "shadow" end
  if able(m) then
    local others = 0
    for j, o in ipairs(party) do if j ~= i and able(o) then others = others + 1 end end
    if others == 0 then return "last" end
  end
  local w = spec and spec.want
  if w then
    if w.species and m.species ~= w.species then return "want" end
    if w.minLv and (m.level or 0) < w.minLv then return "want" end
    if w.type then
      local T = require("src.colosseum.plus.hm.HmCore").TYPES
      local want = T[tostring(w.type):upper()]
      local ts = typesOf and typesOf(m.species) or nil
      local hit = false
      for _, t in ipairs(type(ts) == "table" and ts or {}) do if t == want then hit = true end end
      if not hit then return "want" end
    end
  end
  return nil
end

-- pure: mark a freshly built member as the NPC's POKeMON
function M.dress(m, spec, uid)
  m.nickname = spec.nickname or m.nickname
  if spec.nickname then m.name = spec.nickname end -- (the party / summary show `name`: the nickname, as the disc's own members carry it)
  m.ot = spec.ot or "?"
  m.otId = spec.otId or 0x7E00
  m.traded = true
  m.tradeId = spec.id
  m.tradeUid = uid
  return m
end

-- pure: the swap itself on plain tables: party[i] out, `incoming` into its slot; the log gets the entry
function M.swap(party, i, incoming, log, spec, room, now, visit)
  local out = party[i]
  local uid = ("%s#%d"):format(tostring(spec.id), #log + 1)
  M.dress(incoming, spec, uid)
  party[i] = incoming
  log[#log + 1] = { id = spec.id, uid = uid, gave = out, got = { species = incoming.species, level = incoming.level, nickname = incoming.nickname },
    room = room, at = now, undone = false, pending = true }
  if visit then M.visit[uid] = visit end
  M.stats.trades = M.stats.trades + 1
  return log[#log]
end

-- pure: undo the last trade `id` (same room, its new member still in the party)
function M.undo(party, log, id, room, visit)
  local e = log[#log]
  if not (e and e.id == id and not e.undone and e.room == room) then return false end
  if visit and M.visit[e.uid] ~= visit then return false end -- (left the room since: the window is closed)
  for i, m in ipairs(party) do
    if m.tradeUid == e.uid then
      party[i] = e.gave
      e.undone = true
      M.stats.undos = M.stats.undos + 1
      return true
    end
  end
  return false
end

-- pure: settle pending entries against the party (see the header)
function M.recover(party, log)
  local n = 0
  for _, e in ipairs(log or {}) do
    if e.pending then
      local there = false
      for _, m in ipairs(party or {}) do if m.tradeUid == e.uid then there = true end end
      e.pending = nil
      if not there and not e.undone then e.failed = true end
      n = n + 1
    end
  end
  return n
end

-- the log as read back from a save (PlusSave.open; one "-- legends28" line there): entries that are tables with an id
function M.cleanLog(t)
  local out = {}
  for _, e in ipairs(type(t) == "table" and t or {}) do if type(e) == "table" and type(e.id) == "string" and type(e.uid) == "string" then out[#out + 1] = e end end
  return out
end

function M.find(log, id) for k = #log, 1, -1 do if log[k].id == id then return log[k] end end end

-- ---- the host side (PlusField's script host; one "-- legends28" line there) -------------------------------------------------
function M.host(h, F, pf)
  local function shop() local f = F(); return f and f.scripts and f.scripts.shop, f end
  function h.tradeState()
    local s, f = shop()
    if not (s and s.st and s.st.party) then return nil end
    local store = pf and pf.s and pf.s.store
    local doc = store and store.doc or s.st
    doc.trades = doc.trades or {}
    local log = doc.trades
    M.recover(s.st.party, log)
    -- the saver: the + state (the log, pending) first, then the field (the party)
    local saver = { save = function()
      if store then store.dirty = true; pcall(store.save, store) end
      pcall(s.save, s)
      for _, e in ipairs(log) do if e.pending then e.pending = nil end end
      if store then store.dirty = true end
    end }
    -- the visit: the + field's warp count (every + door / warp, a same-room one too) and the room record (a new table per load)
    local visit = ("%d|%s"):format(pf and pf.warps or 0, tostring(f and f.rec))
    return s.st.party, log, f and f.rec and f.rec.name, saver, visit
  end
  function h.tradeBuild(species, level)
    local f = F()
    local m = require("src.colosseum.field.FieldParty").member(f, species, level)
    if m then pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end) end
    return m
  end
end

-- ---- the script side (PlusScript; one "-- legends28" line there) --------------------------------------------------------------
function M.script(p, host)
  if type(p) ~= "table" or not host or p.trade then return end
  local function label(m) return m.egg and "EGG" or ("%s Lv%d"):format(tostring(m.nickname or m.name or "?"), m.level or 1) end
  function p.trade(spec)
    local party, log, room, s, visit; if host.tradeState then party, log, room, s, visit = host.tradeState() end
    if not party then return "none" end
    local labels = {}
    for i, m in ipairs(party) do labels[i] = label(m) end
    labels[#labels + 1] = "CANCEL"
    local i = p.choose(spec.pick, labels)
    if not i or i > #party then return "none" end
    local why = M.canGive(party, i, spec, host.speciesTypes)
    if why then
      M.stats.refused = M.stats.refused + 1
      local key = spec.lines and spec.lines[why]
      if key then p.say(key, { mon = label(party[i]) }) end
      return "refused", why
    end
    local name = host.speciesName and host.speciesName(spec.species) or "?"
    if not p.yesno(spec.ask, { mine = tostring(party[i].nickname or party[i].name or "?"), theirs = tostring(spec.nickname or name) }) then return "none" end
    local m = host.tradeBuild(spec.species, spec.level)
    if not m then return "none" end
    local e = M.swap(party, i, m, log, spec, room, os.time(), visit)
    if s then pcall(s.save, s) end -- the party and the log: one field save
    return "traded", m, e
  end
  function p.tradeUndo(id)
    local party, log, room, s, visit; if host.tradeState then party, log, room, s, visit = host.tradeState() end
    if not party then return false end
    local ok = M.undo(party, log, id, room, visit or false)
    if ok and s then pcall(s.save, s) end
    return ok
  end
  function p.tradeCanUndo(id)
    local party, log, room, _, visit; if host.tradeState then party, log, room, _, visit = host.tradeState() end
    local e = log and log[#log]
    if not (e and e.id == id and not e.undone and e.room == room and M.visit[e.uid] == visit) then return false end
    for _, m in ipairs(party or {}) do if m.tradeUid == e.uid then return true end end
    return false
  end
  function p.traded(id)
    local _, log; if host.tradeState then _, log = host.tradeState() end
    return log and M.find(log, id) or nil
  end
end

return M
