-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 1: HIGHMESA SPIRE, live (LQ09 "Tethered Sky", COLOSSEUM_PLUS.md 31). A + room may carry
--   spire = {
--     well  = { vents = { { id, x, z, y, r, land = { x, z } } }, chutes = { { id, x, z, y, r, land = { x, z } } },
--               bands = { h0, h1, h2, h3 } },                         -- THE UPDRAFT WELL (+ var lq09.dampers, 0..15)
--     gale  = { spans = { { id, x0, z0, x1, z1, wind, period, calm, warn, offset, push, lees = { rects } } },
--               piers = { { id, x0, z0, x1, z1, back = { x, z } } } }, -- THE GALE BRIDGES
--     veil  = { x0, z0, cell, rows = { ".. __ LL SS GG ##" } },        -- THE VEILED STAIR (cloud slabs, crew lamps)
--     look  = { ... }                                                  -- drawn only (plus/spire/SpireLook)
--   }
-- Ticked from LightField.tick (LIGHT line; one "-- rayquaza1" line); the scripts call through LightScript.api (p.spire*).
-- Wes's position is set along a ride / a gust / a fall with the input held (as DeepField's repel ride); a fall always
-- lands him on safe ground he came from (the last pier / lamp / the landing) - never a soft-lock. Nothing here writes
-- a Light tier or Glow; the Light read is LightRules.tier through LavaField.lead.

local Rules = require("src.colosseum.plus.spire.SpireRules")

local M = {}
M.NS = "lq09"
M.stats = { ticks = 0, rooms = 0, rides = 0, drops = 0, sputters = 0, gusts = 0, pushes = 0, falls = 0, veilFalls = 0, lamps = 0, wheels = 0, purges = 0, placed = 0 }
M.state = nil
M.HURT_FALL = 0.06
M.RIDE_SECS = 1.3
M.DROP_SECS = 0.7
M.SOUND_WIND = 0x44
M.SOUND_FALL = 0x41

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ spire: " .. msg) end)
end
local function LF() return require("src.colosseum.plus.lava.LavaField") end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local d = pr and pr.spire
  return type(d) == "table" and d or nil
end
local function getVar(store, name) local ok, v = pcall(store.var, store, name); return ok and v or nil end
function M.dampers(store) return math.floor(tonumber(store and getVar(store, M.NS .. ".dampers")) or 0) % 16 end

local function say(session, f, key, vars)
  if not (f and f.events) or f.events.box or f.events.choiceBox then return end
  vars = vars or {}
  if vars.player == nil then local okE, E = pcall(require, "src.colosseum.field.FieldEvents"); vars.player = okE and E.PLAYER_NAME or "WES" end
  local d = M.def(f)
  local ns = (d and d.ns) or M.NS -- rayquaza5: a room's own lines (spire.ns: E13's top deck)
  local okT, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, ns, key, "en") end)
  local lines = (okT and s) and (type(s) == "table" and s or { s }) or { key }
  local okP, pages = pcall(function() return require("src.colosseum.plus.PlusScript").pages(lines, vars) end)
  if okP then f.events.box = { pages = pages, page = 1, shown = 0, plus = true } end
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function busy(session, f)
  return f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) or (session.runner and session.runner:busy())
end
function M.place(f, x, z, face) M.stats.placed = M.stats.placed + 1; return LF().place(f, x, z, face) end
local function near(p, e, r) return (p.x - e.x) ^ 2 + (p.z - e.z) ^ 2 <= (r or e.r or 12) ^ 2 end

-- the gallery Wes stands on in the well (by height bands)
function M.gallery(d, y)
  local b = d.well and d.well.bands or { 18, 54, 90 }
  y = y or 0
  if y < b[1] then return 0 elseif y < b[2] then return 1 elseif y < b[3] then return 2 end
  return 3
end

