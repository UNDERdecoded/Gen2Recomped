-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: THE DEEP OCEAN's live rules (LQ05 "The Tide Cave"; COLOSSEUM_PLUS.md, LQ05 as built). A + room
-- may carry
--   ocean = {
--     shape    = { ... }                                                     -- plus/ocean/OceanShape (organic rooms)
--     manifold = { id, a = "<var>", b = "<var>", table = { ["00"] = outlet, ... } }   -- THE JET MANIFOLD's two wheels
--     currents = { { id, x0, z0, x1, z1, dir = { dx, dz }, speed, out = outlet | on = <cond>, gap = { rect }?,
--                    back = { x, z, f }? (an UNDERTOW: sweeps Wes back there), line = <text key>? } }
--     pressure = { { id, x0, z0, x1, z1, line } }  -- BLACKWATER: a wall unless the lead is a WATER type or LIGHT+
--     dark     = { radius = { none, water, light, radiant, irid }?, spots = { { x, z, r } }? }   -- the deep's dark
--     sonar    = { buoys = { { id, x, z, line } }, lines = { <line> = { pts = { { x, z } } } } }
--     siphon   = { rects, dir = { dx, dz }, speed, period, pull, phase, pockets = { { x, z, r } } }
--     (look-only keys: glows, jellies, kelp, falls, bubbles, wheels - plus/ocean/OceanLook)
--     kyogre2:
--     tide     = { period?, amp? }                -- the mere breathes (OceanRules.tide; the lake rises / falls by amp u)
--                (kyogre10: `low = <cond>`, `secs`: a tide worked by hand - sluices - instead of the clock)
--     ballast  = { dry = "<var>", start = "a" }   -- the dome's ballast tanks (the + var holds the dry tank; flags
--                                                 --   lq05.tank_<x> mirror "flooded" for the lifts' `power`)
--     locks    = { { id, x0, z0, x1, z1, open = <cond>, line?, tideBelow? } }  -- walls standing until their condition holds
--                (kyogre3: tideBelow = shut while the tide's level is over it: a causeway the tide floods)
--     captives = { { id, species, x, y, z, f, mh, when, squeeze? } }  -- a captive legendary (the disc's model by reference)
--   }
-- Hooked from hm/HmGround's tick ("-- kyogre1"); the script calls through PlusScript (p.ocean*, "-- kyogre1").
-- Colliders: the room's dynamic boxes (hm/HmObstacles' collision, setDyn "hm_ocean_<id>"; kyogre5: the hm_ prefix = a mechanism, not a prop): a current's GAP is a wall
-- while its jet runs elsewhere, a BLACKWATER wall stands while the lead cannot hold it back. Wes is never left inside one.
-- Nothing here writes a Light tier or Glow; the Light read is LightRules.tier (tier >= 1 / >= 2).

local Rules = require("src.colosseum.plus.ocean.OceanRules")
local Shape = require("src.colosseum.plus.ocean.OceanShape")

local M = {}
M.stats = { ticks = 0, rooms = 0, carried = 0, swept = 0, pings = 0, pulls = 0, blocks = 0, placed = 0 }
M.state = nil
M.session = nil
M.NS = "lq05"
M.WATER = 11

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ ocean: " .. msg) end)
end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local oc = pr and pr.ocean
  return type(oc) == "table" and oc or nil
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
local function tierOf(m)
  local ok, t = pcall(function() return require("src.colosseum.plus.light.LightRules").tier(m) end)
  return ok and tonumber(t) or 0
end
local function typesOf(f, sp)
  local ok, t = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").speciesTypes(f, sp) end)
  return ok and t or nil
end
-- the first STANDING member: its tier, WATER type, name
function M.lead(f)
  for _, m in ipairs(partyOf(f)) do
    if not m.egg and (m.hp or 0) > 0 then
      local t = typesOf(f, m.species)
      local water = t and (t[1] == M.WATER or t[2] == M.WATER) or false
      return { m = m, tier = tierOf(m), water = water, name = tostring(m.nickname or m.name or "POKeMON") }
    end
  end
  return { tier = 0, water = false, name = "POKeMON" }
end

local function store() return M.session and M.session.store end
local function getVar(st, name) local ok, v = pcall(st.var, st, name); return ok and v or nil end
function M.outlet(oc, st)
  local man = oc and oc.manifold
  if not (man and st) then return nil end
  return Rules.outlet(man, getVar(st, man.a) or 0, getVar(st, man.b) or 0)
end
function M.live(cur, oc, st)
  if cur.out then return M.outlet(oc, st) == cur.out end
  if cur.on ~= nil then return st and Rules.test(cur.on, st) or false end
  return true
end

local function setBlock(s, f, id, rect)
  local c = collOf(f)
  local had = s.dyn[id] and true or false
  if c then c:setDyn("hm_ocean_" .. id, rect and { rect[1], rect[2], rect[3], rect[4] } or nil) end
  s.dyn[id] = rect and true or nil
  if (rect ~= nil) ~= had then M.stats.blocks = M.stats.blocks + 1 end
end

local function lines(session, key)
  local ns, k = M.NS, key
  local a, b = tostring(key):match("^([%w_]+)%.([%w_]+)$") -- kyogre3: "ns.key" (another quest's line: the choir's locks)
  if a then ns, k = a, b end
  local ok, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, ns, k, "en") end)
  if ok and s then return type(s) == "table" and s or { s } end
  return { key }
