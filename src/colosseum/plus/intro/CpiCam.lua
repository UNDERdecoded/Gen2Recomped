-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC "THE AERIE" (cpintro1; docs/colosseum/CPLUS_INTRO.md): CAMERA AND PATH MATH.
-- Pure Lua (no LOVE calls): eased Catmull-Rom camera paths over keyframes, helix paths, smooth shake, the
-- matrices the renderer sends (row-major, the convention of colosseum/render/ModelMesh). Tests use it directly.
-- Original code. -- cpintro1

local M = {}
local sin, cos, sqrt, floor, min, max, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.pi

-- ---- easing ------------------------------------------------------------------------------------------------
function M.clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
function M.smooth(x) x = M.clamp01(x); return x * x * (3 - 2 * x) end
function M.smoother(x) x = M.clamp01(x); return x * x * x * (x * (x * 6 - 15) + 10) end
function M.easeOut(x) x = M.clamp01(x); local k = 1 - x; return 1 - k * k * k end
function M.easeIn(x) x = M.clamp01(x); return x * x * x end
function M.lerp(a, b, k) return a + (b - a) * k end
function M.lerp3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
-- 0 before t0, 1 after t1, eased between
function M.ramp(t, t0, t1, ease) if t1 <= t0 then return t >= t1 and 1 or 0 end; return (ease or M.smooth)((t - t0) / (t1 - t0)) end

-- ---- vectors -----------------------------------------------------------------------------------------------
function M.sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
function M.add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
function M.scale(a, k) return { a[1] * k, a[2] * k, a[3] * k } end
function M.dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
function M.cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
function M.len(a) return sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3]) end
function M.norm(a) local l = M.len(a); if l < 1e-9 then return { 0, 0, 1 } end; return { a[1] / l, a[2] / l, a[3] / l } end

-- ---- Catmull-Rom ---------------------------------------------------------------------------------------------
local function cr(p0, p1, p2, p3, t)
  local t2, t3 = t * t, t * t * t
  return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end
function M.cr3(p0, p1, p2, p3, t) return { cr(p0[1], p1[1], p2[1], p3[1], t), cr(p0[2], p1[2], p2[2], p3[2], t), cr(p0[3], p1[3], p2[3], p3[3], t) } end

-- keys = { { t, eye = {x,y,z}, at = {x,y,z}, fov = deg?, roll = deg? } ... } sorted by t. The time between two keys is
-- eased (smooth) only at the path's two ends when `ease` = "ends" (a continuous glide), or per segment ("each").
function M.path(keys, t, ease)
  local n = #keys
  if n == 0 then return nil end
  if n == 1 or t <= keys[1].t then local k = keys[1]; return k.eye, k.at, k.fov or 50, k.roll or 0 end
  if t >= keys[n].t then local k = keys[n]; return k.eye, k.at, k.fov or 50, k.roll or 0 end
  if ease == "ends" then
    local u = M.smooth((t - keys[1].t) / (keys[n].t - keys[1].t))
    t = keys[1].t + u * (keys[n].t - keys[1].t)
  end
  local i = 1
  while i < n - 1 and t > keys[i + 1].t do i = i + 1 end
  local a, b = keys[i], keys[i + 1]
  local u = (t - a.t) / max(1e-6, b.t - a.t)
  if ease == "each" then u = M.smooth(u) end
  local p, q = keys[max(1, i - 1)], keys[min(n, i + 2)]
  local eye = M.cr3(p.eye, a.eye, b.eye, q.eye, u)
  local at = M.cr3(p.at, a.at, b.at, q.at, u)
  local fov = cr(p.fov or 50, a.fov or 50, b.fov or 50, q.fov or 50, u)
  local roll = cr(p.roll or 0, a.roll or 0, b.roll or 0, q.roll or 0, u)
  return eye, at, fov, roll
end

-- ---- helix (ACT 4): two strands round a vertical axis ---------------------------------------------------------
-- strand s (0 / 1) at time t: angle = w t + s pi; the radius breathes and narrows at the crossings
function M.helix(t, s, o)
  o = o or {}
  local w, r0, climb = o.w or 2.6, o.r or 60, o.climb or 140
  local a = w * t + s * pi + (o.phase or 0)
  local r = r0 * (0.85 + 0.15 * sin(t * 1.3))
  local c = o.center or { 0, 0, 0 }
  return { c[1] + cos(a) * r, c[2] + climb * t, c[3] + sin(a) * r }, a
