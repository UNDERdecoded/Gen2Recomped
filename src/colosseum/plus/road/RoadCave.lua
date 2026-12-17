-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 6: the ROAD CAVES' framing camera (COLOSSEUM_PLUS.md 15.20).
--
-- The field camera is the player's own (pitch / distance carried from room to room): walking in from a road it
-- arrived at whatever the road left - often the chase camera's terrain clamp (pitch up to 1.2 rad), which looks
-- straight down on a cave floor and never shows its walls. The disc's interiors and caves are framed from a fixed
-- angle looking north over the room (the CAMERA RULE). A road cave's room record carries
--   roadCam = { pitch = rad, dist = u, yaw = rad? }
-- and on arrival the camera eases to it over ~0.6 s (once per arrival: the player's own zoom / tilt afterwards
-- stays his). Original code; no disc data.

local M = {}
M.OFF = false
M.EASE = 5.0
M.stats = { arrivals = 0, eased = 0 }

local cur = { rec = nil, t = 0, want = nil }

function M.tick(session, f, dt)
  if M.OFF or not (f and f.rec and f.player) then return end
  local pr = f.rec.plusRoom
  if f.rec ~= cur.rec then
    cur.rec = f.rec
    cur.want = (type(pr) == "table" and type(pr.roadCam) == "table") and pr.roadCam or nil
    cur.t = cur.want and 0.6 or 0
    if cur.want then M.stats.arrivals = M.stats.arrivals + 1 end
  end
  if not cur.want or cur.t <= 0 then return end
  if f.events and f.events.phase == "out" then return end
  cur.t = cur.t - (dt or 0)
  local w = cur.want
  local k = (cur.t <= 0) and 1 or math.min(1, (dt or 0) * M.EASE)
  if w.pitch then f.camPitch = f.camPitch + (w.pitch - f.camPitch) * k end
  if w.dist then f.camDist = f.camDist + (w.dist - f.camDist) * k end
  if w.yaw then
    local d = (w.yaw - f.camYaw + math.pi) % (2 * math.pi) - math.pi
    f.camYaw = f.camYaw + d * k
  end
  M.stats.eased = M.stats.eased + 1
end

M._cur = cur
return M