function M.enter(session, f, d)
  local s = { f = f, def = d, t = 0, flash = 0, lamps = {}, vis = {} }
  if d.veil then
    s.veilG = Rules.parseVeil(d.veil.rows)
    local st = s.veilG.start
    if st then local x, z = Rules.veilCenter(d.veil, st[1], st[2]); s.lastSafe = { x, z } end
    for i, l in ipairs(s.veilG.lamps) do local x, z = Rules.veilCenter(d.veil, l[1], l[2]); s.lamps[i] = { x = x, z = z, left = 0, r = Rules.LAMP_R } end
  end
  M.state = s
  M.stats.rooms = M.stats.rooms + 1
  -- the camera never enters the rock (plus/lava/LavaCam, as the lava / deep lab rooms)
  pcall(function()
    require("src.colosseum.plus.lava.LavaCam").wrap(f, function(ff)
      local pr = ff.rec and ff.rec.plusRoom
      if pr and (pr.lava or pr.spire) then return pr end
      return nil
    end)
  end)
  log("enter %s (well %s, gale %d spans, veil %s)", tostring(f.rec and f.rec.name), tostring(d.well ~= nil), #((d.gale or {}).spans or {}), tostring(d.veil ~= nil))
  return s
end

-- ---- motion: a ride up a vent / a drop down a chute / a fall off a span or a slab -----------------------------------------
local function startMove(s, f, kind, toX, toZ, secs, extra)
  local p = f.player
  s.move = { kind = kind, x0 = p.x, z0 = p.z, y0 = p.y or 0, x1 = toX, z1 = toZ, t = 0, secs = secs, extra = extra }
end
local function tickMove(session, f, s, dt)
  local mv = s.move
  local p = f.player
  mv.t = mv.t + dt
  local k = math.min(1, mv.t / mv.secs)
  p.vx, p.vz = 0, 0
  if mv.kind == "ride" then
    -- up the column: straight up first, then across onto the landing
    local up = math.min(1, k / 0.65)
    local across = math.max(0, (k - 0.45) / 0.55)
    local y1 = mv.extra and mv.extra.y1 or (mv.y0 + 36)
    p.y = mv.y0 + (y1 + 10 - mv.y0) * (1 - (1 - up) ^ 2) - 10 * math.max(0, across) ^ 2
    p.x = mv.x0 + (mv.x1 - mv.x0) * across
    p.z = mv.z0 + (mv.z1 - mv.z0) * across
  elseif mv.kind == "drop" then
    local across = math.min(1, k / 0.3)
    p.x = mv.x0 + (mv.x1 - mv.x0) * across
    p.z = mv.z0 + (mv.z1 - mv.z0) * across
    local y1 = mv.extra and mv.extra.y1 or 0
    p.y = mv.y0 + (y1 - mv.y0) * (k * k)
  else -- "fall": down into the cloud
    p.y = mv.y0 - 140 * mv.t * mv.t
  end
  if k >= 1 then
    s.move = nil
    if mv.kind == "fall" then
      local total = LF().burnParty(f, M.HURT_FALL)
      M.place(f, mv.x1, mv.z1, mv.extra and mv.extra.face or 0)
      s.flash = 0.7
      sound(f, M.SOUND_FALL)
      local key = mv.extra and mv.extra.line or "fell"
      say(session, f, (s.seen and s.seen[key]) and (key .. "_again") or key, { n = total })
      s.seen = s.seen or {}
      s.seen[key] = true
      log("fall (%s): back to %.0f %.0f (-%d HP)", key, mv.x1, mv.z1, total)
    else
      M.place(f, mv.x1, mv.z1)
    end
  end
end

-- ---- the updraft well ----------------------------------------------------------------------------------------------------
local function tickWell(session, f, s, d, store, isBusy)
  local w = d.well
  local p = f.player
  local state = M.dampers(store)
  local g = M.gallery(d, p.y)
  s.galleryNow = g
  s.ventState = s.ventState or {}
  for _, v in ipairs(w.vents or {}) do
    local rv = Rules.ventById(Rules.WELL, v.id)
    if rv then s.ventState[v.id] = select(2, Rules.ventLifts(Rules.WELL, rv, state)) end
  end
  if isBusy then return end -- (keep onVent: a shut vent says its line once per step onto it, not again after the box)
  -- standing on a vent at its gallery
  local on
  for _, v in ipairs(w.vents or {}) do
    local rv = Rules.ventById(Rules.WELL, v.id)
    if rv and rv.from == g and near(p, v, v.r or 13) then on = v end
  end
  if on and s.onVent ~= on.id then
    s.onVent = on.id
    local rv = Rules.ventById(Rules.WELL, on.id)
    local lifts, why = Rules.ventLifts(Rules.WELL, rv, state)
    if lifts then
      local y1 = (w.heights or { 0, 36, 72, 108 })[rv.to + 1]
      startMove(s, f, "ride", on.land[1], on.land[2], M.RIDE_SECS, { y1 = y1 })
      M.stats.rides = M.stats.rides + 1
      sound(f, M.SOUND_WIND)
      log("vent %s lifts Wes %d -> %d (dampers %d)", on.id, rv.from, rv.to, state)
    else
      M.stats.sputters = M.stats.sputters + 1
      say(session, f, why == "split" and "vent_split" or "vent_shut", { vent = on.label or on.id })
    end
  elseif not on then s.onVent = nil end
  -- a chute on a ledge: down to the floor
  for _, c in ipairs(w.chutes or {}) do
    if g > 0 and (c.at == nil or c.at == g) and near(p, c, c.r or 10) and not s.move then
      startMove(s, f, "drop", c.land[1], c.land[2], M.DROP_SECS, { y1 = 0 })
      M.stats.drops = M.stats.drops + 1
      sound(f, M.SOUND_WIND)
      log("chute %s: Wes drops to the floor", tostring(c.id))
      break
    end
  end
end

-- ---- the gale bridges ----------------------------------------------------------------------------------------------------
local function tickGale(session, f, s, d, store, isBusy, dt)
  local gl = d.gale
  local p = f.player
  local ld = LF().lead(f)
  s.brace, s.leadTier = Rules.braceMult(ld.tier), ld.tier
  s.gstate = s.gstate or {}
  for _, sp in ipairs(gl.spans or {}) do s.gstate[sp.id] = { Rules.gustState(sp, s.t) } end
  local pier = Rules.onAny(gl.piers, p.x, p.z)
  if pier then s.lastPier = pier end
  s.spanNow = nil
  if pier or isBusy then return end
  local sp = Rules.onAny(gl.spans, p.x, p.z)
  if not sp then return end
  s.spanNow = sp
  local st = s.gstate[sp.id][1]
  if st ~= "gust" then sp._pushing = nil; return end
  -- in a baffle's lee: sheltered
  if Rules.onAny(sp.lees, p.x, p.z) then return end
  local wv = Rules.WIND[sp.wind or "east"] or { 1, 0 }
  local v = (sp.push or 55) * s.brace * dt
  p.x, p.z = p.x + wv[1] * v, p.z + wv[2] * v
  if not sp._pushing then sp._pushing = true; M.stats.gusts = M.stats.gusts + 1 end
  M.stats.pushes = M.stats.pushes + 1
  if not Rules.onAny(gl.spans, p.x, p.z) and not Rules.onAny(gl.piers, p.x, p.z) then
    local back = (s.lastPier and s.lastPier.back) or gl.start or { p.x, p.z }
    startMove(s, f, "fall", back[1], back[2], 0.6, { line = "gale_fell", face = back[3] or 0 })
    M.stats.falls = M.stats.falls + 1
    log("gust carried Wes off span %s (brace x%.2f)", tostring(sp.id), s.brace)
  end
end

-- ---- the veiled stair ----------------------------------------------------------------------------------------------------
local function tickVeil(session, f, s, d, store, isBusy, dt)
  local vg, gm = s.veilG, d.veil
  local p = f.player
  local ld = LF().lead(f)
  s.glowR, s.leadTier = Rules.glowRadius(ld.tier), ld.tier
  for _, l in ipairs(s.lamps) do if l.left > 0 then l.left = math.max(0, l.left - dt) end end
  -- the fade of each slab (for the look): toward shown / hidden
  for r = 1, vg.h do
    s.vis[r] = s.vis[r] or {}
    for c = 1, vg.w do
      local cell = Rules.vcell(vg, r, c)
      if cell and Rules.solid(cell.kind) then
        local want = Rules.shown(gm, r, c, p.x, p.z, s.glowR, s.lamps) and 1 or 0
        local cur = s.vis[r][c] or 0
        s.vis[r][c] = cur + (want - cur) * math.min(1, dt * (want > cur and 5 or 1.6))
      end
    end
  end
  if isBusy then return end
  local r, c = Rules.veilCellAt(gm, p.x, p.z)
  local cell = Rules.vcell(vg, r, c)
  if not cell then return end
  if cell.kind == "lamp" or cell.kind == "start" or cell.kind == "goal" then
    local x, z = Rules.veilCenter(gm, r, c)
    s.lastSafe = { x, z }
  elseif cell.kind == "cloud" then
    local back = s.lastSafe or { p.x, p.z + 30 }
    startMove(s, f, "fall", back[1], back[2], 0.7, { line = "veil_fell" })
    M.stats.veilFalls = M.stats.veilFalls + 1
    log("a step into the cloud at %d,%d (glow %d)", r, c, s.glowR or 0)
  end
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f and f.player) then return end
  local d = M.def(f)
  if not d then M.state = nil; return end
  local s = M.state
  if not s or s.f ~= f or s.def ~= d then s = M.enter(session, f, d) end
  dt = math.min(dt or 0, 0.1)
  s.t = s.t + dt
  M.clock = (M.clock or 0) + dt -- rayquaza2: E6's lantern clock
  if not M._tetherOn then M._tetherOn = true; pcall(M.installTether) end -- rayquaza2: the rig holds SHADOW RAYQUAZA (31.7)
  M.stats.ticks = M.stats.ticks + 1
  local store = session.store
  if s.flash > 0 then s.flash = math.max(0, s.flash - dt) end
  if d.crawler then require("src.colosseum.plus.spire.CrawlerField").tick(session, f, dt) end -- rayquaza5: E13's sand-crawler
  if d.deck then require("src.colosseum.plus.spire.CrawlerField").tickDeck(session, f, d.deck, dt) end -- rayquaza5: its decks' steam jets
  if s.move then tickMove(session, f, s, dt); return end
  local isBusy = busy(session, f)
  if d.well and store then tickWell(session, f, s, d, store, isBusy) end
  if d.gale then tickGale(session, f, s, d, store, isBusy, dt) end
  if d.veil and s.veilG then tickVeil(session, f, s, d, store, isBusy, dt) end
  if d.lanterns and store then M.tickLanterns(store) end -- rayquaza2: E6's wind-lanterns burn out
