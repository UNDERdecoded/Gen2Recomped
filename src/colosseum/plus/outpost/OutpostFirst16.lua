-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 16 (COLOSSEUM_PLUS.md 43.52, tag "-- build16"): THE CAMERA INSIDE BUILT HOUSES + FIRST PERSON.
-- User 2026-12-23: "it should zoom inward to fit inside the building or have a first person mode inside" / "or both" /
-- "zooming in all the way should make it first person".
--   * INDOORS (outpost/OutpostIndoor14 says Wes is under a ceiling of a house he built / visits): the eye is kept inside the
--     house - no further out than its ceiling box, in front of any inner wall, climbing over the cut ceiling to keep the
--     distance the player chose (OutpostIndoor14.fitEye). Eased (fast in, slow out), so nothing pops; walls / furniture stay.
--   * FIRST PERSON: zoom all the way in (the field's zoom floor, camDist 25: wheel / + - / pinch / the pad's triggers) and the
--     eye glides into Wes's head (0.25 s), his model hides, the view looks where the camera faced; turn / look with what turns
--     the camera (right stick, Q / E + T / G, a drag, the right mouse button). Zooming out leaves it the same way. Works
--     indoors (then the house's ceiling shows: nothing is cut), in WARP DOOR rooms and outdoors on the roads; it ends on the
--     bike, in the editor / placing, and under a scene's camera.
-- A per-instance f.camera wrapper (as OutpostEditor / LavaCam); ticked from OutpostDoor14.tick's build16 line.

local M = {}
M.ON = true
M.ENTER = 25.6   -- camDist at / under this = first person (Field clamps its zoom to 25)
M.EXIT = 27      -- camDist over this = back out
M.EYE = 15       -- fallback only (a model with no skeleton): the eye over his feet; else M.headHeight (his model's head)
M.FOV = 64       -- first person's field of view (deg)
M.GLIDE = 4      -- 1 / s: the glide in / out (0.25 s)
M.PITCH0 = 0.7   -- the field pitch held while first person (its changes are the look up / down)
M.LOOK = 1.25    -- the look up / down limit (rad)
M.stats = { enters = 0, exits = 0, fits = 0, wraps = 0 }

M.on, M.t, M.look = false, 0, 0.12
M.h, M.v, M.fitting = nil, nil, false

local sin, cos, min, max, abs, sqrt = math.sin, math.cos, math.min, math.max, math.abs, math.sqrt
local function IN() return package.loaded["src.colosseum.plus.outpost.OutpostIndoor14"] end

-- first person on screen (the ceiling shows, nothing cut)
function M.shown() return M.on or M.t > 0.5 end

local function smooth(t) return t * t * (3 - 2 * t) end

-- USER 2026-12-23: "first person mode should have the camera at Wes' head height" - from HIS MODEL: the posed skeleton's
-- highest joint is his head joint (Wes: 13.1 u of a 17.5 u model; the head and hair rise above it to the model's top =
-- FieldActor's standing height); the eyes sit EYE_UP of the way from that joint to the crown (Wes: ~15 u). Posed in his
-- current clip / frame, so it follows the walk's bob; his feet (p.y) carry stairs / a jump / a ledge. No skeleton:
-- 0.87 of his height. The eye sits FWD u ahead of the head's centre (his face; still inside his radius, so a wall he
-- touches never crosses the near plane, 1 u in first person).
M.EYE_UP = 0.45
M.FWD = 1.5
function M.headHeight(p)
  if not p then return M.EYE end
  local h = p.height or 17
  local skin = p.m and p.m.mesh and p.m.mesh.skin
  local sk = skin and skin.skeleton
  local top
  if sk and sk.pose and sk.world then
    local ok = pcall(sk.pose, sk, p.clip or nil, p.frame or 0)
    if ok then for j = 1, sk.n or #sk.world do local w = sk.world[j]; if w and w[8] and (not top or w[8] > top) then top = w[8] end end end
  end
  if not top or top < h * 0.5 or top > h then return h * 0.87 end
  return top + (h - top) * M.EYE_UP
end

-- pure: the first-person look direction for the field yaw (the camera sits at yaw from the look point) and the look pitch
function M.lookDir(yaw, look)
  local c = cos(look)
  return -sin(yaw) * c, -sin(look), -cos(yaw) * c
end

-- pure: the zoom rule -> the new on state
function M.zoomRule(on, camDist)
  if on then return camDist <= M.EXIT end
  return camDist <= M.ENTER
end

local wrapped = setmetatable({}, { __mode = "k" })
local function classCamera(self)
  local mt = getmetatable(self)
  local idx = mt and mt.__index
  if type(idx) == "table" then return idx.camera end
  if type(idx) == "function" then return idx(self, "camera") end
end

function M.camera(self, orig, vw, vh, ...)
  local cut = self.scripts and self.scripts.cut
  local c = self.camTarget
  if (cut and cut.cam) or not c or (M.t <= 0.001 and not M.fitting) or not self.player then return orig(self, vw, vh, ...) end
  local MM = require("src.colosseum.render.ModelMesh")
  local yaw = self.camYaw or 0
  local h, v
  if M.fitting and M.h then h, v = M.h, M.v
  else
    local d, pt = self.camDistEff or self.camDist or 80, (M.on and M.pitch0) or self.camPitch or 0.85
    h, v = d * cos(pt), d * sin(pt)
  end
  local ex, ey, ez = c[1] + sin(yaw) * h, c[2] + v, c[3] + cos(yaw) * h
  local tx, ty, tz = c[1], c[2], c[3]
  local s = smooth(min(1, max(0, M.t)))
  if s > 0 then
    local p = self.player
    local dx, dy, dz = M.lookDir(yaw, M.look)
    local fx, fy, fz = p.x - sin(yaw) * M.FWD, p.y + (M.eyeY or M.EYE), p.z - cos(yaw) * M.FWD -- (at his head, FWD u forward)
    ex, ey, ez = ex + (fx - ex) * s, ey + (fy - ey) * s, ez + (fz - ez) * s
    tx, ty, tz = tx + (fx + dx * 40 - tx) * s, ty + (fy + dy * 40 - ty) * s, tz + (fz + dz * 40 - tz) * s
  end
  local view = MM.lookAt(ex, ey, ez, tx, ty, tz)
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local eff = (Gfx and not Gfx.disabled and Gfx.eff and Gfx.eff()) or {}
  local fov0 = eff.fov or self.camFov or 45
  local fov = fov0 + (max(fov0, M.FOV) - fov0) * s
  local far = (self.far or 4000) * (eff.drawDistance or 1)
  local vp = MM.mul4(MM.perspective(math.rad(fov), vw / vh, 2 - s, max(200, far)), view)
  return vp, view
end

local mine = setmetatable({}, { __mode = "k" }) -- the wrappers this module made
function M.install(f)
  if not f or wrapped[f] then return end
  local cur = rawget(f, "camera")
  if cur and mine[cur] then wrapped[f] = cur; return end
  local Ed = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  if cur and Ed and cur == Ed.camera then return end -- the editor's own camera holds it (it gives back what it found)
  -- wrap what is there: the class's camera, or an instance wrapper (LavaCam's, a lobby shot's) - it draws whenever this has
  -- nothing to do (no house fit, no first person)
  local fn = function(self, vw, vh, ...)
    return M.camera(self, cur or classCamera(self), vw, vh, ...)
  end
  mine[fn] = true
  wrapped[f] = fn
  f.camera = fn
  M.stats.wraps = M.stats.wraps + 1
end

local function hard(f, st)
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  local Ed = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local cut = f.scripts and f.scripts.cut
  return (st and st.mode == "ride") or (Pl and Pl.active and Pl.active()) or (Ed and Ed.active and Ed.active()) or (cut and cut.cam) or false
end

local function hide(f, on)
  if on and not M.hid then M.wasHidden = f.playerHidden; f.playerHidden = true; M.hid = true
  elseif not on and M.hid then f.playerHidden = M.wasHidden; M.hid, M.wasHidden = nil, nil end
end

function M.leave(f)
  if M.on then M.on = false; M.stats.exits = M.stats.exits + 1; if f and M.pitch0 then f.camPitch = M.pitch0 end end
end

function M.tick(f, dt, st)
  if not (M.ON and f and f.player and f.camDist) then return end
  dt = dt or 1 / 60
  -- a new field instance: reinstall (and drop what the last one held)
  if M.f ~= f then M.f, M.on, M.t, M.hid, M.fitting, M.h = f, false, 0, nil, false, nil end
  if rawget(f, "camera") ~= wrapped[f] then wrapped[f] = nil end
  M.install(f)
  local DO = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]
  local busy = DO and DO.fade
  if hard(f, st) then M.leave(f)
  elseif not busy then
    local want = M.zoomRule(M.on, f.camDist)
    if want and not M.on then
      M.on, M.pitch0, M.look = true, f.camPitch, 0.12
      f.camPitch = M.PITCH0
      M.stats.enters = M.stats.enters + 1
    elseif not want and M.on then M.leave(f) end
  end
  if M.on then -- the field pitch's changes this frame are the look up / down; it is held mid-range so it never sits on a clamp
    local d = (f.camPitch or M.PITCH0) - M.PITCH0
    M.look = max(-M.LOOK, min(M.LOOK, M.look + d))
    f.camPitch = M.PITCH0
  end
  local target = M.on and 1 or 0
  if M.t < target then M.t = min(1, M.t + dt * M.GLIDE) elseif M.t > target then M.t = max(0, M.t - dt * M.GLIDE) end
  hide(f, M.t > 0.6)
  do -- the road's chase camera (RoadPatch.draw3d) rebuilds its own view after f:camera unless f._ownCam: step it aside while this camera works
    local active = M.fitting or M.t > 0
    if active and not f._ownCam then f._ownCam, M.own = "first16", true
    elseif not active and M.own then if f._ownCam == "first16" then f._ownCam = nil end; M.own = nil end
  end
  if M.t > 0 then local okH, hy = pcall(M.headHeight, f.player); if okH and hy then M.eyeY = hy end end -- (his head height, each frame)
  -- the eye kept inside a built house (third person; also the start / end of the glide)
  local I = IN()
  local c = f.camTarget
  local h, v
  if I and c and I.inside then
    local ok, H, V = pcall(I.fitEye, f, st, c, f.camYaw or 0, f.camDistEff or f.camDist, M.on and (M.pitch0 or 0.85) or f.camPitch)
    if ok and H then h, v = H, V end
  end
  local d, pt = f.camDistEff or f.camDist, (M.on and M.pitch0) or f.camPitch or 0.85
  local nh, nv = d * cos(pt), d * sin(pt)
  if h then
    if not M.fitting then M.fitting, M.h, M.v = true, nh, nv end
    M.stats.fits = M.stats.fits + 1
  elseif M.fitting then h, v = nh, nv end
  if M.fitting then
    local kIn, kOut = 1 - math.exp(-dt * 12), 1 - math.exp(-dt * 4)
    local k = (h < M.h - 0.01) and kIn or kOut -- (pulled in fast when a wall / the box comes between, eased back out)
    M.h = M.h + (h - M.h) * k
    M.v = M.v + (v - M.v) * k
    if not (I and I.inside) and abs(M.h - nh) < 0.5 and abs(M.v - nv) < 0.5 then M.fitting, M.h, M.v = false, nil, nil end
  end
end

function M.reset(f) if f then hide(f, false); M.leave(f); if M.own and f._ownCam == "first16" then f._ownCam = nil end end; M.own = nil; M.on, M.t, M.fitting, M.h, M.v = false, 0, false, nil, nil end

return M
