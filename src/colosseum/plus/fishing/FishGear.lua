-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 16 (FISHING): THE GEAR - an ORIGINAL rod, line, bobber, splash and ripples, made at run time
-- (procedural geometry, no files): the rod is a tapered tube with a cork grip and a reel, its colours per rod
-- (FishTables.RODS); the line a thin camera-facing ribbon that sags between the tip and the bobber (taut on a bite /
-- hook / reel); the bobber a red-over-white float with a little stem; the splash droplets camera-facing chips; the
-- ripples flat rings on the water that widen and fade. Also the Northreach's ICE HOLE (a dark water disc in a rim of
-- broken ice) where FishTables.SPOTS has one.
-- Drawn in 3D with depth (hm/HmGround / road/RoadPatch draw3d, one "-- plus16" line each) or, over a disc room,
-- projected in 2D after the field (no depth there).

local M = {}
M.stats = { draws3d = 0, draws2d = 0, verts = 0, shaderError = nil }

local sin, cos, sqrt, max, min = math.sin, math.cos, math.sqrt, math.max, math.min

local SH = [[
#ifdef VERTEX
// and2: each uniform only in the stage that uses it (both-stage declarations = highp vs mediump: GLES refuses to link)
uniform mat4 viewProj;
uniform float flipY;
#else
uniform vec3 tint;
#endif
#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    return vec4(color.rgb * tint, color.a);
}
#endif
]]
local shader
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.stats.shaderError = tostring(sh) end
  end
  return shader or nil
end

local FMT = { { "VertexPosition", "float", 3 }, { "VertexColor", "byte", 4 } }
M.CAP = 6000
local meshes = {}
local function meshFor(key)
  if not meshes[key] then meshes[key] = love.graphics.newMesh(FMT, M.CAP, "triangles", "stream") end
  return meshes[key]
end

-- ---- geometry builders (pure: into a vertex list v of { x, y, z, r, g, b, a }) ---------------------------------------
local function norm(x, y, z) local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 1, 0 end return x / l, y / l, z / l end
local function cross(ax, ay, az, bx, by, bz) return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx end
local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end

-- a shade for a side normal: lit from above-front (fake light; the room's tint multiplies it)
local function shade(nx, ny, nz) return 0.62 + 0.38 * max(0, ny * 0.6 + nz * 0.25 - nx * 0.35 + 0.35) end

-- a tube from p0 to p1 (radii r0, r1), n sides, colour c
function M.tube(v, p0, p1, r0, r1, c, n)
  n = n or 6
  local dx, dy, dz = norm(p1[1] - p0[1], p1[2] - p0[2], p1[3] - p0[3])
  local ux, uy, uz = 0, 1, 0
  if math.abs(dy) > 0.9 then ux, uy, uz = 1, 0, 0 end
  local ax, ay, az = norm(cross(dx, dy, dz, ux, uy, uz))
  local bx, by, bz = cross(dx, dy, dz, ax, ay, az)
  local ring0, ring1 = {}, {}
  for i = 0, n do
    local a = i / n * 2 * math.pi
    local ca, sa = cos(a), sin(a)
    local nx, ny, nz = ax * ca + bx * sa, ay * ca + by * sa, az * ca + bz * sa
    ring0[i] = { p0[1] + nx * r0, p0[2] + ny * r0, p0[3] + nz * r0, shade(nx, ny, nz) }
    ring1[i] = { p1[1] + nx * r1, p1[2] + ny * r1, p1[3] + nz * r1, shade(nx, ny, nz) }
  end
  local function V(p) return { p[1], p[2], p[3], c[1] * p[4], c[2] * p[4], c[3] * p[4], c[4] or 1 } end
  for i = 0, n - 1 do
    local a, b, cc, d = ring0[i], ring0[i + 1], ring1[i + 1], ring1[i]
    tri(v, V(a), V(b), V(cc)); tri(v, V(a), V(cc), V(d))
  end
  -- end caps
  for i = 0, n - 1 do
    tri(v, { p0[1], p0[2], p0[3], c[1] * 0.6, c[2] * 0.6, c[3] * 0.6, 1 }, V(ring0[i + 1]), V(ring0[i]))
    tri(v, { p1[1], p1[2], p1[3], c[1], c[2], c[3], 1 }, V(ring1[i]), V(ring1[i + 1]))
  end
end

-- a sphere-ish float at p (radius r): red top, white bottom, a dark band, a little stem
function M.bobber(v, p, r)
  local rows, cols = 6, 10
  local function pt(i, j)
    local th = i / rows * math.pi
    local ph = j / cols * 2 * math.pi
    local nx, ny, nz = sin(th) * cos(ph), cos(th), sin(th) * sin(ph)
    local c
    if ny > 0.12 then c = { 0.86, 0.10, 0.08 } elseif ny > -0.12 then c = { 0.12, 0.10, 0.10 } else c = { 0.96, 0.96, 0.94 } end
    local k = shade(nx, ny, nz)
    return { p[1] + nx * r, p[2] + ny * r, p[3] + nz * r, c[1] * k, c[2] * k, c[3] * k, 1 }
  end
  for i = 0, rows - 1 do
    for j = 0, cols - 1 do
      local a, b, c, d = pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)
      tri(v, a, b, c); tri(v, a, c, d)
    end
  end
  M.tube(v, { p[1], p[2] + r * 0.8, p[3] }, { p[1], p[2] + r * 2.0, p[3] }, r * 0.16, r * 0.12, { 0.95, 0.95, 0.9 }, 4)