end

-- ---- rayquaza2: chapter E6 HIGHMESA - the elders' trials (plus/spire/HighmesaRules; COLOSSEUM_PLUS.md 31.6) ---------------
-- M.clock: seconds of + room time with a spire record (monotonic for the session; a saved time from an earlier session is
-- in the future of a fresh clock -> counted as burnt out). Lantern k: var e6.lit<k> (clock), e6.hold<k> (seconds), flag
-- e6.l<k> while it burns (the room's glows read it).
local HR = require("src.colosseum.plus.spire.HighmesaRules")
M.clock = 0
M.E6 = "e6"
function M.lanternState(store, now)
  local lit = {}
  for k = 1, HR.LANTERNS do
    local at, hold = tonumber(getVar(store, M.E6 .. ".lit" .. k)), tonumber(getVar(store, M.E6 .. ".hold" .. k))
    if at and hold and at <= now then lit[k] = { at = at, hold = hold } end
  end
  return lit
end
function M.tickLanterns(store)
  local now = M.clock
  local on = HR.burning(M.lanternState(store, now), now)
  for k = 1, HR.LANTERNS do
    local fl = M.E6 .. ".l" .. k
    local okF, cur = pcall(store.flag, store, fl)
    if okF and cur and not on[k] then pcall(store.setFlag, store, fl, false); store.dirty = true end
  end
end
-- ---- rayquaza2: THE RIG HOLDS IT (the snag's fairness, COLOSSEUM_PLUS.md 31.7) ---------------------------------------------
-- A battle that fields SHADOW RAYQUAZA (SKELL on the crown, the rig's TETHER PROGRAM) is the SKY RIG's: the chains hold the
-- serpent up, so its OWN damage (SHADOW RUSH's recoil, Hyper Mode's or confusion's self-hit, Struggle - every hurt during
-- its own action, plus/light/LightBattle's self-damage test) can never knock it out: it stops at 1 HP, as GROUDON r1's Light
-- cap rule (26.4) holds a Light-capped Shadow. Hits from Wes's side, the catch formula (the disc's legendary-class Shadow
-- rate 15, battle/Catch39) and everything else are unchanged. Installed once (an R.turn wrapper that marks the battler
-- before each turn; LightBattle's own wrapper clears the mark when it leaves the field and it is set again next turn).
M.TETHERED = { [406] = true }
-- rayquaza4: the diggers' BRANDS hold the golems the same way (LQ10 REGIROCK 401 / LQ11 REGICE 402; REGISTEEL 403 under VOSSLER's
-- rig too): played - CRAG's branded REGIROCK at 8 HP knocked ITSELF out with SHADOW RUSH's recoil while Wes threw balls (run g)
M.TETHERED[401], M.TETHERED[402], M.TETHERED[403] = true, true, true
-- rayquaza5: the Collector's display case holds SHADOW MEW the same way (no self-KO through recoil before the snag; 31.14)
M.TETHERED[151] = true
-- e14fin: CAPTAIN VANE's PSI CAGE holds SHADOW MEWTWO the same way (LQ18; played: SHADOW RUSH's recoil took it from 43 HP to 0
-- over three ULTRA BALL turns - lq18.mewtwo_ko before the snag could land)
M.TETHERED[150] = true
function M.tetherMark(b)
  local n = 0
  local side = b and b.sides and b.sides[2]
  for _, m in ipairs(side and side.active or {}) do
    if M.TETHERED[m.species] and m.shadowId and not m.caught and (m.hp or 0) > 0 then
      if not m.lightCapped or m.lightCapped > 1 then m.lightCapped = 1 end
      m.spireTethered = true
      n = n + 1
    end
  end
  return n
end
function M.installTether(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._spireTether then return R end
  R._spireTether = true
  local oTurn = R.turn
  R.turn = function(b, actions, ...)
    local ok, n = pcall(M.tetherMark, b)
    if ok and n > 0 then M.stats.tethered = (M.stats.tethered or 0) + 1 end
    return oTurn(b, actions, ...)
  end
  return R
end

-- light lantern k from the party's best Light -> tier, hold, burning count, done
function M.lightLantern(f, store, k)
  local tier = (LF().bestLight(f)) or 0
  local hold = HR.hold(tier)
  if hold <= 0 then return tier, 0, 0, false end
  store:setVar(M.E6 .. ".lit" .. k, M.clock)
  store:setVar(M.E6 .. ".hold" .. k, hold)
  store:setFlag(M.E6 .. ".l" .. k, true)
  store.dirty = true
  local lit = M.lanternState(store, M.clock)
  local _, n = HR.burning(lit, M.clock)
  M.stats.lanterns = (M.stats.lanterns or 0) + 1
  return tier, hold, n, HR.lanternsDone(lit, M.clock)
end
-- the wind organ: var e6.organ (mask), flags e6.sing<i> (the look)
function M.organ(store) return math.floor(tonumber(store and getVar(store, M.E6 .. ".organ")) or 0) % 32 end
local function organSet(store, mask)
  store:setVar(M.E6 .. ".organ", mask)
  for i = 1, HR.N do store:setFlag(M.E6 .. ".sing" .. i, HR.has(mask, i)) end
  store.dirty = true
end
function M.pullHole(store, i) local m = HR.pull(M.organ(store), i); organSet(store, m); M.stats.pulls = (M.stats.pulls or 0) + 1; return m, HR.isSong(m) end
function M.stillOrgan(store) organSet(store, 0); return 0 end

-- ---- the sealed heart ------------------------------------------------------------------------------------------------------
M.RAYQUAZA = 406
local function rosterOf() local ok, PS = pcall(require, "src.colosseum.plus.PlusShadow"); return ok and PS.roster() or nil end
function M.heartOf(list, roster, LR)
  LR = LR or require("src.colosseum.plus.light.LightRules")
  local g
  for _, m in ipairs(list or {}) do if type(m) == "table" and m.species == M.RAYQUAZA and not m.egg then g = m end end
  if not g then local pw = Rules.heartPower(list, nil, LR, roster); return { state = "away", power = pw } end
  if g.plusUnsealed or not LR.isShadow(g) then return { state = "unsealed", m = g } end
  local pw = Rules.heartPower(list, g, LR, roster)
  return { state = "sealed", m = g, power = pw }
end
function M.unseal(f, store)
  local h = M.heartOf(LF().partyOf(f), rosterOf())
  if h.state == "unsealed" then if store then store:setFlag("light.sealed_rayquaza", true); store.dirty = true end; return true end
  if h.state ~= "sealed" or not h.power.ok then return false end
  h.m.plusUnsealed = true
  if store then store:setFlag("light.sealed_rayquaza", true); store.dirty = true end
  M.stats.unsealed = (M.stats.unsealed or 0) + 1
  log("RAYQUAZA's sealed heart opened (%d RADIANT standing): light.sealed_rayquaza", h.power.have.radiant)
  return true
end

-- ---- the script calls (LightScript.api adds them to every + script thread: p.spire*) ----------------------------------------
function M.api(p, session)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local function field() return session and session.field and session.field:field() end
  local store = session and session.store
  -- the well: the dampers now (a table of open flags + the number); turn a wheel; the purge
  put("spireDampers", function()
    local st = M.dampers(store)
    local out = { n = st }
    for _, dd in ipairs(Rules.DAMPERS) do out[dd] = Rules.isOpen(st, dd) end
    return out
  end)
  put("spireWheel", function(id)
    local w = Rules.wheelById(Rules.WELL, id)
    if not (w and store) then return nil end
    local st = Rules.turn(M.dampers(store), w)
    store:setVar(M.NS .. ".dampers", st); store.dirty = true
    M.stats.wheels = M.stats.wheels + 1
    log("wheel %s: dampers -> %d", id, st)
    return st, w.turns[1], w.turns[2]
  end)
  put("spirePurge", function()
    if store then store:setVar(M.NS .. ".dampers", 0); store.dirty = true end
    M.stats.purges = M.stats.purges + 1
    return 0
  end)
  -- the vents' state (for a gallery's gauge): { vA = "lifts" | "shut" | "split", ... }
  put("spireVents", function()
    local st = M.dampers(store)
    local out = {}
    for _, v in ipairs(Rules.WELL.vents) do out[v.id] = select(2, Rules.ventLifts(Rules.WELL, v, st)) end
    return out
  end)
  -- the veil's lamps: light the one Wes stands at -> seconds
  put("spireLamp", function()
    local f = field()
    local s = M.state
    if not (f and s and s.lamps) then return 0 end
    local p, best, bd = f.player, nil, 1e9
    for _, l in ipairs(s.lamps) do local dd = (l.x - p.x) ^ 2 + (l.z - p.z) ^ 2; if dd < bd then best, bd = l, dd end end
    if not best then return 0 end
    best.left = Rules.LAMP_SECS
    M.stats.lamps = M.stats.lamps + 1
    s.lastSafe = { best.x, best.z }
    return Rules.LAMP_SECS
  end)
  put("spireLead", function()
    local ld = LF().lead(field())
    return { tier = ld.tier, name = ld.name, brace = Rules.braceMult(ld.tier), glow = Rules.glowRadius(ld.tier) }
  end)
  put("spireLight", function() local t, m, n = LF().bestLight(field()); return t, m and tostring(m.nickname or m.name or "POKeMON") or nil, n end)
  put("spirePlace", function(x, z, face) return M.place(field(), tonumber(x) or 0, tonumber(z) or 0, face) end)
  put("spireHeart", function()
    local h = M.heartOf(LF().partyOf(field()), rosterOf())
    local pw = h.power or {}
    return { state = h.state, needR = pw.need and pw.need.radiant or 0, needL = pw.need and pw.need.light or nil, haveR = pw.have and pw.have.radiant or 0,
      haveL = pw.have and pw.have.light or 0, ok = pw.ok, multi = pw.multi }
  end)
  put("spireUnseal", function() return M.unseal(field(), store) end)
  -- rayquaza2: E6's trials
  put("hmLantern", function(k) return M.lightLantern(field(), store, tonumber(k) or 1) end)
  put("hmLanterns", function() local lit = M.lanternState(store, M.clock); local on, n = HR.burning(lit, M.clock); return n, on end)
  put("hmOrgan", function() local m = M.organ(store); return m, HR.singing(m), HR.isSong(m) end)
  put("hmPull", function(i) return M.pullHole(store, tonumber(i) or 1) end)
  put("hmStill", function() return M.stillOrgan(store) end)
  require("src.colosseum.plus.spire.CrawlerField").api(p, session, field) -- rayquaza5: E13's sand-crawler (p.crawler*)
  return p
end

return M
