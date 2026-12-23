-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 29: THE ORRE BATTLE HALL's script calls (COLOSSEUM_PLUS.md 19.42k) - the post-game battle facility at
-- CINDERSTEP (quests/bt.lua, rooms/bt_lobby.lua / bt_arena.lua). + data scripts run in the content sandbox, so they reach the
-- party through these (installed by one "-- legends29" line each in PlusField (host) and PlusScript (p)):
--   p.btParty()          -> a read-only summary of the party: { { species, level, purified, shadow, egg, hp } ... }
--   p.btRent(list)       -> the RENTAL format: Wes's party is HELD (the + state's doc.btHold, written first) and the rental
--                           POKeMON ({ { species, level } ... }, built as gifts, marked `rental`) take its place; true / false
--   p.btReturn()         -> the held party back (any rental gone); true when something was returned. Safe to call any time:
--                           the lobby calls it on every arrival, so a crash or a whiteout mid-rental never strands the party
--   p.btDaySlot()        -> PlusBattle.daySlot() (1 = MON / THU, 2 = TUE / FRI, 3 = WED / SAT / SUN): the day's rotation
-- Pure parts (M.rent / M.restore) take plain tables and are tested.

local M = {}
M.stats = { rents = 0, returns = 0 }

-- pure: hold the party, put the rentals in; returns the hold
function M.rent(party, rentals, doc)
  if doc.btHold then return nil end -- (one rental at a time)
  local hold = {}
  for i, m in ipairs(party) do hold[i] = m end
  doc.btHold = hold
  for i = #party, 1, -1 do party[i] = nil end
  for i, m in ipairs(rentals) do m.rental = true; party[i] = m end
  M.stats.rents = M.stats.rents + 1
  return hold
end

-- pure: the held party back
function M.restore(party, doc)
  local hold = doc.btHold
  if type(hold) ~= "table" or #hold == 0 then doc.btHold = nil; return false end
  for i = #party, 1, -1 do party[i] = nil end
  for i, m in ipairs(hold) do party[i] = m end
  doc.btHold = nil
  M.stats.returns = M.stats.returns + 1
  return true
end

function M.cleanHold(t)
  if type(t) ~= "table" then return nil end
  local out = {}
  for _, m in ipairs(t) do if type(m) == "table" and m.species then out[#out + 1] = m end end
  return #out > 0 and out or nil
end

function M.host(h, F, pf)
  local function shop() local f = F(); return f and f.scripts and f.scripts.shop end
  function h.btState()
    local s = shop()
    local store = pf and pf.s and pf.s.store
    if not (s and s.st and s.st.party and store) then return nil end
    return s.st.party, store.doc, function() store.dirty = true; pcall(store.save, store); pcall(s.save, s) end
  end
end

function M.script(p, host)
  if type(p) ~= "table" or not host or p.btRent then return end
  local function isShadow(m) local ok, FT = pcall(require, "src.colosseum.plus.trade.FieldTrade"); return ok and FT.isShadow(m) or false end
  function p.btParty()
    local party = host.btState and host.btState()
    local out = {}
    for i, m in ipairs(party or {}) do out[i] = { species = m.species, level = m.level, purified = m.purified and true or false, shadow = isShadow(m), egg = m.egg and true or false, hp = m.hp, rental = m.rental and true or false } end
    return out
  end
  function p.btRent(list)
    if not host.btState then return false end
    local party, doc, save = host.btState()
    if not party then return false end
    local rentals = {}
    for _, r in ipairs(list or {}) do
      local m = host.tradeBuild and host.tradeBuild(r.species, r.level)
      if not m then return false end
      rentals[#rentals + 1] = m
    end
    if #rentals == 0 then return false end
    -- the hold is written FIRST (the + state), then the party (the field)
    if not M.rent(party, rentals, doc) then return false end
    save()
    return true
  end
  function p.btReturn()
    if not host.btState then return false end
    local party, doc, save = host.btState()
    if not party then return false end
    local ok = M.restore(party, doc)
    if ok then save() end
    return ok
  end
  function p.btDaySlot() return require("src.colosseum.plus.PlusBattle").daySlot() end
end

return M
