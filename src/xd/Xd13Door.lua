-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE DOOR WALK-IN IN THE GAME'S ORDER (round 13). No game data here.
--
-- XD's rooms name their doors exactly as Colosseum's do (RoomLinks): a door's "come near"
-- interaction row (method 2) calls the common door function with a row of the door table
-- (XD's: common_rel slot 0x804E890C, Xd5Import.doors - +0x0E the open flag, +0x10 the lock
-- flag, +0x16 the room model's set), and the same trigger plane's "walk into" row (method 1)
-- is the warp. The engine is Colosseum's (FORMATS.md "Doors", field/DoorHold66: native 96 runs
-- INSIDE the room loop's plane pass and holds it - the player stops - until the door's clip has
-- ended, then the pass goes on with the plane's method-1 rows: the warp is asked for after the
-- door; the player walks on until he crosses the plane, then the 0.5 s fade). The port, for an
-- XD floor:
--   * a fresh touch of a come-near door plane whose door is shut and not locked (XdState: the
--     row's open flag clear, its lock flag set or 0) opens it: the open flag is set and the
--     door's model plays its first clip (FieldProps.OPEN_CLIP, PropAnim's 0.5 a tick); the
--     player stands, held (the scene lock), for the clip's length;
--   * then the player walks on (the pad's own walk, straight through the plane) until he
--     crosses it (field/Walk68) - or at most WALK_MAX s - and the plane's warp row is taken;
--     a door with no warp row (a room's inner door) just lets him go on;
--   * a room's OUTSIDE door that the scripts open (38.24: the door rows' flag) and whose warp
--     plane is reached the same way (XdFieldScripts.doorWalkIn's case) gets the same stop /
--     open / walk / warp instead of the old open-and-warp at once;
--   * the doors' open flags are cleared when the floor changes (Colosseum's are the flag
--     table's temporary area, field/DoorArea15) - a door is shut again on the way back.
-- RECONSTRUCTED: XD's own door task (0x80121ED8) is not read past the table; the open sound
-- is not played (XD's sound effects are not ported).
-- xd19: the open sound plays now (Xd19Audio wraps M.begin: the door row's +0x07 kind -> 0x80121ED8's id).

local M = { ON = true }
M.WALK_MAX = 0.8
M.FPS = 30 -- the door clip's frames a second (models/PropAnim: 0.5 a 1/60 s tick)
M.HOLD_CAP = 3 -- s: the hold never outlasts this (a clip that does not end)
M.stats = { holds = 0, warps = 0, walkIns = 0 }
M.opened = {} -- the open flags this module set on the current floor

local St = function() return require("src.xd.XdState") end

-- (pure) is the door row shut and openable? (open flag clear; no lock flag or it is set)
function M.openable(row, flag)
  if not row then return false end
  if row.open and row.open > 0 and flag(row.open) then return false end
  if row.lock and row.lock > 0 and not flag(row.lock) then return false end
  return true
end
-- (pure) the hold's length in seconds for a clip of n frames
function M.holdSeconds(frames) return math.max(0, (frames or 0) / M.FPS) end

local function isXd(f)
  local sc = f and f.scripts
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return sc and XS and getmetatable(sc) == XS
end

local function rowOf(f, id)
  local sc = f.scripts
  local r5 = sc and sc.r5 and sc:r5()
  return r5 and r5.doorRows and r5.doorRows[id]
end

local function warpLink(ev, plane)
  for _, k in ipairs(ev:links(ev.f.rec)) do
    if k.t == plane and k.m == 1 and k.k == "warp" and k.to then return k end
  end
  return nil
end

-- the walk-on's move (Field:tryMove without the wall push): through the open doorway
function M.freeMove(f, mx, mz)
  local p = f.player
  local nx, nz = p.x + mx, p.z + mz
  local y = f.coll and f.coll:floorAt(nx, nz, p.y, 8)
  p.x, p.z = nx, nz
  if y then p.y = y end
  return true
end

-- open a door actor (its first clip) and hold the player for it
function M.begin(ev, a, plane, flagId)
  local f = ev.f
  local P = f.props
  local st = f.scripts.state
  if flagId and flagId > 0 and St().flag(st, flagId) ~= 1 then
    St().setFlag(st, flagId, true)
    M.opened[flagId] = true -- shut again when the floor is left (only the doors opened here)
  end
  a.locked = nil
  local frames = 0
  if P and P.open then
    a.loop, a.hold = nil, nil
    pcall(P.open, P, a)
    frames = a.clip and a.clip.frames or 0
  end
  local p = f.player
  if p and p.setRole then pcall(p.setRole, p, "idle") end
  f.scripts.cut.locked = true
  ev.hold13 = { plane = plane, t = 0, wait = M.holdSeconds(frames), a = a }
  M.stats.holds = M.stats.holds + 1
  return true
end

-- FieldEvents.afterMove (through DoorHold66.step): true = this frame's pass is held
function M.step(ev, dt)
  local f = ev.f
  local h = ev.hold13
  if h then
    h.t = h.t + (dt or 0)
    if not h.walk then
      local a = h.a
      if (h.t < h.wait or (a and a.state == "opening")) and h.t < M.HOLD_CAP then return true end
      f.scripts.cut.locked = false
      h.k = h.k0 or warpLink(ev, h.plane)
      if not h.k then ev.hold13 = nil; return false end
      h.walk, h.t = true, 0
      local p = f.player
      h.lx, h.ly, h.lz = p.x, p.y, p.z
      -- XD's trigger plane is flush with the doorway: through the open door the walls do not
      -- hold him back (the walk-on's own moves, no wall push; the floor kept where there is one)
      f.tryMove = M.freeMove
      h.free = true
    end
    -- the walk on: straight ahead until the plane is crossed
    local p = f.player
    local W68 = require("src.colosseum.field.Walk68")
    local fx, fz = math.sin(math.rad(p.facing or 0)), math.cos(math.rad(p.facing or 0))
    local cy = f.camYaw or 0
    local rx, rz = math.cos(cy), -math.sin(cy)
    local ux, uz = -math.sin(cy), -math.cos(cy)
    f.autoMove = { fx * rx + fz * rz, fx * ux + fz * uz, 1, true }
    local hit = W68.tris(f.coll, h.plane) and W68.crossed(f.coll, h.plane, h.lx, h.ly, h.lz, p.x, p.y, p.z)
    h.lx, h.ly, h.lz = p.x, p.y, p.z
    if hit or h.t >= M.WALK_MAX then
      f.autoMove = nil
      if h.free then f.tryMove = nil end
      ev.hold13 = nil
      if not ev.phase then ev:startWarp(h.k); M.stats.warps = M.stats.warps + 1 end
    end
    return true
  end
  -- the come-near doors open only through the stop (not by FieldProps' nearness)
  for _, d in pairs(f.props and f.props.doors or {}) do if d.a and d.a.state ~= "open" and d.a.state ~= "opening" then d.a.held = true end end
  if ev.phase or ev.box or ev.map or not ev.armed then return false end
  local sc = f.scripts
  if sc.cut.locked or (sc.talk and not sc.talk.done) then return false end
  local prev, now, fresh = ev._x13 or {}, {}, {}
  for _, t in ipairs(f.touching or {}) do if t.id ~= nil then now[t.id] = true; if not prev[t.id] then fresh[t.id] = true end end end
  ev._x13 = now
  if not next(fresh) then return false end
  local flag = function(id) return St().flag(sc.state, id) == 1 end
  for _, k in ipairs(ev:links(f.rec)) do
    if k.k == "door" and k.m == 2 and k.door and fresh[k.t] then
      local row = rowOf(f, k.door)
      local d = f.props and f.props.doors and f.props.doors[k.door]
      if row and d and d.a and M.openable(row, flag) and d.a.state ~= "open" and d.a.state ~= "opening" then
        return M.begin(ev, d.a, k.t, row.open)
      end
    end
  end
  return false
end

-- XdFieldScripts.doorWalkIn's case (a scripted outside door): the same stop / open / walk / warp
function M.walkIn(scripts, a, k)
  local ev = scripts.f.events
  if not (ev and a and k) then return false end
  M.stats.walkIns = M.stats.walkIns + 1
  M.begin(ev, a, k.t, nil)
  ev.hold13.k0 = k
  return true
end

-- a floor change: the open flags this module set are cleared (the door is shut again on the
-- way back); a door the scripts opened (38.24) keeps its flag
function M.leave(scripts)
  local n = 0
  for id in pairs(M.opened) do
    if St().flag(scripts.state, id) == 1 then St().setFlag(scripts.state, id, false); n = n + 1 end
  end
  M.opened = {}
  return n
end

function M.install(XS)
  if XS._xd13door then return end
  XS._xd13door = true
  local DH = require("src.colosseum.field.DoorHold66")
  local oStep, oHold = DH.step, DH.holding
  DH.step = function(ev, dt)
    if M.ON and ev and isXd(ev.f) then
      local ok, r = pcall(M.step, ev, dt)
      if ok then return r end
      local h = ev.hold13
      if h and h.free then ev.f.tryMove = nil; ev.f.autoMove = nil end
      if ev.f.scripts and ev.f.scripts.cut then ev.f.scripts.cut.locked = false end
      ev.hold13 = nil
      return false
    end
    return oStep(ev, dt)
  end
  DH.holding = function(ev)
    if ev and ev.hold13 and not ev.hold13.walk then return true end
    return oHold(ev)
  end
  -- the scripted outside doors: the walk-in through M.walkIn (stop, open, walk, warp)
  local oWalk = XS.doorWalkIn
  XS.doorWalkIn = function(s)
    if not M.ON then return oWalk(s) end
    local ev = s.f and s.f.events
    if ev and ev.hold13 then return end
    local rawStart = ev and rawget(ev, "startWarp")
    local hit
    if ev then
      ev.startWarp = function(e, k) hit = k end -- catch the old instant warp, keep its choice
    end
    local P = s.f.props
    local rawOpen = P and rawget(P, "open")
    local opened
    if P then P.open = function(pp, a) opened = a end end
    local ok = pcall(oWalk, s)
    if ev then ev.startWarp = rawStart end
    if P then P.open = rawOpen end
    if ok and hit and opened then M.walkIn(s, opened, hit) elseif ok and hit and ev then ev:startWarp(hit) end
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    if s.rec and s.rec ~= rec then pcall(M.leave, s) end
    return oLoad(s, rec)
  end
end

return M