end
local function say(session, f, key, vars)
  if not (f and f.events) or f.events.box or f.events.choiceBox then return end
  local okP, pages = pcall(function() return require("src.colosseum.plus.PlusScript").pages(lines(session, key), vars or {}) end)
  if okP then f.events.box = { pages = pages, page = 1, shown = 0, plus = true } end
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
M.SOUND_SWEPT = 0x47  -- a splash (the disc's sound row by reference)
M.SOUND_PING = 0x3CA  -- the disc's jingle row (UmbralLook's chime), for the sonar's answer

function M.place(f, x, z, face)
  local pl = f and f.player
  if not pl then return false end
  pl.x, pl.z = x, z
  local fy = f.coll and f.coll.floorAt and f.coll:floorAt(x, z, 200, 0)
  if fy then pl.y = fy end
  if face then pl.facing = face end
  pl.vx, pl.vz = 0, 0
  -- kyogre2: the camera CUTS to Wes's new spot (under the sweep's flash) instead of whipping across the trench
  if f.camTarget then
    local okF, Fm = pcall(require, "src.colosseum.field.Field")
    local hgt = (okF and Fm and Fm.FIRST_CAMERA and Fm.FIRST_CAMERA.height) or 10
    f.camTarget[1], f.camTarget[2], f.camTarget[3] = pl.x, (pl.y or 0) + hgt, pl.z
  end
  M.stats.placed = M.stats.placed + 1
  return true
end

