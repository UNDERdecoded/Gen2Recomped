-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: GSparticle 3.2's EMISSION SHAPE (round 19), read from start.dol. Pure Lua (Xd18Ptcl's emit uses it).
--
-- A child's spawn record (0x80133D34, node N): t = (the child's number in the node's emission) x N+0x08 (the
-- "spread" used instead of a random number where a flag says so). The PLACE shape (0x80134314, B = N+0x34, its
-- u16 flags +0x00: low 2 bits the mode, 0x80 / 0x20 / 0x10 / 0x40 "use t" for the turn / radius / jitter / tilt):
--   mode 0 (a ring + a box): ring = Rot(axis B+0x1C, 2 pi x (t x B+0x3C | r)) x B+0x28, times (B+0x34 + (t | r) x
--     B+0x38) when the axis and the radius are not ~0; place = ring + B+0x04 + (t | r) x B+0x10; direction =
--     the place normalised;
--   mode 1 (a cone): direction = Rot(B+0x04, 2 pi x (t x B+0x30 | r)) x Rot(B+0x10, B+0x24 + B+0x28 x (t x B+0x2C
--     | r)) x B+0x04; place = direction x (B+0x1C + (t | r) x B+0x20);
--   mode 3 (a disc): direction = B+0x10; place = Rot(B+0x10, 2 pi x (t x B+0x30 | r)) x B+0x1C x (B+0x28 + (t | r)
--     x B+0x2C) + B+0x04;
--   mode 2: nothing (place and direction 0).
-- The VELOCITY shape (N+0x74, u16 flags, low 2 bits; 0x20 "use t"):
--   mode 0 (a cone): Rot(N+0x78, 2 pi r) x Rot(N+0x84, N+0x98 + r x N+0x9C) x N+0x78, times N+0x90 + (t | r) x N+0x94;
--   mode 2 (along the place's direction): direction x (N+0x78 + (t | r) x N+0x7C);
--   modes 1 / 3: no velocity.
-- (0x8025C9B0 = a random number 0..1, 0x800B38D8 = a turn about an axis, 0x800B3344 = matrix x vector.)
-- RECONSTRUCTED: the record's other words (+0x04 the node's +0x2C / +0x30, the node turn of flag 0x100) are not
-- applied here; Xd18Ptcl adds the node's world place / scale as before.

local M = {}
M.EPS = 1e-5
local floor, sqrt, sin, cos, pi = math.floor, math.sqrt, math.sin, math.cos, math.pi

local function vec(f32, s, o) return f32(s, o), f32(s, o + 4), f32(s, o + 8) end
-- v turned about axis (ax, ay, az) by a radians (Rodrigues; the axis normalised as MTXRotAxisRad does)
function M.rot(ax, ay, az, a, x, y, z)
  local l = sqrt(ax * ax + ay * ay + az * az)
  if l < M.EPS then return x, y, z end
  ax, ay, az = ax / l, ay / l, az / l
  local c, sn = cos(a), sin(a)
  local d = (ax * x + ay * y + az * z) * (1 - c)
  return x * c + (ay * z - az * y) * sn + ax * d, y * c + (az * x - ax * z) * sn + ay * d, z * c + (ax * y - ay * x) * sn + az * d
end
local function bit(v, b) return floor(v / b) % 2 == 1 end

