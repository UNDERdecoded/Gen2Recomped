-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- Row-major 4x4 helpers for the graphics settings (render/gfx): the same
-- layout as render/ModelMesh (16 numbers, row by row). Plain Lua (tests).

local M = {}

function M.mul4(a, b)
  local o = {}
  for r = 0, 3 do
    for c = 0, 3 do
      local s = 0
      for k = 0, 3 do s = s + a[r * 4 + k + 1] * b[k * 4 + c + 1] end
      o[r * 4 + c + 1] = s
    end
  end
  return o
end

-- general inverse (cofactors); nil when singular
function M.inverse(m)
  local a = {}
  for i = 1, 16 do a[i] = m[i] end
  local inv = {}
  inv[1] = a[6]*a[11]*a[16] - a[6]*a[12]*a[15] - a[10]*a[7]*a[16] + a[10]*a[8]*a[15] + a[14]*a[7]*a[12] - a[14]*a[8]*a[11]
  inv[5] = -a[5]*a[11]*a[16] + a[5]*a[12]*a[15] + a[9]*a[7]*a[16] - a[9]*a[8]*a[15] - a[13]*a[7]*a[12] + a[13]*a[8]*a[11]
  inv[9] = a[5]*a[10]*a[16] - a[5]*a[12]*a[14] - a[9]*a[6]*a[16] + a[9]*a[8]*a[14] + a[13]*a[6]*a[12] - a[13]*a[8]*a[10]
  inv[13] = -a[5]*a[10]*a[15] + a[5]*a[11]*a[14] + a[9]*a[6]*a[15] - a[9]*a[7]*a[14] - a[13]*a[6]*a[11] + a[13]*a[7]*a[10]
  inv[2] = -a[2]*a[11]*a[16] + a[2]*a[12]*a[15] + a[10]*a[3]*a[16] - a[10]*a[4]*a[15] - a[14]*a[3]*a[12] + a[14]*a[4]*a[11]
  inv[6] = a[1]*a[11]*a[16] - a[1]*a[12]*a[15] - a[9]*a[3]*a[16] + a[9]*a[4]*a[15] + a[13]*a[3]*a[12] - a[13]*a[4]*a[11]
  inv[10] = -a[1]*a[10]*a[16] + a[1]*a[12]*a[14] + a[9]*a[2]*a[16] - a[9]*a[4]*a[14] - a[13]*a[2]*a[12] + a[13]*a[4]*a[10]
  inv[14] = a[1]*a[10]*a[15] - a[1]*a[11]*a[14] - a[9]*a[2]*a[15] + a[9]*a[3]*a[14] + a[13]*a[2]*a[11] - a[13]*a[3]*a[10]
  inv[3] = a[2]*a[7]*a[16] - a[2]*a[8]*a[15] - a[6]*a[3]*a[16] + a[6]*a[4]*a[15] + a[14]*a[3]*a[8] - a[14]*a[4]*a[7]
  inv[7] = -a[1]*a[7]*a[16] + a[1]*a[8]*a[15] + a[5]*a[3]*a[16] - a[5]*a[4]*a[15] - a[13]*a[3]*a[8] + a[13]*a[4]*a[7]
  inv[11] = a[1]*a[6]*a[16] - a[1]*a[8]*a[14] - a[5]*a[2]*a[16] + a[5]*a[4]*a[14] + a[13]*a[2]*a[8] - a[13]*a[4]*a[6]
  inv[15] = -a[1]*a[6]*a[15] + a[1]*a[7]*a[14] + a[5]*a[2]*a[15] - a[5]*a[3]*a[14] - a[13]*a[2]*a[7] + a[13]*a[3]*a[6]
  inv[4] = -a[2]*a[7]*a[12] + a[2]*a[8]*a[11] + a[6]*a[3]*a[12] - a[6]*a[4]*a[11] - a[10]*a[3]*a[8] + a[10]*a[4]*a[7]
  inv[8] = a[1]*a[7]*a[12] - a[1]*a[8]*a[11] - a[5]*a[3]*a[12] + a[5]*a[4]*a[11] + a[9]*a[3]*a[8] - a[9]*a[4]*a[7]
  inv[12] = -a[1]*a[6]*a[12] + a[1]*a[8]*a[10] + a[5]*a[2]*a[12] - a[5]*a[4]*a[10] - a[9]*a[2]*a[8] + a[9]*a[4]*a[6]
  inv[16] = a[1]*a[6]*a[11] - a[1]*a[7]*a[10] - a[5]*a[2]*a[11] + a[5]*a[3]*a[10] + a[9]*a[2]*a[7] - a[9]*a[3]*a[6]
  local det = a[1] * inv[1] + a[2] * inv[5] + a[3] * inv[9] + a[4] * inv[13]
  if math.abs(det) < 1e-20 then return nil end
  det = 1 / det
  for i = 1, 16 do inv[i] = inv[i] * det end
  return inv
