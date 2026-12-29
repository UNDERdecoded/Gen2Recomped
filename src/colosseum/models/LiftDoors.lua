-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LIFT RIDES WITH THEIR DOORS (models round 6). No disc data here.
--
-- FROM CODE: a lift link of the interaction table (method 2, the common script's function 6 with
-- (lift door, target room, target lift, direction)) runs, in the common script (common_rel, header 0x05960101):
--   native 32, native 151 (0, 100 / 101, 0: Wes's / Rui's collision off), then native 197 (room, lift door, 0x81, 0)
--   = native 97 (0x80116470) mode 0x81: the door set plays its OPEN clip (row +0) once, sound 0x44, the script waits
--   for it; Wes walks to the set's joint (row +8) world position (0x8018AACC, mode bit 0 set), turns (0x8018805C
--   (0.0, 0.5)); the CLOSE clip (row +1), sound 0x44, waited for. Then native 197 mode 0xA4 when the direction is 0
--   (the row's clip +5) else 0xA8 (clip +6): Wes is put on the set's joint (0x20: native 70 0x801845E4 + native 59),
--   the RIDE clip plays (loop mode 0), sound 0x45 (0x80), no wait. A fade (native 28 3, 0.5 s), native 34 hands the
--   target lift + direction to the common script's function 7, native 95 changes the room.
--   Function 7 (on arrival): native 96 (target lift, 3) = shut at once; native 197 mode 0x24 (direction 0) / 0x28:
--   Wes on the joint, the ride clip; cameras 36 / 37; a fade in (native 28 2, 0.5 s); mode 0xC0 = wait for the set's
--   clip, then sound 0x45 stopped (0x801669BC) and 0x46 played; mode 0x82: Wes put at the joint (0x8018C0A8), the
--   OPEN clip + 0x44 (waited), Wes walks to the joint position + 25 on z (sda2 -0x66F8), the CLOSE clip + 0x44
--   (waited). Native 33 ends it.
--   Realgam Tower's lifts are the common script's function 12 (round 41's dome doors): per its 4th parameter the
--   same 0x81 on door 158 / 159 / 160 and the ride 0xA4 / 0xA8 / 0xA4, then native 34 / 95 to the ride room.
--   Every clip at 0.5 a tick (the doors' rate, models/PropAnim).
-- THE PORT before this: the lift link warped at once (FieldEvents: a 0.3 s fade) - no door moved.
-- The ride: native 97 returns the clip's length in 1/100 s, native 157 waits (length / 100 - 0.5) s, the fade takes
-- the last 0.5 s (the port's own fade, FieldEvents.FADE, stands in for native 28's).
-- ROUND 7 (from code): RUI RIDES TOO. Native 197 (0x801C9B6C) sends a lift call through 0x801C8E14 instead of native
--   97 when the partner can come: kind 0 (every lift / tower call) asks 0x801C9910 for his route (straight, via Wes's
--   spot, or one of ten side steps off the midpoint), and the flag (r13 -0x545C) stays for the ride and the arrival.
--   Then mode 0x81: the OPEN clip (waited); Wes walks to the joint -5 on z, Rui 0.2 s later through his waypoints (3 s
--   each at most) to the joint +5; Wes's walk waited, Rui's 3 s at most; both turn to yaw 0.0 over 0.5 s (0x8018805C
--   (char, 0.0, 0.5): an ABSOLUTE yaw - facing 0, out through the doors); the CLOSE clip. Mode 0xA4 / 0xA8 (0x20): both
--   on the joint (Wes -5, Rui +5). Arrival 0x24 the same; 0x82: Wes put at the joint +5, Rui -5, both walk 25 on z
--   (Rui 0.2 s later, both waited), the flag cleared. Realgam's doors (common function 12) all ride on to floor 123,
--   the ride room (models/RideRoom7), whose function 7 then queues the arrival (native 34) and changes room.
-- RECONSTRUCTED: Wes's / Rui's walk speed (the walk clip's stride, FieldActor) and their straight walks (no collision);
-- the route test (0x8012B19C) is the port's wall push sampled along the line; 0x801C9910's first test (the partner
-- slot, 0x8012B5E4) is read as "the straight line is clear".
-- Installed from models/PropAnim's install (wraps FieldEvents startWarp / afterMove / blocksMove / arriveAtLift).

local M = {}
M.OFF = false
M.RATE = 30            -- clip frames per second (0.5 a 60 Hz tick)
M.OUT_Z = 25           -- the walk-out offset (sda2 -0x66F8)
M.FADE_LEAD = 0.5      -- native 97 returns the ride clip's length in 1/100 s (0x801168E8: end frame x 2 / fps x 100);
                       -- the script waits (length / 100 - 0.5) s (native 157, 0x801CA4F8), then fades 0.5 s
M.WALK_CAP = 4         -- seconds a scripted walk may take before Wes is put at its end (a guard)
-- models round 7, with Rui (0x801C8E14, sda2 constants): Wes / Rui stand at the joint -5 / +5 on z inside, walk-in
-- delay 0.2 s, his waits 3.0 s, the turn to yaw 0.0 over 0.5 s, arrival Wes +5 / Rui -5 then 25 out
M.RIDE_DZ = { -5, 5 }
M.OUT_DZ = 5
M.RUI_DELAY = 0.2
M.RUI_CAP = 3.0
M.TURN_TO, M.TURN_TIME = 0, 0.5
M.SND = { DOOR = 0x44, RIDE = 0x45, STOP = 0x46 }
-- Realgam Tower (common function 12): 4th parameter -> door id, ride mode (clip +5 = 5, clip +6 = 6)
M.DOME = { [0x11311800] = { 158, 5 }, [0x11321800] = { 159, 6 }, [0x11331800] = { 160, 5 } }
M.stats = { rides = 0, arrivals = 0, steps = 0, domes = 0, skipped = 0 }

local function PA() return require("src.colosseum.models.PropAnim") end
local function sound(f, id) PA().sound(f, id) end
local function stopSound(id) pcall(function() require("src.colosseum.ColosseumAudio").stop(id) end) end

local function doorActor(f, id)
  local d = f and f.props and f.props.doors and f.props.doors[id]
  local a = d and d.a
  if a and a.doorRow then return a, a.doorRow end
  return nil
end

-- the world position of joint j (0-based) of a set actor at its current clip frame
function M.jointPos(a, j)
  local mesh = a and a.m and a.m.mesh
  local sk = mesh and mesh.skin and mesh.skin.skeleton
  if not sk then return nil end
  if a.clip then pcall(mesh.setPose, mesh, a.clip, a.frame or 0) end
  local w = sk.world and sk.world[(j or 0) + 1]
  if not w then return nil end
  local x, y, z = w[4], w[8], w[12]
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return (a.x or 0) + c * x + s * z, (a.y or 0) + y, (a.z or 0) - s * x + c * z
end

local function clipDone(a)
  local c = a and a.clip
  if not c then return true end
  return (a.frame or 0) >= math.max(0, (c.frames or 1) - 1) - 1e-3
end

local function play(a, k) if k and k >= 0 then return PA().hold(a, k, false) end end

local function walkSpeed(p)
  local Actor = require("src.colosseum.field.FieldActor")
  local ok, v = pcall(Actor.clipSpeed, p.m, p.clipIx)
  return (ok and v) or (Actor.DEFAULT_SPEED and Actor.DEFAULT_SPEED.walk) or 19
end

-- move the player toward (x, z) at walk speed; true when there
local function walk(st, p, x, z, dt)
  local dx, dz = x - p.x, z - p.z
  local d = math.sqrt(dx * dx + dz * dz)
  st.walkT = (st.walkT or 0) + dt
  if d < 0.5 or st.walkT > M.WALK_CAP then
    p.x, p.z = x, z
    st.walkT = nil
    pcall(p.setRole, p, "idle")
    return true
  end
  pcall(p.setRole, p, "walk")
  p.facing = math.deg(math.atan2(dx, dz))
  local step = math.min(d, walkSpeed(p) * dt)
  p.x, p.z = p.x + dx / d * step, p.z + dz / d * step
  return false
end

-- a point on the set's joint (j) offset by (dx, dz) in world axes
local function jointAt(st, dx, dz)
  local x, y, z = M.jointPos(st.a, st.row.joint)
  if not x then return nil end
  return x + (dx or 0), y, z + (dz or 0)
end

local function onJoint(st, p)
  local x, y, z = jointAt(st, 0, st.rui and M.RIDE_DZ[1] or 0)
  if x and p then p.x, p.y, p.z = x, y, z end
  local r = st.rui
  if r and r.a then
    local rx, ry, rz = jointAt(st, 0, M.RIDE_DZ[2])
    if rx then r.a.x, r.a.y, r.a.z = rx, ry, rz; r.a.move, r.a.path = nil, nil end
  end
end

-- 0x8018805C (char, 0.0, 0.5): turn to yaw 0 (facing 0 = +z, out of the lift) over 0.5 s, the shorter way
local function turnStep(a, st, dt)
  st.turnT = (st.turnT or 0) + dt
  local f0 = st.turnFrom or a.facing or 0
  st.turnFrom = f0
  local d = ((M.TURN_TO - f0 + 180) % 360) - 180
  local k = math.min(1, st.turnT / M.TURN_TIME)
  a.facing = (f0 + d * k) % 360
  if k >= 1 then st.turnT, st.turnFrom = nil, nil; return true end
  return false
end

-- Rui's part of a walk (the partner path of 0x801C8E14): a delay, his waypoints (3 s each at most: a timeout
-- leaves him STUCK where he is), then his own spot; true when he is done (or stuck)
local function ruiWalk(r, dt, x, z)
  if not r or not r.a or r.done or r.stuck then return true end
  r.delay = (r.delay or M.RUI_DELAY) - dt
  if r.delay > 0 then return false end
  local tx, tz, cap
  if r.wp and r.wp[r.i or 1] then tx, tz, cap = r.wp[r.i or 1][1], r.wp[r.i or 1][2], true
  else tx, tz = x, z end
  r.t = (r.t or 0) + dt
  if cap and r.t > M.RUI_CAP then r.stuck = true; pcall(r.a.setRole, r.a, "idle"); M.stats.ruiStuck = (M.stats.ruiStuck or 0) + 1; return true end
  if not cap and r.t > M.WALK_CAP * 2 then r.a.x, r.a.z = tx, tz; r.done = true; pcall(r.a.setRole, r.a, "idle"); return true end -- a guard
  local w = { }
  local there = walk(w, r.a, tx, tz, dt)
  if M.followFloor then M.followFloor(M._f, r.a) end -- r8: his walk keeps to the floor (models/RuiRoute8)
  if there then
    r.t = 0
    if cap then r.i = (r.i or 1) + 1 else r.done = true end
  end
  return r.done or false
end

-- does a straight walk from (x0, z0) to (x1, z1) stay clear of walls? (the port's stand-in for 0x8012B19C)
local function clearLine(f, x0, y, z0, x1, z1, r)
  local coll = f and f.coll
  if not coll or not coll.pushWalls then return true end
  local dx, dz = x1 - x0, z1 - z0
  local d = math.sqrt(dx * dx + dz * dz)
  local n = math.max(1, math.ceil(d / 4))
  for i = 1, n do
    local x, z = x0 + dx * i / n, z0 + dz * i / n
    -- the floor under each sample (a step between floors is walked, as the character mover does)
    if coll.floorAt then
      local okF, fy = pcall(coll.floorAt, coll, x, z, y + 12, 24)
      if okF then
        if not fy then return false end
        y = fy
      end
    end
    local ok, nx, nz = pcall(coll.pushWalls, coll, x, y, z, r or 4, 17)
    if ok and nx and ((nx - x) ^ 2 + (nz - z) ^ 2) > 0.25 then return false end
  end
  return true
end
M.clearLine = clearLine

-- 0x801C9910: can Rui reach his lift spot? none = straight there, else via Wes's spot, else one of ten side steps
-- off the midpoint (0.2 x the Rui -> Wes line, turned 90 degrees, 1..10 times); nil = he cannot (the lift runs
-- without him: native 97 alone)
function M.ruiRoute(f, pa, p, tx, tz)
  if clearLine(f, pa.x, pa.y, pa.z, tx, tz, pa.radius) then return {} end
  if clearLine(f, pa.x, pa.y, pa.z, p.x, p.z, pa.radius) then return { { p.x, p.z } } end
  local mx, mz = (pa.x + p.x) / 2, (pa.z + p.z) / 2
  local dx, dz = p.x - pa.x, p.z - pa.z
  local l = math.sqrt(dx * dx + dz * dz)
  if l < 1e-3 then return nil end
  local px, pz
  if p.x > pa.x then px, pz = -dz, dx else px, pz = dz, -dx end
  px, pz = px / l, pz / l
  for k = 1, 10 do
    local cx, cz = mx + px * k, mz + pz * k
    if clearLine(f, pa.x, pa.y, pa.z, cx, cz, pa.radius) and clearLine(f, cx, pa.y, cz, p.x, p.z, pa.radius) then
      return { { cx, cz }, { p.x, p.z } }
    end
  end
  return nil
end

-- one tick of a running sequence (returns true while it holds the field)
function M.step(E, dt)
  local f = E.f
  local st = f and f._lift6
  if not st then return false end
  M._f = f -- r8: the field for the partner's floor follow
  local p = f.player
  M.stats.steps = M.stats.steps + 1
  st.t = (st.t or 0) + dt
  local ph = st.phase
  local r = st.rui
  if ph == "open" then
    if clipDone(st.a) then
      st.phase = "walkin"
      st.tx, st.ty, st.tz = jointAt(st, 0, r and M.RIDE_DZ[1] or 0)
      if r then r.tx, r.ty, r.tz = jointAt(st, 0, M.RIDE_DZ[2]) end
    end
  elseif ph == "walkin" then
    if r and r.tx then ruiWalk(r, dt, r.tx, r.tz) end
    if not st.tx or st.wesIn or walk(st, p, st.tx, st.tz, dt) then
      st.wesIn = true
      -- Wes is there; with Rui (not stuck) wait for him, 3 s at most
      local ruiOk = true
      if r and not r.stuck and not r.done then
        st.ruiWait = (st.ruiWait or 0) + dt
        ruiOk = st.ruiWait > M.RUI_CAP
        if ruiOk then r.stuck = true; M.stats.ruiStuck = (M.stats.ruiStuck or 0) + 1 end
      end
      if ruiOk then st.phase, st.ruiWait = "turn", nil end
    end
  elseif ph == "turn" then
    local wesDone = st.wesTurned or turnStep(p, st, dt)
    st.wesTurned = wesDone
    local ruiDone = true
    if r and r.a and not r.stuck then
      r.turn = r.turn or {}
      ruiDone = r.turned or turnStep(r.a, r.turn, dt)
      r.turned = ruiDone
      if not ruiDone then st.ruiWait = (st.ruiWait or 0) + dt; if st.ruiWait > M.RUI_CAP then ruiDone = true end end
    end
    if wesDone and ruiDone then
      st.ruiWait, st.wesTurned = nil, nil
      play(st.a, st.row.close); sound(f, M.SND.DOOR)
      st.phase = "close"
    end
  elseif ph == "close" then
    if clipDone(st.a) then
      play(st.a, st.ride)
      if st.ride and st.ride >= 0 then sound(f, M.SND.RIDE) end
      st.phase, st.t = "ride", 0
      onJoint(st, p) -- mode 0x20: both riders on the joint (Wes z - 5, Rui z + 5)
    end
  elseif ph == "ride" then
    onJoint(st, p)
    local c = st.a.clip
    local len = c and math.max(0, (c.frames or 1) - 1) / M.RATE or 0
    st.ticks = (st.ticks or 0) + dt
    if st.ticks >= math.max(0, len - M.FADE_LEAD) - 1e-6 then
      st.phase = "warp"
      E._lift6go = true
      local ok, e = pcall(function()
        -- Realgam (common function 12): on to the ride room (models/RideRoom7), else round 41's warp
        if st.k.dome41 and st.p and require("src.colosseum.models.RideRoom7").viaRideRoom(E, st.k, st.p, st.warp) then return end
        st.warp(E, st.k)
      end)
      E._lift6go = nil
      if not ok then f._lift6 = nil; error(e, 0) end
      if not E.phase then f._lift6 = nil end -- the warp refused (room not in the cache)
    end
  elseif ph == "warp" then
    onJoint(st, p)
    if not E.phase then f._lift6 = nil end
    if not E.phase and not st.k.toLift then stopSound(M.SND.RIDE) end -- a tower ride: the ride room plays its own sound
  elseif ph == "aride" then
    onJoint(st, p)
    if clipDone(st.a) and not E.phase then
      stopSound(M.SND.RIDE); sound(f, M.SND.STOP)
      onJoint(st, p)
      play(st.a, st.row.open); sound(f, M.SND.DOOR)
      st.phase = "aopen"
    end
  elseif ph == "aopen" then
    if clipDone(st.a) then
      local x, _, z = M.jointPos(st.a, st.row.joint)
      x, z = x or p.x, z or p.z
      do -- colift1: off the car onto the floor (a car that ends a few u off the floor - 1F's ends 4.6 u under it)
        local c = f.coll
        local okF, fy = pcall(function() return c and c.floorAt and c:floorAt(x, z, p.y + 12, 30) end)
        if okF and type(fy) == "number" then p.y = fy end
      end
      if r and r.a then
        -- mode 0x82 with Rui: Wes put at the joint + 5 on z, Rui at - 5, both walk out 25 (Rui 0.2 s later)
        p.x, p.z = x, z + M.OUT_DZ
        r.a.x, r.a.z = x, z - M.OUT_DZ
        st.tx, st.tz = x, z + M.OUT_DZ + M.OUT_Z
        r.tx, r.tz = x, z - M.OUT_DZ + M.OUT_Z
        r.done, r.stuck, r.delay, r.wp, r.t = nil, nil, M.RUI_DELAY, nil, 0
      else
        st.tx, st.tz = x, z + M.OUT_Z
      end
      st.phase = "walkout"
    end
  elseif ph == "walkout" then
    if r and r.tx then ruiWalk(r, dt, r.tx, r.tz) end
    if st.wesOut or walk(st, p, st.tx, st.tz, dt) then
      st.wesOut = true
      if not r or not r.a or r.done or r.stuck then
        play(st.a, st.row.close); sound(f, M.SND.DOOR)
        st.phase = "aclose"
        M.partnerRide = nil -- 0x801C95D8: the partner flag is cleared after the walk out
      end
    end
  elseif ph == "aclose" then
    if clipDone(st.a) then f._lift6 = nil; E.armed = false; return false end
  end
  return true
end

function M.busy(f) return f and f._lift6 ~= nil end

-- colift1: a lift link's car - the spline joint's offset (walk-in / ride / arrival spot on the real car, not 70 u behind
-- the wall) and the ride clip turned the travel's way (dir 0 = up, 1 = down); models/LiftPath1
M.CAR_PATH = true
function M.carPath(a, ride, dir)
  if not M.CAR_PATH then return end
  local LP = require("src.colosseum.models.LiftPath1")
  LP.prepare(a)
  if ride and ride >= 0 then LP.orient(a, ride, LP.up(dir)) end
end

-- the link's parameters (rec.field.links row with the same trigger, function 12)
local function domeParams(f, k)
  for _, l in ipairs(f.rec and f.rec.field and f.rec.field.links or {}) do
    if l.t == k.t and l.k == "common" and l.fn == 12 and type(l.p) == "table" then return l.p end
  end
  for _, l in ipairs(f.rec and f.rec.field and f.rec.field.links or {}) do
    if l.t == k.t and l.k == "common" and type(l.p) == "table" and M.DOME[l.p[4]] then return l.p end
  end
end
M.domeParams = domeParams

-- Rui with Wes for the ride? (0x801C9B6C: kind 0 -> 0x801C9910's route; the flag stays for the ride and arrival)
local function ruiFor(f, st)
  local pa = require("src.colosseum.models.RideRoom7").partner(f)
  if M.NO_RUI or not pa or not f.player then return nil end
  local x, y, z = jointAt(st, 0, M.RIDE_DZ[2])
  if not x then return nil end
  local wp = M.ruiRoute(f, pa, f.player, x, z, y) -- r8: y = the spot's height (models/RuiRoute8's 3D test)
  if not wp then M.stats.ruiNoRoute = (M.stats.ruiNoRoute or 0) + 1; return nil end
  return { a = pa, wp = wp, i = 1, delay = M.RUI_DELAY }
end

-- a lift / dome link: start the departure; false when this link has no door set here (the plain warp runs)
function M.depart(E, k, warp)
  local f = E.f
  local id, rideMode, dir, p
  if k.k == "lift" then
    id, dir = k.lift, k.dir
  elseif k.dome41 then
    p = domeParams(f, k)
    local d = p and M.DOME[p[4]]
    if d then id, rideMode = d[1], d[2] end
  end
  local a, row = doorActor(f, id)
  if not a then M.stats.skipped = M.stats.skipped + 1; return false end
  local ride
  if rideMode then ride = rideMode == 5 and row.clip5 or row.clip6
  else ride = (dir or 0) == 0 and row.clip5 or row.clip6 end
  if k.k == "lift" then pcall(M.carPath, a, ride, dir) end -- colift1: the car's spline offset + its ride the travel's way (models/LiftPath1)
  local st = { phase = "open", a = a, row = row, ride = ride, k = k, warp = warp, dir = dir, t = 0, p = p }
  f._lift6 = st
  st.rui = ruiFor(f, st)
  M.partnerRide = st.rui ~= nil
  if st.rui then M.guardFollow() end
  if st.rui then M.stats.ruiRides = (M.stats.ruiRides or 0) + 1 end
  if k.k == "lift" then M.pending = { toLift = k.toLift, dir = dir or 0, rui = M.partnerRide } else M.pending = nil; M.stats.domes = M.stats.domes + 1 end
  play(a, row.open); sound(f, M.SND.DOOR)
  M.stats.rides = M.stats.rides + 1
  return true
end

-- native 34 (common function 7 = the lift arrival, (lift, direction)) queued before a room change
function M.pendArrival(lift, dir)
  M.pending = { toLift = lift, dir = dir or 0, rui = M.partnerRide }
end

-- after the room change: the arrival half (function 7) on the target lift
function M.arrive(E, t)
  local f = E.f
  local pend = M.pending
  M.pending = nil
  f._lift6 = nil
  local toLift = (t and t.toLift) or (pend and pend.toLift)
  if not (pend and toLift) then return end
  local a, row = doorActor(f, toLift)
  if not a then M.stats.skipped = M.stats.skipped + 1; return end
  local ride = pend.dir == 0 and row.clip5 or row.clip6
  pcall(M.carPath, a, ride, pend.dir) -- colift1: the arrival rises / sinks the travel's way, on the car's real spot
  PA().hold(a, row.close, true) -- native 96 state 3 (shut at once)
  local st = { phase = "aride", a = a, row = row, ride = ride, t = 0 }
  if pend.rui then
    local pa = require("src.colosseum.models.RideRoom7").partner(f)
    if pa then st.rui = { a = pa }; M.guardFollow() end
  end
  f._lift6 = st
  if not play(a, ride) then st.phase = "aride" end
  onJoint(st, f.player)
  M.stats.arrivals = M.stats.arrivals + 1
end

-- r7: Rui is the lift sequence's while it runs (and while he rides the ride room's set): no follow then. Round 44's
-- Partner44 replaces FieldCutscene.followPartner when the room's natives install (after this module), so the guard
-- is (re)wrapped round whatever is there whenever a sequence starts.
function M.guardFollow()
  local okC, C = pcall(require, "src.colosseum.field.FieldCutscene")
  if not okC or type(C) ~= "table" or (C.followPartner and C.followPartner == M._guardFn) then return end
  local oFollow = C.followPartner
  M._guardFn = function(cut, pa, dt, ...)
    local f = cut and cut.f
    if not M.OFF and f and ((f._lift6 and f._lift6.rui) or f._ride7) then return end
    if oFollow then return oFollow(cut, pa, dt, ...) end
  end
  C.followPartner = M._guardFn
end

function M.install()
  local okE, E = pcall(require, "src.colosseum.field.FieldEvents")
  if not okE or type(E) ~= "table" or E._lift6 then return end
  E._lift6 = true
  local oStart, oAfter, oBlocks = E.startWarp, E.afterMove, E.blocksMove
  E.startWarp = function(self, k, ...)
    if M.OFF or self._lift6go or not k or not self.f or self.f._lift6 or not (k.k == "lift" or k.dome41) then
      return oStart(self, k, ...)
    end
    local ok, started = pcall(M.depart, self, k, oStart)
    if ok and started then self.armed = false; return end
    if not ok then M.stats.lastError = started; self.f._lift6 = nil end
    -- r7: a Realgam door with no door set to ride (the domes' doors, 0x11301800) still goes through the ride room
    if k.dome41 then
      local p = domeParams(self.f, k)
      local okR, via = pcall(function() return require("src.colosseum.models.RideRoom7").viaRideRoom(self, k, p, oStart) end)
      if okR and via then self.armed = false; return end
      if not okR then M.stats.lastError = via end
    end
    return oStart(self, k, ...)
  end
  M.guardFollow()
  E.afterMove = function(self, dt, ...)
    if self.f and self.f._lift6 then
      local ok, e = pcall(M.step, self, dt)
      if not ok then M.stats.lastError = e; self.f._lift6 = nil end
      if self.phase then return oAfter(self, dt, ...) end
      if self.f._lift6 then
        if self.noteT and self.noteT > 0 then self.noteT = self.noteT - dt end
        return
      end
    end
    return oAfter(self, dt, ...)
  end
  E.blocksMove = function(self, ...)
    if self.f and self.f._lift6 then return true end
    return oBlocks(self, ...)
  end
  -- the arrival: the fade's room change (FieldEvents.updateFade "out" -> "in"; arriveAtLift is installed late)
  local oFade = E.updateFade
  E.updateFade = function(self, dt, ...)
    local before, t = self.phase, self.target
    local r = oFade(self, dt, ...)
    if before == "out" and self.phase == "in" and not M.OFF and M.pending then
      local ok, e = pcall(M.arrive, self, t)
      if not ok then M.stats.lastError = e; if self.f then self.f._lift6 = nil end end
    end
    return r
  end
end

function M.hudLine()
  local s = M.stats
  return ("lift6 rides %d domes %d arrivals %d skipped %d rui %d stuck %d noroute %d"):format(s.rides, s.domes, s.arrivals, s.skipped,
    s.ruiRides or 0, s.ruiStuck or 0, s.ruiNoRoute or 0)
end

return M
