-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- GPT1 SHAPE 8 (the "sphere" generator) FROM CODE (move fx round 10: the DRAIN stream - GIGA DRAIN / ABSORB /
-- MEGA DRAIN / LEECH LIFE - flies from the target's side into the user).
--
-- FROM CODE (start.dol):
--   * the generator set-up 0x80173718, shape 8 (jump table 0x8036C1E0 -> 0x80173C1C .. 0x80173EE8): +0x54 = the
--     descriptor velocity's length (the speed), +0x58 / +0x60 its pitch / yaw, **+0x5C = the descriptor's +0x30
--     (p1) - and when p1 < 0, +0x5C = -p1 AND the speed is negated** (the particles fly INWARD), +0x64 = p2;
--   * the emission 0x8017424C, shape 8 (jump table 0x8036C224 -> 0x801754BC): theta = +0x5C x random (pi x random
--     when +0x5C is 0) - a CONE round the generator's z, not a sphere; phi = 2 pi x random; r = -radius when the
--     radius < 0 (on the shell), else radius x random; the direction (sin t cos p, sin t sin p, cos t) goes through
--     the generator's matrix (0x800A37CC: its turn x the velocity-aligned frame built at 0x80174650); position =
--     the generator + r x direction, velocity = direction x the (signed) speed; with radius >= 0 and a negative speed
--     the velocity is scaled by r / radius (every particle reaches the centre together).
-- GIGA DRAIN's special generator 2 (radius -35, velocity (0, 0, 1), p1 -0.70): particles start on a 40-degree cap
-- 35 units in FRONT of the user and fly back into it at 1 unit a tick for their 35-tick life - the stream from the
-- target's side. Round 35's shape 8 spread them over a whole sphere flying OUT (a ring round the user).
-- The port keeps Ps35's velocity-aligned frame for the generator's matrix (as shapes 0 / 3 / 4 / 6 / 7 there); the
-- generator's own SRT turn (+0x8C..+0x94) is the battler's turn applied by the draw (SeqPlayer1).

local M = {}
M.OFF = false
M.stats = { emitted = 0, inward = 0 }

local sqrt, sin, cos, pi = math.sqrt, math.sin, math.cos, math.pi

-- the shell / cone point and velocity for a shape-8 descriptor d with generator velocity (vx, vy, vz); rand()
function M.sample(d, vx, vy, vz, rand)
  local sp = sqrt(vx * vx + vy * vy + vz * vz)
  local cone = d.p1 or 0
  if cone < 0 then cone = -cone; sp = -sp end
  local th = cone == 0 and pi * rand() or cone * rand()
  local ph = 2 * pi * rand()
  local radius = d.radius or 0
  local r = radius < 0 and -radius or radius * rand()
  local dx, dy, dz = sin(th) * cos(ph), sin(th) * sin(ph), cos(th)
  -- the velocity-aligned frame (z onto the velocity's direction)
  local len = sqrt(vx * vx + vy * vy + vz * vz)
  if len > 1.19e-7 then
    local ux, uy, uz = vx / len, vy / len, vz / len
    local bx, by, bz = 0, 1, 0
    if math.abs(uy) > 0.99 then bx, by, bz = 1, 0, 0 end
    local ex, ey, ez = by * uz - bz * uy, bz * ux - bx * uz, bx * uy - by * ux
    local el = sqrt(ex * ex + ey * ey + ez * ez); ex, ey, ez = ex / el, ey / el, ez / el
    local fx, fy, fz = uy * ez - uz * ey, uz * ex - ux * ez, ux * ey - uy * ex
    dx, dy, dz = ex * dx + fx * dy + ux * dz, ey * dx + fy * dy + uy * dz, ez * dx + fz * dy + uz * dz
  end
  local k = sp
  if radius >= 0 and sp < 0 and radius ~= 0 then k = sp * (r / radius) end
  return r * dx, r * dy, r * dz, dx * k, dy * k, dz * k, sp < 0
end

function M.install()
  local Ps = require("src.colosseum.Ps35")
  if Ps._fx10sphere then return end
  Ps._fx10sphere = true
  local probe = Ps.new({ s = "", rows = {}, first = 0, n = 0 })
  local Sys = getmetatable(probe)
  if not (Sys and Sys.emit and Sys.particle) then return end
  local oEmit = Sys.emit
  function Sys:emit(g, ...)
    if M.OFF or not g or g.type ~= 8 then return oEmit(self, g, ...) end
    local x, y, z, vx, vy, vz, inward = M.sample(g.d, g.vx or 0, g.vy or 0, g.vz or 0, self.rand)
    M.stats.emitted = M.stats.emitted + 1
    if inward then M.stats.inward = M.stats.inward + 1 end
    return self:particle(g.d, g.d.prog, g.x + x, g.y + y, g.z + z, vx, vy, vz, g, 0)
  end
end

return M
