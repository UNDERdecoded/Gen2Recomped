-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SCENES round 1: FIRST-ENTRY ROAD FLYOVERS (user 2026-12-19: "in the road areas create cutscenes when they
-- first enter, showing them some of the highlighted areas etc").
--
-- The first time Wes is on a road segment (R1-R9, the Northreach, the sea routes - any room with a `segment`), once per
-- save (+ flag scenes1.tour_<room>), a short scenery tour plays before he rides on:
--   * the road's name as a title card over a high shot along the road ahead;
--   * up to M.MAX_SPOTS highlights of THAT road, read from its own data - its stops (outposts, huts, springs, camps), its
--     turn-offs (the room's doors to + rooms: trail mouths, cave doors, depot spurs, launch roads), its falls and lakes -
--     the nearest ahead of Wes first (within M.REACH road units, where the streamed terrain is drawn), each framed from
--     the road's side with its name as a caption;
--   * the horizon: from above Wes, along the road toward the destination at its far end (the place's own impostor);
--   * the camera comes back down onto Wes and hands the view back (bike or on foot).
-- A scenery tour can be skipped: hold START (scene/SceneCam draws the hint). The tour runs as a + script thread (the scene
-- lock, plus/space/SpaceScene's camera, bars and title card); its shots go through scene/SceneCam's guard (the road's
-- terrain) and its people / kit buildings are drawn round the shot's target while it plays (the road culls them by the
-- camera's target). Pure planning in M.plan (tests build a road by hand). Original code.

local M = {}
M.stats = { started = 0, planned = 0, skipped = 0 }
M.MAX_SPOTS = 4
M.REACH = 6000      -- road units ahead of / behind Wes a highlight may be (the streamed rings reach ~7,000 u)
M.DELAY = 0.8       -- seconds on the road (faded in, streamed) before the tour starts
M.SAME_STOP = 1000  -- scenes2: stops closer than this (|dx| + |dz|, road units) are one highlight
M.OFF = false

local sqrt, sin, cos, atan2, min, max, abs, rad = math.sqrt, math.sin, math.cos, math.atan2, math.min, math.max, math.abs, math.rad

local function curveX(seg, z)
  local okT, T = pcall(require, "src.colosseum.plus.road.Terrain")
  if okT and T.curve then return T.curve(seg.curve or { { 0, 0 } })(z) end
  return 0
end
local function segLength(seg)
  local L = 0
  for _, c in ipairs(seg.curve or {}) do if c[1] > L then L = c[1] end end
  if seg.chunks and seg.chunks.z1 then L = max(L, (seg.chunks.z1 + 1) * 2048 * 0.95) end
  return L
end
M.segLength = segLength

-- scenes2: a stop's rank by what stands there (a bare sign is a weak highlight)
local STOP_RANK = { outpost = 3, town = 3, camp = 3, oasis = 3, cave = 2.5, roadblock = 2, sign = 1 }
M.STOP_RANK = STOP_RANK

-- the road's highlights in ROAD units: { id, title, x, z, kind, rank, (stop) cx, cz, size, mouth }
function M.highlights(def, content)
  local seg = def.segment
  local out = {}
  local function add(e, kind, rank, title)
    if type(e) ~= "table" or type(e.x) ~= "number" or type(e.z) ~= "number" then return end
    out[#out + 1] = { id = e.id or (kind .. #out), title = title or e.title, x = e.x, z = e.z, kind = kind, rank = rank,
      f = e.f, w = e.w, h = e.h, r = e.r } -- scenes2: a fall's way / width / drop, a stop's or lake's reach (the framing)
  end
  for _, e in ipairs(seg.stops or {}) do
    if type(e.x) ~= "number" and type(e.z) == "number" then e = setmetatable({ x = curveX(seg, e.z) }, { __index = e }) end -- (a roadblock across the road)
    -- scenes2: two stops of one place (R8's TOWER ROAD STOP and its BUS STOP) are one highlight - the bigger one's
    local dup
    for _, o in ipairs(out) do if o.kind == "stop" and type(e.x) == "number" and abs(o.x - e.x) + abs(o.z - e.z) < M.SAME_STOP then dup = o end end
    if not dup then add(e, "stop", STOP_RANK[e.kind] or 3); out[#out].stopKind = e.kind; out[#out].decor = e.decor
    elseif (e.r or 0) > (dup.r or 0) then dup.id, dup.title, dup.x, dup.z, dup.r, dup.stopKind, dup.decor = e.id, e.title, e.x, e.z, e.r, e.kind, e.decor end
  end
  for _, e in ipairs(seg.falls or {}) do add(e, "falls", 3) end
  for _, e in ipairs(seg.landmarks or {}) do add(e, "landmark", 3) end
  for _, e in ipairs(seg.lakes or {}) do add(e, "lake", 2) end
  for _, e in ipairs(seg.pools or {}) do
    local dup = false
    for _, o in ipairs(out) do if abs(o.x - e.x) + abs(o.z - e.z) < 300 then dup = true end end
    if not dup then add(e, "pool", 1) end
  end
  for _, d in ipairs(def.doors or {}) do
    local to = d.to and d.to.room
    local room = to and content and content.rooms and content.rooms[to]
    if (room or not content) and not d.noTour then -- roadhm2: a secret mouth (road/RoadHm1: `noTour`) is no tour highlight - R3's stash tunnel showed "SNAGEM STASH" on arrival
      local near = false
      for _, o in ipairs(seg.stops or {}) do if type(o.x) == "number" and type(o.z) == "number" and abs(o.x - d.x) + abs(o.z - d.z) < 450 then near = true end end -- (scenes2: every stop, a merged one too)
      if not near then add(d, "door", 2, room and room.title or nil) end
    end
  end
  -- a road without stops (the sea's deep route): its people (keepers, divers) and finds are its highlights
  if #out == 0 then
    for _, e in ipairs(def.npcs or {}) do add(e, "person", 1) end
  end
  for _, h in ipairs(out) do if not h.title then h.title = tostring(h.id):gsub("_", " "):upper() end end
  for _, h in ipairs(out) do if h.kind == "stop" then M.cluster(def, h) end end
  return out
end

-- scenes2: what a STOP shows - its own decor, the room's kit buildings / props / people within its reach (road units):
-- the target is their centre and the frame their spread (a camp of a tent and a fire is framed close, an outpost's
-- buildings wide); a CAVE stop is its mouth (road/RoadEntrances: the door into the cave, opening toward the road)
function M.cluster(def, h)
  local pts = {}
  local R = (h.r or 200) + 60
  local function put(x, z, r) if type(x) == "number" and type(z) == "number" and (x - h.x) ^ 2 + (z - h.z) ^ 2 <= R * R then pts[#pts + 1] = { x, z, r or 12 } end end
  for _, d in ipairs(h.decor or {}) do put(h.x + (d[2] or 0), h.z + (d[3] or 0), 14 * (d[5] or 1)) end
  for _, b in ipairs(def.buildings or {}) do put(b.x, b.z, b.r or 46) end
  for _, l in ipairs({ "props", "npcs" }) do for _, e in ipairs(def[l] or {}) do put(e.x, e.z, l == "props" and 12 * (e.scale or 1) or 9) end end
  if h.stopKind == "cave" then
    for _, d in ipairs(def.doors or {}) do
      local to = d.to and d.to.room
      if type(d.x) == "number" and ((to and to == "plus:" .. tostring(h.id)) or (d.x - h.x) ^ 2 + (d.z - h.z) ^ 2 < 60 * 60) then
        h.mouth = { x = d.x, z = d.z }
        h.cx, h.cz, h.size = d.x, d.z, 60
        return h
      end
    end
  end
  if #pts == 0 then h.size = max(60, (h.r or 0) * 0.45); return h end
  local cx, cz = 0, 0
  for _, q in ipairs(pts) do cx, cz = cx + q[1], cz + q[2] end
  cx, cz = cx / #pts, cz / #pts
  local spread = 0
  for _, q in ipairs(pts) do spread = max(spread, sqrt((q[1] - cx) ^ 2 + (q[2] - cz) ^ 2) + q[3]) end
  h.cx, h.cz, h.size = cx, cz, max(60, spread + 20, (h.r or 0) * 0.45) -- (an island / a camp ground: at least its own reach)
  return h
end

-- SCENES round 2: the highlight's own SIZE (u) and kind-specific framing data
local function spotSize(h)
  if h.kind == "falls" then return max(h.w or 80, (h.h or 120) * 0.8) end
  if h.kind == "stop" then return min(320, h.size or max(90, (h.r or 160) * 0.55)) end
  if h.kind == "lake" or h.kind == "pool" then return min(420, max(70, h.r or 120)) end
  if h.kind == "door" then return 50 end
  return max(40, h.r or 60)
end
M.spotSize = spotSize
-- natural highlights are not lit at night (the stops have their lamps)
local DARK_AT_NIGHT = { falls = true, lake = true, pool = true }
M.MIN_GOOD = 2       -- fewer than this within reach: highlights farther along the segment are streamed in for the tour

-- the tour's plan from Wes's road spot (lx, lz): { spots = { highlight... }, dir = +1 / -1, dest = { title, z } }
-- opts.night: the clock's night phase (unlit natural highlights rank lower)
function M.plan(def, content, lx, lz, opts)
  opts = opts or {}
  local seg = def.segment
  local L = segLength(seg)
  local dir = lz <= L * 0.5 and 1 or -1
  local all = M.highlights(def, content)
  local ahead, behind, far = {}, {}, {}
  for _, h in ipairs(all) do
    local rank = h.rank or 1
    if opts.night and DARK_AT_NIGHT[h.kind] then rank = rank * 0.4 end
    h.d = abs(h.z - lz) / rank
    h.far = nil
    local dz = (h.z - lz) * dir
    if abs(h.z - lz) <= M.REACH then
      if dz >= -200 then ahead[#ahead + 1] = h else behind[#behind + 1] = h end
    else far[#far + 1] = h end
  end
  table.sort(ahead, function(a, b) return a.d < b.d end)
  table.sort(behind, function(a, b) return a.d < b.d end)
  table.sort(far, function(a, b) return a.d < b.d end)
  local spots = {}
  for _, h in ipairs(ahead) do if #spots < M.MAX_SPOTS then spots[#spots + 1] = h end end
  for _, h in ipairs(behind) do if #spots < min(2, M.MAX_SPOTS) then spots[#spots + 1] = h end end
  -- round 2: a road with fewer than MIN_GOOD highlights in reach shows the next ones along it (the tour streams them in)
  for _, h in ipairs(far) do
    if #spots >= M.MIN_GOOD then break end
    h.far = true
    spots[#spots + 1] = h
  end
  -- shown in the order a rider meets them
  table.sort(spots, function(a, b) return (a.z - lz) * dir < (b.z - lz) * dir end)
  local endK = dir > 0 and "b" or "a"
  local e = seg[endK] or {}
  M.stats.planned = M.stats.planned + 1
  local okT, dt = pcall(function() return require("src.colosseum.plus.PlusStoryText").endTitle(e, opts.field) end) -- fix-plus 1: a story-aware end title
  return { spots = spots, dir = dir, length = L, dest = { title = (okT and dt) or e.title or "", z = dir > 0 and L or 0 } }
end

-- a road direction (road units) -> a world yaw
local function yawOf(fr, x0, z0, dx, dz)
  local ax, az = fr:toWorld(x0, z0)
  local bx, bz = fr:toWorld(x0 + dx, z0 + dz)
  return atan2(bx - ax, bz - az)
end
local function wrapA(a) return (a + math.pi) % (2 * math.pi) - math.pi end

-- world eye / at for a highlight (road units h). round 2: framed by the highlight's own size and kind, so the subject
-- fills the shot - a fall from its plunge pool looking back up at the lip (the water falls toward the camera), a stop
-- from the road side at a distance set by its reach, a lake from high over its shore; the bearing leans toward the
-- sun (opts.sunYaw: the lit side faces the camera) within each kind's arc, and opts.clear(at, yaw, elev, dist) (the
-- road's terrain / buildings) picks the clearest bearing of the arc. Pure but for the frame / height callbacks.
function M.spotShot(fr, seg, h, lz, height, dir, opts)
  opts = opts or {}
  dir = dir or 1
  local rx = curveX(seg, h.z)
  local side = (h.x - rx) >= 0 and 1 or -1
  local size = spotSize(h)
  local wx, wz = fr:toWorld(h.x, h.z)
  local hy = height(wx, wz)
  local at, base, arc, dist, elev
  if h.kind == "falls" then
    -- the lip at (x, z), the water falls out along f; the sheet's middle half-way down, a little out from the lip
    local a = rad(tonumber(h.f) or 0)
    local fx, fz = sin(a), cos(a)
    local drop = tonumber(h.h) or 120
    local mx, mz = fr:toWorld(h.x + fx * 14, h.z + fz * 14)
    local px, pz = fr:toWorld(h.x + fx * (drop * 0.6 + 60), h.z + fz * (drop * 0.6 + 60))
    local footY = height(px, pz)
    at = { mx, footY + drop * 0.5, mz }
    base = yawOf(fr, h.x, h.z, fx, fz)                 -- out of the face: the camera faces the falling water
    arc = { 0, 20, -20, 40, -40, 60, -60 }
    dist = min(560, max(250, size * 3.1))               -- (the lip and the plunge pool both in)
    elev = 14
  elseif h.mouth then
    -- a cave stop: its mouth (the door into the cave), seen from the road it opens toward
    local mside = (h.mouth.x - curveX(seg, h.mouth.z)) >= 0 and 1 or -1
    local mx, mz = fr:toWorld(h.mouth.x, h.mouth.z)
    at = { mx, height(mx, mz) + 20, mz }
    base = yawOf(fr, h.mouth.x, h.mouth.z, -mside, -dir * 0.25)
    arc = { 0, 20, -20, 40, -40 }
    dist, elev = 250, 13
  else
    local cx, cz = wx, wz
    if h.cx then cx, cz = fr:toWorld(h.cx, h.cz) end
    at = { cx, height(cx, cz) + (h.kind == "stop" and 22 or h.kind == "door" and 18 or 12), cz }
    -- from the road's side, a little back toward the rider
    base = yawOf(fr, h.cx or h.x, h.cz or h.z, -side, -dir * 0.45)
    arc = { 0, 25, -25, 50, -50, 75, -75 }
    if h.kind == "lake" or h.kind == "pool" then dist, elev = min(700, max(240, size * 2.4)), 34
    elseif h.kind == "door" then dist, elev = 210, 16
    elseif h.kind == "person" then dist, elev = 120, 12
    else dist, elev = min(560, max(170, size * 2.2)), (seg.sea or seg.seabed) and 32 or 24 end
  end
  -- the bearing: the clearest of the arc, then the one most toward the sun (the subject's lit side), then the closest to
  -- the kind's own bearing
  local best, bestS, bestD
  for i, off in ipairs(arc) do
    local yaw = base + rad(off)
    local d = opts.clear and opts.clear(at, yaw, rad(elev), dist) or dist
    local s = min(1, d / dist) * 2 - i * 0.02
    if opts.sunYaw then s = s + 0.35 * cos(wrapA(yaw - opts.sunYaw)) end
    if not bestS or s > bestS then best, bestS, bestD = yaw, s, d end
  end
  local yaw = best
  local d = bestD or dist
  local ce = cos(rad(elev))
  local eye = { at[1] + sin(yaw) * ce * d, at[2] + sin(rad(elev)) * d, at[3] + cos(yaw) * ce * d }
  -- never under the ground at the eye (a hill between)
  local gy = height(eye[1], eye[3])
  if eye[2] < gy + 30 then eye[2] = gy + 30 end
  return eye, at, { size = size, dist = d, want = dist, yaw = yaw }
end

-- the tour thread (p = a + script api with SpaceScene / SceneCam installed)
function M.run(p, arg)
  local SC = require("src.colosseum.plus.scene.SceneCam")
  local SS = require("src.colosseum.plus.space.SpaceScene")
  local f, st, def, plan = arg.f, arg.st, arg.def, arg.plan
  local seg = def.segment
  local fr = st.frame
  local function height(x, z) local ok, y = pcall(st.coll.sample, st.coll, x, z); return ok and y or 0 end
  local rec0 = f.rec
  local function waitS(s)
    local t = 0
    while t < s do
      if SC.skipNow then return false end
      if SC.f ~= f or f.rec ~= rec0 then M.stats.left = (M.stats.left or 0) + 1; return false end -- (the room changed under the tour: stop)
      p.wait(0.1); t = t + 0.1
    end
    return true
  end
  local c0 = SC.ctx(f)
  local function clear(at, yaw, elev, dist) return SC.clearDist(c0, at, yaw, elev, dist) end
  local function guard(eye, at)
    local dx, dy, dz = eye[1] - at[1], eye[2] - at[2], eye[3] - at[3]
    local hz = sqrt(dx * dx + dz * dz)
    local dist = sqrt(hz * hz + dy * dy)
    local d = SC.clearDist(c0, at, atan2(dx, dz), atan2(dy, max(1, hz)), dist)
    local k = d / max(1, dist)
    return { at[1] + dx * k, at[2] + dy * k, at[3] + dz * k }
  end
  local camNow
  local function cam(eye, at, secs)
    SC.tourTarget = at; SS.f = f
    -- (a long jump glides over land that is not streamed: cut instead)
    if camNow and secs > 0 and sqrt((camNow[1] - at[1]) ^ 2 + (camNow[3] - at[3]) ^ 2) > M.CUT_FAR then secs = 0 end
    camNow = at
    p.sceneCam({ eye = guard(eye, at), at = at, secs = secs, raw = true })
    return secs
  end
  -- round 2: stream the terrain in round a spot before the camera goes there (scene/SceneCam.streamFocus -> RoadPatch's
  -- stream focus); false = not in after STREAM_WAIT (the spot is skipped: only highlights that are drawn are shown)
  local function streamIn(x, z)
    SC.tourFocus = { x, z }
    local s = st.stream
    if not (s and s.nearReady) then return true end
    local t = 0
    while t < M.STREAM_WAIT do
      local ok, ready = pcall(s.nearReady, s, x, z)
      if not ok or ready then return true end
      if not waitS(0.1) then return true end
      t = t + 0.1
    end
    M.stats.unstreamed = (M.stats.unstreamed or 0) + 1
    return false
  end
  SC.tourOn = { f = f }
  -- round 2: the road's own location toast / stop banner give way to the tour's title card (R1 showed both)
  st.titleBanner, st.banner = nil, nil
  p.lock()
  p.wait(0.2)
  p.sceneBars(true)
  local pl = f.player
  local lx, lz = fr:toLocal(pl.x, pl.z)
  local dir = plan.dir
  local light = st.light and st.light.lights and st.light.lights.inf and st.light.lights.inf[1]
  local sunYaw = light and (st.light.phase ~= "night") and atan2(light[1], light[3]) or nil
  local ok = true
  M.lastShots = {}
  -- 1. the road ahead from high behind Wes, the road's name
  do
    local az = lz + dir * 900
    local ax, azw = fr:toWorld(curveX(seg, az), az)
    local at = { ax, height(ax, azw) + 20, azw }
    local bx, bz = fr:toWorld(lx, lz - dir * 220)
    local eye = { bx, height(pl.x, pl.z) + 170, bz }
    cam(eye, at, 0)
    if p.sceneTitle then p.sceneTitle(seg.title or def.title or "", 3.4) end
    ok = waitS(3.2)
  end
  -- 2. the highlights (each streamed in first; one that never streams is left out)
  for _, h in ipairs(plan.spots) do
    if not ok then break end
    local eye, at, info = M.spotShot(fr, seg, h, lz, height, dir, { sunYaw = sunYaw, clear = clear })
    if streamIn(at[1], at[3]) then
      -- the terrain round the spot is in now: frame it again on the real ground
      eye, at, info = M.spotShot(fr, seg, h, lz, height, dir, { sunYaw = sunYaw, clear = clear })
      local secs = cam(eye, at, 2.4)
      M.lastShots[#M.lastShots + 1] = { id = h.id, kind = h.kind, eye = eye, at = at, size = info.size, dist = info.dist, cut = secs == 0 }
      ok = waitS(secs == 0 and 0.6 or 1.6)
      if ok and p.sceneTitle and h.title then p.sceneTitle(h.title, 2.6) end
      ok = ok and waitS(2.2)
    else
      M.lastShots[#M.lastShots + 1] = { id = h.id, kind = h.kind, skipped = "not streamed" }
    end
  end
  -- back on Wes's own ground before the horizon and the last shot
  SC.tourFocus = nil
  if ok then streamIn(pl.x, pl.z); SC.tourFocus = nil end
  -- 3. the horizon toward the destination
  if ok and plan.dest then
    local az = lz + dir * 2600
    local ax, azw = fr:toWorld(curveX(seg, az), az)
    local at = { ax, height(ax, azw) + 60, azw }
    local bx, bz = fr:toWorld(lx, lz)
    local eye = { bx, height(pl.x, pl.z) + 120, bz }
    cam(eye, at, 2.6)
    ok = waitS(1.4)
    if ok and plan.dest.title ~= "" and p.sceneTitle then p.sceneTitle("TO " .. plan.dest.title, 2.4) end
    ok = ok and waitS(2.0)
  end
  if not ok then M.stats.skipped = M.stats.skipped + 1; SS.title = nil end
  -- 4. back on Wes, the view handed back
  SC.tourTarget, SC.tourFocus = nil, nil
  if ok then p.shot({ on = "player", frame = "medium", from = 0, secs = 1.4, hold = 0.2 }) end
  p.sceneEnd(ok and 1.0 or 0.4)
  p.wait(ok and 1.1 or 0.5)
  p.sceneBars(false)
  SC.tourOn, SC.skipNow = nil, nil
  p.unlock()
end
M.CUT_FAR = 2600      -- a spot farther than this from the last shot's target: a cut, not a glide
M.STREAM_WAIT = 2.5   -- seconds the tour waits for a spot's ground to stream in

function M.flagName(def) return "tour_" .. tostring(def.id or "road"):gsub("^plus:", "") end

-- per frame (scene/SceneCam.tick): start the tour on a first visit; keep the road drawn round the shot while it plays
function M.tick(s, f, dt)
  local SC = require("src.colosseum.plus.scene.SceneCam")
  if SC.tourOn and SC.tourOn.f == f and SC.tourTarget and f and f.camTarget then
    local t = SC.tourTarget
    f.camTarget[1], f.camTarget[2], f.camTarget[3] = t[1], t[2], t[3]
    M.restore = true
  elseif M.restore and f and f.player and f.camTarget then
    M.restore = nil
    f.camTarget[1], f.camTarget[2], f.camTarget[3] = f.player.x, f.player.y + 9, f.player.z
  end
  if SC.tourOn and SC.tourOn.f ~= f then SC.tourOn = nil end
  if M.OFF or SC.tourOn or not (s and f and f.player and f.rec) then M.wait = nil; return end
  local def = f.rec.plusRoom
  if not (def and type(def.segment) == "table") then M.wait = nil; return end
  local st = SC.roadState(f)
  if not (st and st.isSegment) then return end
  local store = s.store
  local flag = "scenes1." .. M.flagName(def)
  if not store or store:flag(flag) then return end
  if st.holdT or f.battle or (f.events and (f.events.phase or f.events.box or f.events.choiceBox)) then M.wait = 0; return end
  if s.runner and s.runner:busy() then M.wait = 0; return end
  if f.bag and f.bag.ui then return end
  M.wait = (M.wait or 0) + dt
  if M.wait < M.DELAY then return end
  M.wait = nil
  local content = s.watcher and s.watcher.content
  local pl = f.player
  local lx, lz = st.frame:toLocal(pl.x, pl.z)
  local plan = M.plan(def, content, lx, lz, { night = st.light and st.light.phase == "night" })
  store:setFlag(flag, true)
  store.dirty = true
  M.stats.started = M.stats.started + 1
  M.last = { room = def.id, plan = plan }
  s.runner:start("scenes1.tour", { fn = M.run, interactive = true, arg = { f = f, st = st, def = def, plan = plan } })
end

return M
