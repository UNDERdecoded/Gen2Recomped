-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 11: the puzzle pieces of GYMS 5-8 (COLOSSEUM_PLUS.md 16.2 / 16.16), three new obstacle kinds
-- for hm/HmObstacles (a room's `obstacles` list, original data):
--   ice   { x, z, w, d, y? }       a sheet of ICE (gym 7, the Saltwind ice house): Wes steps onto it and SLIDES
--                                  the way he set off (the nearest of the four directions) until something
--                                  stops him - a wall, a rock, a person, the ice's end (he steps off onto the
--                                  floor). Input is ignored while sliding. The classic slide puzzle.
--   fan   { x, z, f, len, w, speed?, on?, off = cond?, y? }
--                                  a big WIND FAN (gym 6, the windward gym): while it runs it blows along its
--                                  facing `f` over a strip `len` long and `w` wide and pushes Wes (speed u/s)
--                                  down the strip; a LEVER's `fans = { ids }` switches fans on / off (room-local,
--                                  as turntables), `off` = a condition that stops it for good (a + flag).
--   vent  { x, z, r?, period?, burst?, phase?, y? }
--                                  a STEAM / FIRE VENT (gym 5, the Ember Station): it blasts every `period` s for
--                                  `burst` s; while it blasts it blocks and throws Wes back out of its circle; a
--                                  STRENGTH boulder pushed onto it CAPS it (it stays quiet until the room loads
--                                  again, with the boulder on it).
-- Models are original, built from code in the ORRE palette (HmModels' builder); the wind and the steam are
-- translucent strips drawn as actors next to the fan / vent. Nothing here reads or writes disc data.

local M = {}
M.SLIDE_SPEED = 96     -- u/s on ice (a brisk slide; Wes runs at ~60)
M.FAN_SPEED = 52       -- u/s a running fan pushes
M.WES_R = 4.5
M.PERSON_R = 8
M.CAP_R = 9            -- a boulder this close to a vent's centre caps it
M.stats = { slides = 0, slideStops = 0, fanPushes = 0, fanToggles = 0, vents = 0, ventHits = 0, capped = 0 }

local sin, cos, rad, deg, sqrt = math.sin, math.cos, math.rad, math.deg, math.sqrt
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ gym11: %s", s) end) end

-- ---- models (registered into HmModels' kinds) ----------------------------------------------------------
local Models = require("src.colosseum.plus.hm.HmModels")
local K = Models.KINDS
M.PAL = { ice = { 196, 226, 240 }, iceLine = { 236, 248, 255 }, iceRim = { 150, 196, 220 },
  steel = { 104, 110, 120 }, steelDark = { 72, 76, 86 }, blade = { 186, 190, 196 }, red = { 210, 60, 46 }, green = { 70, 200, 90 },
  grate = { 66, 58, 54 }, ember = { 255, 128, 40 }, steam = { 255, 238, 222, 105 }, jetCore = { 255, 140, 50, 170 }, wind = { 236, 246, 255, 80 } }

K.ice = function(B, a)
  local w, d = 48, 48
  if type(a) == "table" then w, d = a[1] or w, a[2] or d end
  local P = M.PAL
  Models.box(B, 0, 0, -0.2, 0.35, w / 2, d / 2, P.ice, 0, false)
  -- a rim and a few frosted streaks so the sheet reads from the camera
  Models.box(B, 0, -d / 2 + 0.6, 0.35, 0.5, w / 2, 0.6, P.iceRim, 0, false)
  Models.box(B, 0, d / 2 - 0.6, 0.35, 0.5, w / 2, 0.6, P.iceRim, 0, false)
  local n = math.max(2, math.floor(w / 30))
  for i = 1, n do
    local x = -w / 2 + (i - 0.5) * w / n
    Models.box(B, x, (i % 2 == 0) and d * 0.12 or -d * 0.18, 0.36, 0.42, 1.2, d * 0.22, P.iceLine, 0.35, false)
  end
end

local function fan(B, on)
  local P = M.PAL
  -- a squat steel frame facing +z (the actor turns it to the fan's `f`), a cross of blades, a lamp on top
  Models.box(B, -13, 0, 0, 26, 1.6, 3, P.steelDark)
  Models.box(B, 13, 0, 0, 26, 1.6, 3, P.steelDark)
  Models.box(B, 0, 0, 24, 27, 14.6, 3, P.steelDark)
  Models.box(B, 0, 0, 0, 2, 14.6, 4, P.steel)
  Models.prism(B, 0, 0.5, 12.5, 13.5, 3, 3, P.steel, 8)
  for k = 0, 3 do
    local a = k * math.pi / 2 + (on and 0.4 or 0)
    Models.box(B, sin(a) * 5.5, 1, 13 + cos(a) * 5.5 - 1.2, 13 + cos(a) * 5.5 + 1.2, 1.4, 0.4, P.blade, a)
  end
  Models.box(B, 0, 0, 27, 29.5, 1.5, 1.5, on and P.green or P.red, 0, false)
end
K.fan = function(B) fan(B, false) end
K.fan_on = function(B) fan(B, true) end

K.vent = function(B)
  local P = M.PAL
  Models.prism(B, 0, 0, 0, 1.6, 10, 9, P.grate, 10)
  Models.prism(B, 0, 0, 1.6, 1.8, 6.5, 6.5, P.ember, 10)
  for i = -1, 1 do Models.box(B, i * 3.2, 0, 1.6, 2.1, 0.6, 6.8, P.grate, 0, false) end
end

-- translucent strips: a steam column / a wind strip (their own model records, as HmModels.model makes them)
local function ownModel(field, key, build)
  if field.hmModelsRoom ~= field.room then field.hmModels = nil; field.hmModelsRoom = field.room end
  field.hmModels = field.hmModels or {}
  local m = field.hmModels[key]
  if m then return m end
  local B = Models.buf()
  build(B)
  local lo, hi = Models.bounds(B)
  local mesh, why = Models.mesh(B, true)
  m = { rec = { file = "plus_hm:" .. key, name = "plus_hm:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS },
    mesh = mesh, err = why, clips = {}, speeds = {}, tris = B.n / 36 }
  field.hmModels[key] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2
  return m
end
function M.jetModel(field, r)
  r = r or 8
  return ownModel(field, "g11_jet2/" .. r, function(B)
    local P = M.PAL
    Models.prism(B, 0, 0, 1.5, 14, r * 0.55, r * 0.75, P.jetCore, 9)
    for i = 0, 3 do Models.prism(B, 0, 0, 10 + i * 9, 20 + i * 9, r * (0.8 + i * 0.12), r * (0.95 + i * 0.12), P.steam, 9, i * 0.4) end
  end)
end
M.PAL.sand = { 226, 196, 150, 110 } -- cpsalv2: a sandstorm gust's streaks (SKYFALL's storm channel)
function M.windModel(field, len, w, tint)
  return ownModel(field, ("g11_wind2/%d/%d"):format(len, w) .. (tint and ("/" .. tostring(tint)) or ""), function(B) -- cpsalv2: + tint
    local P = M.PAL
    local col = (tint and P[tint]) or P.wind -- cpsalv2
    local rows = math.max(3, math.floor(w / 9))
    for i = 1, rows do
      local x = -w / 2 + (i - 0.5) * w / rows
      for j = 0, math.floor(len / 34) - 1 do
        local z = 8 + j * 34 + ((i % 2) * 14)
        if z + 18 < len then Models.box(B, x, z + 9, 3 + (i % 3) * 3.5, 3.6 + (i % 3) * 3.5, 0.5, 9, col, 0, false) end -- cpsalv2: col
      end
    end
  end)
end

-- ---- geometry helpers (pure, tested) -------------------------------------------------------------------
-- the four-way direction nearest a movement (dx, dz): unit dx, dz and its facing in degrees (0 = +z)
function M.cardinal(dx, dz)
  if math.abs(dx) >= math.abs(dz) then
    if dx >= 0 then return 1, 0, 90 else return -1, 0, 270 end
  end
  if dz >= 0 then return 0, 1, 0 else return 0, -1, 180 end
end
-- is (x, z, y) on an ice sheet o?
function M.onIce(o, x, z, y)
  local d = o.def
  local w, dd = (d.w or 48) / 2, (d.d or 48) / 2
  return math.abs(x - o.x) <= w and math.abs(z - o.z) <= dd and math.abs((y or 0) - (o.y or 0)) <= 4
end
-- a fan's strip: (along, across) of a point, the strip test
function M.fanLocal(o, x, z)
  local r = rad(o.def.f or 0)
  local dx, dz = sin(r), cos(r)
  local px, pz = x - o.x, z - o.z
  return px * dx + pz * dz, px * dz - pz * dx, dx, dz
end
function M.inFan(o, x, z, y)
  local u, v = M.fanLocal(o, x, z)
  return u > 4 and u < (o.def.len or 120) and math.abs(v) < (o.def.w or 40) / 2 and math.abs((y or 0) - (o.y or 0)) <= 6
end
-- cpsalv2 (SKYFALL's storm channel): a fan's `lee` = { { x, z, w, d }, ... } calm boxes (the strip behind a shelter)
function M.inLee(o, x, z)
  for _, b in ipairs(o.def.lee or {}) do
    if math.abs(x - b[1]) <= (b[3] or 20) / 2 and math.abs(z - b[2]) <= (b[4] or 20) / 2 then return true end
  end
  return false
end
-- a vent's cycle: firing at time t?
function M.firing(o, t)
  if o.capped then return false end
  local d = o.def
  local per, burst = d.period or 3.2, d.burst or 1.3
  return ((t + (d.phase or 0)) % per) < burst
end

-- ---- state on the obstacle list (HmObstacles.build calls this) ------------------------------------------
function M.build(st, session, f)
  for _, o in ipairs(st.list) do
    if o.kind == "fan" then
      o.on = o.def.on ~= false
      if o.def.off and session.field:cond(o.def.off, f) then o.on = false end
    elseif o.kind == "vent" then
      o.t = 0
      M.stats.vents = M.stats.vents + 1
      -- a vent whose cap latches (`flag`): capped for good, its boulder (`boulder` = id) sits on it again
      if o.def.flag and session.store and session.store.flag and session.store:flag(o.def.flag) then
        o.capped = true
        local b = o.def.boulder and st.byId[o.def.boulder]
        if b then
          b.x, b.z = o.x, o.z
          if b.actor then b.actor.x, b.actor.z = b.x, b.z end
          if st.coll and st.coll.setDyn then local h = 10.5; st.coll:setDyn("hm_" .. b.id, { b.x - h, b.z - h, b.x + h, b.z + h }) end
        end
      end
    end
  end
end
function M.modelKind(o)
  if o.kind == "fan" then return o.on and "fan_on" or "fan" end
  return nil
end
function M.actorArg(o)
  if o.kind == "ice" then return { o.def.w or 48, o.def.d or 48 } end
  return nil
end

-- levers: `fans = { ids }` switch those fans (on <-> off)
function M.act(st, def)
  local n = 0
  for _, id in ipairs(def.fans or {}) do
    local o = st.byId[id]
    if o and o.kind == "fan" and not o.dead then
      o.on = not o.on
      n = n + 1
      M.stats.fanToggles = M.stats.fanToggles + 1
      local Obst = require("src.colosseum.plus.hm.HmObstacles")
      Obst.refreshModel(st, o)
      log(("fan %s %s"):format(id, o.on and "ON" or "OFF"))
    end
  end
  return n
end

-- the extra actors (wind strips, steam jets) in the field's list
local function listActor(st, a)
  local f = st.f
  for _, x in ipairs(f.npcs) do if x == a then return end end
  f.npcs[#f.npcs + 1] = a
end
local function extra(st, o, which, model, yaw)
  if o[which] or not (model and model.mesh) then return o[which] end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(model, nil, o.x, o.y, o.z, yaw or 0)
  a.radius = 0
  a.hmObstacle = o
  o[which] = a
  return a
end

-- something in the way of a slide (people, our own blocking obstacles: the walls are the collision's)
local function personAt(st, x, z, y)
  for _, n in ipairs(st.f.npcs or {}) do
    if not n.hmObstacle and not n.hidden and n.x and math.abs((n.y or 0) - (y or 0)) < 12 and n ~= st.f.player and n ~= st.f.partner then
      if (n.x - x) ^ 2 + (n.z - z) ^ 2 < M.PERSON_R ^ 2 then return n end
    end
  end
  return nil
end

local function move(st, f, p, tx, tz)
  local coll = st.coll or f.coll
  local rx, rz = tx, tz
  if coll and coll.pushWalls then rx, rz = coll:pushWalls(tx, p.y or 0, tz, M.WES_R, 17) end
  return rx, rz
end

-- per frame (HmObstacles.update), after the field moved Wes
function M.update(session, f, st, dt)
  local p = f.player
  if not p then return end
  local idle = session.field:idle(f) and not st.climb
  local anyIce, anyFan, anyVent = false, false, false
  for _, o in ipairs(st.list) do
    if o.kind == "ice" then anyIce = true elseif o.kind == "fan" then anyFan = true elseif o.kind == "vent" then anyVent = true end
  end
  -- VENTS: the cycle, the steam, a STRENGTH boulder capping it, Wes thrown out
  if anyVent then
    for _, o in ipairs(st.list) do
      if o.kind == "vent" and o.alive then
        o.t = (o.t or 0) + dt
        if not o.capped then
          for _, b in ipairs(st.list) do
            if b.kind == "boulder" and b.alive and not b.move and (b.x - o.x) ^ 2 + (b.z - o.z) ^ 2 < M.CAP_R ^ 2 then
              o.capped = true
              M.stats.capped = M.stats.capped + 1
              if o.def.flag and session.store and session.store.setFlag then pcall(session.store.setFlag, session.store, o.def.flag, true) end
              log("vent " .. o.id .. " capped by boulder " .. b.id)
            end
          end
        end
        local fire = M.firing(o, o.t)
        if fire ~= o.fire then
          o.fire = fire
          if st.coll then st.coll:setDyn("g11_" .. o.id, fire and { x = o.x, z = o.z, r = (o.def.r or 8) } or nil) end
        end
        local jet = extra(st, o, "jet", M.jetModel(f, o.def.r or 8), 0)
        if jet then listActor(st, jet); jet.hidden = not fire; jet.facing = (jet.facing or 0) + dt * 90 end
        if fire then
          local r = (o.def.r or 8) + M.WES_R + 1
          local dx, dz = p.x - o.x, p.z - o.z
          local dd = sqrt(dx * dx + dz * dz)
          if dd < r and math.abs((p.y or 0) - (o.y or 0)) < 8 then
            if dd < 0.01 then dx, dz, dd = 0, 1, 1 end
            local nx, nz = move(st, f, p, o.x + dx / dd * (r + 2), o.z + dz / dd * (r + 2))
            p.x, p.z = nx, nz
            if st.slide then st.slide = nil end
            if not o.hitT or o.t - o.hitT > 0.6 then
              o.hitT = o.t
              M.stats.ventHits = M.stats.ventHits + 1
              pcall(function() require("src.colosseum.plus.hm.HmAnim").dust(f, { o.x, o.y, o.z }) end)
            end
          end
        end
      end
    end
  end
  -- FANS: the wind strip, the push
  if anyFan then
    st.fanT = (st.fanT or 0) + dt
    st.gustT = (st.gustT or 0) + dt -- cpsalv2: the timed gusts' clock (never reset: the cycle stays even)
    for _, o in ipairs(st.list) do
      if o.kind == "fan" then
        if o.def.off and st.fanT > 0.5 and not o.dead and session.field:cond(o.def.off, f) then
          o.on, o.dead = false, true
          local Obst = require("src.colosseum.plus.hm.HmObstacles")
          if o.def.housing ~= false then Obst.refreshModel(st, o) end -- cpsalv2: (a hidden housing is not rebuilt)
        end
        -- cpsalv2: a TIMED fan (`period` / `burst` / `phase`, as a vent's cycle) gusts on and off; `housing = false` hides its
        -- housing (a sandstorm has no machine); `tint` colours its streaks
        if o.def.period and not o.dead then o.on = M.firing(o, st.gustT) end
        if o.def.housing == false and o.actor then o.actor.hidden = true end
        local w = extra(st, o, "wind", M.windModel(f, o.def.len or 120, o.def.w or 40, o.def.tint), o.def.f or 0) -- cpsalv2: + tint
        if w then listActor(st, w); w.hidden = not o.on end
        if o.on and idle and M.inFan(o, p.x, p.z, p.y) and not M.inLee(o, p.x, p.z) then -- cpsalv2: + the shelters' lee
          local _, _, dx, dz = M.fanLocal(o, p.x, p.z)
          local sp = o.def.speed or M.FAN_SPEED
          local nx, nz = move(st, f, p, p.x + dx * sp * dt, p.z + dz * sp * dt)
          p.x, p.z = nx, nz
          M.stats.fanPushes = M.stats.fanPushes + 1
        end
      end
    end
    if st.fanT > 0.5 then st.fanT = 0 end
  end
  -- ICE: start a slide the way Wes set off; slide until stopped
  if anyIce then
    local function iceUnder(x, z, y) for _, o in ipairs(st.list) do if o.kind == "ice" and M.onIce(o, x, z, y) then return o end end return nil end
    local s = st.slide
    if s and not idle then st.slide = nil; s = nil end
    if s then
      local tx, tz = s.x + s.dx * M.SLIDE_SPEED * dt, s.z + s.dz * M.SLIDE_SPEED * dt
      local rx, rz = move(st, f, p, tx, tz)
      local blocked = (rx - tx) ^ 2 + (rz - tz) ^ 2 > 0.04
      local who = personAt(st, rx + s.dx * 5, rz + s.dz * 5, p.y)
      if who then blocked = true; rx, rz = s.x, s.z end
      p.x, p.z, p.facing = rx, rz, s.yaw
      s.x, s.z = rx, rz
      s.dist = (s.dist or 0) + M.SLIDE_SPEED * dt
      if blocked or not iceUnder(rx, rz, p.y) or s.dist > 2000 then
        st.slide = nil
        M.stats.slideStops = M.stats.slideStops + 1
        log(("slide stop at %.0f %.0f (%s)"):format(rx, rz, blocked and "blocked" or "off the ice"))
      end
    elseif idle and iceUnder(p.x, p.z, p.y) and st.lastX then
      local mx, mz = p.x - st.lastX, p.z - st.lastZ
      if mx * mx + mz * mz > 0.04 then
        local dx, dz, yaw = M.cardinal(mx, mz)
        st.slide = { dx = dx, dz = dz, yaw = yaw, x = p.x, z = p.z, dist = 0 }
        M.stats.slides = M.stats.slides + 1
      end
    end
  end
  st.lastX, st.lastZ = p.x, p.z
end

return M