end
-- the times (within [t0, t1]) where the two strands cross in front of a camera bearing: every half turn
function M.crossings(t0, t1, o)
  o = o or {}
  local w = o.w or 2.6
  local out = {}
  local k = math.ceil((w * t0 + (o.phase or 0)) / pi - 0.5)
  while true do
    local t = ((k + 0.5) * pi - (o.phase or 0)) / w
    if t > t1 then break end
    if t >= t0 then out[#out + 1] = t end
    k = k + 1
  end
  return out
end

-- ---- smooth shake ---------------------------------------------------------------------------------------------
local function vnoise(x)
  local i = floor(x)
  local f = x - i
  local function h(n) local s = sin(n * 127.1 + 311.7) * 43758.5453; return (s - floor(s)) * 2 - 1 end
  local u = f * f * (3 - 2 * f)
  return h(i) * (1 - u) + h(i + 1) * u
end
M.vnoise = vnoise
function M.shake(t, amp, freq)
  freq = freq or 18
  return { vnoise(t * freq) * amp, vnoise(t * freq + 37.2) * amp, vnoise(t * freq + 91.7) * amp * 0.6 }
end

-- ---- matrices (row-major 16) ------------------------------------------------------------------------------------
function M.mul4(a, b)
  local r = {}
  for i = 0, 3 do
    for j = 1, 4 do
      r[i * 4 + j] = a[i * 4 + 1] * b[j] + a[i * 4 + 2] * b[4 + j] + a[i * 4 + 3] * b[8 + j] + a[i * 4 + 4] * b[12 + j]
    end
  end
  return r
end
function M.perspective(fovyDeg, aspect, near, far)
  local f = 1 / math.tan(math.rad(fovyDeg) / 2)
  return { f / aspect, 0, 0, 0, 0, f, 0, 0, 0, 0, (far + near) / (near - far), 2 * far * near / (near - far), 0, 0, -1, 0 }
end
-- view matrix from eye / target / roll (degrees); also returns the camera basis (right, up, forward)
function M.lookAt(eye, at, rollDeg)
  local f = M.norm(M.sub(at, eye))
  local upW = { 0, 1, 0 }
  if math.abs(f[2]) > 0.999 then upW = { 0, 0, 1 } end
  local r = M.norm(M.cross(f, upW))
  local u = M.cross(r, f)
  if rollDeg and rollDeg ~= 0 then
    local a = math.rad(rollDeg)
    local ca, sa = cos(a), sin(a)
    r, u = { r[1] * ca + u[1] * sa, r[2] * ca + u[2] * sa, r[3] * ca + u[3] * sa }, { u[1] * ca - r[1] * sa, u[2] * ca - r[2] * sa, u[3] * ca - r[3] * sa }
  end
  local v = { r[1], r[2], r[3], -M.dot(r, eye), u[1], u[2], u[3], -M.dot(u, eye), -f[1], -f[2], -f[3], M.dot(f, eye), 0, 0, 0, 1 }
  return v, r, u, f
end
-- a model matrix: translation + an orthonormal basis from forward (+z of the model) and up, uniform scale
function M.model(pos, fwd, up, k)
  k = k or 1
  local z = M.norm(fwd)
  local x = M.norm(M.cross(up or { 0, 1, 0 }, z))
  local y = M.cross(z, x)
  return { x[1] * k, y[1] * k, z[1] * k, pos[1], x[2] * k, y[2] * k, z[2] * k, pos[2], x[3] * k, y[3] * k, z[3] * k, pos[3], 0, 0, 0, 1 }
end
-- project a world point: -> sx, sy (0..1, y down), depth (clip w) or nil behind the camera
function M.project(vp, p)
  local x = vp[1] * p[1] + vp[2] * p[2] + vp[3] * p[3] + vp[4]
  local y = vp[5] * p[1] + vp[6] * p[2] + vp[7] * p[3] + vp[8]
  local w = vp[13] * p[1] + vp[14] * p[2] + vp[15] * p[3] + vp[16]
  if w <= 0.01 then return nil end
  return 0.5 + 0.5 * x / w, 0.5 - 0.5 * y / w, w
end

return M
