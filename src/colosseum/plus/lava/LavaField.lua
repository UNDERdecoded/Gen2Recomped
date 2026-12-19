-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 1: THE DEEP LAVA CAVERN's live rules (LQ04 "The Dry Season", COLOSSEUM_PLUS.md 22). A + room
-- may carry
--   lava = {
--     crusts   = { { id, x0, z0, x1, z1, period, solid, phase, warn? } },   -- CRUST TIMING plates on a river
--     net      = { start, gates = { <id> = { var, [0] = node, [1] = node } } }, -- THE SLUICES' network
--     channels = { { id, x0, z0, x1, z1, cool = s } },                      -- the network's channels (blocked while hot,
--                                                                           -- crusted `cool` s after the flow leaves)
--     heat     = { hot = { rects }, pockets = { { id, x, z, r } }, fill = s, cool = s, start = { x, z } }, -- THE HEAT
--     ...      (look-only keys: gates, valves, conduits, cracks, steam - plus/lava/LavaLook)
--   }
-- Installed from LightField (LIGHT line; no shared file edited): tick(session, f, dt) every frame, the script calls
-- through LightScript.api (p.lava*). Colliders: the room's dynamic boxes (hm/HmObstacles' collision, setDyn "lava_<id>"),
-- so a molten plate / a hot channel blocks; Wes is never left inside one (he is set back on the last safe ground).
-- Nothing here writes a Light tier or Glow; the Light read is LightRules.tier (tier >= 1 / >= 2).

local Rules = require("src.colosseum.plus.lava.LavaRules")

local M = {}
M.stats = { ticks = 0, rooms = 0, falls = 0, overheats = 0, blocks = 0, placed = 0 }
M.state = nil
M.HURT_FALL = 0.06   -- a plate melting under Wes: 6 % max HP from each standing POKeMON
M.HURT_HEAT = 0.10   -- the overheat: 10 %
M.NS = "lq04"

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ lava: " .. msg) end)
end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local lv = pr and pr.lava
  return type(lv) == "table" and lv or nil
end
local function partyOf(f)
  local shop = f and f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end
M.partyOf = partyOf
local function collOf(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.coll and st.coll.setDyn then return st.coll end
  if f and f.coll and f.coll.setDyn then return f.coll end
  return nil
end

-- ---- the lead (Light tier, WATER type) -----------------------------------------------------------------------------
local WATER = 11
local function tierOf(m)
  local ok, t = pcall(function() return require("src.colosseum.plus.light.LightRules").tier(m) end)
  return ok and tonumber(t) or 0
end
local function typesOf(f, sp)
  local ok, t = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").speciesTypes(f, sp) end)
  return ok and t or nil
end
-- the first STANDING member (hp > 0, not an egg)
function M.lead(f)
  for _, m in ipairs(partyOf(f)) do
    if not m.egg and (m.hp or 0) > 0 then
      local t = typesOf(f, m.species)
      local water = t and (t[1] == WATER or t[2] == WATER) or false
      local tier = tierOf(m)
      return { m = m, tier = tier, water = water, mult = Rules.heatMult(tier, water), name = tostring(m.nickname or m.name or "POKeMON") }
    end
  end
  return { tier = 0, water = false, mult = 1, name = "POKeMON" }
end
-- the best STANDING Light member: tier, member, count of LIGHT-or-better standing
function M.bestLight(f)
  local best, bm, n = 0, nil, 0
  for _, m in ipairs(partyOf(f)) do
    if not m.egg and (m.hp or 0) > 0 then
      local t = tierOf(m)
      if t >= 1 then n = n + 1 end
      if t > best then best, bm = t, m end
    end
  end
  return best, bm, n
end

-- ---- the room state ---------------------------------------------------------------------------------------------------
local function storeOf(session) return session and session.store end
local function getVar(store, name)
  local ok, v = pcall(store.var, store, name)
  return ok and v or nil
end
function M.flowOf(lv, store)
  if not (lv and lv.net and store) then return nil end
  return (Rules.flowEnd(lv.net, function(n) return getVar(store, n) or 0 end))
end

local function setBlock(s, f, id, rect)
  local c = collOf(f)
  local key = "lava_" .. id
  local had = s.dyn[id] and true or false
  if c then c:setDyn(key, rect and { rect[1], rect[2], rect[3], rect[4] } or nil) end
  s.dyn[id] = rect and true or nil
  if (rect ~= nil) ~= had then M.stats.blocks = M.stats.blocks + 1 end
end

local function lines(session, key)
  local ok, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, M.NS, key, "en") end)
  if ok and s then return type(s) == "table" and s or { s } end
  return { key }
