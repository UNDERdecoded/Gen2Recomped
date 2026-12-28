-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE LIFT CAR'S PATH, PUT RIGHT AT RUN TIME (COLO-HIDEOUT-LIFT-1, -- colift1; user bug 2026-12-28, Miror B.'s hideout =
-- the Pyrite building: "it has me walk through the walls out of the map to go down when at the top and then if I go back
-- up it has me walk off in a void also at the top it plays the animation of going up instead of down").
--
-- FOUND (disc probe, read only, M2_building_3F / 1F set 1): a capsule lift's car (the joint its door row names, +0x08)
-- is moved by ONE PATH FObj (HSD_A_J_PATH) along a 3-point spline held by a SPLINE JObj (flags 0x4000) next to it. In
-- 3F that spline joint stands 70 u along z from the set's root and its control points are in ITS frame ((-0.2, y, -70));
-- models/PathAnimC bakes the point without the spline joint's own transform, so in every clip the 3F car - and the
-- spot LiftDoors walks Wes to, rides him on and lands him at - was 70 u behind the back wall (the walk through the
-- walls, the arrival in the void). 1F's spline joint sits at the root (no offset: 1F was right).
-- And PathAnimC.param reads a 0 / 0.5 / 1 spline as a there-and-back door: the 3F car's ride clip rose (rest -> +80)
-- for the ride DOWN to 1F, the 1F car's ride sank for the ride UP. Every Colosseum lift link's direction is 0 = up,
-- 1 = down (gym, Cipher lab, Pyrite building, the Under).
-- NOW (lift door actors only, while LiftDoors runs a sequence on them): a skeleton channel hook on the car joint
--   * adds the spline joint's offset back: the car's rest translation minus the baked one at the OPEN clip's start
--     (the car stands at rest while the doors move) - 0 where the bake was right;
--   * when the ride / arrival clip moves the car against the travel direction, mirrors its height about the rest
--     height (3F's ride down now sinks the car under the floor, its arrival from below rises into place).
-- The disc-true fix is an importer change (PathAnimC: the spline joint's transform, no door fold for lift cars) -
-- a NEXT CACHE candidate; this hook measures the bake, so it steps aside (offset 0, motion already right) after one.
-- RECONSTRUCTED: the mirror stands in for the spline's other half (P(0.5) -> P(1)), which the bake never kept.

local M = {}
M.ON = true
M.MIN_OFF = 0.5   -- u: a smaller bake error is left alone
M.MIN_MOVE = 1.0  -- u: a clip moving the car less than this is not a ride
M.stats = { prepared = 0, mirrored = 0, straight = 0, hooked = 0 }

local function skelOf(a)
  local mesh = a and a.m and a.m.mesh
  return mesh and mesh.skin and mesh.skin.skeleton, mesh
end

-- clip k (0-based) of a set actor (M.clipOf: a test may stand in)
function M.clipOf(a, k)
  if not (k and k >= 0) then return nil end
  local ok, c = pcall(function() return require("src.colosseum.field.FieldActor").clip(a.m, k + 1) end)
  return ok and c or nil
end
local function clipOf(a, k) return M.clipOf(a, k) end

local function movesJoint(clip, j)
  local tr = clip and clip.tracks and clip.tracks[j]
  return tr and (tr[4] or tr[5] or tr[6]) and true or false
end

-- the hook (Skeleton:pose calls it after the clip's channels, before the matrices)
function M.hook(sk, chan, clip, frame)
  local st = sk._lift1
  if st and st.prev then pcall(st.prev, sk, chan, clip, frame) end
  if not (M.ON and st and clip and movesJoint(clip, st.j)) then return end
  local c = chan[st.j]
  if not c then return end
  if st.off then c[4], c[5], c[6] = c[4] + st.off[1], c[5] + st.off[2], c[6] + st.off[3] end
  if st.mirror[clip] then c[5] = st.restY - (c[5] - st.restY) end
  M.stats.hooked = M.stats.hooked + 1
end

-- the baked car translation (no hook) at a clip frame
local function baked(sk, mesh, clip, frame, j)
  local st = sk._lift1
  local was = M.ON
  M.ON = false
  pcall(mesh.setPose, mesh, clip, frame)
  M.ON = was
  local c = sk.chan and sk.chan[j]
  local _ = st
  return c and c[4], c and c[5], c and c[6]
end

-- a lift door actor: measure the bake once, install the hook; returns the state (nil: not a path-moved lift car)
function M.prepare(a)
  if not M.ON then return nil end
  local row = a and a.doorRow
  local sk, mesh = skelOf(a)
  if not (row and sk and mesh and row.joint and sk.joints) then return nil end
  if sk._lift1 then return sk._lift1 end
  local j = row.joint + 1
  local J = sk.joints[j]
  if not (J and J.t) then return nil end
  local st = { j = j, mirror = setmetatable({}, { __mode = "k" }), restY = J.t[2] }
  local open = clipOf(a, row.open)
  if open and movesJoint(open, j) then
    local x, y, z = baked(sk, mesh, open, 0, j)
    if x then
      local o = { J.t[1] - x, J.t[2] - y, J.t[3] - z }
      if math.abs(o[1]) + math.abs(o[2]) + math.abs(o[3]) >= M.MIN_OFF then st.off = o end
    end
  end
  if sk.chanHook and sk.chanHook ~= M.hook then st.prev = sk.chanHook end
  sk._lift1 = st
  sk.chanHook = M.hook
  M.stats.prepared = M.stats.prepared + 1
  return st
end

-- before clip k plays for a ride (up = true: the travel goes up): mirror it when it moves the car the other way
function M.orient(a, k, up)
  local st = M.prepare(a)
  local clip = clipOf(a, k)
  if not (st and clip and movesJoint(clip, st.j)) then return false end
  local sk, mesh = skelOf(a)
  local last = math.max(0, (clip.frames or 1) - 1)
  local _, y0 = baked(sk, mesh, clip, 0, st.j)
  local _, y1 = baked(sk, mesh, clip, last, st.j)
  if a.clip then pcall(mesh.setPose, mesh, a.clip, a.frame or 0) end
  if not (y0 and y1) or math.abs(y1 - y0) < M.MIN_MOVE then st.mirror[clip] = nil; return false end
  local wrong = (y1 - y0 > 0) ~= (up and true or false)
  st.mirror[clip] = wrong or nil
  if wrong then M.stats.mirrored = M.stats.mirrored + 1 else M.stats.straight = M.stats.straight + 1 end
  return wrong
end

-- a lift link's direction parameter: 0 = up, 1 = down
function M.up(dir) return (dir or 0) == 0 end

return M
