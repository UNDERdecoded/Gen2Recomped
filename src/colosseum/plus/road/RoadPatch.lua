-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 4: the DRIVABLE TEST PATCH (OR-R1 feasibility,
-- COLOSSEUM_PLUS.md 15.10.1). Not content: a proof that the plan's pieces
-- work inside the port's real field.
--
-- A + room whose data has `road = "<patch>"` (rooms/road_test.lua) loads its
-- base disc room as usual, then this module swaps in, for as long as the room
-- stays loaded:
--   * the room mesh  -> ORIGINAL generated terrain chunks (road/Terrain:
--     2,048 u chunks, 65 x 65 heights) drawn as .cmdl meshes;
--   * the collision  -> road/TerrainCollision (the FieldCollision methods), so
--     Wes ON FOOT walks the open desert with the field's own movement (OR6);
--   * the sky / light -> the real clock's phase (OR7; dev override
--     colosseum_plus/dev/clock.txt "HH:MM"), the clean-remaster light set;
--   * a RIDE mode: the disc's journey rider model (World34's bike_hizuki /
--     bike_pokemon by the same flag rule, by reference) seated by Rider35's
--     constraints, driven by pad / keyboard (steer, throttle, brake, boost),
--     a chase camera on the field's own camera, ride steps (1 per 120 u).
--   * GET OFF anywhere when slow (E / Enter / pad X), GET ON within 24 u of the
--     parked bike (same buttons).
-- The base room's NPC rows / script are not loaded (a + room), its props are
-- hidden, and everything is restored by the next room load.
--
-- ROUND 5 (OR-R1): a + room with a `segment` (rooms/road_r1.lua) is a REAL
-- ROAD SEGMENT between two disc places: streamed, textured terrain
-- (road/RoadStream, road/Terrain, road/TerrainTex), its two ends lead to the
-- places' world-map arrival entries (road/RoadNet's travel seam brings Wes
-- here from DRIVE), the ride feel (road/RideFx: slope pitch / roll, lean,
-- a rider-less parked bike, the journey's dust), the clock's light AND fog
-- handed to the gfx pipeline as this room's light record, biome encounters
-- off the bike + stops (road/RoadZones), and the spot saved in the + state
-- (on foot, or the parked bike) so CONTINUE puts Wes back where he stopped.

local Terrain = require("src.colosseum.plus.road.Terrain")
local TColl = require("src.colosseum.plus.road.TerrainCollision")

local R = {}
R.ROAD_STEP_U = 120     -- OR-D8 default
R.CRUISE = 300          -- u/s (15.2)
R.BOOST = 420
R.REVERSE = 70
R.ACCEL, R.BRAKE, R.DRAG = 190, 420, 0.32
R.GRIP = { [1] = 0.7, [2] = 0.9, [3] = 1.0 } -- top-speed factor: sand, hardpan, road
R.GRIP[4], R.GRIP[6], R.GRIP[7], R.GRIP[8] = 0.8, 0.5, 0.75, 0.8 -- ROAD round 1: rock, shallow water / ford (15.2: x0.5), dry wash, oasis green
R.TURN = 1.7            -- rad/s at speed
R.GET_OFF_SPEED = 40
R.GET_ON_DIST = 24
R.RIDER_YAW = 0         -- the journey rider model faces +z like the field (checked in the real app: -90 shows it side-on)
R.CHUNKS = { { -1, 0 }, { 0, 0 }, { -1, 1 }, { 0, 1 }, { -1, 2 }, { 0, 2 } } -- 4,096 x 6,144 u
R.state = nil
R.stats = { enters = 0, exits = 0, mounts = 0, dismounts = 0 }

-- ---- the clock (OR7) -----------------------------------------------------------------
R.PHASES = {
  -- name, start minute, sky top, sky low (clear), ambient, sun dir (toward the light), sun colour
  { "night", 0, { 0.11, 0.14, 0.25 }, { 0.18, 0.17, 0.22 }, { 0.16, 0.17, 0.24 }, { -0.2, 0.75, -0.62 }, { 0.16, 0.2, 0.3 } },
  { "dawn", 300, { 0.56, 0.64, 0.78 }, { 0.85, 0.66, 0.54 }, { 0.42, 0.38, 0.38 }, { 0.92, 0.22, 0.32 }, { 0.8, 0.58, 0.43 } },
  { "day", 420, { 0.62, 0.76, 0.9 }, { 0.85, 0.82, 0.77 }, { 0.48, 0.47, 0.46 }, { 0.3, 0.86, 0.42 }, { 0.62, 0.59, 0.54 } },
  { "dusk", 1020, { 0.43, 0.44, 0.66 }, { 0.79, 0.6, 0.53 }, { 0.38, 0.33, 0.36 }, { -0.92, 0.22, 0.3 }, { 0.75, 0.45, 0.28 } },
  { "night", 1170, { 0.11, 0.14, 0.25 }, { 0.18, 0.17, 0.22 }, { 0.16, 0.17, 0.24 }, { -0.2, 0.75, -0.62 }, { 0.16, 0.2, 0.3 } },
}
R.BLEND_MIN = 20
-- round 5: fog per phase (start, end in u): 15.9.2's table pulled in to the streamed rings (~7,000 u)
R.FOG = { night = { 900, 5200 }, dawn = { 1800, 6400 }, day = { 2600, 7400 }, dusk = { 1800, 6400 } }

R._clock = { t = -1 }
function R.clockMinutes()
  -- read once a second (the dev file is a disk read; the real clock is cheap)
  local now = love and love.timer and love.timer.getTime() or os.clock()
  local c = R._clock
  if now - c.t < 1 and c.minute then return c.minute, c.dev end
  c.t = now
  c.minute, c.dev = nil, false
  if love and love.filesystem and require("src.colosseum.plus.PlusMode").editorEnabled() then
    local ok, s = pcall(love.filesystem.read, "colosseum_plus/dev/clock.txt")
    local h, m
    if ok and type(s) == "string" then h, m = s:match("^%s*(%d+):(%d+)") end
    if h and m then c.minute, c.dev = (tonumber(h) % 24) * 60 + tonumber(m) % 60, true end
  end
  if not c.minute then
    local t = os.date("*t")
    c.minute = t.hour * 60 + t.min + (t.sec or 0) / 60
  end
  return c.minute, c.dev
end

local function lerp3(a, b, u) return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u } end

-- the light set for a minute of the day: phase name, sky, lights { amb, inf }
function R.lightAt(minute)
  local P = R.PHASES
  local cur, nxt = P[1], P[2]
  for i = 1, #P do if minute >= P[i][2] then cur, nxt = P[i], P[i + 1] or P[1] end end
  local nstart = nxt[2] > cur[2] and nxt[2] or nxt[2] + 1440
  local u = 0
  if minute > nstart - R.BLEND_MIN then u = (minute - (nstart - R.BLEND_MIN)) / R.BLEND_MIN end
  u = math.max(0, math.min(1, u))
  local sky = lerp3(cur[3], nxt[3], u)
  local low = lerp3(cur[4], nxt[4], u)
  local amb = lerp3(cur[5], nxt[5], u)
  local dir = lerp3(cur[6], nxt[6], u)
  local l = math.sqrt(dir[1] ^ 2 + dir[2] ^ 2 + dir[3] ^ 2)
  dir = { dir[1] / l, dir[2] / l, dir[3] / l }
  local col = lerp3(cur[7], nxt[7], u)
  local fa, fb = R.FOG[cur[1]], R.FOG[nxt[1]]
  local fog = { fa[1] + (fb[1] - fa[1]) * u, fa[2] + (fb[2] - fa[2]) * u, low[1], low[2], low[3] }
  return { phase = u > 0.5 and nxt[1] or cur[1], sky = sky, low = low, fog = fog,
    lights = { amb = amb, inf = { { dir[1], dir[2], dir[3], col[1], col[2], col[3] } } } }
end