end
local function say(session, f, key, vars)
  if not (f and f.events) or f.events.box or f.events.choiceBox then return end
  local okP, pages = pcall(function() return require("src.colosseum.plus.PlusScript").pages(lines(session, key), vars or {}) end)
  if okP then f.events.box = { pages = pages, page = 1, shown = 0, plus = true } end
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
M.SOUND_HURT = 0x41 -- a burn hiss (the disc's sound row by reference, as UmbralLook's vents)

local function burnParty(f, frac)
  local total = 0
  for _, m in ipairs(partyOf(f)) do local d = Rules.burn(m, frac); if d > 0 then m.hp = m.hp - d; total = total + d end end
  return total
end
M.burnParty = burnParty

-- put Wes on (x, z) in this room (a same-room warp never finishes: placed, as LightScript.lightPlace)
function M.place(f, x, z, face)
  local pl = f and f.player
  if not pl then return false end
  pl.x, pl.z = x, z
  local fy = f.coll and f.coll.floorAt and f.coll:floorAt(x, z, 200, 0)
  if fy then pl.y = fy end
  if face then pl.facing = face end
  pl.vx, pl.vz = 0, 0
  M.stats.placed = M.stats.placed + 1
  return true
end

local function inAny(list, x, z, pad)
  for _, c in ipairs(list or {}) do
    local r = Rules.rect(c)
    if x >= math.min(r[1], r[3]) - (pad or 0) and x <= math.max(r[1], r[3]) + (pad or 0) and z >= math.min(r[2], r[4]) - (pad or 0) and z <= math.max(r[2], r[4]) + (pad or 0) then return c end
  end
  return nil
end

