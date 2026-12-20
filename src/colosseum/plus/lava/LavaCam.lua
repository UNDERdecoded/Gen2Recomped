-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 2: THE SCENE CAMERA NEVER ENTERS THE ROCK (coordinator's critique of round 1: "the descent
-- cutscene's last frame has the CAMERA INSIDE A ROCK WALL" - the scene camera orbits Wes, and a wide orbit can still
-- swing behind the cavern's sculpted shell). The field camera's eye is target + dist x (sin yaw cos pitch, sin pitch,
-- cos yaw cos pitch); this module marches that ray and pulls the distance in before the first SOLID point:
--   * outside the room's sculpted shell (look.cave: the rock's foot line, open to the south) below its top, or within
--     its relief / overhang of the line;
--   * inside the sculpted rock (plus/lava/LavaRock's heightfield) below its surface;
--   * inside a wall block (ground.walls) or under a raised level (ground.levels) - a camera below a ledge's top is in rock;
--   * far outside the room's ground (the cavern's own rock) below the shell's top.
-- Hooked by plus/lava/LavaField: the field's camera() of a lava room is wrapped once (no shared file edited); a scene
-- (the + var lq04.scene) and the ordinary camera both go through it. Pure (the tests build rooms by hand).
-- Original code.

local M = {}
M.stats = { clips = 0, checks = 0, lastSafe = nil, lastWant = nil, worst = 0 }
local sqrt, min, max, sin, cos, floor = math.sqrt, math.min, math.max, math.sin, math.cos, math.floor
M.MARGIN = 10
M.MIN = 34

local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end

-- point-in-polygon (even-odd)
local function inPoly(P, x, z)
  local inside = false
  local n = #P
  local j = n
  for i = 1, n do
    local xi, zi, xj, zj = P[i][1], P[i][2], P[j][1], P[j][2]
    if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / ((zj - zi) ~= 0 and (zj - zi) or 1e-9) + xi) then inside = not inside end
    j = i
  end
  return inside
end
local function segD(x, z, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local L2 = dx * dx + dz * dz
  local t = L2 > 0 and max(0, min(1, ((x - ax) * dx + (z - az) * dz) / L2)) or 0
  return sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
end

-- the shell's closed polygon (its open south closed far beyond the room) - cached on the record
function M.shellPoly(cv)
  if not (cv and cv.pts and #cv.pts >= 2) then return nil end
  if cv._camPoly then return cv._camPoly end
  local P = {}
  local zMax = -1e9
  for _, p in ipairs(cv.pts) do P[#P + 1] = { p[1], p[2] }; if p[2] > zMax then zMax = p[2] end end
  P[#P + 1] = { cv.pts[#cv.pts][1], zMax + 4000 }
  P[#P + 1] = { cv.pts[1][1], zMax + 4000 }
  cv._camPoly = P
  return P
end

-- is (x, y, z) solid in room record `room` (its plusRoom)?
function M.solid(room, x, y, z)
  if type(room) ~= "table" then return false end
  local g = room.ground or {}
  local cv = room.look and room.look.cave
  if cv then
    local P = M.shellPoly(cv)
    local top = (cv.h or 110) + 30
    if y < top then
      if P and not inPoly(P, x, z) then return true, "shell" end
      -- within the face's relief / the roof's lean of the foot line
      -- (LightCave.profile: bulges of about amp / 2, the roof leaning in by `over` over the top 45 %)
      local hh = max(1, cv.h or 110)
      local reach = (cv.amp or 9) * 0.35 + (cv.over or 0) * smooth((y / hh - 0.55) / 0.45) + 2
      local pts = cv.pts
      for i = 1, #pts - 1 do
        if segD(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]) < reach then return true, "face" end
      end
    end
  elseif g.x0 then
    if (x < g.x0 - 24 or x > g.x1 + 24 or z < g.z0 - 24) and y < (g.wallH and g.wallH > 0 and g.wallH or 200) then return true, "bounds" end
  end
  local R = room._lavaRock
  if R then
    local LR = require("src.colosseum.plus.lava.LavaRock")
    if LR.isRock(R, x, z) then
      local h = LR.heightAt(R, x, z)
      if h and y < h + 6 then return true, "rock" end
    end
  end
  for _, w in ipairs(g.walls or {}) do
    if x >= w[1] and x <= w[3] and z >= w[2] and z <= w[4] and y < (w[5] or 40) + 4 then return true, "wall" end
  end
  for _, l in ipairs(g.levels or {}) do
    if x >= l[1] and x <= l[3] and z >= l[2] and z <= l[4] and y < (l[5] or 30) - 1 then return true, "level" end
  end
  return false
end

-- the farthest safe distance (<= dist) for an orbit (yaw / pitch in radians) round the target (tx, ty, tz)
function M.safeDist(room, tx, ty, tz, yaw, pitch, dist)
  M.stats.checks = M.stats.checks + 1
  local cp = cos(pitch)
  local dx, dy, dz = sin(yaw) * cp, sin(pitch), cos(yaw) * cp
  local steps = max(12, floor(dist / 6))
  local start = min(M.MIN, dist)
  for k = 0, steps do
    local t = start + (dist - start) * k / steps
    local ok, why = M.solid(room, tx + dx * t, ty + dy * t, tz + dz * t)
    if ok then
      local safe = max(M.MIN * 0.6, t - M.MARGIN)
      return min(dist, safe), why
    end
  end
  return dist, nil
end

-- the field's camera: clip its effective distance (called from the wrapped f:camera every frame)
function M.clip(f, room)
  if M.OFF or not (f and f.camTarget and room) then return nil end
  local c = f.camTarget
  local want = f.camDistEff or f.camDist
  if not want then return nil end
  local safe, why = M.safeDist(room, c[1], c[2], c[3], f.camYaw or 0, f.camPitch or 0.6, want)
  if safe < want - 0.5 then
    f.camDistEff = safe
    M.stats.clips = M.stats.clips + 1
    M.stats.lastSafe, M.stats.lastWant, M.stats.lastWhy = safe, want, why
    if want - safe > M.stats.worst then M.stats.worst = want - safe end
  end
  return safe, why
end

-- wrap one field instance's camera() (idempotent)
function M.wrap(f, roomOf)
  if not f or f._lavaCam or type(f.camera) ~= "function" then return false end
  local o = f.camera
  f._lavaCam = true
  f.camera = function(self, vw, vh)
    local room = roomOf(self)
    if room then pcall(M.clip, self, room) end
    return o(self, vw, vh)
  end
  return true
end

return M