end

function M.ortho(l, r, b, t, n, f)
  return { 2 / (r - l), 0, 0, -(r + l) / (r - l),
           0, 2 / (t - b), 0, -(t + b) / (t - b),
           0, 0, -2 / (f - n), -(f + n) / (f - n),
           0, 0, 0, 1 }
end

function M.perspective(fovy, aspect, near, far)
  local f = 1 / math.tan(fovy / 2)
  return { f / aspect, 0, 0, 0,  0, f, 0, 0,
           0, 0, (far + near) / (near - far), 2 * far * near / (near - far),  0, 0, -1, 0 }
end

function M.lookAt(ex, ey, ez, tx, ty, tz)
  local fx, fy, fz = tx - ex, ty - ey, tz - ez
  local l = math.sqrt(fx * fx + fy * fy + fz * fz); fx, fy, fz = fx / l, fy / l, fz / l
  local ux0, uy0, uz0 = 0, 1, 0
  if math.abs(fy) > 0.98 then ux0, uy0, uz0 = 0, 0, 1 end
  -- side = f x up
  local sx, sy, sz = fy * uz0 - fz * uy0, fz * ux0 - fx * uz0, fx * uy0 - fy * ux0
  l = math.sqrt(sx * sx + sy * sy + sz * sz); sx, sy, sz = sx / l, sy / l, sz / l
  local ux, uy, uz = sy * fz - sz * fy, sz * fx - sx * fz, sx * fy - sy * fx
  return { sx, sy, sz, -(sx * ex + sy * ey + sz * ez),
           ux, uy, uz, -(ux * ex + uy * ey + uz * ez),
           -fx, -fy, -fz, (fx * ex + fy * ey + fz * ez),
           0, 0, 0, 1 }
end

-- the 3x3 rotation part applied to a direction
function M.rotate(m, x, y, z)
  return m[1] * x + m[2] * y + m[3] * z, m[5] * x + m[6] * y + m[7] * z, m[9] * x + m[10] * y + m[11] * z
end

function M.transform(m, x, y, z, w)
  w = w or 1
  return m[1] * x + m[2] * y + m[3] * z + m[4] * w, m[5] * x + m[6] * y + m[7] * z + m[8] * w,
    m[9] * x + m[10] * y + m[11] * z + m[12] * w, m[13] * x + m[14] * y + m[15] * z + m[16] * w
end

function M.normalize(x, y, z)
  local l = math.sqrt(x * x + y * y + z * z)
  if l < 1e-9 then return 0, 1, 0 end
  return x / l, y / l, z / l
end

-- rows for Shader:send(name, "row", ...)
function M.rows(m)
  return { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } }
end

-- the key light for a light set { amb, inf = { {dx,dy,dz,r,g,b} ... } }: the
-- brightest infinite light (a direction TOWARD the light), lifted to at
-- least `minUp` so shadows stay short; nil set -> a default high front light
M.DEFAULT_KEY = { 0.35, 0.8, 0.5, 1, 0.97, 0.92 }
function M.keyLight(lights, minUp)
  minUp = minUp or 0.5
  local best, bl = nil, -1
  for _, l in ipairs(lights and lights.inf or {}) do
    local b = (l[4] or 0) + (l[5] or 0) + (l[6] or 0)
    if b > bl then best, bl = l, b end
  end
  best = best or M.DEFAULT_KEY
  local x, y, z = M.normalize(best[1], best[2], best[3])
  if y < minUp then
    local h = math.sqrt(x * x + z * z)
    local hs = math.sqrt(1 - minUp * minUp)
    if h < 1e-6 then x, z, h = 0, 1, 1 end
    x, z, y = x / h * hs, z / h * hs, minUp
  end
  local r, g, b = best[4] or 1, best[5] or 1, best[6] or 1
  local m = math.max(r, g, b, 1e-6)
  return { x, y, z }, { 0.5 + 0.5 * r / m, 0.5 + 0.5 * g / m, 0.5 + 0.5 * b / m }
end

return M