function M.enter(session, f, lv)
  local s = { f = f, def = lv, t = 0, dyn = {}, cooled = {}, heat = 0, lastSafe = nil, lastPocket = nil, flash = 0, poll = 0 }
  for _, ch in ipairs(lv.channels or {}) do s.cooled[ch.id] = 999 end
  M.state = s
  M.stats.rooms = M.stats.rooms + 1
  log("enter %s (%d crusts, %d channels, heat %s)", tostring(f.rec and f.rec.name), #(lv.crusts or {}), #(lv.channels or {}), tostring(lv.heat ~= nil))
  return s
end

local function busy(session, f)
  return f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) or (session.runner and session.runner:busy())
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f and f.player) then return end
  local lv = M.def(f)
  if not lv then M.state = nil; return end
  local s = M.state
  -- a new room object (re-entry / a room change) or new obstacle colliders: start again
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local coll = collOf(f)
  if not s or s.f ~= f or s.def ~= lv or s.coll ~= coll then s = M.enter(session, f, lv); s.coll = coll end
  dt = math.min(dt or 0, 0.1)
  s.t = s.t + dt
  M.stats.ticks = M.stats.ticks + 1
  local store = storeOf(session)
  local p = f.player
  local isBusy = busy(session, f)
  -- the crust plates
  local unsafe = false
  for _, c in ipairs(lv.crusts or {}) do
    local st = Rules.crustState(c, s.t)
    local r = Rules.rect(c)
    local on = Rules.inRect(p.x, p.z, r)
    if on then unsafe = true end
    if st == "molten" then
      if on and not isBusy then
        -- the crust gave way under Wes: back to the last safe ground, a burn
        local total = burnParty(f, M.HURT_FALL)
        local sf = s.lastSafe or (lv.heat and lv.heat.start) or { p.x, p.z + 40 }
        M.place(f, sf[1], sf[2], sf[3])
        M.stats.falls = M.stats.falls + 1
        s.flash = 0.6
        sound(f, M.SOUND_HURT)
        say(session, f, s.fellSeen and "crust_fell_again" or "crust_fell", { n = total })
        s.fellSeen = true
        log("crust %s melted under Wes: back to %.0f %.0f (-%d HP)", tostring(c.id), sf[1], sf[2], total)
        on = false
      end
      if not on and not s.dyn[c.id] then setBlock(s, f, c.id, r) end
    elseif s.dyn[c.id] then
      setBlock(s, f, c.id, nil)
    end
  end
  -- the sluice channels
  if lv.net and store then
    local hot = M.flowOf(lv, store)
    s.hotNow = hot
    for _, ch in ipairs(lv.channels or {}) do
      local r = Rules.rect(ch)
      if ch.id == hot then s.cooled[ch.id] = 0 else s.cooled[ch.id] = (s.cooled[ch.id] or 0) + dt end
      local walk = (s.cooled[ch.id] or 0) >= (ch.cool or 3)
      local on = Rules.inRect(p.x, p.z, r)
      if on then unsafe = true end
      if not walk then
        if on and not isBusy and s.lastSafe then M.place(f, s.lastSafe[1], s.lastSafe[2], s.lastSafe[3]); on = false end
        if not on and not s.dyn[ch.id] then setBlock(s, f, ch.id, r) end
      elseif s.dyn[ch.id] then
        setBlock(s, f, ch.id, nil)
      end
    end
  end
  if not unsafe and not isBusy then s.lastSafe = { p.x, p.z, p.facing } end
  -- the heat
  local H = lv.heat
  if H then
    if not isBusy then
      local pocket
      for _, pk in ipairs(H.pockets or {}) do if (p.x - pk.x) ^ 2 + (p.z - pk.z) ^ 2 <= (pk.r or 20) ^ 2 then pocket = pk end end
      if pocket then s.lastPocket = pocket end
      local hot = (not pocket) and (H.hot == nil or inAny(H.hot, p.x, p.z) ~= nil)
      local ld = M.lead(f)
      s.mult, s.leadTier, s.leadWater = ld.mult, ld.tier, ld.water
      local over
      s.heat, over = Rules.heatStep(s.heat, dt, ld.mult, hot, pocket ~= nil, H.fill, H.cool)
      s.inPocket, s.onHot = pocket ~= nil, hot
      if over then
        local total = burnParty(f, M.HURT_HEAT)
        local back = s.lastPocket and { s.lastPocket.x, s.lastPocket.z } or H.start or { p.x, p.z }
        M.place(f, back[1], back[2], 180)
        s.heat = H.after or 35
        s.flash = 0.8
        M.stats.overheats = M.stats.overheats + 1
        sound(f, M.SOUND_HURT)
        say(session, f, s.heatSeen and "heat_over_again" or "heat_over", { n = total })
        s.heatSeen = true
        log("overheat: back to %.0f %.0f (-%d HP, lead x%.2f)", back[1], back[2], total, ld.mult)
      end
    end
  end
  if s.flash > 0 then s.flash = math.max(0, s.flash - dt) end
end

-- ---- the script calls (LightScript.api adds them to every + script thread: p.lava*) ----------------------------------
function M.api(p, session)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local function field() return session and session.field and session.field:field() end
  local store = session and session.store
  put("lavaLead", function() local ld = M.lead(field()); return { tier = ld.tier, water = ld.water, mult = ld.mult, name = ld.name } end)
  put("lavaLight", function() local t, m, n = M.bestLight(field()); return t, m and tostring(m.nickname or m.name or "POKeMON") or nil, n end)
  put("lavaHeat", function() return M.state and M.state.heat or 0 end)
  put("lavaCool", function() if M.state then M.state.heat = 0 end end)
  put("lavaFlow", function() local f = field(); return M.flowOf(M.def(f), store) end)
  -- the valves: open one (A / B / C) after the order saved in lq04.vorder -> result, the readings after it
  put("lavaValve", function(v)
    local order = store and getVar(store, M.NS .. ".vorder") or ""
    local res, o2 = Rules.openValve(order, v)
    if store then store:setVar(M.NS .. ".vorder", o2); store.dirty = true end
    local P = Rules.pressure(o2)
    return res, P.A, P.B, P.C
  end)
  put("lavaGauges", function()
    local order = store and getVar(store, M.NS .. ".vorder") or ""
    local P, open = Rules.pressure(order)
    return P.A, P.B, P.C, open
  end)
  put("lavaBurn", function(frac) return burnParty(field(), frac or 0.08) end)
  put("lavaPlace", function(x, z, face) return M.place(field(), tonumber(x) or 0, tonumber(z) or 0, face) end)
  return p
end

return M