-- the place shape -> px, py, pz, dx, dy, dz (f32 reader, the bank string, B = the shape's offset, t, rand())
function M.place(f32, u16, s, B, t, rand)
  local fl = u16(s, B)
  local mode = fl % 4
  local function pick(b) if bit(fl, b) then return t end return rand() end
  if mode == 0 then
    local rx, ry, rz = 0, 0, 0
    local axx, axy, axz = vec(f32, s, B + 0x1C)
    local r0, r1 = f32(s, B + 0x34), f32(s, B + 0x38)
    if (math.abs(r0) > M.EPS or math.abs(r1) > M.EPS) and sqrt(axx * axx + axy * axy + axz * axz) > M.EPS then
      local ang = bit(fl, 0x80) and 2 * pi * (f32(s, B + 0x3C) * t) or 2 * pi * rand()
      local bx, by, bz = vec(f32, s, B + 0x28)
      rx, ry, rz = M.rot(axx, axy, axz, ang, bx, by, bz)
      local k = r0 + pick(0x20) * r1
      rx, ry, rz = rx * k, ry * k, rz * k
    end
    local j = pick(0x10)
    local jx, jy, jz = vec(f32, s, B + 0x10)
    local ox, oy, oz = vec(f32, s, B + 0x04)
    local px, py, pz = rx + ox + jx * j, ry + oy + jy * j, rz + oz + jz * j
    local l = sqrt(px * px + py * py + pz * pz)
    if l > M.EPS then return px, py, pz, px / l, py / l, pz / l end
    return px, py, pz, 0, 0, 0
  elseif mode == 1 then
    local tilt = bit(fl, 0x40) and (f32(s, B + 0x24) + f32(s, B + 0x28) * (f32(s, B + 0x2C) * t)) or (f32(s, B + 0x24) + f32(s, B + 0x28) * rand())
    local cx, cy, cz = vec(f32, s, B + 0x04)
    local tx, ty, tz = vec(f32, s, B + 0x10)
    local dx, dy, dz = M.rot(tx, ty, tz, tilt, cx, cy, cz)
    local spin = bit(fl, 0x80) and 2 * pi * (f32(s, B + 0x30) * t) or 2 * pi * rand()
    dx, dy, dz = M.rot(cx, cy, cz, spin, dx, dy, dz)
    local k = f32(s, B + 0x1C) + pick(0x20) * f32(s, B + 0x20)
    return dx * k, dy * k, dz * k, dx, dy, dz
  elseif mode == 3 then
    local dx, dy, dz = vec(f32, s, B + 0x10)
    local ang = bit(fl, 0x80) and 2 * pi * (f32(s, B + 0x30) * t) or 2 * pi * rand()
    local bx, by, bz = vec(f32, s, B + 0x1C)
    local px, py, pz = M.rot(dx, dy, dz, ang, bx, by, bz)
    local k = f32(s, B + 0x28) + pick(0x20) * f32(s, B + 0x2C)
    local ox, oy, oz = vec(f32, s, B + 0x04)
    return px * k + ox, py * k + oy, pz * k + oz, dx, dy, dz
  end
  return 0, 0, 0, 0, 0, 0
end

-- the velocity shape -> vx, vy, vz (N = the node's offset; dx.. the place shape's direction)
function M.velocity(f32, u16, s, N, t, rand, dx, dy, dz)
  local fl = u16(s, N + 0x74)
  local mode = fl % 4
  local k
  if mode == 0 then
    local ax, ay, az = vec(f32, s, N + 0x78)
    local tx, ty, tz = vec(f32, s, N + 0x84)
    local vx, vy, vz = M.rot(tx, ty, tz, f32(s, N + 0x98) + rand() * f32(s, N + 0x9C), ax, ay, az)
    vx, vy, vz = M.rot(ax, ay, az, 2 * pi * rand(), vx, vy, vz)
    k = bit(fl, 0x20) and (f32(s, N + 0x90) + t * f32(s, N + 0x94)) or (f32(s, N + 0x90) + rand() * f32(s, N + 0x94))
    return vx * k, vy * k, vz * k
  elseif mode == 2 then
    k = bit(fl, 0x20) and (f32(s, N + 0x78) + t * f32(s, N + 0x7C)) or (f32(s, N + 0x78) + rand() * f32(s, N + 0x7C))
    return dx * k, dy * k, dz * k
  end
  return 0, 0, 0
end

-- a child's place and velocity (k = its number in the node's emission)
function M.spawn(f32, u16, s, N, k, rand)
  local t = (k or 0) * f32(s, N + 0x08)
  local px, py, pz, dx, dy, dz = M.place(f32, u16, s, N + 0x34, t, rand)
  local vx, vy, vz = M.velocity(f32, u16, s, N, t, rand, dx, dy, dz)
  return px, py, pz, vx, vy, vz
end

return M
