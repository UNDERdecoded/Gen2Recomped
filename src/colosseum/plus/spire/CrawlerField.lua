-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 5: THE SAND-CRAWLER, live (chapter E13 "The Collector" / LQ17, COLOSSEUM_PLUS.md 31.14).
-- A + room's spire record may carry `crawler` (plus/spire/CrawlerRules): the Collector's moving fortress drives its loop
-- over the flats; Wes cannot walk through it (hm/HmObstacles' dynamic circles, moved every frame - "crawler_<i>"), and one
-- caught in its path is shoved clear (never left inside). It stops for a SIGNAL POST lit with the scout's SIGNAL LAMP whose
-- lens faces it head-on: the flag <ns>.park_<post> is set (the boarding door at its stern ramp opens - plus/spire/SpireLink
-- makes those doors at load) and it never moves again (the way home stays open).
-- + vars: <ns>.lens_<post> (0..3), <ns>.lit_<post> (true while its lamp burns - a lamp burns until the crawler stops).
-- Ticked from plus/spire/SpireField.tick (this line's own module); scripts reach it through p.crawler* (SpireField.api).
-- Original code, no disc data.

local Rules = require("src.colosseum.plus.spire.CrawlerRules")

local M = {}
M.NS = "e13"
M.stats = { ticks = 0, rooms = 0, parks = 0, shoves = 0, lights = 0, turns = 0 }
M.state = nil
M.SOUND_PARK = 0x44
M.SOUND_SHOVE = 0x41

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ crawler: " .. msg) end)
end
local function collOf(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.coll and st.coll.setDyn then return st.coll end
  if f and f.coll and f.coll.setDyn then return f.coll end
  return nil
end
local function flag(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end
local function var(store, k) local ok, v = pcall(store.var, store, k); return ok and v or nil end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local sp = pr and pr.spire
  return sp and type(sp.crawler) == "table" and sp.crawler or nil
end

-- the post the crawler is parked at on this save (its flag), or nil
function M.parkedPost(store, c)
  if not store then return nil end
  for _, p in ipairs(c.posts or {}) do if flag(store, M.NS .. ".park_" .. p.id) then return p.id end end
  return nil
end
function M.lensOf(store, p) local v = store and tonumber(var(store, M.NS .. ".lens_" .. p.id)); if v == nil then v = p.lens0 or 0 end; return v % 4 end
function M.litOf(store, p) return store and var(store, M.NS .. ".lit_" .. p.id) == true or false end

function M.enter(session, f, c)
  local B = Rules.build(c)
  local store = session and session.store
  local parked = M.parkedPost(store, c)
  local s = { f = f, def = c, B = B, s = parked and B.parkS[parked] or (c.start or 0), parked = parked, t = 0, shoveT = 0 }
  M.state = s
  M.stats.rooms = M.stats.rooms + 1
  log("enter %s (loop %.0f u, %d posts, parked %s)", tostring(f.rec and f.rec.name), B.L, #(c.posts or {}), tostring(parked))
  return s
end

local function setColliders(f, s)
  local cl = collOf(f)
  if not cl then return end
  local list = Rules.circles(s.B, s.def, s.s)
  for i, q in ipairs(list) do cl:setDyn("crawler_" .. i, { x = q[1], z = q[2], r = q[3] }) end
  s.nCirc = #list
end

function M.tick(session, f, dt)
  local c = M.def(f)
  if not c then M.state = nil; return end
  local s = M.state
  if not s or s.f ~= f or s.def ~= c then s = M.enter(session, f, c) end
  dt = math.min(dt or 0, 0.1)
  s.t = s.t + dt
  M.stats.ticks = M.stats.ticks + 1
  local store = session.store
  if store and (flag(store, "crawl16.at_r10") or flag(store, "crawl16.at_r14")) then -- postgame16: the crawler is parked on a road (quests/crawl16.lua): not here - no hull, no colliders, no drive
    for _, a in ipairs(f.npcs or {}) do if a.plus and type(a.plus.crawlerPart) == "table" then a.hidden = true; a.y = -100000 end end
    s.away = true
    return
  end
  -- the drive (held while a box / battle / scene runs: the world waits with Wes)
  local busy = f.battle or (f.events and (f.events.box or f.events.choiceBox)) or (session.runner and session.runner:busy())
  if not s.parked and not busy then
    local lit = {}
    for _, p in ipairs(c.posts or {}) do if M.litOf(store, p) then lit[p.id] = M.lensOf(store, p) end end
    local s1, at = Rules.step(s.B, c, s.s, dt, lit, nil)
    s.s = s1
    if at then
      s.parked = at
      if store then
        store:setFlag(M.NS .. ".park_" .. at, true)
        for _, p in ipairs(c.posts or {}) do store:setVar(M.NS .. ".lit_" .. p.id, nil) end
        store.dirty = true
      end
      s.parkedT = s.t
      M.stats.parks = M.stats.parks + 1
      sound(f, M.SOUND_PARK)
      log("parked at post %s (s %.0f): the stern ramp is down", at, s1)
    end
  end
  setColliders(f, s)
  M.placeParts(f, s) -- rayquaza6: the crawler's model pieces follow its pose
  -- Wes in its path: shoved clear, sideways off the hull (never left inside a collider)
  local p = f.player
  if p and not busy then
    local q = Rules.inside(s.B, c, s.s, p.x, p.z, 6)
    if q then
      local dx, dz = p.x - q[1], p.z - q[2]
      local l = math.sqrt(dx * dx + dz * dz)
      if l < 0.01 then dx, dz, l = 1, 0, 1 end
      local r = q[3] + 10
      pcall(function() require("src.colosseum.plus.lava.LavaField").place(f, q[1] + dx / l * r, q[2] + dz / l * r, p.facing) end)
      if s.t - (s.shoveT or -99) > 2 then
        s.shoveT = s.t
        M.stats.shoves = M.stats.shoves + 1
        sound(f, M.SOUND_SHOVE)
        log("Wes shoved clear of the crawler at %.0f %.0f", p.x, p.z)
      end
    end
  end
end

-- ---- the crawler's own decks (spire.deck): STEAM JETS on a beat ------------------------------------------------------------
-- deck = { vents = { { id, x, z, r?, period?, dur?, phase?, hurt? (fraction of max HP), off = <flag cond>? } } }
-- A jet in its puff scalds the party (LavaField.burnParty: never below 1 HP) and shoves Wes back 16 u; a valve's flag
-- (`off`) shuts its bank for good. Waiting for the gap costs nothing.
M.deck = { t = 0, f = nil, cool = 0, seen = false }
M.STEAM_HURT = 0.06
function M.ventShut(v, store)
  if not (v.off and store) then return false end
  local ok, on = pcall(store.flag, store, v.off.flag)
  on = ok and on or false
  if v.off.is == false then on = not on end
  return on and true or false
end
function M.ventOn(v, t, store)
  if v.off and store then
    local ok, on = pcall(store.flag, store, v.off.flag)
    on = ok and on or false
    if v.off.is == false then on = not on end
    if on then return false end
  end
  local per, dur = v.period or 3, v.dur or 1.2
  return ((t + (v.phase or 0)) % per) < dur
end
local function boxLine(session, f, key, vars)
  pcall(function()
    local C = require("src.colosseum.plus.PlusContent")
    local s = C.text(session.watcher.content, M.NS, key, "en")
    local lines = type(s) == "table" and s or { s or key }
    local pages = require("src.colosseum.plus.PlusScript").pages(lines, vars or {})
    f.events.box = { pages = pages, page = 1, shown = 0, plus = true }
  end)
end
function M.tickDeck(session, f, d, dt)
  local D = M.deck
  if D.f ~= f then D.f, D.t, D.cool = f, 0, 0 end
  D.t = D.t + math.min(dt or 0, 0.1)
  D.cool = math.max(0, D.cool - (dt or 0))
  local p = f.player
  local busy = f.battle or (f.events and (f.events.box or f.events.choiceBox)) or (session.runner and session.runner:busy())
  if not p or busy or D.cool > 0 then return end
  for _, v in ipairs(d.vents or {}) do
    local r = v.r or 18
    if (p.x - v.x) ^ 2 + (p.z - v.z) ^ 2 < r * r and M.ventOn(v, D.t, session.store) then
      local LF = require("src.colosseum.plus.lava.LavaField")
      local ok, total = pcall(LF.burnParty, f, v.hurt or M.STEAM_HURT)
      local dx, dz = p.x - v.x, p.z - v.z
      local l = math.sqrt(dx * dx + dz * dz)
      if l < 0.01 then dx, dz, l = 0, 1, 1 end
      pcall(LF.place, f, p.x + dx / l * 16, p.z + dz / l * 16, p.facing)
      sound(f, M.SOUND_SHOVE)
      boxLine(session, f, D.seen and "steam_hurt_again" or "steam_hurt", { n = ok and total or 0 })
      D.seen = true
      D.cool = 1.5
      M.stats.scalds = (M.stats.scalds or 0) + 1
      log("steam jet %s scalded the party (%s HP)", tostring(v.id), tostring(ok and total or "?"))
      return
    end
  end
end

-- rayquaza6: THE CRAWLER's MODEL - the room's props with a `crawlerPart` (pieces of data/models/library_r6.lua, each in the
-- crawler's own frame: bow at -Y) placed every frame at its pose. A point (ox, oy) of that frame lies at the centre +
-- (ox, -oy) turned by the facing (the field's convention: facing F sends local +z to (sin F, cos F)).
function M.partPos(cx, cz, fdeg, ox, oy)
  local a = math.rad(fdeg or 0)
  local lx, lz = ox or 0, -(oy or 0)
  return cx + lx * math.cos(a) + lz * math.sin(a), cz - lx * math.sin(a) + lz * math.cos(a)
end
function M.placeParts(f, s)
  -- (found afresh every frame: the field re-makes its prop actors when a flag changes the room's set - a list kept from
  -- the room's start moved the old actors while the new ones stood at their spawn point)
  local list = {}
  for _, a in ipairs(f.npcs or {}) do
    local e = a.plus
    if a.plusKind == "props" and type(e) == "table" and type(e.crawlerPart) == "table" then list[#list + 1] = a end
  end
  s.parts = list
  M.stats.parts = #list
  if #list == 0 then return end
  local cx, cz, dx, dz, fdeg = Rules.pose(s.B, s.s)
  local fy = 0
  local co = f.coll and (f.coll.hmBase or f.coll)
  if co and co.floorAt then local ok, y = pcall(co.floorAt, co, cx, cz, 200, -200); if ok and type(y) == "number" then fy = y end end
  for _, a in ipairs(list) do
    local cp = a.plus.crawlerPart
    a.x, a.z = M.partPos(cx, cz, fdeg, cp.ox, cp.oy)
    a.y = fy + (cp.oz or 0)
    a.facing = fdeg + (cp.rot or 0)
    a._settled8 = true; a._g17seat = true
  end
end

-- the pose now: x, z, facing (deg), parked post or nil, the crawler's arc length
function M.pose()
  local s = M.state
  if not s then return nil end
  local x, z, dx, dz, fdeg = Rules.pose(s.B, s.s)
  return x, z, fdeg, s.parked, s.s, dx, dz
end

-- ---- the script calls (SpireField.api adds them: p.crawler*) -------------------------------------------------------------
function M.api(p, session, field)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local store = session and session.store
  local function post(id) local c = M.def(field()); for _, q in ipairs(c and c.posts or {}) do if q.id == id then return q, c end end end
  -- where the crawler is (a SceneCam point: { x, y, z } over its deck) and whether it is parked
  put("crawlerAt", function()
    local x, z, fdeg, parked = M.pose()
    if not x then return nil end
    return { x = x, y = 60, z = z, id = "crawler", r = 90 }, parked, fdeg
  end)
  -- a post's lens: now (0..3 + its name) / turned a quarter clockwise
  put("crawlerLens", function(id, turn)
    local q = post(id)
    if not (q and store) then return nil end
    local v = M.lensOf(store, q)
    if turn then v = (v + 1) % 4; store:setVar(M.NS .. ".lens_" .. id, v); store.dirty = true; M.stats.turns = M.stats.turns + 1 end
    return v, Rules.FACE_NAMES[v + 1]
  end)
  -- light a post's lamp (it burns until the crawler stops): -> head-on? (the lens faces the oncoming crawler)
  put("crawlerLight", function(id)
    local q, c = post(id)
    if not (q and store) then return nil end
    store:setVar(M.NS .. ".lit_" .. id, true); store.dirty = true
    M.stats.lights = M.stats.lights + 1
    local B = Rules.build(c)
    return M.lensOf(store, q) == Rules.headOn(B, c, q)
  end)
  put("crawlerParked", function() local c = M.def(field()); return c and M.parkedPost(store, c) or nil end)
  return p
end

return M
