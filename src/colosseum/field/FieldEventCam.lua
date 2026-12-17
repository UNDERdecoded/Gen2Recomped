-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVENT CAMERAS IN THE FIELD (round 8): native 42 (s, file, 0, 0) plays a
-- camera DAT of the room's archive (EventCamera: the cache's decoded
-- cameras, by the file id in the script's file reference) as the scene's
-- script camera, 60 frames a second; native 46 (1) waits for it to end
-- (capped like every wait: FieldCutscene). The camera holds its last frame
-- until the script moves it (36 / 37 / 40 / 41) - the town arrivals fly
-- over the town and fade to the field camera that way.

local EC = require("src.colosseum.EventCamera")

local M = {}
M.FPS = 60
M.RATE = 0.5 -- round 37: native 42's rate per 60 Hz tick (start.dol r2 - 0x5F70, 0.5 on the USA disc)

-- the cache's cameras (loaded once per field)
function M.cameras(f)
  if f.eventCameras == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, EC.PATH)
    f.eventCameras = ok and type(v) == "table" and v or false
  end
  return f.eventCameras or nil
end

-- start file reference `ref` on cut (FieldCutscene); false when unknown
function M.start(cut, ref)
  local id, ty = EC.ref(ref)
  local cams = M.cameras(cut.f)
  local cam = cams and ty == EC.TYPE and cams[id]
  if not cam then return false end
  cut.evcam = { cam = cam, t = 0, id = id }
  cut.stats.eventCameras = (cut.stats.eventCameras or 0) + 1
  M.apply(cut, 0)
  return true
end

function M.apply(cut, frame)
  local ec = cut.evcam
  local ex, ey, ez, ax, ay, az, fov = EC.at(ec.cam, frame)
  local dx, dy, dz = ax - ex, ay - ey, az - ez
  local l = math.sqrt(dx * dx + dy * dy + dz * dz)
  if l < 1e-6 then dx, dy, dz, l = 0, 0, -1, 1 end
  dx, dy, dz = dx / l, dy / l, dz / l
  local c = cut:scriptCam()
  c.pos = { ex, ey, ez }
  c.rot = { math.asin(math.max(-1, math.min(1, dy))), math.atan2(-dx, -dz), 0 }
  c.tp, c.tr = nil, nil
  c.fov = math.rad(fov)
end

function M.update(cut, dt)
  local ec = cut.evcam
  if not ec then return end
  ec.t = ec.t + dt * M.FPS * M.RATE -- round 37: native 42 = 0x80176E0C plays at 0x800D18FC(r2 - 0x5F70)
  if ec.t >= (ec.cam.frames or 0) then
    M.apply(cut, ec.cam.frames or 0)
    cut.evcam = nil -- done: the last frame stays until the script moves the camera
    return
  end
  M.apply(cut, ec.t)
end

function M.idle(cut) return cut.evcam == nil end

return M