function M.enter(session, f, oc)
  local s = { f = f, def = oc, t = 0, dyn = {}, ping = {}, darkR = nil, swept = 0, seen = {} }
  if oc.shape and not oc._grid then pcall(Shape.build, f.rec.plusRoom) end
  local st = session.store
  for name in pairs((oc.sonar and oc.sonar.lines) or {}) do
    if st and getVar(st, M.NS .. ".ping_" .. name) then s.ping[name] = -1000 end
  end
  -- the room's own water depth (ocean.fog = { start, stop, r, g, b }): the deep reads further than the shallows' haze
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  if oc.fog and G and G.state and G.state.f == f and type(G.state.gfx) == "table" then
    local fg = oc.fog
    G.state.gfx.fog = { start = fg[1], stop = fg[2], fg[3], fg[4], fg[5] }
    s.fogSet = true
  end
  -- ocean.amb = { r, g, b }: the room's own ambient under water (the shallows brighter than the trench)
  if oc.amb and G and G.state and G.state.f == f then
    local a = oc.amb
    pcall(function() G.state.light.lights.amb = { a[1], a[2], a[3] } end)
    pcall(function() G.state.gfx.amb = { a[1], a[2], a[3] } end)
  end
  -- kyogre11: a CALM after a storm (ocean.calm = { when, rain?, storm?, grade?, mist? }): while `when` holds the room's look
  -- wears the calm fields (a missing rain / storm = none), else its own stormy ones (kept aside on first use)
  pcall(function()
    local room = f.rec and f.rec.plusRoom
    local lk = room and room.look
    if oc.calm and lk then
      lk._k11storm = lk._k11storm or { rain = lk.rain or false, storm = lk.storm or false, grade = lk.grade or false, mist = lk.mist or false }
      local src = Rules.test(oc.calm.when, st) and oc.calm or lk._k11storm
      lk.rain, lk.storm, lk.grade, lk.mist = src.rain or nil, src.storm or nil, src.grade or nil, src.mist or nil
      s.calm = src == oc.calm
    end
  end)
  M.state = s
  M.stats.rooms = M.stats.rooms + 1
  log("enter %s (%d currents, dark %s, siphon %s)", tostring(f.rec and f.rec.name), #(oc.currents or {}), tostring(oc.dark ~= nil), tostring(oc.siphon ~= nil))
  return s
end

-- ---- kyogre2: the scene camera (as LavaField's: the room's framing steps aside while lq05.scene = 1, a shake var), and
-- the camera kept out of the rock (an orbit round Wes marched against the room's shape) -------------------------------
function M.solid(room, x, y, z)
  local oc = room and room.ocean
  local g = oc and oc._grid
  if not g then return false end
  local h = Shape.tierAt(g, x, z)
  if h == nil and oc.shape and oc.shape.openEdge then -- kyogre9: an open edge (no rock wall drawn): only the sea below
    local x1, z1 = g.x0 + g.nx * g.c, g.z0 + g.nz * g.c
    if x <= g.x0 + g.c * 1.5 or x >= x1 - g.c * 1.5 or z <= g.z0 + g.c * 1.5 or z >= z1 - g.c * 1.5 then
      if y < 1 then return true, "rock" end
      return false
    end
  end
  if h == nil then
    local face = (oc.shape and oc.shape.face) or {}
    local fh = face.h or 160
    -- the rock rises fh over the floor - but on the camera's SOUTH side it is only the low lip (face.low): the rock
    -- south of the walk's southern edge (cached per grid)
    if not g._southZ then
      local zs = -math.huge
      for i = 1, g.nx do for j = 1, g.nz do if g.H[i][j] ~= nil then local zc = g.z0 + (j - 0.5) * g.c; if zc > zs then zs = zc end end end end
      g._southZ = zs
    end
    -- (OceanShape draws rock that lies SOUTH of the walk - between the north camera and Wes - as a LOW lip: a rock cell
    -- with walkable floor just north of it is that lip, not a tall face)
    if face.low and (z > g._southZ - 60 or Shape.tierAt(g, x, z - g.c) ~= nil or Shape.tierAt(g, x, z - 2 * g.c) ~= nil) then fh = face.low end
    if y < fh + 20 then return true, "rock" end
    return false
  end
  if y < h - 1 then return true, "tier" end
  return false
end
function M.safeDist(room, tx, ty, tz, yaw, pitch, dist)
  local cp = math.cos(pitch)
  local dx, dy, dz = math.sin(yaw) * cp, math.sin(pitch), math.cos(yaw) * cp
  local steps = math.max(12, math.floor(dist / 6))
  if room and type(room.ocean) == "table" and room.ocean.eyeOnly and not M.solid(room, tx + dx * dist, ty + dy * dist, tz + dz * dist) then return dist end -- cpmap6 (polish/RoomLook6: Skyfall's climb, whose rims are drawn low)
  for k = 0, steps do
    local t = 30 + (dist - 30) * k / steps
    local solid = M.solid(room, tx + dx * t, ty + dy * t, tz + dz * t)
    if solid then return math.max(24, t - 10) end
  end
  return dist
end
local function sceneCam(session, f, s)
  local st = session.store
  local pr = f.rec and f.rec.plusRoom
  local lk = pr and pr.look
  local inScene = st and tonumber(getVar(st, M.NS .. ".scene")) == 1
  if lk then
    if inScene and lk.cam then s.camStash = lk.cam; lk.cam = nil
    elseif not inScene and s.camStash then lk.cam = s.camStash; s.camStash = nil end
  end
  local sk = st and tonumber(getVar(st, M.NS .. ".shake")) or 0
  if sk > 0 then
    s.shakeBase = s.shakeBase or { f.camYaw, f.camPitch }
    f.camYaw = s.shakeBase[1] + math.sin(s.t * 61) * 0.006 * sk
    f.camPitch = s.shakeBase[2] + math.sin(s.t * 47 + 1) * 0.004 * sk
  elseif s.shakeBase then
    s.shakeBase = nil
  end
end
-- kyogre2 (user bug 2026-12-19: "camera glitches" in the ping zones): the rock test feeds the FIELD's own distance -
-- PolishCamGuard.field (Field's follow camera, its "-- polish12" line) is wrapped once, so the eye distance still goes
-- through Field's easing (fast in, slow out). (A first try wrapped f:camera and wrote camDistEff on every draw: the
-- update eased it one way and the draw snapped it back - per-frame jitter wherever the trench's rock grazed the eye ray.)
function M.installGuard()
  local ok, Guard = pcall(require, "src.colosseum.plus.polish.PolishCamGuard")
  if not ok or Guard._kyogre2 then return false end
  Guard._kyogre2 = true
  local o = Guard.field
  Guard.field = function(f, c, want)
    local w = o(f, c, want)
    if type(w) ~= "number" then w = want end
    local room = f and f.rec and f.rec.plusRoom
    if M.state and M.state.f == f and room and room.ocean and room.ocean._grid and c and type(w) == "number" then
      local C4 = require("src.colosseum.plus.ocean.OceanCam4") -- cpmap4: rock close behind Wes: the eye goes up, not in to his waist
      local inScene = f.events and f.events.phase
      local okS, safe
      if C4.ON and not inScene then okS, safe = pcall(C4.guard, f, room, c, w, M.safeDist)
      else okS, safe = pcall(M.safeDist, room, c[1], c[2], c[3], f.camYaw or 0, f.camPitch or 0.6, w) end
      if okS and safe < w - 0.5 then M.stats.camClips = (M.stats.camClips or 0) + 1; w = safe end
    end
    return w
  end
  return true
end

local function busy(session, f)
  return f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) or (session.runner and session.runner:busy())
end
local function walkable(oc, x, z)
  local g = oc._grid
  if not g then return true end
  return Shape.walkable(g, x, z)
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f and f.player) then return end
  M.session = session
  local oc = M.def(f)
  if not oc then if M.state then local WL = package.loaded["src.colosseum.plus.ocean.WhirlLook1"]; if WL then WL.hush() end end; M.state = nil; return end -- ocean1: the roar stops with the room
  local s = M.state
  local coll = collOf(f)
  if not s or s.f ~= f or s.def ~= oc or s.coll ~= coll then s = M.enter(session, f, oc); s.coll = coll end
  dt = math.min(dt or 0, 0.1)
  s.t = s.t + dt
  M.stats.ticks = M.stats.ticks + 1
  pcall(sceneCam, session, f, s) -- kyogre2
  if not M.guardIn then M.guardIn = pcall(M.installGuard) end
  -- kyogre2: the tide (the mere breathes); the game clock's seconds so it runs on across visits
  if oc.tide and oc.tide.low ~= nil then
    -- kyogre10 (TIDEWRACK ATOLL): a tide WORKED BY HAND - `low` (a + condition: the sluices set) drains toward -1, else it
    -- floods back toward +1, over `secs` seconds (the lake falls / rises; tideBelow locks follow)
    local want = Rules.test(oc.tide.low, session.store) and -1 or 1
    local lv = s.tideLevel
    if lv == nil then lv = want end
    local step = dt * 2 / (oc.tide.secs or 6)
    if lv < want then lv = math.min(want, lv + step) elseif lv > want then lv = math.max(want, lv - step) end
    s.tideLevel = lv
    s.tidePhase = (lv >= 0.72 and "high") or (lv <= -0.72 and "low") or (want < 0 and "falling" or "rising")
  elseif oc.tide then
    local clock = (love and love.timer and love.timer.getTime()) or s.t
    s.tideLevel, s.tidePhase = Rules.tide(clock, oc.tide.period)
  end
  local st = session.store
  local p = f.player
  local isBusy = busy(session, f)
  local ld = M.lead(f)
  s.leadTier, s.leadWater, s.leadName = ld.tier, ld.water, ld.name
  -- the currents (jets and undertows)
  s.outlet = M.outlet(oc, st)
  s.carrying = nil
  for _, cur in ipairs(oc.currents or {}) do
    local live = M.live(cur, oc, st)
    s.liveSet = s.liveSet or {}
    s.liveSet[cur.id] = live or nil
    if cur.gap then
      local inBand = Rules.inRect(p.x, p.z, Rules.rect(cur))
      if live or inBand then if s.dyn[cur.id] then setBlock(s, f, cur.id, nil) end
      elseif not s.dyn[cur.id] then setBlock(s, f, cur.id, Rules.rect(cur.gap)) end
    end
    if live and not isBusy then
      local nx, nz = Rules.carry(cur, p.x, p.z, dt)
      if nx then
        if cur.back then
          if s.t - (s.lastSwept or -10) > 0.8 then
            M.place(f, cur.back[1], cur.back[2], cur.back[3])
            s.lastSwept = s.t
            s.flash = 0.5
            M.stats.swept = M.stats.swept + 1
            sound(f, M.SOUND_SWEPT)
            local key = cur.line or "undertow"
            say(session, f, s.seen[key] and (key .. "_again") or key)
            s.seen[key] = true
            log("undertow %s: swept back to %.0f %.0f", tostring(cur.id), cur.back[1], cur.back[2])
          end
        else
          p.x, p.z = nx, nz
          local fy = f.coll and f.coll.floorAt and f.coll:floorAt(nx, nz, (p.y or 0) + 40, 0)
          if fy then p.y = fy end
          local d = cur.dir
          p.facing = math.deg(math.atan2(d[1], d[2]))
          s.carrying = cur.id
          s.carried = (s.carried or 0) + dt
          if not s.wasCarried then M.stats.carried = M.stats.carried + 1; sound(f, M.SOUND_SWEPT); log("carried by %s", tostring(cur.id)) end
        end
      end
    end
  end
  s.wasCarried = s.carrying ~= nil
  -- kyogre9: whirlpools (ocean/OceanWhirl: drawn in, spun, thrown out at the core)
  if oc.whirls then pcall(require("src.colosseum.plus.ocean.OceanWhirl").tick, session, f, s, oc, dt, isBusy, say, sound, M.place) end
  if oc.whirls then pcall(require("src.colosseum.plus.ocean.WhirlLook1").sound, f, oc, s.t) end -- ocean1: the roar
  -- BLACKWATER: only a WATER type or a LIGHT POKeMON in the lead holds it back
  local okP = Rules.pressureOk(ld.tier, ld.water)
  s.pressureOk = okP
  for _, pw in ipairs(oc.pressure or {}) do
    local r = Rules.rect(pw)
    local on = Rules.inRect(p.x, p.z, r)
    if okP or on then if s.dyn[pw.id] then setBlock(s, f, pw.id, nil) end
    elseif not s.dyn[pw.id] then setBlock(s, f, pw.id, r) end
    if not okP and not isBusy and Rules.inRect(p.x, p.z, r, 8) and not on then
      if not s.pressSaid or s.t - s.pressSaid > 6 then s.pressSaid = s.t; say(session, f, pw.line or "blackwater") end
    end
  end
  if oc.captives and st then pcall(M.captiveTick, f, s, oc.captives, st) end -- kyogre2: KYOGRE in the pressure cage
  if not s.chests then s.chests = true; pcall(M.placeChests, f, st) end -- kyogre2: the item boxes drawn (the user's "can't open the item boxes")
  -- kyogre2: LOCKS - walls that stand until their condition holds (the airlock's inner door, the ballast deck's hatch);
  -- never closed on Wes (a lock he stands in stays open until he leaves it)
  for _, lk in ipairs(oc.locks or {}) do
    local r = Rules.rect(lk)
    local open = st and Rules.test(lk.open, st) or false
    if lk.tideBelow and (s.tideLevel or 0) > lk.tideBelow then open = false end -- kyogre3: a causeway the tide floods
    local on = Rules.inRect(p.x, p.z, r)
    if open or on then if s.dyn[lk.id] then setBlock(s, f, lk.id, nil) end
    elseif not s.dyn[lk.id] then setBlock(s, f, lk.id, r) end
    if not open and not isBusy and Rules.inRect(p.x, p.z, r, 8) and not on and lk.line then
      if not s.lockSaid or s.t - s.lockSaid > 6 then s.lockSaid = s.t; say(session, f, lk.line) end
    end
  end
  -- the dark
  if oc.dark then
    local want = Rules.darkRadius(ld.tier, ld.water, oc.dark.radius)
    s.darkR = s.darkR and (s.darkR + (want - s.darkR) * math.min(1, dt * 3)) or want
  end
  -- the siphon
  local sp = oc.siphon
  if sp then
    local phase, left = Rules.siphon(sp, s.t)
    s.siphonPhase, s.siphonLeft = phase, left
    local pk = Rules.pocketAt(sp, p.x, p.z)
    if pk then s.lastPocket = pk end
    s.inPocket = pk ~= nil
    s.inSiphon = Rules.inSiphon(sp, p.x, p.z)
    if phase == "pull" and s.inSiphon and not s.inPocket and not isBusy then
      -- back toward the last air pocket Wes reached (or the mouth): never past it
      local home = s.lastPocket or sp.start or { p.x + (sp.dir or { 0, 1 })[1] * 40, p.z + (sp.dir or { 0, 1 })[2] * 40 }
      local dx, dz = home[1] - p.x, home[2] - p.z
      local l = math.sqrt(dx * dx + dz * dz)
      local step = math.min(l, (sp.speed or 90) * dt)
      local nx, nz = p.x, p.z
      if l > 4 then nx, nz = p.x + dx / l * step, p.z + dz / l * step end
      if l > 4 and not walkable(oc, nx, nz) then
        -- against the rock: slide along it (x alone, then z alone)
        if walkable(oc, nx, p.z) then nz = p.z elseif walkable(oc, p.x, nz) then nx = p.x else nx, nz = p.x, p.z end
      end
      if l > 4 and (nx ~= p.x or nz ~= p.z) then
        p.x, p.z = nx, nz
        local fy = f.coll and f.coll.floorAt and f.coll:floorAt(nx, nz, (p.y or 0) + 40, 0)
        if fy then p.y = fy end
      end
      s.pulled = (s.pulled or 0) + dt
      if not s.wasPulled then
        M.stats.pulls = M.stats.pulls + 1
        if not s.seen.siphon then s.seen.siphon = true; say(session, f, "siphon_pull") end
      end
      s.wasPulled = true
    else
      s.wasPulled = false
    end
  end
  if (s.flash or 0) > 0 then s.flash = math.max(0, s.flash - dt) end
end

-- ---- kyogre2: THE CAPTIVE (ocean.captives = { { id, species, x, y, z, f, mh, when, squeeze = <cond>? } }): the disc's
-- battle model of the species by reference, scaled to mh, breathing - and SQUEEZED in short beats while `squeeze` holds
-- (the pressure cage before the takeover) ---------------------------------------------------------------------------------
local function captiveActor(f, c)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, c.species, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, mdl = pcall(A.model, f, rec)
  if not (ok and mdl and mdl.mesh) then return nil end
  local a = A.new(mdl, nil, c.x, c.y or 0, c.z, c.f or 0)
  local info = d and d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = math.max(0.1, math.min(8, (c.mh or 60) / mh))
  a.world = function(self)
    local r = math.rad(self.facing)
    local k = sc * (self.oceanBreath or 1)
    local kx = k * (self.oceanSqueeze or 1)
    local cc, sn = math.cos(r), math.sin(r)
    return { cc * kx, 0, sn * kx, self.x, 0, k, 0, self.y, -sn * kx, 0, cc * kx, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.oceanCaptive = 0, c.id
  return a
end
function M.captiveTick(f, s, list, st)
  s.cap = s.cap or {}
  for _, c in ipairs(list) do
    local want = c.when == nil or (st and Rules.test(c.when, st))
    local a = s.cap[c.id]
    if want and not a and not s.capFailed then
      local ok, made = pcall(captiveActor, f, c)
      if ok and made and f.npcs then f.npcs[#f.npcs + 1] = made; s.cap[c.id] = made; M.stats.captives = (M.stats.captives or 0) + 1; log("captive %s in place", tostring(c.id))
      else s.capFailed = true; log("captive %s: no model (%s)", tostring(c.id), tostring(made)) end
    elseif a and not want then
      local keep = {}
      for _, x in ipairs(f.npcs or {}) do if x ~= a then keep[#keep + 1] = x end end
      f.npcs = keep
      s.cap[c.id] = nil
    end
    a = s.cap[c.id]
    if a then
      a.oceanBreath = 1 + 0.02 * math.sin(s.t * 0.8)
      local sq = c.squeeze and st and Rules.test(c.squeeze, st)
      local beat = sq and math.max(0, math.sin(s.t * 1.7)) ^ 6 or 0
      a.oceanSqueeze = 1 - 0.06 * beat
      a.y = (c.y or 0) + 1.6 * math.sin(s.t * 0.8)
    end
  end
end

-- ---- kyogre2 (user bug 2026-12-19: "when diving in the Kyogre caverns, can't open the item boxes"): a + room's visible
-- finds had NO model off the roads (RoadFinds places the disc's item box on road segments only) - the box the player saw
-- and pressed A on was scenery, the find itself invisible beside it. Here: the disc's own ITEM BOX (RoadFinds.chestModel,
-- by reference) stood at every visible find of an ocean room, shut or (taken) held open, registered with RoadFinds so A
-- plays its opening clip, with the same small collider as on the roads (Wes stays inside the 16 u reach).
function M.placeChests(f, st)
  local pr = f and f.rec and f.rec.plusRoom
  if not (pr and pr.finds) then return 0 end
  local RF = require("src.colosseum.plus.road.RoadFinds")
  local m, row = RF.chestModel(f)
  if not m then return 0 end
  local A = require("src.colosseum.field.FieldActor")
  local BO = require("src.colosseum.models.BoxOpen11")
  local coll = collOf(f)
  local n = 0
  for _, e in ipairs(pr.finds) do
    if not e.hidden and type(e.x) == "number" then
      local y = (f.coll and f.coll.floorAt and f.coll:floorAt(e.x, e.z, 300, 0)) or 0
      local a = A.new(m, row, e.x, y, e.z, e.f or 0)
      a.row = nil
      a.radius = 0
      a.find = e.id
      local okT, taken = pcall(st.flag, st, RF.flag(e.id))
      pcall(BO.hold, a, okT and taken or false)
      f.npcs[#f.npcs + 1] = a
      RF.actors[e.id] = a
      if coll then coll:setDyn("find_" .. e.id, { x = e.x, z = e.z, r = RF.BOX_R }) end
      n = n + 1
    end
  end
  M.stats.chests = (M.stats.chests or 0) + n
  return n
end

-- ---- kyogre2: KYOGRE's sealed heart (3 RADIANT standing: LightRules.radiantsNeeded; sets light.sealed_kyogre) -----------
M.KYOGRE = 404
local function rosterOf()
  local ok, R = pcall(function() local se = M.session; return se and se.watcher and se.watcher.content and se.watcher.content.shadows end)
  return ok and R or nil
end
function M.heartOf(list, roster, LR, species)
  LR = LR or require("src.colosseum.plus.light.LightRules")
  species = species or M.KYOGRE -- kyogre11: any sealed sea legendary (LUGIA 249: LQ08)
  local k
  for _, m in ipairs(list or {}) do if type(m) == "table" and m.species == species and not m.egg then k = m end end
  local have, light = 0, 0
  for _, m in ipairs(list or {}) do
    if type(m) == "table" and not m.egg and (m.hp or 0) > 0 then
      local t = LR.tier(m)
      if t >= 2 then have = have + 1 end
      if t >= 1 then light = light + 1 end
    end
  end
  local multi = species == M.KYOGRE
  if not k then return { state = "away", need = multi and 3 or 1, have = have, light = light } end
  if k.plusUnsealed or not LR.isShadow(k) then return { state = "unsealed", need = 0, have = have, light = light, m = k } end
  local need = LR.radiantsNeeded(k, roster)
  if not need and multi then need = 3 end
  if not need then
    -- kyogre11: a plain SEALED heart (7.7, R3): the ritual's own rule - ONE RADIANT or THREE LIGHT POKeMON standing
    local ok = have >= 1 or light >= 3
    return { state = "sealed", need = 1, have = ok and 1 or 0, light = light, m = k }
  end
  return { state = "sealed", need = need, have = have, light = light, m = k }
end
M.SEAL_FLAG = { [404] = "light.sealed_kyogre", [249] = "light.sealed_lugia" } -- kyogre11
function M.unseal(f, st, species)
  species = species or M.KYOGRE
  local h = M.heartOf(partyOf(f), rosterOf(), nil, species)
  if h.state == "unsealed" then return true end
  if h.state ~= "sealed" or h.have < h.need then return false end
  h.m.plusUnsealed = true
  local fl = M.SEAL_FLAG[species] or ("light.sealed_" .. tostring(species))
  if st then st:setFlag(fl, true); st.dirty = true end
  M.stats.unsealed = (M.stats.unsealed or 0) + 1
  log("species %d's sealed heart opened (%d RADIANT / %d LIGHT standing, need %d): %s", species, h.have, h.light or 0, h.need, fl)
  return true
end

-- ---- the script calls (PlusScript: p.ocean*) ----------------------------------------------------------------------
function M.api(p, host)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local function session() return M.session end
  local function field() local se = session(); return se and se.field and se.field:field() end
  put("oceanLead", function() local ld = M.lead(field()); return { tier = ld.tier, water = ld.water, name = ld.name } end)
  put("oceanOutlet", function() local f = field(); local se = session(); return M.outlet(M.def(f), se and se.store) end)
  -- turn one wheel of the manifold (which = "a" / "b") -> the new outlet
  put("oceanValve", function(which)
    local f = field(); local se = session(); local oc = M.def(f); local st = se and se.store
    local man = oc and oc.manifold
    if not (man and st) then return nil end
    local var = man[which] or man.a
    local v = getVar(st, var) or 0
    st:setVar(var, (v ~= 0) and 0 or 1)
    st.dirty = true
    return M.outlet(oc, st), (v ~= 0) and 0 or 1
  end)
  put("oceanWheel", function(which)
    local f = field(); local se = session(); local oc = M.def(f); local st = se and se.store
    local man = oc and oc.manifold
    if not (man and st) then return 0 end
    return getVar(st, man[which] or man.a) or 0
  end)
  -- a sonar buoy's ping: its beacon line shows (and stays faint for good)
  put("oceanPing", function(line)
    local se = session(); local st = se and se.store
    if M.state then M.state.ping[line] = M.state.t end
    if st then st:setVar(M.NS .. ".ping_" .. tostring(line), 1); st.dirty = true end
    M.stats.pings = M.stats.pings + 1
    local f = field()
    sound(f, M.SOUND_PING)
    return true
  end)
  put("oceanPlace", function(x, z, face) return M.place(field(), tonumber(x) or 0, tonumber(z) or 0, face) end)
  put("oceanPressureOk", function() local ld = M.lead(field()); return Rules.pressureOk(ld.tier, ld.water), ld.name end)
  -- kyogre2: the tide's phase now ("high" / "falling" / "low" / "rising") and level
  put("oceanTide", function()
    local s = M.state
    if s and s.tidePhase then return s.tidePhase, s.tideLevel end
    local lv, ph = Rules.tide((love and love.timer and love.timer.getTime()) or 0)
    return ph, lv
  end)
  -- kyogre2: the ballast hall's pump station between tanks x and y -> the new dry tank, whether water moved
  put("oceanBallast", function(x, y)
    local se = session(); local st = se and se.store
    if not st then return nil, false end
    local dry = getVar(st, M.NS .. ".dry") or "a"
    local d2, moved = Rules.ballast(dry, x, y)
    st:setVar(M.NS .. ".dry", d2)
    for _, t in ipairs(Rules.TANKS) do st:setFlag(M.NS .. ".tank_" .. t, Rules.flooded(d2, t)) end
    st.dirty = true
    return d2, moved
  end)
  -- kyogre2: another quest's scene (lq05k, sq*) marks the ocean scene var too (the room's framing steps aside; shake)
  put("oceanScene", function(on) local se = session(); local st = se and se.store; if st then st:setVar(M.NS .. ".scene", on and 1 or 0) end end)
  put("oceanShake", function(amt) local se = session(); local st = se and se.store; if st then st:setVar(M.NS .. ".shake", amt or 0) end end)
  put("oceanDry", function() local se = session(); local st = se and se.store; return st and getVar(st, M.NS .. ".dry") or "a" end)
  -- kyogre2: the best Light standing in the party (tier, its name, how many LIGHT+) - the lenses / the takeover
  put("oceanLight", function()
    local best, bm, n = 0, nil, 0
    for _, m in ipairs(partyOf(field())) do
      if not m.egg and (m.hp or 0) > 0 then local t = tierOf(m); if t >= 1 then n = n + 1 end; if t > best then best, bm = t, m end end
    end
    return best, bm and tostring(bm.nickname or bm.name or "POKeMON") or nil, n
  end)
  -- kyogre2: THE SEALED HEART (7.7 / R6): KYOGRE in the party -> { state = "away" | "sealed" | "unsealed", need, have }
  put("oceanHeart", function(species) local h = M.heartOf(partyOf(field()), rosterOf(), nil, species); return { state = h.state, need = h.need, have = h.have, light = h.light } end) -- kyogre11: species (default KYOGRE)
  put("oceanUnseal", function(species) local se = session(); return M.unseal(field(), se and se.store, species) end) -- kyogre11: species
  return p
end

return M
