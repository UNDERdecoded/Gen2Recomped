-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ WEATHER round 2 (user 2026-12-22): EXTREME HEAT with MIRAGES, RAIN and HAILSTORMS in areas of their own,
-- each carried into the battles started there for the whole battle - the SANDSTORM pattern of round 1 (COLOSSEUM_PLUS.md
-- 15.15): areas (plus/weather/WeatherZones2: road-unit ellipses, permanent / by day / scheduled), field look, light set,
-- sound, HUD line, toast, the battle provider (battle/Weather1), the encounter tables, the journal's forecast.
--   * EXTREME HEAT: the MIRAGE pass (plus/weather/WeatherPost2: heat shimmer at the horizon + mirage pools), a bleached
--     light set (pale sky, white-hot horizon, a stronger warm sun, hazier far fog); battles: SUNNY DAY from turn 1 ("The
--     sunlight is strong."), heat tables (Fire types).
--   * RAIN: falling rain round the camera, splashes, ripples on water (plus/weather/Precip2), an overcast light set (RoadSky
--     reads light.storm: the clouds close), wet darker ground with a sheen when NEXT-GEN is on, an ORIGINAL rain loop (the
--     disc has no rain ambience), THUNDER flashes in heavy rain; battles: RAIN from turn 1 ("It is raining." - the disc's
--     own battle-start line for a field rain); Water tables.
--   * HAIL: bouncing hail, a white-out layer, cold light, an ORIGINAL wind + hail loop; battles: HAIL from turn 1 ("Hail
--     continues to fall."); Ice tables.
-- The battles' rule is the sandstorm zones': a PERMANENT field weather (no countdown); a weather move replaces it for its
-- 5 turns as Gen 3 does. Weather is drawn on the open road / sea only (never indoors); WHIRL SHOALS' storm (a + room with
-- its own rain look, KYOGRE r11) gives its battles RAIN until it calms. Installed by PlusBoot's "-- weather2" line.

local Z = require("src.colosseum.plus.weather.WeatherZones2")
local Precip = require("src.colosseum.plus.weather.Precip2")
local Post = require("src.colosseum.plus.weather.WeatherPost2")

local M = {}
M.OFF = false
M.SMOOTH = 0.5               -- share change per second at most
M.THUNDER_EVERY = { 9, 24 }  -- s between strikes in heavy rain (k > 0.8)
M.state = nil
M.cur = nil
M.force = nil                 -- tests / shots: M.force = { zone = <id>, k = 0..1 } (k at Wes regardless of place / clock)
M.stats = { ticks = 0, toasts = 0, battles = { sun = 0, rain = 0, hail = 0 }, wild = 0, posts = 0, draws = 0, lights = 0, flashes = 0, hud = 0 }

local RP_NAME = "src.colosseum.plus.road.RoadPatch"
local function weather() return package.loaded["src.colosseum.plus.weather.Weather"] end

function M.quality()
  local W = weather()
  if W and W.quality then local ok, q = pcall(W.quality); if ok then return q end end
  return "medium"
end

function M.setting(id)
  local v
  pcall(function()
    local GS = package.loaded["src.colosseum.GfxSettings"]
    local e = GS and GS.eff and GS.eff()
    if e then v = e[id] end
  end)
  return v
end

-- the zone by id (tests / force)
function M.zoneById(id)
  for _, r in ipairs(Z.all()) do if r.zone.id == id then return r.zone, r.room end end
  for room, r in pairs(Z.ROOMS) do if r.id == id then return r, room end end
  return nil
end

local function flagFn(s)
  return function(name)
    local ok, v = pcall(s.store.flag, s.store, name)
    return ok and v and true or false
  end
end

-- ---- per frame (RoadPatch.tick wrapped) -------------------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF then M.cur = nil; return end
  M.session = session
  M.stats.ticks = M.stats.ticks + 1
  dt = math.min(dt or 0, 1 / 20)
  local S = M.state or { P = Precip.new(), said = {}, thunderT = 12, flash = 0, k = 0 }
  M.state = S
  local RP = package.loaded[RP_NAME]
  local st = RP and RP.state
  local road = (st and f and st.f == f and st.isSegment and st.frame) and st or nil
  local room = f and f.rec and f.rec.name
  local W = weather()
  local seed, t = W and W.seed and W.seed(session) or 1, W and W.clock and W.clock(session) or 0
  local minute = RP and RP.clockMinutes and RP.clockMinutes() or 720
  local zone, k, rec, lx, lz, e
  if road and f.player then
    local p = f.player
    local riding = road.mode == "ride"
    lx, lz = road.frame:toLocal(riding and road.x or p.x, riding and road.z or p.z)
    zone, k, e, rec = Z.at(room, lx, lz, seed, t, minute)
  elseif room and session.store then
    zone = Z.room(room, flagFn(session))
    k = zone and 1 or 0
  end
  if M.force and M.force.zone then
    local fz = M.zoneById(M.force.zone)
    if fz then zone, k = fz, M.force.k or 1 end
  end
  k = k or 0
  -- smooth (a new place / zone starts at its value)
  if zone ~= S.zone or f ~= S.f then S.k = k
  else local step = M.SMOOTH * dt; S.k = S.k + math.max(-step, math.min(step, k - S.k)) end
  S.zone, S.f, S.road, S.room, S.rec, S.lx, S.lz, S.e = zone, f, road, room, rec, lx, lz, e
  if not zone or S.k <= 0.001 then
    M.cur = zone and { zone = zone, k = 0, kind = zone.kind, road = road, f = f, cool = true } or nil
    Precip.loop("rain", 0); Precip.loop("hail", 0); Precip.loop("wind", 0)
    if S.inside and not (f and f.battle) then S.inside = nil; if zone == nil and S.lastZone then pcall(session.toast, session, M.leaveText(S.lastZone), 3) end end
    S.flash = math.max(0, S.flash - dt * 4)
    return
  end
  local K = zone.kind
  M.cur = { zone = zone, k = S.k, kind = K, road = road, f = f, rec = rec }
  -- the toast: entering a zone (once per zone and visit), leaving
  local busy = (session.runner and session.runner:busy()) or (f.events and (f.events.box or f.events.phase)) or f.battle
  if S.k >= Z.BATTLE_MIN and S.inside ~= zone.id and not busy then
    S.inside, S.lastZone = zone.id, zone
    if not S.said[zone.id .. ":" .. tostring(f)] then
      S.said[zone.id .. ":" .. tostring(f)] = true
      pcall(session.toast, session, M.enterText(zone), 6)
      M.stats.toasts = M.stats.toasts + 1
    end
  elseif S.k < 0.2 and S.inside == zone.id and not busy then
    S.inside = nil
    pcall(session.toast, session, M.leaveText(zone), 3)
  end
  -- the particles (road only: + rooms draw their own weather - WHIRL SHOALS' LegendLook rain)
  local Wst = W and W.state
  local wind = Wst and Wst.wind or { x = 0.6, z = 0.8, strength = 0.5 }
  if road and not f.battle and (K == "rain" or K == "hail") then
    local c = f.camTarget
    local cx, cy, cz = c and c[1] or f.player.x, c and c[2] or f.player.y, c and c[3] or f.player.z
    local okU, eU = pcall(Precip.update, S.P, { kind = K, k = S.k, cx = cx, cy = cy, cz = cz, dt = dt, quality = M.quality(), wind = wind,
      sample = function(x, z) return road.coll:sample(x, z) end,
      water = road.seg and road.seg.waterAt and function(x, z) return road.seg.waterAt(x, z) end or nil })
    if not okU then M.lastError = tostring(eU) end
  else
    pcall(Precip.update, S.P, { kind = nil })
  end
  -- sounds
  local quiet = f.battle or not road
  Precip.loop("rain", (not quiet and K == "rain") and 0.5 * S.k or 0)
  Precip.loop("hail", (not quiet and K == "hail") and 0.45 * S.k or 0)
  Precip.loop("wind", (not quiet and K == "hail") and 0.55 * S.k or 0)
  -- thunder in heavy rain: a flash now, the rumble a moment later
  S.flash = math.max(0, S.flash - dt * 4.5)
  do local G = package.loaded["src.colosseum.plus.weather.PrecipGpu"]; if G then G.tickBolt(dt) end end -- cpfxp1
  if road and not f.battle and K == "rain" and zone.heavy and S.k > 0.8 then
    S.thunderT = S.thunderT - dt
    if S.thunderT <= 0 then
      S.thunderT = M.THUNDER_EVERY[1] + (M.THUNDER_EVERY[2] - M.THUNDER_EVERY[1]) * math.random()
      S.flash, S.flash2 = 1, 0.18
      do local G = Precip.gpu(); if G then S.flash, S.flash2 = 0, nil; local e, yw = M.eyeOf(f); pcall(G.strike, e, yw) end end -- cpfxp1: a bolt far off, no white screen
      S.rumbleT = 0.4 + math.random() * 1.6
      M.stats.flashes = M.stats.flashes + 1
    end
  end
  if S.flash2 then S.flash2 = S.flash2 - dt; if S.flash2 <= 0 then S.flash2 = nil; S.flash = math.max(S.flash, 0.7) end end
  if S.rumbleT then S.rumbleT = S.rumbleT - dt; if S.rumbleT <= 0 then S.rumbleT = nil; pcall(Precip.thunder, 0.8) end end
end

-- ---- texts ---------------------------------------------------------------------------------------------------------------
M.TEXT = {
  heat = { enter = "EXTREME HEAT! The air shimmers over %s - battles here start in strong sunlight.", leave = "You leave the worst of the heat behind." },
  rain = { enter = "RAIN! It is pouring over %s - battles here start in the rain.", leave = "The rain eases off behind you." },
  hail = { enter = "HAILSTORM! Hail hammers down on %s - battles here start in a hailstorm.", leave = "You are out of the hailstorm." },
}
function M.enterText(z) return (M.TEXT[z.kind] or M.TEXT.heat).enter:format(z.title or z.id) end
function M.leaveText(z) return (M.TEXT[z.kind] or M.TEXT.heat).leave end

-- the HUD line: "EXTREME HEAT  THE GLARE FLATS" (+ time left for a scheduled one)
function M.hudText()
  local C = M.cur
  if M.OFF or not C or not C.road then return nil end
  local z = C.zone
  local K = Z.KIND[z.kind]
  if C.cool or C.k < 0.25 then return nil end
  local txt = ("%s  %s"):format(K.label, z.title)
  if z.mode == "schedule" and C.rec and C.rec.active then txt = txt .. ("  %s left"):format(Z.mmss(C.rec.left)) end
  return txt, z.kind
end

M.HUD_COL = { heat = { 0.55, 0.2, 0.04, 0.62 }, rain = { 0.1, 0.2, 0.36, 0.62 }, hail = { 0.22, 0.3, 0.42, 0.62 } }
M.HUD_TXT = { heat = { 1, 0.9, 0.6 }, rain = { 0.82, 0.92, 1 }, hail = { 0.92, 0.97, 1 } }
function M.drawIcon(kind, cx, cy, r, u)
  local g = love.graphics
  g.setLineWidth(math.max(1, 1.6 * u))
  if kind == "heat" then
    g.setColor(1, 0.78, 0.25, 1)
    g.circle("fill", cx, cy, r * 0.5)
    for i = 0, 7 do local a = i * math.pi / 4; g.line(cx + math.cos(a) * r * 0.68, cy + math.sin(a) * r * 0.68, cx + math.cos(a) * r, cy + math.sin(a) * r) end
  elseif kind == "rain" then
    g.setColor(0.85, 0.9, 1, 1)
    for i = -1, 1 do g.line(cx + i * r * 0.55 + r * 0.15, cy - r * 0.8, cx + i * r * 0.55 - r * 0.15, cy + r * 0.8) end
  else
    g.setColor(0.95, 0.98, 1, 1)
    for i = 0, 4 do local a = i * 1.257; g.circle("fill", cx + math.cos(a) * r * 0.55, cy + math.sin(a) * r * 0.55, r * 0.22) end
    g.circle("fill", cx, cy, r * 0.25)
  end
  g.setColor(1, 1, 1, 1)
end

function M.drawHud(st, f)
  local txt, kind = M.hudText()
  if not txt or not f or f.battle or (f.bag and f.bag.ui) then return end -- (not over the bag / P*DA)
  M.stats.hud = M.stats.hud + 1
  local g = love.graphics
  local w = g.getDimensions()
  local L = f.layout and f:layout() or { u = 1 }
  local u = L.u or 1
  local fnt = f:font(15 * u)
  g.setFont(fnt)
  local tw = fnt:getWidth(txt) + 56 * u
  local x, y = w - tw - 12 * u, 12 * u
  do local okP, HP = pcall(require, "src.colosseum.plus.outpost.OutpostHudPos"); if okP and HP.topTag then x, y = HP.topTag(x, y, tw, fnt:getHeight() + 10 * u, u) end end -- roads16: clear of the touch R
  local c = M.HUD_COL[kind]
  g.setColor(c[1], c[2], c[3], c[4])
  g.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * u, 5 * u, 5 * u)
  M.drawIcon(kind, x + 22 * u, y + (fnt:getHeight() + 10 * u) / 2, 8 * u, u)
  local tc = M.HUD_TXT[kind]
  g.setColor(tc[1], tc[2], tc[3], 1)
  g.print(txt, x + 42 * u, y + 5 * u)
  g.setColor(1, 1, 1, 1)
end

-- ---- the light set (RoadPatch.lightAt wrapped, after Weather / DesertStorm / IceRegion) -----------------------------------
local function mix3(a, b, u) return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u } end
function M.tintLight(l, kind, k)
  if not (l and l.lights and k and k > 0) then return l end
  local night = l.phase == "night"
  local L = l.lights
  local sun = L.inf and L.inf[1]
  if kind == "heat" then
    -- bleached: a pale washed sky, a white-hot horizon, a stronger warm sun, the ambient lifted, a hazier far fog
    if not night then
      l.sky = mix3(l.sky, { 0.74, 0.8, 0.86 }, 0.55 * k)
      l.low = mix3(l.low, { 1.0, 0.96, 0.86 }, 0.7 * k)
      L.amb = mix3(L.amb, { math.min(1, L.amb[1] * 1.12 + 0.05), math.min(1, L.amb[2] * 1.1 + 0.04), math.min(1, L.amb[3] * 1.0 + 0.02) }, k)
      if sun then sun[4], sun[5], sun[6] = math.min(1.35, sun[4] * (1 + 0.2 * k)), math.min(1.3, sun[5] * (1 + 0.14 * k)), sun[6] * (1 + 0.02 * k) end
      if l.fog then
        l.fog[1] = l.fog[1] + (l.fog[1] * 0.7 - l.fog[1]) * k
        l.fog[3], l.fog[4], l.fog[5] = l.low[1], l.low[2], l.low[3]
      end
    else
      -- the lava field at night: a warm glow low in the sky
      l.low = mix3(l.low, { 0.42, 0.2, 0.12 }, 0.45 * k)
      L.amb = mix3(L.amb, { L.amb[1] + 0.08, L.amb[2] + 0.03, L.amb[3] }, k)
      if l.fog then l.fog[3], l.fog[4], l.fog[5] = l.low[1], l.low[2], l.low[3] end
    end
  elseif kind == "rain" then
    -- overcast: grey-blue sky, a dimmed sun, the fog pulled in (RoadSky closes its clouds at light.storm)
    local gc = night and { 0.08, 0.09, 0.12 } or { 0.47, 0.51, 0.56 }
    l.sky = mix3(l.sky, gc, 0.85 * k)
    l.low = mix3(l.low, night and { 0.11, 0.12, 0.15 } or { 0.58, 0.61, 0.65 }, 0.85 * k)
    if sun then local d = 1 - 0.55 * k; sun[4], sun[5], sun[6] = sun[4] * d, sun[5] * d, sun[6] * (d + 0.05 * k) end
    L.amb = mix3(L.amb, { L.amb[1] * 0.9, L.amb[2] * 0.93, L.amb[3] * 1.0 }, k)
    if l.fog then
      l.fog[1] = l.fog[1] + (260 - l.fog[1]) * k
      l.fog[2] = l.fog[2] + (2300 - l.fog[2]) * k
      l.fog[3], l.fog[4], l.fog[5] = l.low[1], l.low[2], l.low[3]
    end
    l.storm = math.max(l.storm or 0, 0.85 * k)
  elseif kind == "hail" then
    local wc = night and { 0.26, 0.29, 0.35 } or { 0.8, 0.83, 0.88 }
    l.sky = mix3(l.sky, wc, 0.8 * k)
    l.low = mix3(l.low, wc, 0.9 * k)
    if sun then local d = 1 - 0.5 * k; sun[4], sun[5], sun[6] = sun[4] * d, sun[5] * d, sun[6] * d end
    L.amb = mix3(L.amb, { L.amb[1] + 0.06, L.amb[2] + 0.07, L.amb[3] + 0.1 }, k)
    if l.fog then
      l.fog[1] = l.fog[1] + (110 - l.fog[1]) * k
      l.fog[2] = l.fog[2] + (1300 - l.fog[2]) * k
      l.fog[3], l.fog[4], l.fog[5] = wc[1], wc[2], wc[3]
    end
    l.storm = math.max(l.storm or 0, k)
  end
  l.weather2 = kind
  M.stats.lights = M.stats.lights + 1
  return l