end

-- a camera-facing ribbon through points pts (width w), colour c; cam = { fx, fy, fz } the view direction
function M.ribbon(v, pts, w, c, cam)
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx, dy, dz = norm(b[1] - a[1], b[2] - a[2], b[3] - a[3])
    local sx, sy, sz = norm(cross(dx, dy, dz, cam[1], cam[2], cam[3]))
    sx, sy, sz = sx * w * 0.5, sy * w * 0.5, sz * w * 0.5
    local A = { a[1] - sx, a[2] - sy, a[3] - sz, c[1], c[2], c[3], c[4] or 1 }
    local B = { a[1] + sx, a[2] + sy, a[3] + sz, c[1], c[2], c[3], c[4] or 1 }
    local C = { b[1] + sx, b[2] + sy, b[3] + sz, c[1], c[2], c[3], c[4] or 1 }
    local D = { b[1] - sx, b[2] - sy, b[3] - sz, c[1], c[2], c[3], c[4] or 1 }
    tri(v, A, B, C); tri(v, A, C, D)
  end
end

-- a flat ring (inner r0, outer r1) at height y
function M.ring(v, x, y, z, r0, r1, c, n)
  n = n or 28
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    local p = { x + sin(a0) * r0, y, z + cos(a0) * r0, c[1], c[2], c[3], c[4] }
    local q = { x + sin(a1) * r0, y, z + cos(a1) * r0, c[1], c[2], c[3], c[4] }
    local P = { x + sin(a0) * r1, y, z + cos(a0) * r1, c[1], c[2], c[3], c[4] }
    local Q = { x + sin(a1) * r1, y, z + cos(a1) * r1, c[1], c[2], c[3], c[4] }
    tri(v, p, P, Q); tri(v, p, Q, q)
  end
end

-- a filled disc
function M.disc(v, x, y, z, r, cIn, cOut, n)
  n = n or 24
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    tri(v, { x, y, z, cIn[1], cIn[2], cIn[3], cIn[4] or 1 },
      { x + sin(a0) * r, y, z + cos(a0) * r, cOut[1], cOut[2], cOut[3], cOut[4] or 1 },
      { x + sin(a1) * r, y, z + cos(a1) * r, cOut[1], cOut[2], cOut[3], cOut[4] or 1 })
  end
end

-- a camera-facing chip (droplet / ice crumb)
function M.chip(v, p, s, c, right, up)
  local rx, ry, rz = right[1] * s, right[2] * s, right[3] * s
  local ux, uy, uz = up[1] * s, up[2] * s, up[3] * s
  local function V(a, b) return { p[1] + rx * a + ux * b, p[2] + ry * a + uy * b, p[3] + rz * a + uz * b, c[1], c[2], c[3], c[4] or 1 } end
  tri(v, V(-1, 0), V(0, 1), V(1, 0)); tri(v, V(-1, 0), V(1, 0), V(0, -1))
end

