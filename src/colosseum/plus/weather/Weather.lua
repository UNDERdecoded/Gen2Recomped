-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ WEATHER, round 1 (user 2026-12-16): wind-blown sand + dust bunnies on the roads and deserts, and
-- intermittent ~10-minute SANDSTORMS in some areas that carry over into the battles started there.
--
--   * the area of the room (plus/weather/WeatherSchedule: road segments; + rooms by `weather.area`), its wind
--     (direction / strength by area and clock) and its storm (the schedule: the + save's seed (var
--     "weather.seed", made once) and play time (doc.time) -> deterministic, saved, fair);
--   * the ambience (plus/weather/Ambience) on the road, drawn from road/RoadPatch.draw3d ("-- weather" line);
--   * a storm: the road's light set turns to dust (sky, sun, fog - road/RoadPatch.lightAt wrapped), the haze,
--     the wind (the disc's wind ambience song row 0x22 wind_atmos_loop_song in place of the road's song while it
--     blows, plus the battle sandstorm's gust sound 1136 now and then - by reference, NOT LISTENED), a toast when
--     it starts / ends, a line on the road HUD (drawHud wrapped: SANDSTORM + time left, the wind);
--     W.journalText() = every storm area's forecast (no journal tab: its tab bar is full, see install);
--   * battles started in the area while a storm blows (strength >= 0.5): battle/Weather1.fieldProvider ->
--     a permanent SANDSTORM from the first turn ("A sandstorm is raging."), wild and trainer alike;
--   * encounters during a storm (hook for DEX): an encounter table with `weather = "sand"` (and `base = <id>`,
--     or named "<id>_sand") replaces <id> while the storm blows; a road biome entry may name one as `sand = id`.
-- Nothing here runs outside a COLOSSEUM+ session (installed by PlusBoot's "-- weather" line).

local Sched = require("src.colosseum.plus.weather.WeatherSchedule")
local Amb = require("src.colosseum.plus.weather.Ambience")

local W = {}
W.OFF = false
W.SOUND = 1136          -- wzx_sunaarashi_all's sound record (the battle's sandstorm whoosh), by reference
W.SOUND_EVERY = 7
W.WIND_SONG = 0x22      -- wind_atmos_loop_song (a song row of the sound table), by reference
W.SMOOTH = 0.35         -- strength change a second at most (the schedule ramps are slower anyway)
W.state = nil
W.stats = { ticks = 0, toasts = 0, sandRoutes = 0, battles = 0, sounds = 0, draws = 0 }

local RP_NAME = "src.colosseum.plus.road.RoadPatch"

function W.seed(session)
  local store = session and session.store
  if not store then return 1 end
  local ok, s = pcall(store.var, store, "weather.seed")
  if ok and type(s) == "number" then return s end
  s = (love and love.math and love.math.random(1, 2147483646)) or (os.time() % 2147483646 + 1)
  pcall(store.setVar, store, "weather.seed", s)
  return s
end

function W.clock(session)
  return (session and session.store and session.store.doc and tonumber(session.store.doc.time)) or 0
end

function W.quality()
  local q = "medium"
  pcall(function()
    local GS = package.loaded["src.colosseum.GfxSettings"]
    local e = GS and GS.eff and GS.eff()
    if e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) then q = "low" elseif e and e.preset == "high" then q = "high" end
  end)
  if W.forceQuality then q = W.forceQuality end
  return q
end

-- the battle seam: a sandstorm battle while the storm blows here (battle/Weather1.fieldProvider)
function W.battleKind(app)
  local S = W.state
  if W.OFF or not (S and W.session and S.area and (S.s or 0) >= Sched.BATTLE_MIN) then return nil end
  local okF, f = pcall(function() return W.session.field:field() end)
  if app and okF and f and app.f ~= f then return nil end
  W.stats.battles = W.stats.battles + 1
  return "sand"
end

function W.sandActive()
  local S = W.state
  return S ~= nil and S.area ~= nil and (S.s or 0) >= Sched.BATTLE_MIN
end