end

-- ---- drawing -----------------------------------------------------------------------------------------------------------
-- cpfxp1: the eye of the field camera and its yaw
function M.eyeOf(field)
  local c = field and field.camTarget
  if not (c and field.camYaw) then return nil end
  local cp, dist = math.cos(field.camPitch or 0), field.camDistEff or field.camDist or 95
  return { c[1] + math.sin(field.camYaw) * cp * dist, c[2] + math.sin(field.camPitch or 0) * dist, c[3] + math.cos(field.camYaw) * cp * dist }, field.camYaw
end
-- the particles (inside the road's 3D pass, Weather.draw3d wrapped) + the screen layers (heat haze band, white-out, flash)
function M.draw3d(st, field, vp, view, vw, vh)
  local C, S = M.cur, M.state
  if M.OFF or not (C and S and C.road == st and C.k > 0.01) then return 0 end
  M.stats.draws = M.stats.draws + 1
  local n = 0
  local eye
  local c = field and field.camTarget
  if c and field.camYaw then
    local cp, dist = math.cos(field.camPitch or 0), field.camDistEff or field.camDist or 95
    eye = { c[1] + math.sin(field.camYaw) * cp * dist, c[2] + math.sin(field.camPitch or 0) * dist, c[3] + math.cos(field.camYaw) * cp * dist }
  end
  if C.kind == "rain" or C.kind == "hail" then
    local W = weather()
    local ok, m = pcall(Precip.draw, S.P, { vp = vp, view = view, flipY = -1, light = st.light, k = C.k, eye = eye,
      wind = W and W.state and W.state.wind })
    if ok then n = n + (m or 0) else M.lastError = tostring(m) end
  end
  local g = love.graphics
  g.push("all")
  g.setShader()
  g.setDepthMode("always", false)
  g.origin()
  g.setBlendMode("alpha")
  if C.kind == "hail" then
    -- the white-out: a pale veil, heavier toward the top of the view (the air full of hail)
    local L = st.light
    local lc = L and L.low or { 0.8, 0.83, 0.88 }
    local Ice = package.loaded["src.colosseum.plus.ice.IceRegion"]
    local blz = Ice and Ice.cur and (Ice.cur.blz or 0) * (Ice.cur.k or 0) or 0 -- (a blizzard draws its own white wall: ours steps back)
    g.setColor(lc[1], lc[2], lc[3], 0.14 * C.k * (1 - math.min(1, blz)))
    g.rectangle("fill", 0, 0, vw, vh)
    n = n + 1
  elseif C.kind == "rain" then
    g.setColor(0.2, 0.24, 0.3, 0.1 * C.k)
    g.rectangle("fill", 0, 0, vw, vh)
    n = n + 1
  end
  do local G = package.loaded["src.colosseum.plus.weather.PrecipGpu"]; if G and G.boltOn() and not Precip.CPU then n = n + (G.drawBolt(vp, vw, vh) or 0) end end -- cpfxp1
  if (S.flash or 0) > 0.01 then
    g.setBlendMode("add")
    g.setColor(0.85, 0.9, 1, 0.55 * S.flash)
    g.rectangle("fill", 0, 0, vw, vh)
    n = n + 1
  end
  g.pop()
  return n
end

-- the screen pass (RoadBiomeFx.drawScreen wrapped): the mirage / the wet sheen
function M.post(st, field, vw, vh)
  local C = M.cur
  if M.OFF or not (C and C.road == st and C.k > 0.01) then return end
  local o
  if C.kind == "heat" then
    if M.quality() == "low" or M.setting("heatShimmer") == false then return end
    local L = st.light
    local night = L and L.phase == "night"
    o = { heat = C.k * (night and 0.6 or 1), pool = night and 0 or C.k, haze = L and L.low or nil, skyLow = L and L.low or nil, skyTop = L and L.sky or nil, t = love.timer.getTime() }
  elseif C.kind == "rain" then
    local ng = M.setting("nextgen") == true
    o = { darken = C.k, wet = ng and C.k or 0 }
  else
    return
  end
  local ok, r = pcall(Post.run, field, vw, vh, o)
  if ok and r then M.stats.posts = M.stats.posts + 1 elseif not ok then M.lastError = tostring(r) end
end

-- ---- the battle seam (battle/Weather1.fieldProvider wrapped: before Ice's blizzard and the sandstorms) ---------------------
function M.battleKind(app)
  local C = M.cur
  if M.OFF or not (C and C.k >= Z.BATTLE_MIN) then return nil end
  local okF, f = pcall(function() return M.session.field:field() end)
  if app and okF and f and app.f ~= f then return nil end
  local kind = Z.battleKind(C.zone)
  if kind then M.stats.battles[kind] = (M.stats.battles[kind] or 0) + 1 end
  return kind
end

-- the zone's encounter table while it stands (RoadZones.biome wrapped)
function M.wildFor(b, phase)
  local C = M.cur
  if M.OFF or not (b and C and C.road and C.k >= Z.BATTLE_MIN) then return nil end
  if b.kind == "water" or b.kind == "shallow" then return nil end
  return Z.wildTable(C.zone, phase)
end

-- ---- the journal (PlusJournal's SKY tab) ---------------------------------------------------------------------------------
function M.forecastLines(session)
  session = session or M.session
  local W = weather()
  local seed, t = W and W.seed and W.seed(session) or 1, W and W.clock and W.clock(session) or 0
  local RP = package.loaded[RP_NAME]
  local minute = RP and RP.clockMinutes and RP.clockMinutes() or 720
  local out = {}
  out[#out + 1] = { head = true, text = "SANDSTORMS (about ten minutes)" }
  local Sched = require("src.colosseum.plus.weather.WeatherSchedule")
  local parts, any = {}, false
  for _, id in ipairs(Sched.ORDER) do
    local A = Sched.AREAS[id]
    if A.storm then
      local s = Sched.at(seed, id, t)
      if s.active then parts[#parts + 1] = ("%s NOW (%s left)"):format(id, Z.mmss(s.left)); any = true
      else parts[#parts + 1] = ("%s in %s"):format(id, s.nextAt and Z.mmss(s.nextAt) or "-") end
    end
  end
  out[#out + 1] = { on = any, text = table.concat(parts, ", ") .. "; SABLE / SALTGLARE DEEP always (DUST GOGGLES)" }
  out[#out + 1] = { head = true, text = "HEAT, RAIN, HAIL - battles start in the weather" }
  for _, r in ipairs(Z.all()) do
    local s, on = Z.forecast(r.room, r.zone, seed, t, minute)
    out[#out + 1] = { on = on, text = s }
  end
  local calm = false
  pcall(function() calm = session.store:flag("lq08.done") and true or false end)
  out[#out + 1] = { on = not calm, text = calm and "WHIRL SHOALS: the storm has broken" or "WHIRL SHOALS: a standing storm, RAIN" }
  local Ice = package.loaded["src.colosseum.plus.ice.IceRegion"]
  if Ice and Ice.blizzard then
    local okB, _, rec = pcall(Ice.blizzard, seed, t)
    if okB then
      if rec and rec.active then out[#out + 1] = { on = true, text = ("NORTHREACH: BLIZZARD now, %s left"):format(Z.mmss(rec.left)) }
      else out[#out + 1] = { text = ("NORTHREACH: snow%s"):format(rec and rec.nextAt and (", a blizzard likely in " .. Z.mmss(rec.nextAt)) or "") } end
    end
  end
  return out
end

M.JOURNAL_SCALE = 0.78
function M.drawJournal(session, f, ui, a, th)
  local lines = M.forecastLines(session)
  local DIM, GOLD, GREEN = { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }, { 0.12, 0.94, 0, a }
  local sc = M.JOURNAL_SCALE
  local y, bottom = 148, 430
  local lh = math.floor(th * sc) + 1
  for _, l in ipairs(lines) do
    local col = l.head and GREEN or (l.on and GOLD or DIM)
    local parts = ui:wrap(1, (l.head and "" or (l.on and "* " or "- ")) .. l.text, math.floor(570 / sc)) or { l.text }
    for i, s in ipairs(parts) do
      if y + lh > bottom then return true end
      ui:text(1, (i > 1 and "   " or "") .. s, 42, y, { color = col, scale = sc })
      y = y + lh
    end
    y = y + (l.head and 1 or 1)
  end
  return true
end

-- ---- install (PlusBoot's "-- weather2" line) -----------------------------------------------------------------------------
function M.install(session)
  M.session = session
  if M._installed then return end
  M._installed = true
  local RP = require(RP_NAME)
  local oTick, oHud, oLight = RP.tick, RP.drawHud, RP.lightAt
  RP.tick = function(sess, f, dt, ...)
    local r = oTick(sess, f, dt, ...)
    local ok, err = pcall(M.tick, sess, f, dt)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  RP.drawHud = function(st, f, ...)
    local r = oHud(st, f, ...)
    pcall(M.drawHud, st, f)
    return r
  end
  RP.lightAt = function(minute, ...)
    local l = oLight(minute, ...)
    local C = M.cur
    if not M.OFF and C and C.road and C.k > 0 and l then pcall(M.tintLight, l, C.kind, C.k) end
    return l
  end
  -- the particles / screen layers after the other weather layers; the road's own sand line gives way to ours
  pcall(function()
    local W = require("src.colosseum.plus.weather.Weather")
    local oD, oT = W.draw3d, W.hudText
    W.draw3d = function(st, field, vp, view, vw, vh, ...)
      local n = oD(st, field, vp, view, vw, vh, ...) or 0
      local ok, m = pcall(M.draw3d, st, field, vp, view, vw, vh)
      if not ok then M.lastError = tostring(m) end
      return n + (ok and m or 0)
    end
    W.hudText = function(...)
      if not M.OFF and M.hudText() then return nil end
      return oT(...)
    end
  end)
  -- the mirage / wet sheen over the finished image
  pcall(function()
    local BF = require("src.colosseum.plus.road.RoadBiomeFx")
    local oS = BF.drawScreen
    BF.drawScreen = function(st, field, vw, vh, ...)
      local r = oS and oS(st, field, vw, vh, ...)
      M.post(st, field, vw, vh)
      do local S3 = package.loaded["src.colosseum.plus.fx.SandSheet3"]; if S3 then local ok, e = pcall(S3.late, field, vw, vh); if not ok then M.lastError = tostring(e); S3.stats.err = tostring(e) end end end -- cpfxp3: the sandstorm, over the finished picture
      do local G = package.loaded["src.colosseum.plus.weather.PrecipGpu"]; if G then local ok, e = pcall(G.late, vw, vh); if not ok then M.lastError = tostring(e) end end end -- cpfxp1: the drops, after the anti-aliasing
      return r
    end
  end)
  -- battles: our zones first (then Ice's blizzard, then the sandstorms)
  pcall(function()
    local W1 = require("src.colosseum.battle.Weather1")
    local oP = W1.fieldProvider
    W1.fieldProvider = function(app, ...)
      local k = M.battleKind(app)
      if k then return k end
      if oP then return oP(app, ...) end
      return nil
    end
  end)
  -- encounters: the zone's tables while it stands
  pcall(function()
    local RZ = require("src.colosseum.plus.road.RoadZones")
    local oB = RZ.biome
    RZ.biome = function(segDef, zone, phase, ...)
      local b = oB(segDef, zone, phase, ...)
      local tbl = M.wildFor(b, phase)
      if tbl then
        local c = M.session and M.session.watcher and M.session.watcher.content
        if not c or (c.encounters and c.encounters[tbl]) then b.table = tbl; M.stats.wild = M.stats.wild + 1 end
      end
      return b
    end
  end)
  -- the battle's sky (plus/weather/BattleSky2)
  pcall(function() require("src.colosseum.plus.weather.BattleSky2").install() end)
end

return M
