-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVENT CAMERAS (round 8, cacheVersion 7): the type-0x18 DATs of a room's
-- archive - the town intros' fly-overs and other scripted camera moves
-- (native 42 plays one, native 46 waits for it: field/FieldEventCam).
--
-- No love.* here. A HAL DAT whose scene_data (+0 model sets, +4 THE CAMERA
-- SET, +8 lights) camera set is { CObjDesc*, CameraAnim** }:
--   CObjDesc  +0x18 eye WObjDesc*, +0x1C interest WObjDesc*, +0x20 roll,
--             +0x28 near, +0x2C far, +0x30 vertical field of view
--             (degrees), +0x34 aspect
--   WObjDesc  +0x04 position (3 floats)
--   CameraAnim  +0 the camera's own AObjDesc* (its FObj tracks), +4 the
--             eye's WObjAnim*, +8 the interest's WObjAnim* (each starting
--             with an AObjDesc*)
--   AObjDesc  +0x04 end frame, +0x08 FObjDesc* (a list: +0x04 length, +0x08
--             start frame, +0x0C track type, +0x0D / +0x0E value / slope
--             formats, +0x10 key data: HsdAnim's FObj encoding)
-- Track types (read from the disc's cameras): a WObj's 5 / 6 / 7 are its
-- x / y / z position (the joint translation types); the camera's own type
-- 10 is the field of view (degrees: its keys start at the CObj's value),
-- 9 is kept (**unknown**: roll?).
--
-- The cache keeps every camera as decoded keys in one Lua table
-- (data/generated/colosseum_cameras.lua): { [file id] = { archive, name,
-- frames, fov, eye, at, eyeT, atT, cam } } (~160 cameras).

local A = require("src.colosseum.HsdAnim")

local E = {}

E.TYPE = 0x18
E.PATH = "data/generated/colosseum_cameras.lua"
E.FOV_TYPE = 10
E.POS = { 5, 6, 7 }

local function q(v) return math.floor(v * 1000 + 0.5) / 1000 end

-- the FObj tracks of an AObjDesc: { [type] = { start, keys } }, end frame
local function tracks(dat, ao)
  local t, frames = {}, 0
  if not ao then return t, 0 end
  local ef = dat:f32(ao + 4)
  if ef == ef and ef > 0 then frames = ef end
  local f, g = dat:ptr(ao + 8), 0
  while f and g < 32 do
    g = g + 1
    local len, data = dat:u32(f + 4), dat:ptr(f + 0x10)
    if data and len > 0 and len < 65536 then
      local bytes = dat:bytes(data, len)
      local ok, keys = pcall(A.decodeKeys, bytes, 0, #bytes, dat:u8(f + 0x0D), dat:u8(f + 0x0E))
      if ok and keys and #keys > 0 then
        for _, k in ipairs(keys) do k[2], k[3] = q(k[2]), q(k[3]) end
        t[dat:u8(f + 0x0C)] = { start = q(dat:f32(f + 8)), keys = keys }
      end
    end
    f = dat:ptr(f)
  end
  return t, frames
end

-- dat (HalDat) -> camera or nil, why
function E.decode(dat)
  local sd = dat:root("scene_data")
  if not sd then return nil, "no scene_data" end
  local set = dat:ptr(sd + 4)
  local cobj = set and dat:ptr(set)
  if not cobj then return nil, "no camera set" end
  local out = { near = q(dat:f32(cobj + 0x28)), far = q(dat:f32(cobj + 0x2C)), fov = q(dat:f32(cobj + 0x30)),
    roll = q(dat:f32(cobj + 0x20)) }
  local function wobj(o) if not o then return nil end return { q(dat:f32(o + 4)), q(dat:f32(o + 8)), q(dat:f32(o + 12)) } end
  out.eye, out.at = wobj(dat:ptr(cobj + 0x18)), wobj(dat:ptr(cobj + 0x1C))
  if not (out.eye and out.at) then return nil, "no eye / interest" end
  local list = dat:ptr(set + 4)
  local ca = list and dat:ptr(list)
  local frames = 0
  if ca then
    local f1, f2, f3
    out.cam, f1 = tracks(dat, dat:ptr(ca))
    local ew, iw = dat:ptr(ca + 4), dat:ptr(ca + 8)
    out.eyeT, f2 = tracks(dat, ew and dat:ptr(ew))
    out.atT, f3 = tracks(dat, iw and dat:ptr(iw))
    frames = math.max(f1, f2, f3)
  end
  out.frames = frames
  return out
end

-- a track's value at a frame (nil: no track)
local function sample(tr, frame)
  if not tr then return nil end
  return A.evaluate(tr.keys, frame + (A.startSign or 1) * (tr.start or 0))
end

-- the camera at a frame: eye x, y, z, interest x, y, z, fov (degrees)
function E.at(cam, frame)
  local e, a = cam.eye, cam.at
  local et, at = cam.eyeT or {}, cam.atT or {}
  local X, Y, Z = E.POS[1], E.POS[2], E.POS[3]
  local ex, ey, ez = sample(et[X], frame) or e[1], sample(et[Y], frame) or e[2], sample(et[Z], frame) or e[3]
  local ax, ay, az = sample(at[X], frame) or a[1], sample(at[Y], frame) or a[2], sample(at[Z], frame) or a[3]
  local fov = sample((cam.cam or {})[E.FOV_TYPE], frame) or cam.fov or 45
  if not (fov > 1 and fov < 150) then fov = cam.fov or 45 end
  return ex, ey, ez, ax, ay, az, fov
end

-- a file reference as the scripts pass it: u16 file id << 16 | type << 8 | n
function E.ref(v)
  v = math.floor(v or 0)
  return math.floor(v / 65536) % 65536, math.floor(v / 256) % 256
end

-- import: every camera DAT of an archive -> imp.cameras[file id]
function E.collect(imp, fs, archive)
  local HalDat = require("src.colosseum.HalDat")
  for _, e in ipairs(fs.entries) do
    if e.fileType == E.TYPE and e.id then
      local ok, data = pcall(fs.read, fs, e)
      local dat = ok and data and HalDat.parse(data)
      local cam = dat and E.decode(dat)
      if cam then
        imp.cameras = imp.cameras or {}
        if not imp.cameras[e.id] then
          cam.archive, cam.name = archive, e.name
          imp.cameras[e.id] = cam
          imp.stats.eventCameras = (imp.stats.eventCameras or 0) + 1
        end
      end
    end
  end
end

return E