-- encounter tables marked weather = "sand": base id -> sand id (per content table)
local sandIndexOf = setmetatable({}, { __mode = "k" })
function W.sandTable(id, c)
  local enc = c and c.encounters
  if type(enc) ~= "table" or type(id) ~= "string" then return nil end
  local idx = sandIndexOf[enc]
  if not idx then
    idx = {}
    for k, t in pairs(enc) do
      if type(t) == "table" and t.weather == "sand" then
        local base = type(t.base) == "string" and t.base or (type(k) == "string" and k:gsub("_sand$", "") or nil)
        if base and base ~= k then idx[base] = k end
      end
    end
    sandIndexOf[enc] = idx
  end
  return idx[id]
end

-- ---- per frame ------------------------------------------------------------------------------------------------
function W.tick(session, f, dt)
  if W.OFF then return end
  W.session = session
  W.stats.ticks = W.stats.ticks + 1
  local S = W.state or { A = Amb.new(), s = 0, announced = {} }
  W.state = S
  local RP = package.loaded[RP_NAME]
  local st = RP and RP.state
  local road = (st and f and st.f == f and st.isSegment) and st or nil
  local area = f and f.rec and Sched.areaOfRoom(f.rec) or nil
  local seed, t = W.seed(session), W.clock(session)
  local storm = area and Sched.at(seed, area, t) or { active = false, strength = 0 }
  -- a test / screenshot seam: W.force[area] = strength (0..1) overrides the schedule
  local fs = area and W.force and W.force[area]
  if type(fs) == "number" then storm = { active = fs > 0, strength = fs, t0 = -1, t1 = 600, left = W.forceLeft or 512 } end
  local changed = area ~= S.area or f ~= S.f
  S.area, S.f, S.storm, S.road, S.seed, S.t = area, f, storm, road, seed, t
  local target = storm.strength or 0
  if changed then S.s = target
  else
    local d = target - (S.s or 0)
    local step = W.SMOOTH * (dt or 0)
    S.s = (S.s or 0) + math.max(-step, math.min(step, d))
  end
  -- the wind (road units -> world)
  local def = area and Sched.AREAS[area] or nil
  local deg, str = Sched.wind(area or "", t, S.s)
  local hd = math.rad(deg)
  if road and road.frame and road.frame.headingToWorld then
    local ok, w = pcall(road.frame.headingToWorld, road.frame, hd)
    if ok and type(w) == "number" then hd = w end
  end
  S.wind = { x = math.sin(hd), z = math.cos(hd), strength = str, deg = deg, heading = hd }
  -- the storm's toasts (once per storm and area)
  if area and storm.active and storm.t0 then
    local key = area .. ":" .. math.floor(storm.t0)
    if not S.announced[key] then
      S.announced[key] = true
      S.inStorm = key
      pcall(session.toast, session, ("SANDSTORM! The wind whips the sand up over %s."):format(def and def.title or area), 6)
      W.stats.toasts = W.stats.toasts + 1
    end
  elseif S.inStorm and not storm.active and S.inStorm:sub(1, #(area or "") + 1) == (area or "") .. ":" then
    S.inStorm = nil
    pcall(session.toast, session, "The sandstorm has passed.", 4)
  end
  -- the ambience (not under a battle / while the road state is down)
  if road and not f.battle and def then
    local p = f.player
    local cx, cz = road.x, road.z
    if road.mode ~= "ride" and p then cx, cz = p.x, p.z end
    -- the circle sits ahead of the camera (the eye is camDist behind the target, the view looks past it)
    if f.camYaw then
      local ahead = (W.quality() == "low" and Amb.RADIUS_LOW or Amb.RADIUS) * 0.6
      cx, cz = cx - math.sin(f.camYaw) * ahead, cz - math.cos(f.camYaw) * ahead
    end
    local okU, eU = pcall(Amb.update, S.A, { cx = cx, cz = cz, dt = dt,
      sample = function(x, z) return road.coll:sample(x, z) end,
      wind = S.wind, sand = def.sand or 0, storm = S.s, quality = W.quality(), bunnies = def.bunnies or 0 })
    if not okU then W.lastError = tostring(eU) end
  end
  -- the wind's sound in a storm: the disc's own wind ambience (sound row 0x22 = wind_atmos_loop_song, the loop
  -- Outskirt Stand plays through native 105) replaces the road's song while it blows, the road's song (the world
  -- map's, by reference) comes back after; plus the battle sandstorm's gust now and then
  if road and not f.battle then
    if W.WIND_SONG and S.s > 0.35 and not S.windSong then
      S.windSong = true
      pcall(function() require("src.colosseum.ColosseumMusic").request(W.WIND_SONG, 2500, 127, f.cache) end)
    elseif S.s < 0.2 and S.windSong then
      S.windSong = false
      pcall(function() require("src.colosseum.ColosseumMusic").request(require("src.colosseum.worldmap.WorldMap").MUSIC, 2500, 127, f.cache) end)
    end
  elseif not road then S.windSong = false end
  if road and not f.battle and S.s > 0.25 then
    S.soundT = (S.soundT or 0) - (dt or 0)
    if S.soundT <= 0 then
      S.soundT = W.SOUND_EVERY
      pcall(function()
        local A = require("src.colosseum.ColosseumAudio")
        if not A.isPlaying(W.SOUND) then
          if A.play(W.SOUND, f.cache) then W.stats.sounds = W.stats.sounds + 1 end
        end
        A.setVolume(W.SOUND, 0.15 + 0.3 * S.s)
      end)
    end
  end
end

-- road/RoadPatch.draw3d's "-- weather" line (the road's canvas and depth bound)
function W.draw3d(st, field, vp, view, vw, vh)
  local S = W.state
  if W.OFF or not (S and S.road == st and S.area) then return 0 end
  W.stats.draws = W.stats.draws + 1
  local eye
  local c = field and field.camTarget
  if c and field.camYaw then
    local cp, dist = math.cos(field.camPitch or 0), field.camDistEff or field.camDist or 95
    eye = { c[1] + math.sin(field.camYaw) * cp * dist, c[2] + math.sin(field.camPitch or 0) * dist, c[3] + math.cos(field.camYaw) * cp * dist }
  end
  local ok, n = pcall(Amb.draw, S.A, { f = field, vp = vp, view = view, flipY = -1, light = st.light, storm = S.s, eye = eye,
    vw = vw, vh = vh, wind = S.wind, dt = love.timer.getDelta() })
  if not ok then W.lastError = tostring(n); return 0 end
  return n or 0
end

-- the road's light set in a storm: the sky, the sun and the fog go dusty
function W.tintLight(l, s)
  if not (l and s and s > 0) then return l end
  local H = Amb.HAZE
  local function mix(a, b, u) return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u } end
  local bright = (l.low[1] + l.low[2] + l.low[3]) / 3
  local haze = { H[1] * (0.35 + bright), H[2] * (0.35 + bright), H[3] * (0.35 + bright) }
  l.sky = mix(l.sky, haze, 0.85 * s)
  l.low = mix(l.low, haze, 0.9 * s)
  local L = l.lights
  if L then
    L.amb = mix(L.amb, { haze[1] * 0.75, haze[2] * 0.7, haze[3] * 0.62 }, 0.5 * s)
    local inf = L.inf and L.inf[1]
    if inf then local k = 1 - 0.55 * s; inf[4], inf[5], inf[6] = inf[4] * k, inf[5] * k * 0.96, inf[6] * k * 0.88 end
  end
  if l.fog then
    l.fog[1] = l.fog[1] + (220 - l.fog[1]) * s
    l.fog[2] = l.fog[2] + (2600 - l.fog[2]) * s
    l.fog[3], l.fog[4], l.fog[5] = l.low[1], l.low[2], l.low[3]
  end
  l.storm = s
  return l
