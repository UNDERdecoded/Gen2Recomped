-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEEP DESERT, round 1 (user 2026-12-16: "areas in the drivable desert, a ways away from the road and
-- cities/outposts and people, with THICK SANDSTORMS that are IMPASSABLE without a new GOGGLE KEY ITEM retrieved through a
-- MAIN QUEST, with HIDDEN RARE/LEGENDARY POKeMON and ITEMS there"). COLOSSEUM_PLUS.md 15.22.
--
-- The runtime of the storm zones that plus/desert/DesertLink joined to the road rooms (segment.deserts, road units):
--   * the STORM WALL: the zone's ellipse metric e (1 = the wall). From e = haze the storm thickens on screen; from
--     e = push the wind drives Wes / the bike back (outward, harder toward the wall, the bike's speed bled off); at
--     e = 1 the wall holds (clamped). The first time on a visit the line desert.storm_wall says why; then a toast.
--   * the DUST GOGGLES (+ key item row 0x7E15, plus/items/PlusItems' way: owned = + flag desert.goggles, lent to the
--     KEY ITEMS pocket while the bag is open): no push; the storm thins on screen (the goggle lenses' frame + amber
--     tint), the zone opens (a toast, flag desert.entered_<zone>, the quest's last step).
--   * the THICK STORM on screen: plus/weather/Weather's sandstorm is forced on in the area (W.force: its streaks, haze,
--     dusty light, the disc's wind ambience song + gusts, the HUD, and BATTLES started there begin in a sandstorm -
--     battle/Weather1 through W.battleKind) - with goggles at a strength that still counts for battles inside; over it
--     a dense blowing-sand screen layer (ORIGINAL noise, wind-scrolled) and the fog pulled in (RoadPatch.lightAt
--     wrapped after Weather's own wrap).
-- Installed by PlusBoot's "-- desert" line; nothing runs outside a COLOSSEUM+ session. Original code, no disc data.

local M = {}
M.OFF = false
M.ROW = 0x7E15                 -- the DUST GOGGLES' + item row (PlusItems.BASE + 5)
M.FLAG = "desert.goggles"
M.PUSH_RIDE = { 40, 320 }      -- outward push, u/s, at e = push .. at the wall (riding)
M.PUSH_FOOT = { 24, 150 }      -- the same on foot
M.WALL_TOAST_EVERY = 6
M.FOG_BARE = { 30, 380 }       -- fog start / end at the wall without goggles
M.FOG_GOGGLES = { 160, 1300 }  -- inside with goggles
M.THICK_BARE, M.THICK_GOGGLES = 0.92, 0.3
M.state = nil
M.cur = nil
M.stats = { ticks = 0, pushes = 0, clamps = 0, walls = 0, toasts = 0, entered = 0, draws = 0, fogs = 0, hud = 0 }

local RP_NAME = "src.colosseum.plus.road.RoadPatch"
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
M.sstep = sstep

-- ---- pure ------------------------------------------------------------------------------------------------------
function M.metric(z, x, zz)
  local dx, dz = (x - z.x) / z.rx, (zz - z.z) / z.rz
  return math.sqrt(dx * dx + dz * dz)
end

-- the outward unit normal of the ellipse at a road point
function M.normal(z, x, zz)
  local nx, nz = (x - z.x) / (z.rx * z.rx), (zz - z.z) / (z.rz * z.rz)
  local l = math.sqrt(nx * nx + nz * nz)
  if l < 1e-9 then return 1, 0 end
  return nx / l, nz / l
end

-- polishA round 2 (coordinator: "make the Sunken Shrine mouth readable in the sandstorm"): CALM spots - the storm's
-- share on screen falls to M.CALM_MIN at a spot's centre, back to full at its radius (road units; the wall's push is untouched)
M.CALM = { { road = "plus:road_r1", x = 3300, z = 10620, r = 360 } } -- the SUNKEN SHRINE's mouth
for _, c in ipairs({ { "plus:road_r1", 2500, 8560, 420 }, { "plus:road_r1", 3000, 11560, 440 }, { "plus:road_r6", -3100, 10640, 420 }, { "plus:road_r6", -2720, 8720, 440 } }) do M.CALM[#M.CALM + 1] = { road = c[1], x = c[2], z = c[3], r = c[4] } end -- da1: the inn, the temple, the nave, the ship
M.CALM_MIN = 0.12
function M.calmAt(road, x, z)
  local k = 1
  for _, c in ipairs(M.CALM) do
    if c.road == road then
      local d = math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) / c.r
      if d < 1 then local t = d * d * (3 - 2 * d); k = math.min(k, M.CALM_MIN + (1 - M.CALM_MIN) * t) end
    end
  end
  return k
end

-- the storm's share on screen at metric e (0 outside the haze ring, 1 at / inside the wall)
function M.strength(z, e) return sstep(z.haze or 1.4, 0.97, e) end

-- one step of the wall's push (road units): -> x, z, pushedBy (u), clamped
function M.push(z, x, zz, dt, riding)
  local e = M.metric(z, x, zz)
  local pe = z.push or 1.15
  if e >= pe then return x, zz, 0, false end
  local nx, nz = M.normal(z, x, zz)
  local P = riding and M.PUSH_RIDE or M.PUSH_FOOT
  local s = sstep(pe, 1.0, e)
  local d = (P[1] + (P[2] - P[1]) * s) * dt
  local x2, z2 = x + nx * d, zz + nz * d
  local clamped = false
  local e2 = M.metric(z, x2, z2)
  if e2 < 1.0 then
    -- the wall holds: back onto e = 1.0 along the ray from the centre
    local k = 1.0005 / math.max(e2, 1e-6)
    x2, z2 = z.x + (x2 - z.x) * k, z.z + (z2 - z.z) * k
    clamped = true
  end
  return x2, z2, math.sqrt((x2 - x) ^ 2 + (z2 - zz) ^ 2), clamped
end

-- the zone a road point is nearest to (smallest metric) among a segment's deserts
function M.zoneAt(list, x, z)
  local best, be
  for _, d in ipairs(list or {}) do
    local e = M.metric(d, x, z)
    if not be or e < be then best, be = d, e end
  end
  return best, be
end

-- the + strength handed to Weather (its visuals / battles): bare = the full storm; goggles = thinner but >= 0.5 inside
function M.weatherStrength(k, goggles)
  if goggles then return 0.35 + 0.3 * k end
  return k
end

-- the fog at storm share k
function M.fogAt(fog, k, goggles)
  local F = goggles and M.FOG_GOGGLES or M.FOG_BARE
  return fog[1] + (F[1] - fog[1]) * k, fog[2] + (F[2] - fog[2]) * k
end

-- ---- the key item --------------------------------------------------------------------------------------------
function M.hasGoggles(store)
  if not store then return false end
  local ok, v = pcall(store.flag, store, M.FLAG)
  return ok and v and true or false
end

function M.installItem()
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if not ok or type(PI) ~= "table" or PI._desert then return false end
  PI._desert = true
  local r = { key = "dust_goggles", id = M.ROW }
  PI.ROWS[M.ROW] = r
  PI.BY_KEY.dust_goggles = r
  local oHas = PI.has
  PI.has = function(store, key, ...)
    if key == "dust_goggles" then return M.hasGoggles(store) end
    return oHas(store, key, ...)
  end
  return true
end

-- ---- text ------------------------------------------------------------------------------------------------------
local function text(s, key, vars)
  local ok, line = pcall(function() return require("src.colosseum.plus.PlusContent").text(s.watcher.content, "desert", key, "en") end)
  local v = ok and line or ("[desert." .. key .. "]")
  if type(v) == "table" then v = table.concat(v, " ") end
  return (tostring(v):gsub("{(%w+)}", function(k)
    if vars and vars[k] ~= nil then return tostring(vars[k]) end
    if k == "player" then
      local okN, names = pcall(function() return require("src.colosseum.field.FieldNames").get(s.field and s.field:field()) end)
      return okN and names and names.player or "WES"
    end
    return "{" .. k .. "}"
  end))
end
M.text = text

-- ---- per frame (RoadPatch.update wrapped) -----------------------------------------------------------------------
local function weather() return package.loaded["src.colosseum.plus.weather.Weather"] end

local function clearForce(area)
  local W = weather()
  if W and W.force and area and M._forced == area then W.force[area] = nil end
  M._forced = nil
end

function M.update(st, dt)
  if M.OFF then return end
  local s = M.session
  local f = st and st.f
  local list = st and st.isSegment and st.segDef and st.segDef.deserts
  if not (s and f and f.player and list and #list > 0) then
    if M.cur then clearForce(M.cur.area) end
    M.cur = nil
    return
  end
  M.stats.ticks = M.stats.ticks + 1
  local p = f.player
  local riding = st.mode == "ride"
  local wx, wz = riding and st.x or p.x, riding and st.z or p.z
  local lx, lz = st.frame:toLocal(wx, wz)
  local zone, e = M.zoneAt(list, lx, lz)
  local goggles = M.hasGoggles(s.store)
  local k = M.strength(zone, e)
  k = k * M.calmAt(st.rec and st.rec.name, lx, lz) -- polishA round 2: the storm thins round a landmark's mouth (M.CALM)
  local S = M.state
  if not S or S.st ~= st then S = { st = st, wallSaid = false, toastT = 0, gogglesSaid = {}, enteredSaid = {} }; M.state = S end
  S.toastT = math.max(0, (S.toastT or 0) - (dt or 0))
  local busy = (s.runner and s.runner:busy()) or (f.events and (f.events.box or f.events.phase)) or f.battle
  -- the wall
  local pushed, clamped = 0, false
  if not goggles and e < (zone.push or 1.15) and not f.battle then
    local nx, nz
    nx, nz, pushed, clamped = M.push(zone, lx, lz, math.min(dt or 0, 1 / 20), riding)
    local gx, gz = st.frame:toWorld(nx, nz)
    if riding then
      st.x, st.z = gx, gz
      st.y = st.coll:sample(gx, gz)
      -- the wind bleeds the bike's speed off while it points into the storm
      local ox, oz = M.normal(zone, lx, lz)
      local hx, hz = math.sin(st.heading), math.cos(st.heading)
      local hlx, hlz = st.frame:toLocal(wx + hx, wz + hz)
      local into = -((hlx - lx) * ox + (hlz - lz) * oz)
      if into > 0 and (st.v or 0) > 0 then st.v = st.v * (1 - math.min(1, 5 * sstep(zone.push or 1.15, 1.0, e) * (dt or 0))) end
      p.x, p.y, p.z = st.x, st.y, st.z
    else
      p.x, p.z = gx, gz
      local gy = st.coll:sample(gx, gz)
      local GL = package.loaded["src.colosseum.plus.glide.Glide1"]; GL = GL and GL.gliding() -- glide1: under the glider the wind pushes him back, it does not set him down
      p.y = GL and GL.f == f and math.max(p.y, gy) or gy
    end
    if pushed > 0 then M.stats.pushes = M.stats.pushes + 1 end
    if clamped then M.stats.clamps = M.stats.clamps + 1 end
    -- why: the line the first time on this visit, then a toast now and then
    if not S.wallSaid and not busy and e < (zone.push or 1.15) - 0.03 then
      S.wallSaid = true
      if riding then st.v = 0 end
      M.stats.walls = M.stats.walls + 1
      pcall(s.runner.start, s.runner, "desert.storm_wall", { interactive = true })
      S.toastT = M.WALL_TOAST_EVERY
    elseif S.wallSaid and S.toastT <= 0 and not busy and e < (zone.push or 1.15) - 0.05 then
      S.toastT = M.WALL_TOAST_EVERY
      M.stats.toasts = M.stats.toasts + 1
      pcall(s.toast, s, text(s, "wall_toast"), 3)
    end
    e = M.metric(zone, st.frame:toLocal(riding and st.x or p.x, riding and st.z or p.z))
    k = M.strength(zone, e) * M.calmAt(st.rec and st.rec.name, st.frame:toLocal(riding and st.x or p.x, riding and st.z or p.z)) -- polishA round 2: (after the push too)
  end
  -- the goggles go on; inside: the zone opens
  if goggles and k > 0.35 and not S.gogglesSaid[zone.id] and not busy then
    S.gogglesSaid[zone.id] = true
    pcall(s.toast, s, text(s, "goggles_on"), 4)
  end
  if goggles and e < 1.0 and not S.enteredSaid[zone.id] then
    S.enteredSaid[zone.id] = true
    M.stats.entered = M.stats.entered + 1
    pcall(s.toast, s, text(s, "entered", { zone = zone.title or zone.id }), 4)
    pcall(function()
      local st0 = s.store
      if not st0:flag("desert.entered_" .. zone.id) then st0:setFlag("desert.entered_" .. zone.id, true) end
      if not st0:flag("desert.done") then st0:setFlag("desert.done", true); st0:setQuest("desert", "done") end
    end)
  end
  -- the storm handed to Weather (forced in the area while the zone shows; the schedule's own storm if it is stronger)
  local W = weather()
  if W and zone.area then
    W.force = W.force or {}
    if k > 0.001 then
      local want = M.weatherStrength(k, goggles)
      local okS, sched = pcall(function()
        local Sched = require("src.colosseum.plus.weather.WeatherSchedule")
        return Sched.at(W.seed(s), zone.area, W.clock(s)).strength or 0
      end)
      if okS and type(sched) == "number" and sched > want then want = sched end
      W.force[zone.area] = want
      W.forceLeft = 3599
      M._forced = zone.area
      -- (Weather's own "SANDSTORM!" toast for a forced storm: the zone says its own)
      if W.state and W.state.announced then W.state.announced[zone.area .. ":-1"] = true end
      W.SOUND_EVERY = k > 0.5 and 3 or 7
    elseif M._forced == zone.area then
      W.force[zone.area] = nil
      M._forced = nil
      W.SOUND_EVERY = 7
    end
  end
  M.cur = { zone = zone, e = e, k = k, goggles = goggles, area = zone.area, st = st, riding = riding,
    thick = k * (goggles and M.THICK_GOGGLES or M.THICK_BARE), pushed = pushed }
end

-- ---- drawing -----------------------------------------------------------------------------------------------------
local noiseImg, maskImg
-- the goggle lenses' frame: an ORIGINAL mask made at run time (two rounded lenses, a strap shadow, the bridge)
function M.makeMask(W, H)
  W, H = W or 320, H or 180
  local id = love.image.newImageData(W, H)
  local cx1, cx2, cy, rx, ry = W * 0.265, W * 0.735, H * 0.5, W * 0.265, H * 0.47
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local d1 = math.sqrt(((x - cx1) / rx) ^ 4 + ((y - cy) / ry) ^ 4) ^ 0.5
      local d2 = math.sqrt(((x - cx2) / rx) ^ 4 + ((y - cy) / ry) ^ 4) ^ 0.5
      local d = math.min(d1, d2)
      -- the nose notch under the bridge (bottom centre): the seal dips there
      local nose = (y > H * 0.78) and (math.abs(x - W * 0.5) < (y - H * 0.78) * 0.55)
      if nose then d = math.max(d, 0.95 + (y - H * 0.78) / H) end
      local a
      if d < 0.86 then a = 0.06 * d -- the lens: a faint amber tint
      elseif d < 1.0 then a = 0.06 + (d - 0.86) / 0.14 * 0.84 -- the rubber seal's soft edge
      else a = 0.92 end
      local warm = d < 0.86
      id:setPixel(x, y, warm and 0.55 or 0.05, warm and 0.36 or 0.04, warm and 0.12 or 0.03, a)
    end
  end
  local img = love.graphics.newImage(id)
  img:setFilter("linear", "linear")
  return img
end

local function hazeColour(light)
  local Amb = require("src.colosseum.plus.weather.Ambience")
  local L = light and light.lights
  local amb = L and L.amb or { 0.5, 0.5, 0.5 }
  local sun = L and L.inf and L.inf[1] or { 0, 1, 0, 0.6, 0.6, 0.55 }
  local H = Amb.HAZE
  return H[1] * math.min(1, amb[1] + sun[4] * 0.8), H[2] * math.min(1, amb[2] + sun[5] * 0.8), H[3] * math.min(1, amb[3] + sun[6] * 0.8)
end

function M.drawMask(vw, vh) -- cpfxp3: (the same frame of the goggles, over fx/SandSheet3's sand)
  local C, g = M.cur, love.graphics
  if not C then return end
  if not maskImg then maskImg = M.makeMask() end
  g.push("all"); g.setShader(); g.setDepthMode("always", false); g.origin(); g.setBlendMode("alpha")
  g.setColor(1, 1, 1, sstep(0.12, 0.45, C.k))
  g.draw(maskImg, 0, 0, 0, vw / maskImg:getWidth(), vh / maskImg:getHeight())
  g.pop()
end
-- the dense blowing sand + the goggles, screen space inside the road's canvas (after Weather.draw3d)
function M.draw3d(st, field, vp, view, vw, vh)
  local C = M.cur
  if M.OFF or not (C and C.st == st and C.k > 0.01) then return 0 end
  local g = love.graphics
  local Amb = require("src.colosseum.plus.weather.Ambience")
  if not noiseImg then noiseImg = Amb.makeNoise() end
  M.stats.draws = M.stats.draws + 1
  local dt = love.timer.getDelta()
  local S = M.state or {}
  local W = weather()
  local wind = W and W.state and W.state.wind or { x = 1, z = 0, strength = 1 }
  local yaw = field.camYaw or 0
  local rx, rz = math.cos(yaw), -math.sin(yaw)
  local side = (wind.x * rx + wind.z * rz)
  local fwd = (wind.x * -math.sin(yaw) + wind.z * -math.cos(yaw))
  local th = C.thick
  local hr, hg, hb = hazeColour(st.light)
  local S3 = require("src.colosseum.plus.fx.SandSheet3") -- cpfxp3: the wall of dust through the storm's one painter; the goggles over it
  if S3.on() then S3.put(0, th, side, wind.x, wind.z, hr, hg, hb, C.goggles and M.drawMask or nil); M.state = S; return 0 end -- cpfxp3
  g.push("all")
  g.setShader()
  g.setDepthMode("always", false)
  g.origin()
  g.setBlendMode("alpha")
  -- a flat wall of dust, heavier without goggles
  g.setColor(hr, hg, hb, 0.62 * th)
  g.rectangle("fill", 0, 0, vw, vh)
  -- three sheets of blowing sand at three depths, fast with the wind across the view (and toward / away from the eye)
  S.s1 = (S.s1 or 0) + side * dt * (1.3 + 1.6 * th)
  S.s2 = (S.s2 or 0) + side * dt * (2.2 + 2.4 * th)
  S.s3 = (S.s3 or 0) + side * dt * (3.6 + 3.2 * th)
  S.v1 = (S.v1 or 0) + dt * (0.08 + 0.25 * fwd)
  S.q1 = S.q1 or g.newQuad(0, 0, 1, 1, 128, 128)
  S.q2 = S.q2 or g.newQuad(0, 0, 1, 1, 128, 128)
  S.q3 = S.q3 or g.newQuad(0, 0, 1, 1, 128, 128)
  local sc1, sc2, sc3 = 3.4, 1.7, 0.9
  S.q1:setViewport(-S.s1 * 128, S.v1 * 128, vw / sc1, vh / sc1, 128, 128)
  S.q2:setViewport(-S.s2 * 128 + 41, -S.v1 * 70 + 17, vw / sc2, vh / sc2, 128, 128)
  S.q3:setViewport(-S.s3 * 128 + 73, S.v1 * 40 + 5, vw / sc3, vh / sc3, 128, 128)
  g.setColor(math.min(1, hr * 1.2), math.min(1, hg * 1.12), math.min(1, hb * 1.02), 0.55 * th)
  g.draw(noiseImg, S.q1, 0, 0, 0, sc1, sc1)
  g.setColor(hr * 0.92, hg * 0.85, hb * 0.74, 0.5 * th)
  g.draw(noiseImg, S.q2, 0, 0, 0, sc2, sc2)
  g.setColor(math.min(1, hr * 1.1), math.min(1, hg * 1.0), math.min(1, hb * 0.9), 0.42 * th)
  g.draw(noiseImg, S.q3, 0, 0, 0, sc3, sc3)
  -- the goggles' lenses
  if C.goggles then
    if not maskImg then maskImg = M.makeMask() end
    local a = sstep(0.12, 0.45, C.k)
    g.setColor(1, 1, 1, a)
    g.draw(maskImg, 0, 0, 0, vw / maskImg:getWidth(), vh / maskImg:getHeight())
  end
  g.pop()
  M.state = S
  return 4
end

-- the HUD: the storm line (Weather.hudText wrapped) + the goggles' mark (an ORIGINAL little icon)
function M.drawIcon(x, y, s)
  local g = love.graphics
  g.setColor(0.18, 0.12, 0.08, 1)
  g.setLineWidth(math.max(1, s * 0.12))
  g.line(x - s * 1.25, y, x - s * 1.85, y - s * 0.15)
  g.line(x + s * 1.25, y, x + s * 1.85, y - s * 0.15)
  for _, cx in ipairs({ x - s * 0.62, x + s * 0.62 }) do
    g.setColor(0.25, 0.17, 0.1, 1)
    g.ellipse("fill", cx, y, s * 0.62, s * 0.5)
    g.setColor(0.95, 0.72, 0.32, 1)
    g.ellipse("fill", cx, y, s * 0.46, s * 0.36)
    g.setColor(1, 0.95, 0.8, 0.9)
    g.ellipse("fill", cx - s * 0.16, y - s * 0.12, s * 0.12, s * 0.08)
  end
  g.setColor(1, 1, 1, 1)
end

function M.drawHud(st, f)
  local C = M.cur
  if M.OFF or not (C and C.st == st and C.k > 0.25) or not f or f.battle then return end
  M.stats.hud = M.stats.hud + 1
  local g = love.graphics
  local w = g.getDimensions()
  local L = f.layout and f:layout() or { u = 1 }
  local u = L.u or 1
  local fnt = f:font(15 * u)
  g.setFont(fnt)
  local txt = C.goggles and "DUST GOGGLES ON" or "NO GOGGLES - TURN BACK"
  local tw = fnt:getWidth(txt) + 60 * u
  local x, y = w - tw - 12 * u, 12 * u + fnt:getHeight() + 18 * u
  do local okP, HP = pcall(require, "src.colosseum.plus.outpost.OutpostHudPos"); if okP and HP.topTag then x, y = HP.topTag(x, y, tw, fnt:getHeight() + 10 * u, u, nil, nil, nil, "row2") end end -- roads16: clear of the touch R
  g.setColor(0.42, 0.27, 0.08, 0.6)
  g.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * u, 5 * u, 5 * u)
  if C.goggles then M.drawIcon(x + 24 * u, y + (fnt:getHeight() + 10 * u) / 2, 11 * u) end
  g.setColor(1, 0.85, 0.55, 1)
  g.print(txt, x + 48 * u, y + 5 * u)
  g.setColor(1, 1, 1, 1)
end

-- is Wes (or the bike) farther than EVENT_REACH across from the road's centre line? (road units)
M.EVENT_REACH = 700
function M.farFromRoad(st)
  if not (st and st.frame and st.seg and st.seg.roadX and st.f) then return false end
  local p = st.f.player
  local x, z = st.x, st.z
  if st.mode ~= "ride" and p then x, z = p.x, p.z end
  local lx, lz = st.frame:toLocal(x, z)
  local ok, rx = pcall(st.seg.roadX, lz)
  return ok and type(rx) == "number" and math.abs(lx - rx) > M.EVENT_REACH or false
end

-- ---- install (PlusBoot.new's "-- desert" line) -------------------------------------------------------------------
function M.install(session)
  M.session = session
  M.installItem()
  if M._installed then return end
  M._installed = true
  local RP = require(RP_NAME)
  local oUpdate, oLight, oHud = RP.update, RP.lightAt, RP.drawHud
  RP.update = function(st, dt, ...)
    local r = oUpdate(st, dt, ...)
    local ok, err = pcall(M.update, st, dt)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  RP.lightAt = function(minute, ...)
    local l = oLight(minute, ...)
    local C = M.cur
    if not M.OFF and C and C.k > 0 and l and l.fog then
      l.fog[1], l.fog[2] = M.fogAt(l.fog, C.k, C.goggles)
      M.stats.fogs = M.stats.fogs + 1
    end
    return l
  end
  RP.drawHud = function(st, f, ...)
    local r = oHud(st, f, ...)
    pcall(M.drawHud, st, f)
    return r
  end
  -- the road's story events (road/RoadEvents: roadblocks) test only the distance ALONG the road: Wes walking the deep
  -- desert 3,000 u off the road was stopped by R1's biker patrol (and its "talk" phase puts him back on the road).
  -- Off the road (farther than EVENT_REACH from its centre line) no event starts; one already running carries on.
  pcall(function()
    local RE = require("src.colosseum.plus.road.RoadEvents")
    if RE._desert then return end
    RE._desert = true
    local oEv = RE.update
    RE.update = function(st, dt, ...)
      if not M.OFF and M.farFromRoad(st) then
        local running = false
        for _, es in pairs(st.evState or {}) do if es.phase ~= nil and es.phase ~= "done" then running = true end end
        if not running then M.stats.eventsSkipped = (M.stats.eventsSkipped or 0) + 1; return end
      end
      return oEv(st, dt, ...)
    end
  end)
  -- the screen layer after Weather's (RoadPatch.draw3d looks Weather.draw3d up on every frame)
  pcall(function()
    local W = require("src.colosseum.plus.weather.Weather")
    if W._desertDraw then return end
    W._desertDraw = true
    local oDraw, oHudText = W.draw3d, W.hudText
    W.draw3d = function(st, field, vp, view, vw, vh, ...)
      local n = oDraw(st, field, vp, view, vw, vh, ...) or 0
      local ok, m = pcall(M.draw3d, st, field, vp, view, vw, vh)
      if not ok then M.lastError = tostring(m) end
      return n + (ok and m or 0)
    end
    W.hudText = function(...)
      local C = M.cur
      if not M.OFF and C and C.k > 0.25 then
        return ("DEEP SANDSTORM  %s"):format(C.zone.title or C.zone.id), true
      end
      return oHudText(...)
    end
  end)
end

return M
