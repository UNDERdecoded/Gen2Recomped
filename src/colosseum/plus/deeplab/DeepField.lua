-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ REGISTEEL round 1: RUSTGATE's DEEP LAB, live (LQ12 "The Deep Lab", COLOSSEUM_PLUS.md 28). A + room may carry
--   deep = {
--     magnet   = { x0, z0, cell, y?, rows = { "## .. n> __ ..." } },     -- THE MAGNET PLATES (DeepRules.parseGrid)
--     curtains = { period, list = { { id, x0, z0, x1, z1, offset, window } }, bays = { { x0, z0, x1, z1 } },
--                  off = <cond>, emitter = { x, y, z } },                -- THE LASER CURTAINS
--     shutters = { { id, x0, z0, x1, z1, open = <cond>, h? } },          -- steel shutters / the vault door (blocks while shut)
--     vault    = { x, z, dial, pans = { { x, z } x4 }, rack = { x, z } },  -- THE BALANCE VAULT (+ vars lq12.pan1..4, .carry)
--   }
-- Ticked from LightField.tick (LIGHT line; one "-- registeel1" line); the scripts call through LightScript.api (p.deep*).
-- Colliders: hm/HmObstacles' dynamic boxes (setDyn "deep_<id>") as plus/lava/LavaField does; Wes is never left inside one
-- (a lit curtain round him = the alarm: back to the last bay). The magnet's GAP cells are static blocks (plus/deeplab/
-- DeepLink adds them at load); a repel ride carries Wes over them (his position is set along the ride, the input held).
-- Nothing here writes a Light tier or Glow; the Light read is LightRules.tier through LavaField.lead / bestLight.

local Rules = require("src.colosseum.plus.deeplab.DeepRules")

local M = {}
M.NS = "lq12"
M.stats = { ticks = 0, rooms = 0, slides = 0, falls = 0, zaps = 0, blocks = 0, placed = 0, flips = 0, vaultMoves = 0 }
M.state = nil
M.HURT_FALL = 0.06
M.HURT_ZAP = 0.06
M.SLIDE_SPEED = 230 -- u/s on a repel ride
M.SOUND_ZAP = 0x41
M.SOUND_PLATE = 0x44

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ deep lab: " .. msg) end)
end
local function LF() return require("src.colosseum.plus.lava.LavaField") end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local d = pr and pr.deep
  return type(d) == "table" and d or nil
end
local function collOf(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.coll and st.coll.setDyn then return st.coll end
  if f and f.coll and f.coll.setDyn then return f.coll end
  return nil
end
local function getVar(store, name) local ok, v = pcall(store.var, store, name); return ok and v or nil end
local function setBlock(s, f, id, rect)
  local c = collOf(f)
  local had = s.dyn[id] and true or false
  if c then c:setDyn("deep_" .. id, rect and { rect[1], rect[2], rect[3], rect[4] } or nil) end
  s.dyn[id] = rect and true or nil
  if (rect ~= nil) ~= had then M.stats.blocks = M.stats.blocks + 1 end
end
local function inRect(x, z, r, pad)
  pad = pad or 0
  return x >= math.min(r[1], r[3]) - pad and x <= math.max(r[1], r[3]) + pad and z >= math.min(r[2], r[4]) - pad and z <= math.max(r[2], r[4]) + pad
end
local function rectOf(c) return { c.x0 or c[1], c.z0 or c[2], c.x1 or c[3], c.z1 or c[4] } end
M.rectOf = rectOf

local function say(session, f, key, vars)
  if not (f and f.events) or f.events.box or f.events.choiceBox then return end
  vars = vars or {}
  if vars.player == nil then local okE, E = pcall(require, "src.colosseum.field.FieldEvents"); vars.player = okE and E.PLAYER_NAME or "WES" end
  local okT, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, M.NS, key, "en") end)
  local lines = (okT and s) and (type(s) == "table" and s or { s }) or { key }
  local okP, pages = pcall(function() return require("src.colosseum.plus.PlusScript").pages(lines, vars) end)
  if okP then f.events.box = { pages = pages, page = 1, shown = 0, plus = true } end
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

