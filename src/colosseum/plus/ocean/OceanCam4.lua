-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap4 (CPLUS-MAPS-4, 2026-12-29): UNDER WATER THE EYE LOOKS OVER THE ROCK, not through Wes.
-- Where rock stood close behind Wes the guard (OceanField.safeDist) pulled the eye in to 24 - 60 u: Wes cut off at the waist
-- and rock as flat dark shapes. The eye now rises instead: the smallest steeper pitch from which the room's own distance (or
-- at least NEED u) is free; only when no pitch gives that does it come in. It sinks back when the rock is past. A pitch the
-- player or a scene sets in the meantime is the new resting pitch. M.ON = false: as before.

local M = {}
M.ON = true
M.LOW, M.NEED, M.TOP, M.STEP, M.EASE = 40, 120, 1.3, 0.08, 0.06
M.stats = { raised = 0 }

-- pure: safe(pitch) -> free distance; -> pitch, distance
function M.pick(safe, pitch, want)
  local need = math.min(want - 0.5, M.NEED)
  local d = safe(pitch)
  if d >= math.min(need, M.LOW) then return pitch, d end -- (all of Wes and the ground round him: the room's own view stays)
  local bp, bd = pitch, d
  local p = pitch + M.STEP
  while p <= M.TOP do
    local e = safe(p)
    if e >= need then return p, e end
    if e > bd + 6 then bp, bd = p, e end
    p = p + M.STEP
  end
  return bp, bd
end

function M.guard(f, room, c, want, safeDist)
  local s = f._oceanCam4
  if not s or s.room ~= room then s = { room = room, rest = f.camPitch or 0.6, set = f.camPitch or 0.6 }; f._oceanCam4 = s end
  local now = f.camPitch or 0.6
  local by = now - s.set
  if math.abs(by) > 0.25 or (room and type(room) == "table" and room.look and room.look.cam and room.look.cam.pitch == now) then s.rest = now -- set outright (the room's own framing, a scene)
  elseif math.abs(by) > 1e-4 then s.rest = math.max(0.12, math.min(M.TOP, s.rest + by)) end -- turned by hand: the rest goes along
  local yaw = f.camYaw or 0
  local function safe(p) return (safeDist(room, c[1], c[2], c[3], yaw, p, want)) end
  local goal = M.pick(safe, s.rest, want)
  if goal > s.rest + 1e-4 then M.stats.raised = M.stats.raised + 1 end
  local d = goal - now
  if math.abs(d) > 0.4 and not s.seen then now = goal else now = now + math.max(-M.EASE, math.min(M.EASE, d * 0.2)) end -- (first look: at once)
  s.seen = true
  f.camPitch, s.set = now, now
  return math.max(safe(now), math.min(want, M.LOW)) -- (never nearer than all of Wes)
end

return M