end

-- ---- the HUD line, the journal ----------------------------------------------------------------------------------
local function mmss(s) s = math.max(0, math.floor(s or 0)); return ("%d:%02d"):format(math.floor(s / 60), s % 60) end

function W.hudText()
  local S = W.state
  if not (S and S.area) then return nil end
  local storm = S.storm or {}
  -- the wind named the usual way: where it comes FROM (world compass, as the road HUD's heading)
  local from = "?"
  pcall(function() from = require("src.colosseum.plus.road.RoadFrame").compass((S.wind and S.wind.heading or 0) + math.pi) end)
  local wind = ("wind from %s %d"):format(from, math.floor((S.wind and S.wind.strength or 0) * 20 + 0.5))
  if storm.active then return ("SANDSTORM  %s left   %s"):format(mmss(storm.left), wind), true end
  if storm.nextAt then return ("clear   %s"):format(wind), false end
  return wind, false
end

function W.journalText()
  local S = W.state
  local session = W.session
  local seed, t = W.seed(session), W.clock(session)
  local parts = { "Sandstorms blow over some desert roads for about ten minutes at a time; a battle started in one begins in the sandstorm." }
  for _, id in ipairs(Sched.ORDER) do
    local A = Sched.AREAS[id]
    if A.storm then
      local s = Sched.at(seed, id, t)
      local here = S and S.area == id and " (you are here)" or ""
      if s.active then parts[#parts + 1] = ("%s: SANDSTORM, %s left%s."):format(A.title, mmss(s.left), here)
      else parts[#parts + 1] = ("%s: calm%s%s."):format(A.title, s.nextAt and (", a storm likely in " .. mmss(s.nextAt)) or "", here) end
    end
  end
  return table.concat(parts, "   ")
end

function W.drawHud(st, f)
  local txt, storm = W.hudText()
  if not txt or not f or f.battle then return end
  local g = love.graphics
  local w = g.getDimensions()
  local L = f.layout and f:layout() or { u = 1 }
  local u = L.u or 1
  local fnt = f:font(15 * u)
  g.setFont(fnt)
  local tw = fnt:getWidth(txt) + 24 * u
  local x, y = w - tw - 12 * u, 12 * u
  do local okP, HP = pcall(require, "src.colosseum.plus.outpost.OutpostHudPos"); if okP and HP.topTag then x, y = HP.topTag(x, y, tw, fnt:getHeight() + 10 * u, u) end end -- roads16: clear of the touch R
  g.setColor(storm and 0.42 or 0, storm and 0.27 or 0, storm and 0.08 or 0, 0.6)
  g.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * u, 5 * u, 5 * u)
  g.setColor(1, storm and 0.85 or 0.92, storm and 0.55 or 0.7, 1)
  g.print(txt, x + 12 * u, y + 5 * u)
  g.setColor(1, 1, 1, 1)
end

-- ---- install (PlusBoot.new's "-- weather" line) -------------------------------------------------------------------
function W.install(session)
  W.session = session
  if W._installed then return end
  W._installed = true
  local RP = require(RP_NAME)
  local oTick, oHud, oLight = RP.tick, RP.drawHud, RP.lightAt
  RP.tick = function(sess, f, dt, ...)
    local r = oTick(sess, f, dt, ...)
    local ok, err = pcall(W.tick, sess, f, dt)
    if not ok then W.lastError = tostring(err) end
    return r
  end
  RP.drawHud = function(st, f, ...)
    local r = oHud(st, f, ...)
    pcall(W.drawHud, st, f)
    return r
  end
  RP.lightAt = function(minute, ...)
    local l = oLight(minute, ...)
    local S = W.state
    if not W.OFF and S and S.area and (S.s or 0) > 0 and S.road then pcall(W.tintLight, l, S.s) end
    return l
  end
  -- encounters (hook for DEX): sand tables while the storm blows
  pcall(function()
    local DR = require("src.colosseum.plus.dex.DexRoute")
    local oRoute = DR.route
    DR.route = function(ref, c, ...)
      local to = oRoute(ref, c, ...)
      if not W.OFF and W.sandActive() then
        local s = W.sandTable(to, c) or W.sandTable(ref, c)
        if s and c.encounters[s] then W.stats.sandRoutes = W.stats.sandRoutes + 1; return s end
      end
      return to
    end
  end)
  pcall(function()
    local RZ = require("src.colosseum.plus.road.RoadZones")
    local oBiome = RZ.biome
    RZ.biome = function(segDef, zone, phase, ...)
      local b = oBiome(segDef, zone, phase, ...)
      if b and not W.OFF and W.sandActive() then
        local name = RZ.KIND_NAMES[zone]
        local e = segDef and segDef.biomes and segDef.biomes[name]
        if e and type(e.sand) == "string" then b.table = e.sand; W.stats.sandRoutes = W.stats.sandRoutes + 1 end
      end
      return b
    end
  end)
  -- the battle seam
  pcall(function() require("src.colosseum.battle.Weather1").fieldProvider = W.battleKind end)
  -- the journal: NOT a tab this round - its tab bar is full (7 tabs end at ~632 of 640 px; an 8th ran to 692 in
  -- the real app): W.journalText() holds the forecast for the journal's owner to show (a scrolling tab bar)
end

return W