-- ---- the magnet grid ---------------------------------------------------------------------------------------------------
function M.grid(d)
  local mg = d and d.magnet
  if not mg then return nil end
  if not mg._g then mg._g = Rules.parseGrid(mg.rows) end
  return mg._g, mg
end
-- the GAP cells as rects (merged along each row) - DeepLink adds them to the room's blocks; the look draws them
function M.gapRects(mg, kind)
  kind = kind or "gap"
  local g = Rules.parseGrid(mg.rows)
  local out = {}
  for r = 1, g.h do
    local c = 1
    while c <= g.w do
      local cell = Rules.cell(g, r, c)
      if cell and cell.kind == kind then
        local c1 = c
        while Rules.cell(g, r, c1 + 1) and Rules.cell(g, r, c1 + 1).kind == kind do c1 = c1 + 1 end
        out[#out + 1] = { mg.x0 + (c - 1) * mg.cell, mg.z0 + (r - 1) * mg.cell, mg.x0 + c1 * mg.cell, mg.z0 + r * mg.cell, deepGap = kind == "gap", deepRock = kind == "rock" }
        c = c1 + 1
      else c = c + 1 end
    end
  end
  return out
end
function M.charge(store) local v = store and getVar(store, M.NS .. ".charge"); return (v == "s") and "s" or "n" end

local function partyOf(f) return LF().partyOf(f) end
local function burn(f, frac) return LF().burnParty(f, frac) end
function M.place(f, x, z, face) M.stats.placed = M.stats.placed + 1; return LF().place(f, x, z, face) end

function M.enter(session, f, d)
  local s = { f = f, def = d, t = 0, dyn = {}, lift = {}, flash = 0 }
  local g, mg = M.grid(d)
  if g and g.start then local x, z = Rules.cellCenter(mg, g.start[1], g.start[2]); s.lastPost = { x, z } end
  M.state = s
  M.stats.rooms = M.stats.rooms + 1
  log("enter %s (magnet %s, curtains %d, shutters %d, vault %s)", tostring(f.rec and f.rec.name), tostring(g ~= nil),
    #((d.curtains or {}).list or {}), #(d.shutters or {}), tostring(d.vault ~= nil))
  return s
end

local function busy(session, f)
  return f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) or (session.runner and session.runner:busy())
end

-- the repel ride: start it from the plate at (r, c)
local function startSlide(session, f, s, g, mg, r, c, ch)
  local res = Rules.slide(g, r, c, ch)
  local pts = {}
  for _, q in ipairs(res.path) do
    local x, z = Rules.cellCenter(mg, q[1], q[2])
    local cell = Rules.cell(g, q[1], q[2])
    pts[#pts + 1] = { x, z, gap = cell and cell.kind == "gap" }
  end
  -- the ride starts where Wes is (not the plate's centre)
  pts[1] = { f.player.x, f.player.z }
  s.slide = { pts = pts, i = 1, k = 0, fall = res.fall, y0 = f.player.y or 0, drop = 0 }
  M.stats.slides = M.stats.slides + 1
  sound(f, M.SOUND_PLATE)
  log("repel ride from %d,%d (%s): %d cells, %s", r, c, ch, #res.path, res.fall and "FALL" or ("lands " .. res.r .. "," .. res.c))
end
local function tickSlide(session, f, s, dt)
  local sl = s.slide
  local p = f.player
  if sl.dropping then
    sl.drop = sl.drop + dt
    p.y = sl.y0 - 120 * sl.drop * sl.drop
    if sl.drop >= 0.55 then
      local total = burn(f, M.HURT_FALL)
      local back = s.lastPost or { p.x, p.z + 40 }
      M.place(f, back[1], back[2], 180)
      s.slide = nil
      s.flash = 0.7
      M.stats.falls = M.stats.falls + 1
      sound(f, M.SOUND_ZAP)
      say(session, f, s.fellSeen and "mag_fell_again" or "mag_fell", { n = total })
      s.fellSeen = true
      log("fell into the stope: back to the last post %.0f %.0f (-%d HP)", back[1], back[2], total)
    end
    return
  end
  local move = M.SLIDE_SPEED * dt
  while move > 0 and sl.i < #sl.pts do
    local a, b = sl.pts[sl.i], sl.pts[sl.i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local L = math.sqrt(dx * dx + dz * dz)
    if L < 0.01 then sl.i = sl.i + 1; sl.k = 0
    else
      local left = L * (1 - sl.k)
      if move >= left then move = move - left; sl.i = sl.i + 1; sl.k = 0
      else sl.k = sl.k + move / L; move = 0 end
      p.facing = math.deg(math.atan2(dx, dz))
    end
  end
  local a, b = sl.pts[sl.i], sl.pts[math.min(#sl.pts, sl.i + 1)]
  p.x = a[1] + (b[1] - a[1]) * sl.k
  p.z = a[2] + (b[2] - a[2]) * sl.k
  -- a hop over the stope (a magnet throw lifts him clear)
  local hop = ((b.gap or a.gap) and 1 or 0.25) * math.sin(math.pi * sl.k)
  p.y = sl.y0 + 6 * hop
  p.vx, p.vz = 0, 0
  if sl.i >= #sl.pts then
    if sl.fall then sl.dropping = true; sl.drop = 0; sl.y0 = p.y; log("the ride ran off into the stope") return end
    local e = sl.pts[#sl.pts]
    M.place(f, e[1], e[2])
    s.slide = nil
  end
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f and f.player) then return end
  local d = M.def(f)
  if not d then M.state = nil; return end
  local s = M.state
  local coll = collOf(f)
  if not s or s.f ~= f or s.def ~= d or s.coll ~= coll then s = M.enter(session, f, d); s.coll = coll end
  dt = math.min(dt or 0, 0.1)
  s.t = s.t + dt
  M.stats.ticks = M.stats.ticks + 1
  local store = session.store
  local p = f.player
  local isBusy = busy(session, f)
  -- the magnet plates
  local g, mg = M.grid(d)
  if g then
    if s.slide then tickSlide(session, f, s, dt)
    else
      local r, c = Rules.cellAt(mg, p.x, p.z)
      local cell = Rules.cell(g, r, c)
      local ch = M.charge(store)
      if cell and cell.kind == "post" then local x, z = Rules.cellCenter(mg, r, c); s.lastPost = { x, z } end
      if cell and cell.kind == "start" and not s.lastPost then local x, z = Rules.cellCenter(mg, r, c); s.lastPost = { x, z } end
      local key = (r or 0) * 1000 + (c or 0)
      if key ~= s.cellKey then
        s.cellKey = key
        if cell and cell.kind == "plate" and cell.pol == ch and not isBusy then startSlide(session, f, s, g, mg, r, c, ch) end
      end
    end
  end
  -- the laser curtains
  local cu = d.curtains
  if cu and store then
    local off = cu.off ~= nil and Rules.test(cu.off, store)
    local ld = LF().lead(f)
    s.mult, s.leadTier = Rules.windowMult(ld.tier), ld.tier
    s.cstate = s.cstate or {}
    for _, bay in ipairs(cu.bays or {}) do if inRect(p.x, p.z, rectOf(bay)) then s.lastBay = { ((bay.x0 or bay[1]) + (bay.x1 or bay[3])) / 2, ((bay.z0 or bay[2]) + (bay.z1 or bay[4])) / 2, bay } end end
    for _, k in ipairs(cu.list or {}) do
      local st = off and "off" or Rules.curtainState(k, s.t, cu.period, s.mult)
      s.cstate[k.id] = st
      local r = rectOf(k)
      local on = inRect(p.x, p.z, r, 3)
      if st == "lit" then
        if on and not isBusy and not s.slide then
          local total = burn(f, M.HURT_ZAP)
          local back = s.lastBay or cu.start or { p.x, p.z + 50 }
          M.place(f, back[1], back[2], 0)
          s.flash = 0.7
          M.stats.zaps = M.stats.zaps + 1
          sound(f, M.SOUND_ZAP)
          say(session, f, s.zapSeen and "laser_zap_again" or "laser_zap", { n = total })
          s.zapSeen = true
          log("curtain %s lit round Wes: the alarm, back to %.0f %.0f (-%d HP, window x%.2f)", tostring(k.id), back[1], back[2], total, s.mult)
          on = false
        end
        if not on and not s.dyn[k.id] then setBlock(s, f, k.id, r) end
      elseif s.dyn[k.id] then
        setBlock(s, f, k.id, nil)
      end
    end
  end
  -- the shutters / the vault door
  for _, sh in ipairs(d.shutters or {}) do
    local open = store and Rules.test(sh.open, store) or false
    local lift = s.lift[sh.id] or (open and 1 or 0)
    lift = open and math.min(1, lift + dt / 1.2) or math.max(0, lift - dt / 0.8)
    s.lift[sh.id] = lift
    local r = rectOf(sh)
    if not open then
      if inRect(p.x, p.z, r) and not isBusy then M.place(f, p.x, math.max(r[2], r[4]) + 16) end
      if not s.dyn[sh.id] then setBlock(s, f, sh.id, r) end
    elseif s.dyn[sh.id] then setBlock(s, f, sh.id, nil) end
  end
  -- the beam's tilt (eased for the look)
  if d.vault and store then
    local pans = M.pans(store)
    local want = Rules.tilt(pans)
    s.tilt = (s.tilt or want) + (want - (s.tilt or want)) * math.min(1, dt * 3)
  end
  if s.flash > 0 then s.flash = math.max(0, s.flash - dt) end
end

-- ---- the vault's state (+ vars) -----------------------------------------------------------------------------------------
function M.pans(store)
  local out = {}
  for i = 1, 4 do out[i] = tonumber(store and getVar(store, M.NS .. ".pan" .. i)) or 0 end
  return out
end
function M.carry(store) return tonumber(store and getVar(store, M.NS .. ".carry")) or 0 end
-- the ingots still on the rack
function M.rack(store)
  local used = {}
  for _, m in ipairs(M.pans(store)) do if m > 0 then used[m] = true end end
  local c = M.carry(store)
  if c > 0 then used[c] = true end
  local out = {}
  for _, m in ipairs(Rules.INGOTS) do if not used[m] then out[#out + 1] = m end end
  return out
end

-- ---- the party's STEEL types for the shutters ----------------------------------------------------------------------------
local function typesOf(f, sp)
  local ok, t = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").speciesTypes(f, sp) end)
  return ok and t or nil
end
function M.members(f)
  local out = {}
  for _, m in ipairs(partyOf(f)) do
    out[#out + 1] = { types = typesOf(f, m.species) or {}, hp = m.hp or 0, egg = m.egg, level = m.level, name = tostring(m.nickname or m.name or "POKeMON") }
  end
  return out
end

-- ---- the sealed heart ------------------------------------------------------------------------------------------------------
M.REGISTEEL = 403
local function rosterOf() local ok, PS = pcall(require, "src.colosseum.plus.PlusShadow"); return ok and PS.roster() or nil end
function M.heartOf(list, roster, LR)
  LR = LR or require("src.colosseum.plus.light.LightRules")
  local g
  for _, m in ipairs(list or {}) do if type(m) == "table" and m.species == M.REGISTEEL and not m.egg then g = m end end
  if not g then local pw = Rules.heartPower(list, nil, LR, roster); return { state = "away", power = pw } end
  if g.plusUnsealed or not LR.isShadow(g) then return { state = "unsealed", m = g } end
  local pw = Rules.heartPower(list, g, LR, roster)
  return { state = "sealed", m = g, power = pw }
end
function M.unseal(f, store)
  local h = M.heartOf(partyOf(f), rosterOf())
  if h.state == "unsealed" then if store then store:setFlag("light.sealed_registeel", true); store.dirty = true end; return true end
  if h.state ~= "sealed" or not h.power.ok then return false end
  h.m.plusUnsealed = true
  if store then store:setFlag("light.sealed_registeel", true); store.dirty = true end
  M.stats.unsealed = (M.stats.unsealed or 0) + 1
  log("REGISTEEL's sealed heart opened (%d RADIANT / %d LIGHT standing): light.sealed_registeel", h.power.have.radiant, h.power.have.light)
  return true
end

-- ---- the script calls (LightScript.api adds them to every + script thread: p.deep*) -------------------------------------
function M.api(p, session)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local function field() return session and session.field and session.field:field() end
  local store = session and session.store
  -- the charge: read / swap at a post
  put("deepCharge", function(flip)
    local ch = M.charge(store)
    if flip and store then ch = Rules.flip(ch); store:setVar(M.NS .. ".charge", ch); store.dirty = true; M.stats.flips = M.stats.flips + 1 end
    return ch
  end)
  -- a shutter's reader: rule "any" | "lead" | "lead_hub" -> ok, why, loan, the lead's name
  put("deepShutter", function(rule)
    local f = field()
    local mem = M.members(f)
    local ok, why, loan = Rules.shutter(rule, mem, store and store:flag(M.NS .. ".hub"))
    local lead
    for _, m in ipairs(mem) do if not m.egg and (m.hp or 0) > 0 then lead = m.name; break end end
    local steel
    for _, m in ipairs(mem) do local t = m.types or {}; if not m.egg and (m.hp or 0) > 0 and (t[1] == Rules.STEEL or t[2] == Rules.STEEL) then steel = m.name; break end end
    return ok, why, loan, lead or "POKeMON", steel or "POKeMON"
  end)
  put("deepLight", function() local t, m, n = LF().bestLight(field()); return t, m and tostring(m.nickname or m.name or "POKeMON") or nil, n end)
  put("deepLead", function() local ld = LF().lead(field()); return { tier = ld.tier, name = ld.name, mult = Rules.windowMult(ld.tier) } end)
  put("deepBurn", function(frac) return burn(field(), frac or 0.06) end)
  put("deepPlace", function(x, z, face) return M.place(field(), tonumber(x) or 0, tonumber(z) or 0, face) end)
  -- the vault: what Wes carries, the pans, the rack; take / put
  put("deepVault", function()
    local P = M.pans(store)
    local ok, tq, load = Rules.balanced(P, (M.def(field()) or {}).vault and M.def(field()).vault.dial or 12)
    return { pans = P, carry = M.carry(store), rack = M.rack(store), ok = ok, torque = tq, load = load }
  end)
  put("deepTake", function(m) -- from the rack
    if not store or M.carry(store) ~= 0 then return false end
    for _, x in ipairs(M.rack(store)) do if x == m then store:setVar(M.NS .. ".carry", m); store.dirty = true; M.stats.vaultMoves = M.stats.vaultMoves + 1; return true end end
    return false
  end)
  put("deepReturn", function() if store then store:setVar(M.NS .. ".carry", 0); store.dirty = true end; return true end) -- the carried ingot back on the rack
  put("deepPan", function(i) -- put the carried ingot on pan i, or pick up the one there (swap when both)
    if not store then return nil end
    local key = M.NS .. ".pan" .. i
    local here, c = tonumber(getVar(store, key)) or 0, M.carry(store)
    store:setVar(key, c); store:setVar(M.NS .. ".carry", here); store.dirty = true
    M.stats.vaultMoves = M.stats.vaultMoves + 1
    return c, here
  end)
  put("deepHeart", function()
    local h = M.heartOf(partyOf(field()), rosterOf())
    local pw = h.power or {}
    return { state = h.state, needR = pw.need and pw.need.radiant or 0, needL = pw.need and pw.need.light or nil, haveR = pw.have and pw.have.radiant or 0,
      haveL = pw.have and pw.have.light or 0, ok = pw.ok, multi = pw.multi }
  end)
  put("deepUnseal", function() return M.unseal(field(), store) end)
  return p
end

return M