-- round 5: the light set as a gfx light record (GfxLights' shape: amb, inf, fog), so the
-- next-gen pipeline (REMASTER) lights and fogs the road with the clock, not the base room
function R.gfxRec(light)
  local l = light.lights.inf[1]
  return { amb = { light.lights.amb[1], light.lights.amb[2], light.lights.amb[3] },
    inf = { { l[1], l[2], l[3], l[4], l[5], l[6] } }, pts = {}, spots = {},
    fog = { start = light.fog[1], stop = light.fog[2], light.fog[3], light.fog[4], light.fog[5] }, plusRoad = true }
end

function R.installGfx()
  local ok, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  if not ok or type(GL) ~= "table" or GL._plusRoad then return end
  GL._plusRoad = true
  local o = GL.forOwner
  function GL.forOwner(owner, kind, ...)
    local st = R.state
    if st and st.gfx and kind == "field" and (owner == st.f or (type(owner) == "table" and owner.f == st.f)) then return st.gfx end
    return o(owner, kind, ...)
  end
end

-- ---- input ---------------------------------------------------------------------------
R.INPUT9 = true -- road9
local function pads()
  local ok, sticks = pcall(love.joystick.getJoysticks)
  local out = {}
  if ok then for _, j in ipairs(sticks) do if j:isGamepad() then out[#out + 1] = j end end end
  return out
end

-- FIX-PLUS round 1 (user 2026-12-20: "left / right steering is inverted" on the motorbike, pad, keyboard and touch):
-- the bike's heading turns LEFT as it grows (forward = (sin h, cos h); the chase camera's right is (-cos h, sin h)), so a
-- device's right (+1: D / Right / stick or d-pad right / the touch stick pushed right) must lower it. The devices are
-- read as before (RideInput9: + = right) and flipped here; R.inject (harness / tests) keeps the heading's own sign.
R.STEER_SIGN = -1
function R.readRide(f)
  if R.INPUT9 then -- road9: every device (pads known or not, keyboard, touch stick + buttons): road/RideInput9
    local okI, s1, t1, b1, bo1, a1 = pcall(require("src.colosseum.plus.road.RideInput9").read, f)
    if okI then
      s1 = (s1 or 0) * R.STEER_SIGN -- fix-plus 1: the devices' right (+1) turns the bike right (see R.STEER_SIGN)
      local inj = R.inject
      if inj then s1, t1, b1, bo1, a1 = inj.steer or s1, inj.throttle or t1, inj.brake or b1, inj.boost or bo1, inj.act or a1 end
      return s1, t1, b1, bo1, a1
    end
  end
  local k = love.keyboard.isDown
  local steer, throttle, brake, boost, act = 0, 0, 0, false, false
  if k("a") or k("left") then steer = steer - 1 end
  if k("d") or k("right") then steer = steer + 1 end
  if k("w") or k("up") then throttle = 1 end
  if k("s") or k("down") then brake = 1 end
  if k("lshift") or k("rshift") then boost = true end
  if k("e") or k("return") then act = true end
  for _, j in ipairs(pads()) do
    local lx = j:getGamepadAxis("leftx")
    if math.abs(lx) > 0.15 then steer = lx end
    local rt, lt = j:getGamepadAxis("triggerright"), j:getGamepadAxis("triggerleft")
    if rt > 0.05 then throttle = math.max(throttle, rt) end
    if lt > 0.05 then brake = math.max(brake, lt) end
    if j:isGamepadDown("dpleft") then steer = -1 elseif j:isGamepadDown("dpright") then steer = 1 end
    if j:isGamepadDown("a") then boost = true end
    if j:isGamepadDown("x") then act = true end
  end
  steer = steer * R.STEER_SIGN -- fix-plus 1 (see R.STEER_SIGN)
  local inj = R.inject -- harness / tests: { steer, throttle, brake, boost, act }
  if inj then steer, throttle, brake, boost, act = inj.steer or steer, inj.throttle or throttle, inj.brake or brake, inj.boost or boost, inj.act or act end
  return math.max(-1, math.min(1, steer)), throttle, brake, boost, act
end

-- ---- enter / exit --------------------------------------------------------------------
local function noop() end

function R.enter(session, f)
  local def = f.rec.plusRoom
  if type(def.segment) == "table" then return R.enterSegment(session, f, def) end
  local t0 = love.timer.getTime()
  local st = { f = f, rec = f.rec, session = session, mode = "ride", v = 0, heading = 0, odometer = 0, rideSteps = 0,
    boostT = 3, chunks = {}, meshes = {}, actors = {}, edge = false, grace = 0 }
  local seed = tonumber(def.seed) or 4
  -- terrain chunks
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, c in ipairs(R.CHUNKS) do
    local ch = Terrain.chunk(c[1], c[2], seed)
    st.chunks[c[1] .. "," .. c[2]] = ch
    local mesh = CmdlMesh.fromBytes(ch.bytes)
    st.meshes[#st.meshes + 1] = mesh
    ch.bytes = nil
    x0, z0 = math.min(x0, ch.x0), math.min(z0, ch.z0)
    x1, z1 = math.max(x1, ch.x0 + Terrain.CHUNK), math.max(z1, ch.z0 + Terrain.CHUNK)
  end
  st.bounds = { x0 + 40, z0 + 40, x1 - 40, z1 - 40 }
  st.coll = TColl.new(st.chunks, st.bounds)
  st.coll.floorMin, st.coll.floorMax = { x0, 0, z0 }, { x1, 0, z1 }
  st.buildMs = (love.timer.getTime() - t0) * 1000
  -- swap the field's room for the terrain (the base room's mesh is released now; the next
  -- room load releases the terrain through f.room)
  st.orig = { props = f.props, far = f.far, draw3d = rawget(f, "draw3d"), occ = f.occ }
  if f.room then pcall(f.room.release, f.room) end
  local meshes = st.meshes
  f.room = {
    terrain = true,
    draw = function(_, vp, opts)
      local o = {}
      for k, v in pairs(opts or {}) do o[k] = v end
      o.lights = o.lights or (R.state and R.state.light and R.state.light.lights)
      local n = 0
      for _, m in ipairs(meshes) do n = n + (m:draw(vp, o) or 0) end
      return n
    end,
    release = function() for _, m in ipairs(meshes) do pcall(m.release, m) end end,
    parts = {},
  }
  f.occ = nil
  f.coll = st.coll
  f.triggerList = {}
  f.touching = {}
  -- the base room's props (doors) stay loaded but are not drawn (R.draw3d leaves them out)
  f.far = 14000
  -- props: ORIGINAL rocks (the round-4 Blender model) beside the road, with circle colliders
  local content = session.watcher.content
  local MI = require("src.colosseum.plus.PlusModelImport")
  local Actor = require("src.colosseum.field.FieldActor")
  local okR, rockM = pcall(MI.fieldModel, f, "plus:test_rock", content)
  if okR and rockM and rockM.mesh then
    local n = 0
    for zz = 300, 5900, 260 do
      n = n + 1
      local side = (n % 2 == 0) and 1 or -1
      local x = Terrain.roadX(zz) + side * (170 + (n * 97) % 420)
      local y = st.coll:sample(x, zz)
      local a = Actor.new(rockM, nil, x, y - 1, zz, (n * 53) % 360)
      a.radius = 0 -- the circle collider below does the blocking (TerrainCollision)
      st.actors[#st.actors + 1] = a
      st.coll:addCircle(x, zz, 9)
    end
  end
  -- the rider (World34's model by the same flag rule), seated by Rider35
  local EvI = require("src.colosseum.Ev34Import")
  local name = (f.flags and f.flags:test(EvI.TRAVEL.RIDER_FLAG)) and EvI.TRAVEL.RIDER_ON or EvI.TRAVEL.RIDER_OFF
  local rec = f:modelRec(name, EvI.TRAVEL.ARCHIVE) or f:modelRec(EvI.TRAVEL.RIDER_OFF, EvI.TRAVEL.ARCHIVE)
  if rec then
    local m = Actor.model(f, rec)
    if m.mesh then
      local a = Actor.new(m, nil, 0, 0, 0, 0)
      a.clip, a.clipIx, a.frame, a.role = Actor.clip(m, 1) or false, 1, 0, "ride"
      a.radius = 7
      st.rider, st.riderName = a, name
      local okS, seated = pcall(require("src.colosseum.field.Rider35").attach, { rider = a, riderName = name }, f)
      st.seated = okS and seated or false
    end
  end
  st.riderErr = st.rider == nil and ("no rider model " .. tostring(name)) or nil
  -- the actors join the field's own list (shadows, LOD, Wes bumps into the parked bike)
  for _, a in ipairs(st.actors) do f.npcs[#f.npcs + 1] = a end
  if st.rider then f.npcs[#f.npcs + 1] = st.rider end
  -- start on the road, riding north (+z)
  local p = f.player
  local z = 260
  st.x, st.z = Terrain.roadX(z), z
  st.y = st.coll:sample(st.x, st.z)
  st.heading = 0
  p.x, p.y, p.z, p.facing = st.x, st.y, st.z, 0
  f.camTarget = { p.x, p.y + 9, p.z }
  f.camYaw, f.camPitch, f.camDist = math.pi, 0.32, 95
  f.draw3d = R.draw3d
  R.setMode(st, "ride")
  R.state = st
  R.stats.enters = R.stats.enters + 1
  st.enterMs = (love.timer.getTime() - t0) * 1000
  pcall(function() require("src.core.Logger").info("colosseum+ road patch: %d chunks (%.0f ms build, %.0f ms enter), rider %s seated %s",
    #meshes, st.buildMs, st.enterMs, tostring(st.riderName), tostring(st.seated)) end)
  return st
end

-- ---- round 5: a ROAD SEGMENT room -----------------------------------------------------
-- roadkit1 (seen in R13's METEOR SCAR: the camera stood in the bowl's side and showed the land from below): the way from Wes to the camera is
-- kept clear of the land, on foot and by bike: the camera tips up as little as it takes, then comes nearer. Eased, in quickly, out slowly.
R.CAM_OVER = 7
-- roaddress1: the cliff faces set before a valley's wall (roadkit.cliff_*) count as land for it (the camera stood inside them)
function R.camCliffs(st, x, z, r)
  local n = #(st.decor or {})
  if st.camCliffN ~= n then
    st.camCliffN, st.camCliff = n, {}
    for _, a in ipairs(st.decor or {}) do
      if type(a.pieceRef) == "string" and a.pieceRef:find("roadkit.cliff_", 1, true) then
        local i = a.m and a.m.piece and a.m.piece.info
        local s = tonumber(a.decScale) or 1
        local b0, b1 = i and i.bmin or { -66, -14, -26 }, i and i.bmax or { 66, 196, 36 }
        local f = math.rad(a.facing or 0)
        st.camCliff[#st.camCliff + 1] = { x = a.x, z = a.z, sx = math.sin(f), cz = math.cos(f), w = math.max(-b0[1], b1[1]) * s * 0.92, d = b1[3] * s + 3, top = a.y + b1[2] * s }
      end
    end
  end
  local out
  for _, q in ipairs(st.camCliff) do local dx, dz = q.x - x, q.z - z; if dx * dx + dz * dz < (r + q.w) ^ 2 then out = out or {}; out[#out + 1] = q end end
  return out
end
function R.camClear(st, c, yaw, pitch, dist)
  local coll = st.coll
  local near = R.camCliffs(st, c[1], c[3], dist)
  if near then
    local land = coll
    coll = { sample = function(_, x, z)
      local h = land:sample(x, z)
      for i = 1, #near do
        local q = near[i]
        local dx, dz = x - q.x, z - q.z
        local n, t = dx * q.sx + dz * q.cz, dx * q.cz - dz * q.sx
        if n > -30 and n < q.d and t > -q.w and t < q.w and q.top > h then h = q.top end
      end
      return h
    end }
  end
  local sy, cy = math.sin(yaw), math.cos(yaw)
  local function reach(p, dist) -- how far out the ray is over the land
    local sp, cp = math.sin(p), math.cos(p)
    local n = 12
    for i = 2, n do
      local d = dist * i / n
      if c[2] + sp * d < coll:sample(c[1] + sy * cp * d, c[3] + cy * cp * d) + R.CAM_OVER * math.min(1, i / 6) then return dist * (i - 1) / n end
    end
    return dist
  end
  local up, best = 0, reach(pitch, dist)
  if best < dist then
    for k = 1, 8 do local p = pitch + k * 0.11; if p > 1.25 then break end; local r = reach(p, dist); if r > best + 1 then up, best = p - pitch, r end; if best >= dist then break end end
  end
  local a, b = st.camUp or up, st.camIn or (dist - best)
  local wantIn = dist - best
  st.camUp = a + (up - a) * (up > a and 0.35 or 0.06)
  st.camIn = wantIn > b and wantIn or b + (wantIn - b) * 0.08
  if st.camUp < 0.002 then st.camUp = 0 end
  if st.camIn < 0.05 then st.camIn = 0 end
  local p2, d2 = pitch + st.camUp, math.max(24, dist - st.camIn)
  -- smallbugs (R1 at 900, 10400: for a moment the camera stood under a steep rock edge while it eased): never past the point where the way there is shut
  do local r = reach(p2, d2); if r < d2 then d2 = math.max(24, r); st.camIn = math.max(st.camIn, dist - d2) end end
  -- (while it eases it may still be short: straight up over the ground then)
  local y = c[2] + math.sin(p2) * d2
  local g = coll:sample(c[1] + sy * math.cos(p2) * d2, c[3] + cy * math.cos(p2) * d2) + 4
  if y < g then p2 = math.min(1.3, math.asin(math.max(-1, math.min(1, (g - c[2]) / d2)))) end
  return p2, d2
end
R.GATE = 1000        -- round 6: u from a segment's end: the GATE (road/RoadGate); crossing it hands off to the place
R.SPAWN_IN = 1150    -- u from the end where Wes starts riding in (just outside the gate, riding away)
R.WORKER = true      -- round 6: terrain chunks built on a love.thread (road/RoadWorker)
R.HOLD_MAX = 2.0     -- round 6: s the fade-in may be held for the near ring
R.SPOT_EVERY = 1.0   -- s between two spot records in the + state (stopped / on foot)

local function placeTitle(e) return e.title or e.place end

function R.enterSegment(session, f, def)
  local t0 = love.timer.getTime()
  -- round 6: where the enter's main-thread time goes (logged; the harness reads st.prof)
  local prof, tl = {}, t0
  local function mark(name) local t = love.timer.getTime(); prof[#prof + 1] = ("%s %.0f"):format(name, (t - tl) * 1000); tl = t; R.yieldPoint(name); tl = love.timer.getTime() end -- road9: a staged enter may go on next frame here
  local RS = require("src.colosseum.plus.road.RoadStream")
  local Net = require("src.colosseum.plus.road.RoadNet")
  local Fx = require("src.colosseum.plus.road.RideFx")
  -- round 6: the segment heads the way the world map shows (road/RoadFrame)
  local frame = require("src.colosseum.plus.road.RoadFrame").of(def, f)
  do local okRM, d2 = pcall(require("src.colosseum.plus.road.RoadMore1").forSave, def, session.store); if okRM and d2 then def = d2 end end -- roadkit1: a new valley / site stays away from an outpost that stood there before it
  pcall(function() require("src.colosseum.plus.road.RoadOffroad1").keep(def) end) -- offroad1: the room's placements the off-road shaping keeps clear (road/RoadOffroad1)
  do local okB, eB = pcall(function() require("src.colosseum.plus.road.RoadBore11").plan(def) end); if not okB then require("src.colosseum.plus.road.RoadBore11").stats.err = tostring(eB) end end -- build11: the road's tunnels / walk-in caves (road/RoadBore11)
  local seg = Terrain.segment(def.segment, frame)
  local stream = RS.new(seg)
  local st = { f = f, rec = f.rec, session = session, mode = "ride", v = 0, heading = 0, odometer = 0, rideSteps = 0,
    boostT = 3, chunks = stream.grids, meshes = {}, actors = {}, edge = false, grace = 0, isSegment = true,
    seg = seg, segDef = def.segment, stream = stream, pitch = 0, roll = 0, spotT = 0 }
  st.frame = frame
  if R._entering and R._entering.f == f then R._entering.st = st end -- road9 (a staged enter cut short releases what it made)
  st.bounds = { seg.lx0 + 40, seg.lz0 + 60, seg.lx1 - 40, seg.lz1 - 60, frame = frame }
  st.coll = TColl.newStream(stream, st.bounds)
  st.coll.floorMin, st.coll.floorMax = { seg.x0, 0, seg.z0 }, { seg.x1, 0, seg.z1 }
  local roadRec = Net.record(session.store)
  st.odometer, st.rideSteps = roadRec.odometer or 0, roadRec.rideSteps or 0
  -- where: driven in from a place (RoadNet's DRIVE), a saved spot (CONTINUE), or the room's entry
  local drive = Net.lastDrive
  Net.lastDrive = nil
  local spot = roadRec.spot
  local startEnd
  -- ROAD round 1: a room entry past the two ends (3+: FLY to a camp, back from a stop's + room) puts Wes there
  -- ON FOOT; the bike stays where it was parked on this road (the saved spot), else it waits at the entry
  -- (the requested entry: Field:spawn finds road-unit entries off the base room's floor and leaves entryIx nil)
  local want = f._plusEntryWanted or f.entryIx or 1
  local ent = want >= 3 and type(def.entries) == "table" and def.entries[want] or nil
  if drive and drive.road == f.rec.name then startEnd = drive.start; st.cameFrom = drive.from
  elseif type(spot) == "table" and spot.room == f.rec.name and type(spot.bx) == "number" then st.restored = spot; st.entryArrive = ent
  elseif ent then
    st.entryArrive = ent
    st.restored = { bx = ent[1] + 24, bz = ent[3], bh = 0, mode = "ride", entry = f.entryIx }
    local lz = math.max(R.GATE + 60, math.min(seg.length - R.GATE - 60, ent[3]))
    st.restored.bh = frame:headingToLocal(seg.roadHeading(lz))
    spot = st.restored
  else startEnd = (f.entryIx == 2) and "b" or "a" end
  -- round 6: spots are kept in ROAD units (a frame turned by a newer map read keeps them valid)
  if st.restored then
    local lx, lz = spot.bx, math.max(R.GATE + 60, math.min(seg.length - R.GATE - 60, spot.bz))
    st.x, st.z = frame:toWorld(lx, lz)
    st.heading = frame:headingToWorld(spot.bh or 0)
    st.cameFrom = spot.from
  elseif startEnd == "b" then
    local z = seg.length - R.SPAWN_IN
    st.x, st.z = seg.roadPoint(z); st.heading = seg.roadHeading(z, true)
  else
    local z = R.SPAWN_IN
    st.x, st.z = seg.roadPoint(z); st.heading = seg.roadHeading(z)
  end
  st.startEnd = startEnd
  if not st.cameFrom then st.cameFrom = startEnd == "b" and def.segment.b.place or def.segment.a.place end
  st.y = st.coll:sample(st.x, st.z)
  -- terrain near the start, behind the fade (round 6: built by a worker thread; the field's fade
  -- is held black until the near ring is up, at most R.HOLD_MAX s - no frame does the building)
  if R.WORKER then stream:useWorker() end
  stream:warm(st.x, st.z)
  mark("frame+grid+worker")
  st.holdT = 0
  if stream.worker and f.events and not f.events.phase then f.events.phase, f.events.fade = "in", 1 end
  st.buildMs = (love.timer.getTime() - t0) * 1000
  st.orig = { props = f.props, far = f.far, draw3d = rawget(f, "draw3d"), occ = f.occ }
  -- ROAD round 1: the ORRE LOOK from the asset library (road/RoadDecor): town impostors of disc pieces,
  -- gate flanks, roadside rocks, stop decor - placed now (behind the held fade); and the rivers' water /
  -- bridges (road/RoadRiver + plus/water/DiscWater: the disc's own animated water)
  st.gateZ = R.GATE
  st.decor = {}
  local Decor = require("src.colosseum.plus.road.RoadDecor")
  do local okV, eV = pcall(require("src.colosseum.plus.road.RoadVista").build, st, f, session); if not okV then st.vistaErr = tostring(eV) end end -- ROAD round 2: the real destination rooms
  R.yieldPoint("vista") -- road9
  local okD, pieceEnds = pcall(Decor.build, st, f, session)
  if not okD then st.decorErr = tostring(pieceEnds); pieceEnds = nil end
  for k in pairs(st.vista or {}) do pieceEnds = pieceEnds or {}; pieceEnds[k] = true end -- ROAD round 2: no box impostor where the real place stands
  mark("decor")
  do local okB, eB = pcall(require("src.colosseum.plus.road.RoadBiomeFx").build, st, f, session); if not okB then st.biomeErr = tostring(eB) end end -- road3: biome / seabed / volcano / lava / decals (road/RoadBiomeFx)
  do local okEn, eEn = pcall(require("src.colosseum.plus.road.RoadEntrances").pieces, st, f, session); if not okEn then st.mouthErr = tostring(eEn) end end -- road7: the cave mouths' boulders / lantern / sign (road/RoadEntrances)
  do local okF, eF = pcall(require("src.colosseum.plus.road.RoadFalls").build, st, f, session); if not okF then st.fallsErr = tostring(eF) end end -- road7: the waterfalls' rocks, footbridges, fx state (road/RoadFalls)
  do local okO1, eO1 = pcall(require("src.colosseum.plus.road.RoadOffroad1").build, st, f, session); if not okO1 then st.offroadErr = tostring(eO1) end end -- offroad1: the roadside dressing in clusters, landmarks, pylons (road/RoadOffroad1)
  do local okM, eM = pcall(require("src.colosseum.plus.road.RoadMerge").build, st); if not okM then st.mergeErr = tostring(eM) end end -- road4: static decor baked into one mesh per cell / model (road/RoadMerge)
  local okW, wm = pcall(require("src.colosseum.plus.road.RoadRiver").meshes, f, seg)
  st.waterMeshes = okW and wm or {}
  if not okW then st.waterErr = tostring(wm) end
  do local okRb, rb = pcall(function() if seg.sea or seg.seabed then return nil end; return require("src.colosseum.plus.road.RoadRibbon").build(seg) end); st.waterMeshes.ribbon = okRb and rb or nil; if not okRb then st.ribbonErr = tostring(rb) end end -- (ROAD round 2: no road at sea)
  mark("water")
  -- round 6: the gates + town impostors at both ends (road/RoadGate)
  local Gate = require("src.colosseum.plus.road.RoadGate")
  local okG, gates = true, {}; if not (seg.sea or seg.seabed) then okG, gates = pcall(Gate.build, seg, def.segment, R.GATE, pieceEnds) end -- (ROAD round 2: no gates at sea)
  st.gates = okG and gates or {}
  st.gateErr = not okG and tostring(gates) or nil
  if not (seg.sea or seg.seabed) then pcall(Gate.colliders, st.coll, seg, R.GATE) end -- (ROAD round 2: no gates at sea)
  local gateMeshes = st.gates
  do local okEn, mEn = pcall(require("src.colosseum.plus.road.RoadEntrances").build, st); if okEn and mEn then gateMeshes[#gateMeshes + 1] = mEn elseif not okEn then st.mouthErr = tostring(mEn) end end -- road7: the cave mouths (drawn and released with the gates)
  mark("gates")
  if f.room then pcall(f.room.release, f.room) end
  f.room = {
    terrain = true,
    draw = function(_, vp, opts)
      local o = {}
      for k, v in pairs(opts or {}) do o[k] = v end
      o.lights = o.lights or (R.state and R.state.light and R.state.light.lights)
      if o.view then require("src.colosseum.render.gfx.GfxScene64").ahead(function(_, view, list) -- droid604: all of the land below goes into the depth-only pass before the first of it is shaded
        stream:ahead604(view, list)
        for _, gm in ipairs(gateMeshes) do list[#list + 1] = gm.mesh end
        local wz = R.state and R.state.waterMeshes
        if wz and wz.ribbon then list[#list + 1] = wz.ribbon end
        if wz and wz.bridges then list[#list + 1] = wz.bridges end
      end) end
      local n = stream:draw(vp, o)
      for _, gm in ipairs(gateMeshes) do n = n + (gm.mesh:draw(vp, o) or 0) end
      -- ROAD round 1: bridges (opaque), then the disc's water over the carved beds (translucent, additive)
      local wmz = R.state and R.state.waterMeshes
      if wmz then
        if wmz.ribbon then n = n + (wmz.ribbon:draw(vp, o) or 0) end -- ROAD round 1: the road surface ribbon
        if wmz.bridges then n = n + (wmz.bridges:draw(vp, o) or 0) end
        for _, wm in ipairs(wmz.waters or {}) do n = n + (wm:draw(vp, o) or 0) end
      end
      if R.state and R.state.blocks then n = n + require("src.colosseum.plus.road.RoadEvents").draw(R.state, vp, o) end -- round 6
      if R.state and R.state.vista then n = n + require("src.colosseum.plus.road.RoadVista").draw(R.state, vp, o) end -- ROAD round 2: the destination rooms
      return n
    end,
    release = function()
      stream:release()
      pcall(require("src.colosseum.plus.road.RoadVista").release, st) -- ROAD round 2
      pcall(require("src.colosseum.plus.road.RoadBiomeFx").release, st) -- road3
      pcall(require("src.colosseum.plus.road.RoadMerge").release, st) -- road4
      pcall(require("src.colosseum.plus.road.RoadFalls").release, st) -- road7
      for _, gm in ipairs(gateMeshes) do pcall(gm.mesh.release, gm.mesh) end
      local wmz = st.waterMeshes
      if wmz then
        for _, wm in ipairs(wmz.waters or {}) do pcall(wm.release, wm) end
        wmz.waters, wmz.water = {}, nil
        for _, k in ipairs({ "bridges", "ribbon" }) do if wmz[k] then pcall(wmz[k].release, wmz[k]); wmz[k] = nil end end
      end -- ROAD round 1
    end,
    parts = {},
  }
  f.room._st = st -- road9 (R.abortEnter: this room's release frees the state's meshes)
  f.occ = nil
  f.coll = st.coll
  f.triggerList = {}
  f.touching = {}
  f.far = 16000
  -- roadside rocks (the round-4 ORIGINAL Blender rock) with circle colliders, every ~700 u
  local content = session.watcher.content
  local MI = require("src.colosseum.plus.PlusModelImport")
  local Actor = require("src.colosseum.field.FieldActor")
  local okR, rockM = pcall(MI.fieldModel, f, "plus:test_rock", content)
  if #st.decor > 0 then okR = false end -- ROAD round 1: the library's disc rocks replace round 4's test rock
  if okR and rockM and rockM.mesh then
    local n = 0
    for lz = 1600, seg.length - 1600, 700 do
      n = n + 1
      local side = (n % 2 == 0) and 1 or -1
      local x, zz = frame:toWorld(seg.roadX(lz) + side * (150 + (n * 97) % 380), lz)
      local y = st.coll:sample(x, zz)
      local a = Actor.new(rockM, nil, x, y - 1, zz, (n * 53) % 360)
      a.radius = 0
      st.actors[#st.actors + 1] = a
      st.coll:addCircle(x, zz, 9)
    end
  end
  -- the rider (World34's model by the same flag rule), seated by Rider35, riders hideable (RideFx)
  local EvI = require("src.colosseum.Ev34Import")
  local name = (f.flags and f.flags:test(EvI.TRAVEL.RIDER_FLAG)) and EvI.TRAVEL.RIDER_ON or EvI.TRAVEL.RIDER_OFF
  local rec = f:modelRec(name, EvI.TRAVEL.ARCHIVE) or f:modelRec(EvI.TRAVEL.RIDER_OFF, EvI.TRAVEL.ARCHIVE)
  if rec and def.segment.bike ~= false then -- (ROAD round 2: no bike on the sea route)
    local m = Actor.model(f, rec)
    if m.mesh then
      local a = Actor.new(m, nil, st.x, st.y, st.z, 0)
      a.clip, a.clipIx, a.frame, a.role = Actor.clip(m, 1) or false, 1, 0, "ride"
      a.radius = 7
      st.rider, st.riderName = a, name
      local okS, seated = pcall(require("src.colosseum.field.Rider35").attach, { rider = a, riderName = name }, f)
      st.seated = okS and seated or false
      st.hideReady = Fx.installHide(a)
      function a.world() return st.W or Fx.matrix(st.x, st.y, st.z, st.heading, 0, 0) end
      a.lodKeep = true
    end
  end
  st.riderErr = st.rider == nil and ("no rider model " .. tostring(name)) or nil
  st.W = Fx.matrix(st.x, st.y, st.z, st.heading, 0, 0)
  mark("rocks+rider")
  do local dust, why = Fx.newDust(f, st.W); st.dust, st.dustErr = dust, why end
  mark("dust")
  for _, a in ipairs(st.actors) do f.npcs[#f.npcs + 1] = a end
  if st.rider then f.npcs[#f.npcs + 1] = st.rider end
  -- + people of this room (PlusField injected them on the base room's floor): onto the terrain
  for _, a in pairs(session.field.npcIndex or {}) do if a.x and a.z then a.y = st.coll:sample(a.x, a.z) end end
  local p = f.player
  p.x, p.y, p.z, p.facing = st.x, st.y, st.z, math.deg(st.heading)
  f.camTarget = { p.x, p.y + 9, p.z }
  f.camYaw, f.camPitch, f.camDist = st.heading + math.pi, 0.3, 95
  f.camDistEff = nil
  f.draw3d = R.draw3d
  st.light = R.lightAt((R.clockMinutes()))
  st.gfx = R.gfxRec(st.light)
  R.installGfx()
  R.state = st
  if st.restored and st.restored.mode == "foot" then
    st.mode = "ride"
    R.setMode(st, "foot")
    if type(spot.px) == "number" then p.x, p.z = frame:toWorld(spot.px, spot.pz); p.y = st.coll:sample(p.x, p.z) end
  else
    R.setMode(st, def.segment.bike == false and "foot" or "ride") -- (ROAD round 2: the sea route: on foot / surfing)
  end
  if st.entryArrive then
    -- ROAD round 1: on foot at the entry (FLY to a camp, back from a stop's room), facing the entry's way
    local ent2 = st.entryArrive
    if st.mode == "ride" then R.setMode(st, "foot") end
    p.x, p.z = frame:toWorld(ent2[1], ent2[3])
    p.y = st.coll:sample(p.x, p.z)
    p.facing = frame:facingToWorld(ent2[4] or 0)
    f.camTarget = { p.x, p.y + 9, p.z }
    if R.ENTRY_CAMERA then f.camYaw = math.rad(p.facing) + math.pi end -- road6: the camera behind Wes, looking the entry's way (an outpost's arrival looks into it), not along the road
    -- play1: just out of a building / cave its walls stood between the camera and Wes (only his cut-out was seen): the camera looks at the door from the open side instead
    if R.ENTRY_CAMERA then
      local h = math.rad(ent2[4] or 0)
      for _, d in ipairs(def.doors or {}) do
        local dx, dz = (d.x or 0) - ent2[1], (d.z or 0) - ent2[3]
        local far = math.sqrt(dx * dx + dz * dz)
        if far > 1 and far < 80 and not tostring(d.to and d.to.room):find("^plus:road_") and (dx * math.sin(h) + dz * math.cos(h)) / far < -0.7 then f.camYaw = math.rad(p.facing); break end
      end
    end
    R.stats.entryArrivals = (R.stats.entryArrivals or 0) + 1
  end
  -- the journey's song (the world map's music row, by reference) while on the road
  pcall(function() require("src.colosseum.ColosseumMusic").request(require("src.colosseum.worldmap.WorldMap").MUSIC, 500, 127, f.cache) end)
  R.stats.enters = R.stats.enters + 1
  R.stats.segments = (R.stats.segments or 0) + 1
  st.titleBanner = { t = R.TITLE_S, text = ((def.segment.title or def.title or f.rec.name) .. ""):upper() } -- road3: the location toast
  st.enterMs = (love.timer.getTime() - t0) * 1000
  mark("light+music")
  st.prof = prof
  pcall(function() require("src.core.Logger").info("colosseum+ road %s: start %s, %d meshes warm (%.0f ms), rider %s seated %s, dust %s, heading a->b %.0f deg (%s), worker %s, gates %d, ms: %s",
    f.rec.name, tostring(startEnd or "saved spot"), stream:resident(), st.enterMs, tostring(st.riderName), tostring(st.seated), tostring(st.dust ~= nil),
    math.deg(frame.dir), tostring(frame.src), tostring(stream.worker ~= nil or stream.workerWhy), #st.gates, table.concat(prof, ", ")) end)
  return st
end

-- the end of the segment Wes is crossing (nil = none)
function R.gateAt(st, x, z)
  if not st.isSegment or st.seg.sea or st.seg.seabed then return nil end -- (ROAD round 2: the sea route has no ends; doors only)
  if z == nil then z = x elseif st.frame then local _; _, z = st.frame:toLocal(x, z) end -- round 6: world point -> road z
  if z <= R.GATE then return "a" end
  if z >= st.seg.length - R.GATE then return "b" end
  return nil
end

-- round 6: the road z (along the road) of the bike or of Wes on foot
function R.roadZ(st)
  local p = st.f.player
  local x, z = st.x, st.z
  if st.mode ~= "ride" and p then x, z = p.x, p.z end
  local lx, lz = (st.frame or require("src.colosseum.plus.road.RoadFrame").new(0)):toLocal(x, z)
  return lz, lx
end

-- leave the road at an end: the place's arrival entry (as the world map's journey arrives)
function R.arrive(st, which)
  local f = st.f
  local e = st.segDef[which]
  local ev = f.events
  if not (e and ev) or ev.phase then return false end
  -- roadroute1: a ride over several roads goes straight on to the next one here (RoadNet.route)
  local Net = require("src.colosseum.plus.road.RoadNet")
  local okL, leg = pcall(Net.nextLeg, st.session, e.place)
  local lix = okL and leg and st.session.field:roomIndex(f, leg.road.room)
  if lix then
    st.v = 0
    R.saveSpot(st, true)
    ev.phase, ev.fade = "out", 0
    ev.target = { ix = lix, entry = leg.start == "a" and 1 or 2, from = f.rec and f.rec.archive, trig = -1, plusRoad = { start = leg.start, from = e.place, to = leg.to } }
    ev.armed = false
    ev.warps = (ev.warps or 0) + 1
    Net.lastDrive = { road = leg.road.room, start = leg.start, from = e.place, to = leg.to }
    st.arriving = which
    Net.stats.legs = (Net.stats.legs or 0) + 1
    return true
  end
  local ix = st.session.field:roomIndex(f, e.place)
  if not ix then st.toast = "place " .. tostring(e.place) .. " is not in the cache"; return false end
  st.v = 0
  R.saveSpot(st, true)
  -- round 6: a seamless hand-off: the road frame frozen and dissolved into the town (RoadGate)
  pcall(require("src.colosseum.plus.road.RoadGate").begin, f, e.place)
  ev.phase, ev.fade = "out", 0.999
  ev.target = { ix = ix, entry = e.entry or 1, from = st.cameFrom or e.place, trig = -1, wmap = true, plusRoad = which }
  ev.armed = false
  ev.warps = (ev.warps or 0) + 1
  st.arriving = which
  R.stats.arrivals = (R.stats.arrivals or 0) + 1
  require("src.colosseum.plus.road.RoadNet").stats.arrivals = require("src.colosseum.plus.road.RoadNet").stats.arrivals + 1
  return true
end

-- the spot in the + state (15.7): the parked bike, Wes on foot; `clear` drops it (left the road)
function R.saveSpot(st, clear)
  local s = st.session
  local rec = require("src.colosseum.plus.road.RoadNet").record(s.store)
  rec.odometer, rec.rideSteps = math.floor(st.odometer), st.rideSteps
  if clear then rec.spot = nil
  else
    local p = st.f.player
    local fr = st.frame or require("src.colosseum.plus.road.RoadFrame").new(0)
    local bx, bz = fr:toLocal(st.x, st.z)
    local px, pz
    if p then px, pz = fr:toLocal(p.x, p.z) end
    -- ROAD round 2 (bug: R4 -> oasis_r2 saved the oasis's coordinates): R.exit runs after the next room's load put
    -- Wes at its entry, so the last position seen ON this road is used then
    if st.exiting then if st.lastOnRoad then px, pz = st.lastOnRoad[1], st.lastOnRoad[2] else px, pz = nil, nil end end
    rec.spot = { room = st.rec.name, mode = st.mode, bx = math.floor(bx * 10) / 10, bz = math.floor(bz * 10) / 10,
      bh = math.floor(fr:headingToLocal(st.heading) * 1000) / 1000, px = px and math.floor(px * 10) / 10 or nil, pz = pz and math.floor(pz * 10) / 10 or nil,
      from = st.cameFrom, units = "road" }
  end
  -- road4 (the seabed's 0.3-4 s update spikes): the once-a-second spot record set store.dirty, so PlusSaveRules wrote
  -- the whole + state to disk (a synced love.filesystem.write) every second Wes stood or swam on a road. The spot now
  -- stays in memory (RoadNet reads it there); it reaches the disk with the next real + write (a save, a flag change,
  -- leaving / clearing the road) or at quit (PlusSaveRules:quit, softDirty).
  if clear or st.exiting then s.store.dirty = true else s.store.softDirty = true end
end

function R.exit(st)
  local f = st.f
  if f and rawget(f, "draw3d") == R.draw3d then f.draw3d = st.orig.draw3d end
  if f and f.playerHidden and st.mode == "ride" then f.playerHidden = false end
  if f then f.autoMove = nil end
  if f and f.partner then f.partner.hidden = nil end
  pcall(require("src.colosseum.plus.road.RoadDustCurtain").release, st) -- road8
  st.exiting = true -- ROAD round 2: saveSpot keeps the last spot seen on the road
  if st.isSegment and not st.arriving then pcall(R.saveSpot, st) end
  R.state = nil
  R.stats.exits = R.stats.exits + 1
end

function R.setMode(st, mode)
  local f, p = st.f, st.f.player
  st.mode = mode
  local Fx = require("src.colosseum.plus.road.RideFx")
  if mode == "ride" then
    f.playerHidden = true
    st.lock = st.lock or { 0, 0, 0, false }
    f.autoMove = st.lock
    if st.rider then st.rider.hidden = false; Fx.setHidden(st.rider, false) end
    if f.partner then f.partner.hidden = true end -- the partner rides in the sidecar (bike_hizuki)
  else
    f.playerHidden = false
    if f.autoMove == st.lock then f.autoMove = nil end
    -- Wes steps off on the side away from the sidecar (the journey models carry it on local +x)
    local side = st.isSegment and -1 or 1
    local rx, rz = math.cos(st.heading) * side, -math.sin(st.heading) * side
    local x, z = st.coll:pushWalls(st.x + rx * 14, st.y, st.z + rz * 14, 4, 17)
    p.x, p.z = x, z
    p.y = st.coll:sample(x, z)
    p.facing = math.deg(st.heading)
    p:setRole("idle")
    st.grace = 8 -- OR3: no encounter in the first steps after getting off (15.4)
    st.footDist = 0
    -- round 5: the parked bike shows no riders (RideFx); the partner walks again beside Wes
    if st.rider then Fx.setHidden(st.rider, true) end
    if f.partner then
      f.partner.hidden = nil
      local fx, fz = math.sin(st.heading), math.cos(st.heading)
      f.partner.x, f.partner.z = x - fx * 14, z - fz * 14
      f.partner.y = st.coll:sample(f.partner.x, f.partner.z)
    end
  end
end

-- ---- per frame -------------------------------------------------------------------------
local function angLerp(a, b, u)
  local d = (b - a + math.pi) % (2 * math.pi) - math.pi
  return a + d * u
end

function R.update(st, dt)
  local f = st.f
  local p = f.player
  if not p then return end
  dt = math.min(dt, 1 / 20)
  st.light = R.lightAt((R.clockMinutes()))
  do local D14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; if D14 and D14.inside and D14.roomLight then st.light = D14.roomLight(st.light, D14.inside.room) end end -- roomlit1: inside an outpost room the lamps light it, not the clock
  local steer, throttle, brake, boost, act = R.readRide(f) -- road9: (the field: its touch stick)
  if st.forceStop then steer, throttle, brake, boost, act = 0, 0, 1, false, false end -- round 6: a road event stops the bike (RoadEvents)
  local pressed = act and not st.edge
  st.edge = act
  if (f.events and f.events.blocksMove and f.events:blocksMove()) or (f.bag and f.bag.ui) then pressed = false; throttle, brake, steer = 0, 0, 0 end
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.holds(f) then pressed = false; throttle, brake, steer, boost = 0, (st.v or 0) > 1 and 1 or 0, 0, false; if math.abs(st.v or 0) <= 1 then st.v = 0 end end end -- scenes1: a scene holds the bike (it brakes to a stop, never reverses); its camera has the view (plus/scene/SceneCam)
  if st.mode == "ride" then
    local y, nx, ny, nz, kind = st.coll:sample(st.x, st.z)
    st.steer = steer
    st.boosting = boost and st.boostT > 0 and throttle > 0
    local top = (boost and st.boostT > 0) and R.BOOST or R.CRUISE
    top = top * (R.GRIP[kind] or 0.8)
    if boost and st.boostT > 0 and throttle > 0 then st.boostT = math.max(0, st.boostT - dt) else st.boostT = math.min(3, st.boostT + dt * 3 / 8) end
    local v = st.v
    if throttle > 0 and v < top then v = math.min(top, v + R.ACCEL * throttle * dt) end
    -- brake to a stop; reverse only once stopped for 0.4 s with the brake still held
    if brake > 0 then
      if v > 0 then v = math.max(0, v - R.BRAKE * brake * dt); st.stopT = 0
      else
        st.stopT = (st.stopT or 0) + dt
        if st.stopT > 0.4 then v = math.max(-R.REVERSE, v - R.ACCEL * 0.5 * brake * dt) end
      end
    else st.stopT = 0 end
    if v > top then v = math.max(top, v - R.BRAKE * 0.5 * dt) end -- off the road: slows to the surface's top speed
    v = v - v * R.DRAG * dt * (throttle > 0 and 0.2 or 1)
    if math.abs(v) < 1 and throttle == 0 then v = 0 end
    if st.forceStop and v < 0 then v = 0 end
    -- uphill costs speed (along the heading)
    local fx, fz = math.sin(st.heading), math.cos(st.heading)
    local slope = -(nx * fx + nz * fz) / math.max(0.2, ny)
    if st.isSegment and throttle > 0 and slope > 0 and v < 90 then v = v - math.min(slope * 140, R.ACCEL * 0.6) * dt else v = v - slope * 140 * dt end -- roadkit1: on a slope of 40 to 60 degrees the pull back was stronger than the engine: it crept to a stop; it climbs them now, slowly
    st.heading = st.heading + steer * R.TURN * dt * math.min(1, math.abs(v) / 80) * (v >= 0 and 1 or -1)
    fx, fz = math.sin(st.heading), math.cos(st.heading)
    local tx, tz = st.x + fx * v * dt, st.z + fz * v * dt
    local px, pz = st.coll:pushWalls(tx, st.y, tz, 7, 17)
    if math.abs(px - tx) + math.abs(pz - tz) > 0.01 then local okB, vb = pcall(require("src.colosseum.plus.road.RoadBore11").bump, st, st.x, st.z, tx, tz, px, pz, v, dt, steer, R.TURN); v = (okB and vb) or v * 0.5; st.bumps = (st.bumps or 0) + 1 end -- a bounce, no damage (build15: scrape keeps the share let through + pivot when pinned, road/RoadBore11.bump)
    if st.isSegment then -- bikeslope1: nothing steeper than 60 degrees (road/BikeSlope1), in a jump neither
      local sx, sz, keep = require("src.colosseum.plus.road.BikeSlope1").step(function(ax, az) return (st.coll:sample(ax, az)) end, st.x, st.z, px, pz, st.rbJump)
      px, pz, v = sx, sz, v * keep
    end
    local moved = math.sqrt((px - st.x) ^ 2 + (pz - st.z) ^ 2)
    st.x, st.z, st.v = px, pz, v
    st.y = st.coll:sample(st.x, st.z)
    if st.isSegment then
      -- round 5: four contact points -> ground pitch / roll; lean into turns; smoothed
      local Fx = require("src.colosseum.plus.road.RideFx")
      local pitch, roll, ym = Fx.ground(function(x, z) return (st.coll:sample(x, z)) end, st.x, st.z, st.heading)
      local lean = -steer * Fx.LEAN_MAX * math.min(1, math.abs(v) / 250)
      local k = 1 - math.exp(-dt * Fx.SMOOTH)
      st.pitch = st.pitch + (pitch - st.pitch) * k
      -- round 6: the bike banks a little; the riders lean on their bones (RideFx.setLean)
      st.roll = st.roll + ((roll + lean * Fx.BIKE_LEAN) - st.roll) * k
      st.lean = (st.lean or 0) + ((lean * (1 - Fx.BIKE_LEAN)) - (st.lean or 0)) * k
      if st.rider then Fx.setLean(st.rider, st.lean) end
      st.y = math.max(st.y, ym)
      do local okRB, BT = pcall(require, "src.colosseum.plus.railbike.BikeTune"); if okRB then pcall(BT.ride, st, dt, boost) end end -- railbike1: bike tuning, the JUMP, the jump gaps (plus/railbike/BikeTune)
    end
    st.odometer = st.odometer + moved
    st.rideSteps = math.floor(st.odometer / R.ROAD_STEP_U)
    st.kind = kind
    -- Wes (hidden) rides along: the field's camera follows him
    p.x, p.y, p.z, p.facing = st.x, st.y, st.z, math.deg(st.heading)
    local u = 1 - math.exp(-dt * 3.5)
    local oy, op, back = 0, 0, false
    if R.INPUT9 then local okC, a1, a2, a3 = pcall(require("src.colosseum.plus.road.RideInput9").camera, st, dt); if okC then oy, op, back = a1, a2, a3 end end -- road9: orbit / recentre / look back
    f.camYaw = angLerp(f.camYaw, st.heading + math.pi + oy, back and 1 or u)
    f.camPitch = f.camPitch + (0.3 + op - f.camPitch) * u
    f.camDist = f.camDist + ((95 + math.abs(v) * 0.14) - f.camDist) * u
    if st.isSegment then
      -- round 5: the camera keeps clear of the terrain behind the bike (a dune behind)
      local cp = math.cos(f.camPitch)
      local c = f.camTarget
      local ex, ez = c[1] + math.sin(f.camYaw) * cp * f.camDist, c[3] + math.cos(f.camYaw) * cp * f.camDist
      local hy = st.coll:sample(ex, ez) + 8
      local ey = c[2] + math.sin(f.camPitch) * f.camDist
      if ey < hy then f.camPitch = math.min(1.2, math.asin(math.max(-1, math.min(1, (hy - c[2]) / f.camDist)))) end
      f.camDistEff = f.camDist
    end
    if pressed and math.abs(v) < R.GET_OFF_SPEED then
      st.v = 0
      R.setMode(st, "foot")
      R.stats.dismounts = R.stats.dismounts + 1
    end
  else
    -- on foot: the field moves Wes (TerrainCollision); the bike stays parked
    do -- opad2: X / E in the outpost editor or its menu is theirs (X beside the parked bike put Wes on it, and then every second A / X was swallowed as a ride button)
      local Ed, Mn = package.loaded["src.colosseum.plus.outpost.OutpostEditor"], package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
      if (Ed and Ed.on) or (Mn and Mn.isOpen and Mn.isOpen()) then pressed = false end
    end
    if pressed then
      local d = math.sqrt((p.x - st.x) ^ 2 + (p.z - st.z) ^ 2)
      if d <= R.GET_ON_DIST and st.segDef.bike ~= false then -- (ROAD round 2: no bike on the sea route)
        R.setMode(st, "ride")
        R.stats.mounts = R.stats.mounts + 1
      else st.toast = ("the bike is %.0f u away"):format(d) end
    end
  end
  local a = st.rider
  if a then
    a.x, a.y, a.z, a.facing = st.x, st.y, st.z, math.deg(st.heading) + R.RIDER_YAW
    a.rate = st.mode == "ride" and math.max(0.15, math.min(2, math.abs(st.v) / 150)) or 0
  end
  pcall(require("src.colosseum.plus.legends.LegendRoad").nearBike, st, f) -- legends r9: the parked bike is not drawn when the foot camera stands on it (it filled the foreground)
  if st.isSegment then R.updateSegment(st, dt) end
end

-- round 5: streaming, the bike's matrix + dust, gates, zones / stops, the saved spot, light record
function R.updateSegment(st, dt)
  local f = st.f
  local p = f.player
  -- round 6: hold the fade-in black until the near ring's meshes arrived from the worker
  if st.holdT and st.stream.worker then
    local ev = f.events
    st.holdT = st.holdT + dt
    if st.stream:nearReady(st.x, st.z) or st.holdT > R.HOLD_MAX then
      st.heldMs = st.holdT * 1000
      st.holdT = nil
    elseif ev and ev.phase == "in" then ev.fade = 1 end
  end
  local Fx = require("src.colosseum.plus.road.RideFx")
  local fx, fz = math.sin(st.heading), math.cos(st.heading)
  local foot = st.mode ~= "ride"
  -- ROAD round 2 (saveSpot on exit): the last spot seen ON this road - not during a warp's fade (the next room's
  -- entry can be set on Wes before the room swaps), never outside the road rectangle
  if not st.exiting and f.rec == st.rec and not (f.events and f.events.phase) then
    local lx, lz = st.frame:toLocal(p.x, p.z)
    local b = st.bounds
    if not b or (lx >= b[1] and lx <= b[3] and lz >= b[2] and lz <= b[4]) then st.lastOnRoad = { lx, lz } end
  end
  local ox, oz = foot and p.x or st.x, foot and p.z or st.z
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; local fo = SC and SC.streamFocus and SC.streamFocus(f); if fo then ox, oz = fo[1], fo[2] end end -- scenes2: a road flyover streams its next highlight's ground in first (plus/scene/SceneTour)
  local t0 = love.timer.getTime()
  st.stream:update(ox, oz, foot and 0 or fx * st.v, foot and 0 or fz * st.v)
  st.streamMs = (love.timer.getTime() - t0) * 1000
  if foot then st.pitch, st.roll = st.pitch * 0.9, st.roll * 0.9; st.lean = 0; if st.rider then Fx.setLean(st.rider, 0) end end
  st.W = Fx.matrix(st.x, st.y, st.z, st.heading, st.pitch, st.roll)
  Fx.updateDust(st.dust, dt, foot and 0 or st.v, st.W)
  st.gfx = R.gfxRec(st.light)
  -- the ends of the road (riding or walking): the place's arrival
  if not st.arriving then
    local which = R.gateAt(st, (R.roadZ(st)))
    if which then R.arrive(st, which) end
  end
  -- ROAD round 1: library props' draw distance; the generated SURF circles (hm obstacles) are drawn by the
  -- river / pool water itself, not as hm pool discs
  pcall(require("src.colosseum.plus.road.RoadDecor").update, st, f)
  pcall(require("src.colosseum.plus.road.RoadBiomeFx").update, st, f, dt) -- road3
  pcall(require("src.colosseum.plus.road.RoadFalls").update, st, f, dt) -- road7: the waterfalls' spray / mist / sound
  pcall(require("src.colosseum.plus.road.RoadFinds").update, st, dt) -- road4: the item boxes' open clips
  pcall(require("src.colosseum.plus.road.RoadLife").update, st, dt) -- road6: the outposts' people go about their day (road/RoadLife)
  do local okRB, BT = pcall(require, "src.colosseum.plus.railbike.BikeTune"); if okRB then local okS, eS = pcall(BT.segment, st, dt); if not okS then BT.stats.segErr = tostring(eS) end end end -- railbike1: the jump gaps' yards, the time trial clock (plus/railbike/BikeTune)
  if st.titleBanner then st.titleBanner.t = st.titleBanner.t - dt; if st.titleBanner.t <= 0 then st.titleBanner = nil end end -- road3
  st.snapT = (st.snapT or 0) - dt -- road3 (user bug: people floating over the terrain): + people stand on the terrain, re-checked twice a second
  if st.snapT <= 0 then
    st.snapT = 0.5
    for _, a in pairs(st.session.field.npcIndex or {}) do
      if a.x and a.z and not a.roadDecor and a ~= st.rider and not a.lifeSeat then -- (road6: a seated routine sits on its seat)
        local gy = st.coll:sample(a.x, a.z)
        if math.abs((a.y or gy) - gy) > 0.5 then a.y = gy; R.stats.npcSnaps = (R.stats.npcSnaps or 0) + 1 end
      end
    end
  end
  do
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local hs = HO and HO.state
    if hs and hs.f == f then
      for _, o in ipairs(hs.list or {}) do if o.actor and o.def and (o.def.road or (o.def._local and o.def._local.road)) then o.actor.hidden = true end end
    end
  end
  -- ROAD round 1: where the wheels are (HUD + tests): a bridge deck, a ford, a river bank
  if st.seg.water and (#st.seg.water.rivers + #st.seg.water.pools > 0 or st.seg.water.sea) then -- (ROAD round 2: + the sea)
    local x, z = st.x, st.z
    if st.mode ~= "ride" then x, z = p.x, p.z end
    local cls = st.seg.waterAt(x, z)
    st.onDeck = st.seg.deckAt(x, z) ~= nil
    st.water = st.onDeck and "bridge" or cls
    if st.water == "bridge" then st.bridgesCrossed = st.bridgesCrossed or {}; st.lastBridgeZ = (R.roadZ(st)) end
    if cls == "shallow" and st.mode == "ride" and math.abs(st.v) > 20 then st.fordT = (st.fordT or 0) + dt end
    do local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]; local c2, Lv = st.seg.waterAt(p.x, p.z); if st.mode ~= "ride" and HS and HS.state and Lv and (c2 == "deep" or c2 == "shallow") and p.y < Lv - 0.5 then p.y = Lv; st.surfSnaps = (st.surfSnaps or 0) + 1 end end -- road5: arriving SURFING (the cove's sea door, a light shaft) Wes stood on the sea floor under the water until he moved: up onto the surface
  end
  -- round 6: story road events (OR-R5 prototype: roadblocks)
  local okE, eE = pcall(require("src.colosseum.plus.road.RoadEvents").update, st, dt)
  if not okE then st.eventErr = tostring(eE) end
  -- encounters off the bike + stops
  local okZ, eZ = pcall(require("src.colosseum.plus.road.RoadZones").update, st, st.session, f, dt)
  if not okZ then st.zoneErr = tostring(eZ) end
  -- the spot (stopped on the bike or on foot) into the + state once a second; never while riding
  st.spotT = st.spotT + dt
  if st.spotT >= R.SPOT_EVERY and (foot or math.abs(st.v) < 1) and not st.arriving and not (f.events and f.events.phase) then -- (ROAD round 2: never during a warp fade)
    st.spotT = 0
    local sp = require("src.colosseum.plus.road.RoadNet").record(st.session.store).spot
    local bx, bz = st.frame:toLocal(st.x, st.z)
    local px, pz = st.frame:toLocal(p.x, p.z)
    if not (sp and sp.mode == st.mode and sp.bx == math.floor(bx * 10) / 10 and sp.bz == math.floor(bz * 10) / 10
      and sp.px == math.floor(px * 10) / 10 and sp.pz == math.floor(pz * 10) / 10) then R.saveSpot(st) end
  end
end

-- round 5: the + save rule: hold the disc's autosave and the + state while the bike moves
function R.busy()
  local st = R.state
  return st ~= nil and st.isSegment == true and st.mode == "ride" and math.abs(st.v or 0) >= 1
end

-- the field's draw3d while the patch is up (Field.draw3d + the clock's sky and light)
function R.draw3d(self, L)
  local st = R.state
  if st and (self ~= st.f or self.rec ~= st.rec or (st.texCache and self.texCache ~= st.texCache)) then st = nil; R.stats.staleDraws = (R.stats.staleDraws or 0) + 1 end -- road8: a room load before the tick (R.tick exits): the old road's meshes live in the released TexCache - not drawn
  local F = getmetatable(self).__index
  local scale = (F.SCALES or {})[self.scaleIx] or 1
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  local dg0 = require("src.colosseum.render.DrawGuard").depth() -- kyogre2: the stack depth before this draw (the DIVE crash: render/DrawGuard)
  pcall(require("src.colosseum.plus.water.WakeMap1").prepare, self) -- water2: the moved water (wakes, rings), drawn before the scene
  pcall(require("src.colosseum.plus.water.ReflectMap1").prepare, self) -- water2: the near figures in the water
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  Gfx.bind(self, "field")
  local light = st and st.light or R.lightAt(720)
  g.clear(light.low[1], light.low[2], light.low[3], 1, true, 1)
  -- a sky gradient (top colour fading down to the horizon colour)
  do
    g.push("all")
    g.setDepthMode("always", false)
    local mesh = R._sky
    if not mesh then
      mesh = g.newMesh({ { 0, 0, 0, 0, 1, 1, 1, 1 }, { 1, 0, 0, 0, 1, 1, 1, 1 }, { 1, 1, 0, 0, 1, 1, 1, 1 }, { 0, 1, 0, 0, 1, 1, 1, 1 } }, "fan", "dynamic")
      R._sky = mesh
    end
    local s, l = light.sky, light.low
    mesh:setVertex(1, 0, 0, 0, 0, s[1], s[2], s[3], 1)
    mesh:setVertex(2, vw, 0, 0, 0, s[1], s[2], s[3], 1)
    mesh:setVertex(3, vw, vh * 0.55, 0, 0, l[1], l[2], l[3], 1)
    mesh:setVertex(4, 0, vh * 0.55, 0, 0, l[1], l[2], l[3], 1)
    g.origin()
    g.draw(mesh)
    g.pop()
  end
  -- ROAD round 1: the scene in a pcall - an error inside (a released texture after a same-room reload) must not
  -- leave the canvas bound (love.graphics.present refuses then and the app stops)
  local okDraw, drawErr = pcall(function()
    local vp, view = self:camera(vw, vh)
    if st and st.isSegment and not self._ownCam and not (self.scripts and self.scripts.cut and self.scripts.cut.cam) then -- (build4: _ownCam = a mode with its own camera - the outpost editor)
      -- round 5: the chase camera widens a little with speed (+8 deg at boost, 15.6)
      local MM = require("src.colosseum.render.ModelMesh")
      local c = self.camTarget
      local cp = math.cos(self.camPitch)
      local dist = self.camDistEff or self.camDist
      local pitch = self.camPitch
      do local okCL, p2, d2 = pcall(R.camClear, st, c, self.camYaw, pitch, dist); if okCL and p2 then pitch, dist = p2, d2; cp = math.cos(pitch) else st.camErr = not okCL and tostring(p2) or nil end end -- roadkit1: never under the land
      local ex, ey, ez = c[1] + math.sin(self.camYaw) * cp * dist, c[2] + math.sin(pitch) * dist, c[3] + math.cos(self.camYaw) * cp * dist
      local want = 45 + 8 * math.max(0, math.min(1, (math.abs(st.v or 0) - R.CRUISE * 0.8) / (R.BOOST - R.CRUISE * 0.8)))
      st.fov = (st.fov or 45) + (want - (st.fov or 45)) * 0.08
      view = MM.lookAt(ex, ey, ez, c[1], c[2], c[3])
      vp = MM.mul4(MM.perspective(math.rad(st.fov), vw / vh, 2, self.far or 4000), view)
    end
    self.viewProj, self.viewMat = vp, view
    require("src.colosseum.plus.polish.CutAway1").frame(self, vp, view, vw, vh) -- cptc1: see-through round Wes when a building hides him
    local opts = { flipY = -1, texMatrix = true }
    local Occ = require("src.colosseum.plus.road.RoadOcc") -- droid605: what stands wholly behind the land is not drawn (road/RoadOcc)
    do local okOc, eOc = pcall(Occ.begin, st, self, view); if not okOc then Occ.cur, Occ.ON, Occ.err = nil, false, tostring(eOc) end end -- droid605
    if st then pcall(require("src.colosseum.plus.road.RoadDecor").light, st) end -- ROAD round 1: library pieces under the clock's light
    if st then local okS, eS = pcall(require("src.colosseum.plus.road.RoadSky").draw, st, self, view, vw, vh); if not okS then require("src.colosseum.plus.road.RoadSky").stats.err = tostring(eS) end end -- road7: the road's sky (gradient, sun / moon, stars, clouds, haze; road/RoadSky)
    if st then pcall(require("src.colosseum.plus.road.RoadBiomeFx").drawBack, st, self, view, vw, vh) end -- road3: the far volcano / plume behind the land
    local before = g.getStats()
    do local OPit = package.loaded["src.colosseum.plus.outpost.OutpostPit"]; if OPit and st then local okP, eP = pcall(OPit.look, self, st, vp, view); if not okP then OPit.stats.err = "look " .. tostring(eP); OPit.HILL = false end end end -- pithill1: which part of a dug base's opening the land leaves in sight (before the land is drawn)
    if self.room then self.room:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = light.lights }) end
    do local OPit = package.loaded["src.colosseum.plus.outpost.OutpostPit"]; if OPit and st then local okP, eP = pcall(OPit.draw, self, st, vp, view); if not okP then OPit.stats.err = tostring(eP) end end end -- build4: outpost basements cut into the land, the editor's yard (plus/outpost/OutpostPit)
    if st and st.isSegment then local okB11, eB11 = pcall(require("src.colosseum.plus.road.RoadBore11").draw, self, st, vp, view); if not okB11 then require("src.colosseum.plus.road.RoadBore11").stats.err = tostring(eB11) end end -- build11: the tunnels' / caves' rock shells + cutaway (road/RoadBore11)
    local tp = 0
    if st and st.merge then local okL6, eL6 = pcall(require("src.colosseum.plus.road.RoadMerge").late, st, self); if not okL6 then require("src.colosseum.plus.road.RoadMerge").lastError = "late " .. tostring(eL6) end end -- droid605: pieces added after the bake (the enemy camps)
    if st and st.shut1 then pcall(require("src.colosseum.plus.road.RoadMerge").shutNow, st, view) end -- roadspeed1: which walled valleys cannot be looked into
    if st and st.decor then for _, a in ipairs(st.decor) do if not a.hidden and not a.merged and not (a.in1 and a.in1.now) and not Gfx.lodSkip(a) and not Occ.piece(view, a) then a:draw(vp, view, opts) end end end --[[ droid605: Occ ]] -- road3: the roadside / biome / seabed pieces (no longer field people); road4: merged ones below
    if st and st.merge then pcall(require("src.colosseum.plus.road.RoadMerge").draw, st, self, vp, view, opts) end -- road4: the baked static decor (road/RoadMerge)
    if st and st.isSegment then pcall(require("src.colosseum.plus.road.RoadMerge").props, st, self); pcall(require("src.colosseum.plus.road.RoadMerge").draw, st, self, vp, view, opts, "props") end -- road4: static + props / kit buildings baked (road/RoadMerge)
    local pfar2 = (st and st.isSegment) and R.peopleFar2(st, self) or nil -- road4: + people / kit buildings past their reach on a road
    local afar2 = pfar2 and R.ambientFar2(st) -- road6: the outposts' ambient people (routines, no lines) stop nearer
    for _, n in ipairs(self.npcs) do
      local d2 = (pfar2 and n.x) and ((n.x - self.camTarget[1]) ^ 2 + (n.z - self.camTarget[3]) ^ 2) or 0
      local lim = pfar2 and ((afar2 and n.plus and n.plusKind == "npcs" and n.plus.routine and not n.plus.talk and not n.plus.trainer) and afar2 or pfar2)
      if not n.hidden and not n.merged and not Gfx.lodSkip(n) and not (lim and d2 > lim) then n:draw(vp, view, opts); tp = tp + (n.poseMs or 0) end
    end
    do local DH = package.loaded["src.colosseum.plus.polish.DoorHall"]; if DH then pcall(DH.draw3d, self, vp, view, opts) end end -- cpdoor1: the road buildings' doors: hall + panel (the road never drew the field's props, so its doors had no leaf at all; polish/DoorHall)
    if self.player and not self.playerHidden then self.player:draw(vp, view, opts); tp = tp + (self.player.poseMs or 0) end
    do local CPr = package.loaded["src.colosseum.online.ColoPresence"]; if CPr then pcall(CPr.draw3d, self, vp, view, opts) end end -- cpride1: the other players (online ghosts, riders on their bikes) - the road never ran the props' draw ColoPresence hangs on
    -- round 5: the partner on foot beside Wes (Field.draw3d draws it the same way; hidden while riding)
    do
      local pa = self.partner
      local cut = self.scripts and self.scripts.cut
      if pa and not pa.hidden and cut and cut.partnerShown and cut:partnerShown() then pa:draw(vp, view, opts) end
    end
    do local GL = package.loaded["src.colosseum.plus.glide.GlideLook1"]; if GL then pcall(GL.draw3d, self, vp, view, opts) end end -- glide1: the glider in his hands (plus/glide)
    do local EC = package.loaded["src.colosseum.plus.egg.EggCarry"]; if EC then local ok, e = pcall(EC.draw3d, self, vp, view, opts); if not ok then EC.stats.err = tostring(e) end end end -- eg1: the egg in his arms (plus/egg)
    do local FW = package.loaded["src.colosseum.follow.Follow"]; if FW then pcall(FW.draw3d, self, vp, view, opts) end end -- follow1: the walking POKeMON (follow/Follow)
    if self.scripts and self.scripts.cut and self.scripts.cut.spot60 then pcall(require("src.colosseum.field.Spot60").draw3d, self, vp, view, opts) end -- sight2: the alert mark over a head (field/Field does it for the disc rooms)
    do local HF = package.loaded["src.colosseum.plus.finds.FindSparkle"]; if HF then pcall(HF.draw3d, self, vp, view, opts) end end -- hidfx1: hidden finds' ground sparkle (plus/finds/FindSparkle)
    do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP and st then pcall(OP.draw3d, st, self, vp, view, opts) end end -- build1: outpost workers, ghost, power glows, fx (plus/outpost)
    do local EC = package.loaded["src.colosseum.plus.enemycamp.EnemyCamp"]; if EC and st then pcall(EC.draw3d, st, self, vp, view, opts) end end -- camp1: the enemy camps' campfire smoke, the cages' sparks / mist, the break's effect (plus/enemycamp)
    self.poseMs = tp
    if st and st.dust then pcall(st.dust.draw, st.dust, vp, view, opts) end -- round 5: the journey's dust behind the bike
    do local WX = package.loaded["src.colosseum.plus.weather.Weather"]; if WX and st then pcall(WX.draw3d, st, self, vp, view, vw, vh) end end
    if st then pcall(require("src.colosseum.plus.road.RoadFalls").draw3d, st, self, vp, view) end -- road7: the waterfalls' streaks, foam, spray, mist
    if st then pcall(require("src.colosseum.plus.road.RoadDustCurtain").draw3d, st, self, vp, view) end -- road8: the deep desert's dust curtain seen from outside (road/RoadDustCurtain)
    if st then pcall(require("src.colosseum.plus.road.RoadBiomeFx").draw3d, st, self, vp, view, vw, vh) end -- road3: lava, decals, fish, light rays, plume (road/RoadBiomeFx) -- weather: sand streaks, dust bunnies, the storm's haze (plus/weather)
    do local FI = package.loaded["src.colosseum.plus.fishing.Fishing"]; if FI then pcall(FI.draw3d, self, vp, view, st and st.light) end end -- plus16: the fishing gear + the bite's mark + the ice hole (plus/fishing)
    pcall(require("src.colosseum.plus.ocean.DiveMarks").draw3d, self, vp, view) -- kyogre2: the sea's / the seabed's DIVE and SURFACE spots drawn where they can be seen (ocean/DiveMarks)
    local after = g.getStats()
    self.stats3d = { drawcalls = after.drawcalls - before.drawcalls }
    do local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"]; if QM then pcall(QM.draw3d, self, vp, view) end end -- plusux1: side-quest markers over + people (plus/ux/QuestMarkers)
    Gfx.finish(self, vp, view)
  end)
  if st then pcall(require("src.colosseum.plus.road.RoadBiomeFx").drawScreen, st, self, vw, vh) end -- road3: the underwater pass on the seabed map (hm/HmUnderwater)
  if not okDraw then R.drawError = tostring(drawErr); R.stats.drawErrors = (R.stats.drawErrors or 0) + 1; pcall(function() require("src.core.Logger").info("colosseum+ road draw error: %s", tostring(drawErr)) end) end
  g.setCanvas()
  g.pop()
  require("src.colosseum.render.DrawGuard").unwind(dg0) -- kyogre2: a pass that errored between its push and pop left the canvas bound ("Cannot render a Canvas to itself")
  g.setColor(1, 1, 1)
  self.canvas:setFilter("linear", "linear")
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
end

-- road4 (draw calls): a road's + people and outpost buildings are exempt from the CHARACTER DISTANCE (PlusField.installLod),
-- so every outpost's people and kit buildings drew from anywhere on the road (each a skinned model of several parts). On a
-- road they now stop at R.PEOPLE_FAR (LOW: R.PEOPLE_FAR_LOW) from the camera's target - the fog has closed by then.
R.PEOPLE_FAR, R.PEOPLE_FAR_LOW = 2600, 2000 -- (road6: 3400 / 2200 before; the day fog starts at 2,600)
R.ENTRY_CAMERA = true -- road6 (see enterSegment's entry arrival)
-- road6 (draw calls): the outposts' AMBIENT people (a routine, no lines, no battle: road/RoadLife) are 5-12 skinned
-- parts each and only a few pixels tall past ~1,800 u: they stop there (LOW 1,200); people Wes can talk to keep the reach above
R.AMBIENT_FAR, R.AMBIENT_FAR_LOW = 1800, 1200
function R.ambientFar2(st)
  local far = st.lowDecor and R.AMBIENT_FAR_LOW or R.AMBIENT_FAR
  return far and far * far or nil
end
function R.peopleFar2(st, f)
  if not (f and f.camTarget) then return nil end
  local far = st.lowDecor and R.PEOPLE_FAR_LOW or R.PEOPLE_FAR
  return far * far
end

-- the HUD line + controls (drawn by PlusBoot over the field)
local function fmtU(u) u = math.floor(u + 0.5); if u >= 1000 then return ("%d,%03d"):format(math.floor(u / 1000), u % 1000) end return tostring(u) end

R.TITLE_S = 3.5 -- road3: s the road's title toast stays up
function R.drawHud(st, f)
  if not (st and f) then return end
  if f.battle then return end
  local g = love.graphics
  local w, h = g.getDimensions()
  local L = f.layout and f:layout() or { u = 1 }
  local u = L.u or 1
  local fnt = f:font(15 * u)
  g.setFont(fnt)
  local lines
  if st.isSegment and (st.seg.seabed or st.seg.sea) then -- road3: the sea / the seabed map: no ends, no bike - the region and the way up / down
    local sd = st.segDef
    local lx, lz = st.frame:toLocal(f.player.x, f.player.z)
    local R = st.seg.regionAt and st.seg.regionAt(lx, lz)
    local zoneTxt = st.biome and ("wild: " .. (R and R.title or st.biome.kind)) or "no wild POKeMON here"
    lines = {
      ("%s%s  %s  %s   heading %s"):format((sd.title or st.rec.name):upper(), R and R.title and ("  -  " .. R.title) or "", st.seg.seabed and "DIVING" or "",
        st.light and st.light.phase:upper() or "", require("src.colosseum.plus.road.RoadFrame").compass(math.rad(f.player.facing or 0))) .. "   " .. zoneTxt,
      st.seg.seabed and "swim WASD or stick   a LIGHT SHAFT leads up: A inside it" or "SURF the open water   DIVE: A over dark water",
    }
  elseif st.isSegment then
    -- round 5: the road's own line: segment, direction to each end, speed, zone, stop
    local sd = st.segDef
    local z = (R.roadZ(st))
    local toA, toB = math.max(0, z - R.GATE), math.max(0, st.seg.length - R.GATE - z)
    local zoneTxt = st.mode == "ride" and ("no wild POKeMON on the bike" .. ((st.water == "bridge" and "   BRIDGE") or (st.water == "shallow" and "   FORD / SHALLOWS") or ""))
      or (st.biome and ("wild: " .. st.biome.kind .. (st.light and st.light.phase == "night" and " (night)" or "")) or "road: no wild POKeMON")
    lines = {
      ("%s  %s  %s %.0f u/s  boost %.1f s  %s"):format((sd.title or st.rec.name):upper(), st.mode == "ride" and "ON THE BIKE" or "ON FOOT",
        st.light and st.light.phase:upper() or "", math.abs(st.v or 0), st.boostT or 0, zoneTxt)
        .. "   heading " .. require("src.colosseum.plus.road.RoadFrame").compass(st.mode == "ride" and st.heading or math.rad(f.player.facing or 0)), -- round 6
      ("< %s %s u      %s %s u >      ride steps %d  odometer %s u"):format(placeTitle(sd.a), fmtU(toA), placeTitle(sd.b), fmtU(toB),
        st.rideSteps or 0, fmtU(st.odometer or 0)),
      st.mode == "ride" and "steer A/D or stick   throttle W or RT   brake S or LT   boost Shift or A   GET OFF (slow) E/Enter or X"
        or ("walk WASD or stick   GET ON near the bike: E/Enter or X" .. (st.toast and ("   (" .. st.toast .. ")") or "")),
    }
  else
    lines = {
      ("OPEN ROAD TEST PATCH  %s  %s  %.0f u/s  boost %.1f s  ride steps %d  odometer %.0f u  %s"):format(st.mode == "ride" and "ON THE BIKE" or "ON FOOT",
        st.light and st.light.phase:upper() or "", math.abs(st.v or 0), st.boostT or 0, st.rideSteps or 0, st.odometer or 0,
        ({ "sand", "hardpan", "road" })[st.kind or 1] or ""),
      st.mode == "ride" and "steer A/D or stick   throttle W or RT   brake S or LT   boost Shift or A   GET OFF (slow) E/Enter or X"
        or ("walk WASD or stick   GET ON near the bike: E/Enter or X" .. (st.toast and ("   (" .. st.toast .. ")") or "")),
    }
  end
  local lh = fnt:getHeight() + 2
  if f.showHud then -- road3 (user 2026-12-16): these lines are DEBUG - shown only with the field's dev HUD (H); players get the title toast
    local y0 = h - #lines * lh - 12 * u
    g.setColor(0, 0, 0, 0.55)
    g.rectangle("fill", 0, y0 - 6 * u, w, #lines * lh + 12 * u)
    g.setColor(1, 0.92, 0.7, 1)
    for i, s in ipairs(lines) do g.print(s, 12 * u, y0 + (i - 1) * lh) end
  end
  pcall(require("src.colosseum.plus.road.RideInput9").draw, st, f) -- road9: the bike's touch buttons (touch input only: ColoInput9)
  do local okRB, BT = pcall(require, "src.colosseum.plus.railbike.BikeTune"); if okRB then pcall(BT.hud, st, f, w, h, u) end end -- railbike1: the time trial clock, the JUMP prompt (plus/railbike/BikeTune)
  -- road3: the player-facing location toast on entering a road (its title), a few seconds
  local cineOk, cineDrawn = pcall(function() return require("src.colosseum.plus.ux.CineText").roadBanners(st, f, w, h, u) end); cineDrawn = cineOk and cineDrawn -- cinetext1: the three banners below drawn smooth (plus/ux/CineText); the old blocks skip
  local tb = st.titleBanner
  if tb and tb.t > 0 and not st.banner and not cineDrawn then -- cinetext1
    local fb = f:font(24 * u)
    g.setFont(fb)
    local tw = fb:getWidth(tb.text) + 40 * u
    local a = math.min(1, tb.t, (R.TITLE_S - tb.t) * 3 + 0.2)
    g.setColor(0, 0, 0, 0.6 * a)
    g.rectangle("fill", (w - tw) / 2, 60 * u, tw, fb:getHeight() + 16 * u, 6 * u, 6 * u)
    g.setColor(1, 0.95, 0.85, a)
    g.print(tb.text, (w - tw) / 2 + 20 * u, 68 * u)
  end
  -- round 6: a road event's banner (the bike is being stopped)
  if st.eventBanner and not cineDrawn then -- cinetext1
    local fb = f:font(26 * u)
    g.setFont(fb)
    local s2 = st.eventBanner.title
    local tw = fb:getWidth(s2) + 48 * u
    local a = math.min(1, st.eventBanner.t)
    g.setColor(0.35, 0.02, 0.02, 0.75 * a)
    g.rectangle("fill", (w - tw) / 2, 110 * u, tw, fb:getHeight() + 16 * u, 6 * u, 6 * u)
    g.setColor(1, 0.85, 0.8, a)
    g.print(s2, (w - tw) / 2 + 24 * u, 118 * u)
  end
  -- a stop's banner (its name, GET OFF)
  local b = st.banner
  if b and not cineDrawn then -- cinetext1
    local fb = f:font(24 * u)
    g.setFont(fb)
    local name = b.stop.title or b.stop.id
    local s2 = st.mode == "ride" and (name .. "   -   GET OFF: E / X") or name
    local tw = fb:getWidth(s2) + 40 * u
    local a = math.min(1, b.t)
    g.setColor(0, 0, 0, 0.6 * a)
    g.rectangle("fill", (w - tw) / 2, 60 * u, tw, fb:getHeight() + 16 * u, 6 * u, 6 * u)
    g.setColor(1, 0.86, 0.45, a)
    g.print(s2, (w - tw) / 2 + 20 * u, 68 * u)
  end
  g.setColor(1, 1, 1, 1)
end

-- the session's per-frame entry (PlusBoot): enter when a road room is up, leave when it is gone
function R.tick(session, f, dt)
  if R.INPUT9 and not R._in9 then R._in9 = true; pcall(function() local RI = require("src.colosseum.plus.road.RideInput9"); RI.installSession(session); require("src.colosseum.PadInput41").triggersOwned = RI.triggersOwned end) end -- road9: the bike's buttons kept from the field / online shortcuts; RT / LT not zooming while riding
  if not R._ttPre then R._ttPre = true; pcall(require("src.colosseum.plus.road.TerrainTex").prewarm); pcall(require("src.colosseum.plus.road.RoadLoad9").install) end -- road9: the terrain's detail maps built on a thread before any DRIVE; piece cuts kept / selected by island (road/RoadLoad9)
  -- round 5: the travel seam (DRIVE / FAST TRAVEL) and the visited places (road/RoadNet)
  if f then
    local Net = require("src.colosseum.plus.road.RoadNet")
    pcall(Net.install, f)
    pcall(Net.track, session, f)
  end
  pcall(require("src.colosseum.plus.road.RoadGate").tick, f, dt) -- round 6: the hand-off dissolve
  if f and R.state and R.state.f == f and R.state.whenDecor then pcall(require("src.colosseum.plus.polish.TowerFall1").tick, session, f, R.state, dt) end -- fos1: conditional decor, the tower's fall
  if f and not R._ldWrap then
    -- ROAD round 1: remember the entry a room load asked for (FLY to a camp, back from a stop's room)
    R._ldWrap = true
    local F = getmetatable(f) and getmetatable(f).__index
    if F and F.loadRoom then
      local o = F.loadRoom
      F.loadRoom = function(self, i, entryIx, ...) self._plusEntryWanted = entryIx; return o(self, i, entryIx, ...) end
    end
  end
  if not R._dwHm then R._dwHm = true; pcall(require("src.colosseum.plus.water.DiscWater").installHm); pcall(require("src.colosseum.plus.road.RoadSea").installHm) end -- (ROAD round 2: the sea route's SURF) -- ROAD round 1: + pools wear the disc's animated water
  pcall(require("src.colosseum.plus.road.RoadCave").tick, session, f, dt) -- road6: a road cave's framing camera on arrival (road/RoadCave)
  local st = R.state
  -- ROAD round 2 (the cause of round 1's draw error): a load of the SAME road room (FLY to a camp on this road, a
  -- door back into it) keeps f.rec but releases the room's TexCache - the old state then drew its terrain / water /
  -- gate meshes with released images. A new TexCache is a new room load: leave and enter again.
  if st and f and st.texCache and f.texCache ~= st.texCache and f.rec == st.rec then R.stats.sameRoomReloads = (R.stats.sameRoomReloads or 0) + 1; R.exit(st); st = nil end
  if st and (f ~= st.f or not f or f.rec ~= st.rec) then R.exit(st); st = nil end
  if R._entering and (R._entering.f ~= f or not f or f.rec ~= R._entering.rec or f.texCache ~= R._entering.tc) then R.abortEnter() end -- road9: the room changed mid-enter
  if not st and f and f.player and f.rec and f.rec.plusRoom and f.rec.plusRoom.road then
    local ok, made
    if R.STAGED and type(f.rec.plusRoom.segment) == "table" then ok, made = R.stagedEnter(session, f) else ok, made = pcall(R.enter, session, f) end -- road9: a road segment is entered over several frames
    if ok == "wait" then return end -- road9: (the fade is held black meanwhile; a progress bar is drawn)
    if ok and made then made.texCache = f.texCache end -- ROAD round 2: the TexCache this state's meshes use
    if ok then st = made else
      R.lastError = tostring(made)
      pcall(function() session:toast("road patch: " .. tostring(made), 6) end)
      f.rec.plusRoom = setmetatable({ road = false }, { __index = f.rec.plusRoom }) -- do not retry every frame
    end
  end
  if st then R.update(st, dt) end
end

-- ---- road9: THE STAGED ENTER (user bug 2026-12-17: "freezes and long waits going from OUTSKIRT STAND to PHENAC by
-- choosing DRIVE"). A road segment used to be built in ONE frame (0.5-2.5 s frozen, JIT on / off). Now R.enter runs in a
-- coroutine resumed once a frame for about R.STEP_BUDGET_MS: it yields at the enter's stage marks and inside the
-- roadside pieces' placement (RoadDecor's place), the field's fade is held black meanwhile and R.drawLoading draws a
-- progress bar over it. A room change while it builds abandons it (R.abortEnter releases what it made).
R.STAGED = true
R.STEP_BUDGET_MS = 45
R._entering = nil
R.STAGES = 10 -- (the progress bar: about this many marks + yields to a finished enter)

-- called by the enter (and RoadDecor's place): give the frame back once the budget is spent. Safe anywhere: outside a
-- staged enter, or where a yield cannot cross (a C call), it does nothing.
function R.yieldPoint(stage)
  local E = R._entering
  if not E or not E.co or coroutine.running() ~= E.co then return false end
  if stage then E.stage = stage; E.marks = (E.marks or 0) + 1 end
  if (love.timer.getTime() - (E.t0 or 0)) * 1000 < R.STEP_BUDGET_MS then return false end
  local ok = pcall(coroutine.yield)
  if ok then E.yields = (E.yields or 0) + 1 end
  return ok
end

local function holdFade(f)
  local ev = f and f.events
  if not ev then return end
  if not ev.phase then ev.phase = "in" end
  if ev.phase == "in" then ev.fade = 1 end
end

-- -> "wait" (going on next frame) | true, st (entered) | false, err
function R.stagedEnter(session, f)
  local E = R._entering
  local now = love.timer.getTime()
  if not E then
    E = { f = f, rec = f.rec, tc = f.texCache, session = session, t00 = now, frames = 0, yields = 0, marks = 0, maxMs = 0, stage = "start" }
    E.co = coroutine.create(function() return R.enter(session, f) end)
    R._entering = E
    R.stats.stagedEnters = (R.stats.stagedEnters or 0) + 1
    R.installLoadingDraw(session)
    holdFade(f)
    return "wait" -- (the room's own load already spent this frame)
  end
  E.t0 = now
  E.frames = E.frames + 1
  local okR, res = coroutine.resume(E.co)
  local ms = (love.timer.getTime() - now) * 1000
  if ms > E.maxMs then E.maxMs = ms end
  if not okR then R._entering = nil; R.lastStaged = { err = tostring(res) }; return false, res end
  if coroutine.status(E.co) == "dead" then
    R._entering = nil
    R.lastStaged = { frames = E.frames, yields = E.yields, maxStepMs = E.maxMs, wallMs = (love.timer.getTime() - E.t00) * 1000 }
    if type(res) == "table" then res.staged = R.lastStaged; res.loadT = 0 end
    return true, res
  end
  holdFade(f)
  return "wait"
end

-- a room change mid-enter: what the half-built state made is released (once the terrain room is the field's room,
-- the next room load releases it through f.room as usual)
function R.abortEnter()
  local E = R._entering
  R._entering = nil
  if not E then return end
  R.stats.stagedAborts = (R.stats.stagedAborts or 0) + 1
  local st = E.st
  if not st then return end
  local f = E.f
  if f and f.room and f.room.terrain and f.room._st == st then return end
  pcall(function() st.stream:release() end)
  pcall(require("src.colosseum.plus.road.RoadVista").release, st)
  pcall(require("src.colosseum.plus.road.RoadBiomeFx").release, st)
  pcall(require("src.colosseum.plus.road.RoadMerge").release, st)
  pcall(require("src.colosseum.plus.road.RoadFalls").release, st)
  for _, gm in ipairs(st.gates or {}) do pcall(gm.mesh.release, gm.mesh) end
end

-- the progress bar over the held black (the session's draw, wrapped once)
function R.installLoadingDraw(session)
  if type(session) ~= "table" or session._road9draw then return end
  session._road9draw = true
  local od = session.draw
  if type(od) ~= "function" then return end
  session.draw = function(self, ...)
    local r = od(self, ...)
    pcall(R.drawLoading, self)
    return r
  end
end

function R.loadingProgress()
  local E = R._entering
  if E then return math.min(0.85, ((E.marks or 0) + (E.yields or 0) * 0.5) / (R.STAGES + 4) * 0.85), E end
  local st = R.state
  if st and st.holdT and st.stream then
    local want, have = 0, 0
    local fcx, fcz = math.floor(st.x / Terrain.CHUNK), math.floor(st.z / Terrain.CHUNK)
    for cz = fcz - 1, fcz + 1 do for cx = fcx - 1, fcx + 1 do
      if st.stream:inside(cx, cz) then want = want + 1; if st.stream.meshes[cx .. "," .. cz] then have = have + 1 end end
    end end
    return 0.85 + 0.15 * (want > 0 and have / want or 1), nil
  end
  return nil
end

function R.drawLoading(session)
  local p, E = R.loadingProgress()
  if not p then return end
  local f = E and E.f or (R.state and R.state.f)
  local ev = f and f.events
  if not (ev and ev.phase == "in" and (ev.fade or 0) > 0.6) then return end -- (only over the black)
  local g = love.graphics
  local w, h = g.getDimensions()
  local u = math.max(1, math.min(w, h) / 720)
  local bw, bh = math.floor(math.min(w * 0.5, 420 * u)), math.max(4, math.floor(6 * u))
  local x, y = math.floor((w - bw) / 2), math.floor(h * 0.62)
  g.push("all")
  g.setColor(1, 1, 1, 0.18)
  g.rectangle("fill", x, y, bw, bh, bh / 2, bh / 2)
  g.setColor(1, 0.86, 0.45, 0.9)
  g.rectangle("fill", x, y, math.max(bh, bw * p), bh, bh / 2, bh / 2)
  local title = E and E.rec and E.rec.plusRoom and E.rec.plusRoom.segment and E.rec.plusRoom.segment.title
  if not title and R.state and R.state.segDef then title = R.state.segDef.title end
  if title and f.font then
    local fnt = require("src.colosseum.plus.ux.CineText").font(16 * u, f) -- cinetext1: (linear filtered at its drawn size)
    g.setFont(fnt)
    g.setColor(1, 0.95, 0.85, 0.85)
    g.printf(tostring(title):upper(), 0, y - fnt:getHeight() - 10 * u, w, "center")
  end
  g.pop()
end

return R