-- the line's points: tip -> bobber, sagging by `sag` (a quadratic), k segments
function M.linePoints(tip, bob, sag, k)
  k = k or 12
  local mx, my, mz = (tip[1] + bob[1]) / 2, (tip[2] + bob[2]) / 2 - sag, (tip[3] + bob[3]) / 2
  local out = {}
  for i = 0, k do
    local t = i / k
    local a, b, c = (1 - t) * (1 - t), 2 * (1 - t) * t, t * t
    out[#out + 1] = { a * tip[1] + b * mx + c * bob[1], a * tip[2] + b * my + c * bob[2], a * tip[3] + b * mz + c * bob[3] }
  end
  return out
end

-- ---- the scene: gear g = { rod = { butt, tip, rodDef, show }, bob = { p, show }, line = { sag, show }, rip = {...},
-- drops = {...}, holes = {...} } -> opaque + translucent vertex lists
function M.build(gear, view, kit3d) -- cpfxp1: kit3d = in the 3D pass: rings and drops go to fx/FieldFx (drawn at its end)
  local cam = { -view[9], -view[10], -view[11] }
  local right, up = { view[1], view[2], view[3] }, { view[5], view[6], view[7] }
  local op, tr = {}, {}
  for _, h in ipairs(gear.holes or {}) do
    M.disc(tr, h.x, h.y + 0.25, h.z, h.r, { 0.02, 0.07, 0.12, 0.96 }, { 0.06, 0.20, 0.30, 0.92 }, 28)
    M.ring(tr, h.x, h.y + 0.3, h.z, h.r, h.r + 2.4, { 0.86, 0.94, 1.0, 0.85 }, 28)
    for i = 1, 14 do
      local a = i * 2.399
      local rr = h.r + 1.2 + (i * 7 % 5) * 0.55
      M.chip(op, { h.x + sin(a) * rr, h.y + 0.6, h.z + cos(a) * rr }, 0.7 + (i % 3) * 0.3, { 0.84, 0.93, 1.0, 1 }, right, up)
    end
  end
  local rod = gear.rod
  if rod and rod.show then
    local R = rod.def
    local b, t = rod.butt, rod.tip
    local dx, dy, dz = norm(t[1] - b[1], t[2] - b[2], t[3] - b[3])
    local L = sqrt((t[1] - b[1]) ^ 2 + (t[2] - b[2]) ^ 2 + (t[3] - b[3]) ^ 2)
    local function at(d) return { b[1] + dx * d, b[2] + dy * d, b[3] + dz * d } end
    M.tube(op, at(-3.2), at(1.6), 0.55, 0.50, { 0.66, 0.50, 0.30 }, 6)           -- the cork grip
    M.tube(op, at(-3.4), at(-3.0), 0.62, 0.62, { 0.12, 0.12, 0.12 }, 6)          -- the butt cap
    M.tube(op, at(1.6), at(L), 0.36, 0.09, R.color, 6)                           -- the blank
    M.tube(op, at(L * 0.86), at(L), 0.13, 0.08, R.tip, 5)                        -- the tip section
    -- the reel: a small drum under the rod, its handle
    local ux, uy, uz = norm(cross(dx, dy, dz, 1e-3, 1, 0))
    local wx, wy, wz = cross(ux, uy, uz, dx, dy, dz)
    local rc = at(0.8)
    local rcx, rcy, rcz = rc[1] - wx * 0.9, rc[2] - wy * 0.9, rc[3] - wz * 0.9
    M.tube(op, { rcx - ux * 0.55, rcy - uy * 0.55, rcz - uz * 0.55 }, { rcx + ux * 0.55, rcy + uy * 0.55, rcz + uz * 0.55 }, 0.75, 0.75, { 0.72, 0.72, 0.76 }, 8)
    local hk = rod.crank or 0
    local hx, hy, hz = rcx + ux * 0.7, rcy + uy * 0.7, rcz + uz * 0.7
    local cx2 = hx + (dx * cos(hk) + wx * sin(hk)) * 0.9
    local cy2 = hy + (dy * cos(hk) + wy * sin(hk)) * 0.9
    local cz2 = hz + (dz * cos(hk) + wz * sin(hk)) * 0.9
    M.tube(op, { hx, hy, hz }, { cx2, cy2, cz2 }, 0.12, 0.12, { 0.2, 0.2, 0.22 }, 4)
    -- line guides (tiny rings as dark beads)
    for k = 1, 4 do M.tube(op, at(L * (0.28 + k * 0.15)), at(L * (0.28 + k * 0.15) + 0.25), 0.28 - k * 0.04, 0.28 - k * 0.04, { 0.85, 0.85, 0.82 }, 4) end
  end
  if gear.line and gear.line.show and rod and gear.bob then
    local pts = M.linePoints(rod.tip, gear.bob.p, gear.line.sag or 0, 14)
    M.ribbon(tr, pts, gear.line.w or 0.16, { 0.92, 0.94, 0.96, 0.85 }, cam)
  end
  if gear.bob and gear.bob.show then M.bobber(op, gear.bob.p, gear.bob.r or 1.05) end
  local FX9 = kit3d and require("src.colosseum.plus.fx.FieldFx") -- cpfxp1: soft double rings, drops along their flight, a crown at the start
  if FX9 and FX9.on() then
    for _, r in ipairs(gear.rip or {}) do
      local u = r.t / r.life
      if u >= 0 and u < 1 then
        FX9.sprite("ripple", r.x, r.y, r.z, (r.r0 + (r.r1 - r.r0) * (1 - (1 - u) * (1 - u))) * 1.2, u, 0.92, 0.97, 1)
        if u < 0.3 then FX9.sprite("crown", r.x, r.y - 0.2, r.z, r.r1 * 0.3, u / 0.3, 0.92, 0.97, 1, 0.8) end
      end
    end
    for i, d in ipairs(gear.drops or {}) do
      if d.life > 0 then FX9.sprite("water", d.x, d.y, d.z, d.s * 2.1, 1 - min(1, d.life * 1.7), 0.88, 0.95, 1, 1, i, d.vx, d.vy, d.vz) end
    end
    return op, tr
  end
  for _, r in ipairs(gear.rip or {}) do
    local u = r.t / r.life
    if u >= 0 and u < 1 then
      local rr = r.r0 + (r.r1 - r.r0) * (1 - (1 - u) * (1 - u))
      M.ring(tr, r.x, r.y, r.z, rr, rr + 0.35 + 0.4 * (1 - u), { 0.92, 0.97, 1.0, 0.75 * (1 - u) }, 32)
    end
  end
  for _, d in ipairs(gear.drops or {}) do
    if d.life > 0 then M.chip(tr, { d.x, d.y, d.z }, d.s, { 0.88, 0.95, 1.0, min(1, d.life * 2.5) * 0.9 }, right, up) end
  end
  return op, tr
end

local function upload(mesh, list)
  local n = math.min(#list, M.CAP)
  if n == 0 then return 0 end
  local flat = {}
  for i = 1, n do
    local p = list[i]
    flat[i] = { p[1], p[2], p[3], p[4], p[5], p[6], p[7] or 1 }
  end
  mesh:setVertices(flat, 1)
  mesh:setDrawRange(1, n - n % 3)
  return n
end

-- in a field 3D pass (the field canvas bound, depth on): vp / view row-major; tint = { r, g, b }
function M.draw3d(gear, vp, view, tint)
  local sh = getShader()
  if not sh then return false end
  local op, tr = M.build(gear, view, true) -- cpfxp1
  local g = love.graphics
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  sh:send("tint", tint or { 1, 1, 1 })
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  g.setBlendMode("alpha")
  local mo, mt = meshFor("op"), meshFor("tr")
  local n1, n2 = upload(mo, op), upload(mt, tr)
  if n1 > 0 then g.setDepthMode("lequal", true); g.draw(mo) end
  if n2 > 0 then g.setDepthMode("lequal", false); g.draw(mt) end
  g.pop()
  M.stats.draws3d = M.stats.draws3d + 1
  M.stats.verts = n1 + n2
  return true
end

-- over a disc room: the same scene projected (no depth): lines / circles in L.view
function M.draw2d(gear, vp, view, rect)
  local function proj(p)
    local cx = vp[1] * p[1] + vp[2] * p[2] + vp[3] * p[3] + vp[4]
    local cy = vp[5] * p[1] + vp[6] * p[2] + vp[7] * p[3] + vp[8]
    local cw = vp[13] * p[1] + vp[14] * p[2] + vp[15] * p[3] + vp[16]
    if cw <= 0.01 then return nil end
    return rect.x + (cx / cw * 0.5 + 0.5) * rect.w, rect.y + (0.5 - cy / cw * 0.5) * rect.h, cw
  end
  local g = love.graphics
  g.push("all")
  local rod = gear.rod
  if rod and rod.show then
    local ax, ay = proj(rod.butt)
    local bx, by = proj(rod.tip)
    if ax and bx then
      g.setLineWidth(3); g.setColor(rod.def.color[1], rod.def.color[2], rod.def.color[3], 1); g.line(ax, ay, bx, by)
    end
  end
  if gear.line and gear.line.show and rod and gear.bob then
    local pts = M.linePoints(rod.tip, gear.bob.p, gear.line.sag or 0, 14)
    local flat = {}
    for _, p in ipairs(pts) do local x, y = proj(p); if x then flat[#flat + 1] = x; flat[#flat + 1] = y end end
    if #flat >= 4 then g.setLineWidth(1); g.setColor(0.92, 0.94, 0.96, 0.9); g.line(flat) end
  end
  if gear.bob and gear.bob.show then
    local x, y, w = proj(gear.bob.p)
    if x then
      local r = math.max(2, 1.05 * math.abs(vp[6]) / w * rect.h * 0.5)
      g.setColor(0.96, 0.96, 0.94, 1); g.circle("fill", x, y, r)
      g.setColor(0.86, 0.10, 0.08, 1); g.arc("fill", x, y, r, math.pi, 2 * math.pi)
    end
  end
  for _, rp in ipairs(gear.rip or {}) do
    local u = rp.t / rp.life
    if u >= 0 and u < 1 then
      local x, y, w = proj({ rp.x, rp.y, rp.z })
      if x then
        local rr = (rp.r0 + (rp.r1 - rp.r0) * u) * math.abs(vp[6]) / w * rect.h * 0.5
        g.setColor(0.92, 0.97, 1, 0.75 * (1 - u)); g.setLineWidth(2); g.ellipse("line", x, y, rr, rr * 0.4)
      end
    end
  end
  g.pop()
  M.stats.draws2d = M.stats.draws2d + 1
end

return M
