-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TYPE-4 KIND 1: THUNDER'S BOLTS (fx round 5), from start.dol. The command object (maker 0x80139820, 0x60
-- bytes; callbacks free 0x80139898, start 0x80139D10, stop 0x801398E0, update 0x80139AC4, draw 0x80139934)
-- copies the parse (0x8013657C; data D = record body + 0x0C):
--   D+0x00 vec  JITTER per frame          D+0x0C vec  JITTER per new point     D+0x18 vec  the bolt SCALE
--   D+0x24 vec  the STEP per new point    D+0x30 f    HEIGHT (the top)         D+0x34 f    WIDTH
--   D+0x38 f    the BRANCH chance         D+0x3C int  BOLTS                    D+0x40 int  branch DEPTH
--   D+0x44 the colour (r = low byte)      the RGBA8 64 x 64 picture at (D + 0x73) & ~31
-- (the record start 0x801D87B0 case 1 puts the sequence battler's model and its motion-row joint for the
-- record's slot in +0x4C / +0x50; D+0x48 is overwritten.)
--   * START (0x80139D10): n bolts; n > 1: each lives L = T / (n - 1) ticks and bolt i starts at i x (T - L) /
--     n (integer maths); n = 1: one bolt for T. Each bolt (0x12E4 bytes: 200 points of 0x18 + its root) grows
--     from the root (0, HEIGHT, 0) by the generator 0x8013A1D4 (depth 0, WIDTH).
--   * GENERATOR (0x8013A1D4, recursive): new points from the start point, each = previous + STEP + JITTER x
--     t (t = rand + rand - 1, 0x800E0BA0), at most 200 a bolt; the trunk (depth 0) runs until a point falls
--     below y 0 (that point is the bolt's END, +0x12CC); a branch (depth d) stops below 0.25 x its start's y
--     or when rand > 1 / (d + 1). Then, below the depth limit, every new point gets its widths (w top = the
--     width, minus width / points for a branch, w bottom = the rest) and with chance BRANCH x (DEPTH - d) /
--     DEPTH starts a branch from its upper point at half the width. At the depth limit the widths stay 0.
--   * UPDATE (0x80139AC4, per frame): a live bolt (start <= tick < end) moves every point by JITTER per frame
--     x t; past the bolt's middle its colour (all four bytes) fades as (end - tick) / ((end - start) / 2).
--   * DRAW (0x80139934 / 0x80139E80): blend (SRC ALPHA, ONE) - additive, z test, no z write, the picture x
--     the colour; place = the joint (joint 0: the model's position) - END x SCALE, points x SCALE; during the
--     first half the bolt grows DOWN: a point pair shows when its upper point is above HEIGHT x (1 - age /
--     half); each pair is a camera-facing quad (side = cross(eye - middle, lower - upper), widths w top / w
--     bottom, u across 0..1, v down 0..1).
-- Port: the game's quads face its eye in the bolt's own (scaled) space; here they face the eye in the world
-- (RECONSTRUCTED - the port's battle axes differ from the game's anyway, CamAxes3). The TEV preset
-- 0x80314AE8 is taken as picture x colour (RECONSTRUCTED). No love.* outside M.draw.

local M = {}
M.MAX_POINTS = 200
M.stats = { started = 0, drawn = 0, quads = 0, skipped = 0 }

local floor, sqrt = math.floor, math.sqrt

-- the game's rand + rand - 1 (0x800E0BA0) and rand (0x800E0BE4) on a given 0..1 source
local function tri(rnd) return rnd() + rnd() - 1 end

-- one generator call (0x8013A1D4): appends to bolt.pts; start = a point { x, y, z }
function M.grow(b, c, start, depth, width, rnd)
  local pts = b.pts
  local n0 = #pts
  local jit, step = c.jit, c.step
  local thr = depth ~= 0 and 0.25 * start[2] or 0
  local keep = 1 / (depth + 1)
  local prev = start
  while #pts < M.MAX_POINTS do
    local dz = tri(rnd) * jit[3] + step[3]
    local dy = tri(rnd) * jit[2] + step[2]
    local dx = tri(rnd) * jit[1] + step[1]
    local p = { prev[1] + dx, prev[2] + dy, prev[3] + dz, up = prev, w0 = 0, w1 = 0 }
    pts[#pts + 1] = p
    prev = p
    if p[2] < thr or not (keep >= rnd()) then
      if depth == 0 then b.endp = { p[1], p[2], p[3] } end
      break
    end
  end
  local n1 = #pts
  local maxDepth = c.depth or 0
  if depth < maxDepth then
    local chance = (c.branch or 0) * (maxDepth - depth) / maxDepth
    local dec = depth ~= 0 and n1 > n0 and width / (n1 - n0) or 0
    for i = n0 + 1, n1 do
      local p = pts[i]
      p.w0 = width
      width = width - dec
      p.w1 = width
      if chance > rnd() then M.grow(b, c, p.up, depth + 1, width * 0.5, rnd) end
    end
  end
end

-- the command's bolts and their lives (0x80139D10); c = the imported kind-1 command
function M.params(c)
  local f = c.f or {}
  return {
    jitF = { f[1] or 0, f[2] or 0, f[3] or 0 }, jit = { f[4] or 0, f[5] or 0, f[6] or 0 },
    scale = { f[7] or 1, f[8] or 1, f[9] or 1 }, step = { f[10] or 0, f[11] or 0, f[12] or 0 },
    height = f[13] or 0, width = f[14] or 0, branch = f[15] or 0,
    bolts = c.bolts, depth = c.depth or 0, colour = c.colour or { 255, 255, 255, 255 },
    time = math.max(1, c.time or 1),
  }
end

function M.start(c, rnd)
  local P = M.params(c)
  if not P.bolts or P.bolts < 1 then M.stats.skipped = M.stats.skipped + 1; return nil end
  local n, T = P.bolts, P.time
  local life, gap
  if n > 1 then
    life = floor(T / (n - 1))
    gap = floor((T - life) / n)
  else
    life, gap = T, 0
  end
  local e = { P = P, bolts = {}, tick = 0 }
  for i = 0, n - 1 do
    local b = { pts = {}, endp = { 0, 0, 0 }, t0 = i * gap, t1 = i * gap + life,
      col = { P.colour[1], P.colour[2], P.colour[3], P.colour[4] } }
    M.grow(b, P, { 0, P.height, 0 }, 0, P.width, rnd)
    e.bolts[#e.bolts + 1] = b
  end
  M.stats.started = M.stats.started + 1
  return e
end

-- one frame at tick t (0x80139AC4: jitter once per call, fade past the middle); false = done
function M.update(e, t, rnd)
  local P = e.P
  local steps = math.max(0, math.min(4, floor(t) - floor(e.tick)))
  e.tick = t
  if t >= P.time then return false end
  for _, b in ipairs(e.bolts) do
    b.live = t >= b.t0 and t < b.t1
    if b.live then
      for _ = 1, steps do
        for _, p in ipairs(b.pts) do
          local jx = tri(rnd) * P.jitF[1]
          local jy = tri(rnd) * P.jitF[2]
          local jz = tri(rnd) * P.jitF[3]
          p[1], p[2], p[3] = p[1] + jx, p[2] + jy, p[3] + jz
        end
      end
      local half = floor((b.t1 - b.t0) / 2)
      if t > floor((b.t0 + b.t1) / 2) and half > 0 then
        local k = (b.t1 - t) / half
        for i = 1, 4 do b.col[i] = floor(P.colour[i] * k) end
      end
    end
  end
  return true
end

-- the draw's cut: a pair shows when its upper point is above this (0x80139E80)
function M.cutoff(e, b)
  local age = floor(e.tick) - b.t0
  local half = floor((b.t1 - b.t0) / 2)
  if age < half and half > 0 then return e.P.height * (1 - age / half) end
  return 0
end

-- the quads of one bolt in the world: origin = the joint (x, y, z); eye = the camera; returns a flat list of
-- { x, y, z, u, v } x 4 per quad
function M.quads(e, b, ox, oy, oz, eye)
  local P = e.P
  local sx, sy, sz = P.scale[1], P.scale[2], P.scale[3]
  local bx, by, bz = ox - b.endp[1] * sx, oy - b.endp[2] * sy, oz - b.endp[3] * sz
  local cut = M.cutoff(e, b)
  local out = {}
  for _, p in ipairs(b.pts) do
    local u = p.up
    if u and u[2] > cut and (p.w0 > 0 or p.w1 > 0) then
      local lx, ly, lz = bx + p[1] * sx, by + p[2] * sy, bz + p[3] * sz
      local ux, uy, uz = bx + u[1] * sx, by + u[2] * sy, bz + u[3] * sz
      local dx, dy, dz = lx - ux, ly - uy, lz - uz
      local dl = sqrt(dx * dx + dy * dy + dz * dz)
      if dl > 1e-6 then dx, dy, dz = dx / dl, dy / dl, dz / dl end
      local vx, vy, vz = eye[1] - (lx + ux) * 0.5, eye[2] - (ly + uy) * 0.5, eye[3] - (lz + uz) * 0.5
      local vl = sqrt(vx * vx + vy * vy + vz * vz)
      if vl > 1e-6 then vx, vy, vz = vx / vl, vy / vl, vz / vl end
      local cx, cy, cz = vy * dz - vz * dy, vz * dx - vx * dz, vx * dy - vy * dx
      local cl = sqrt(cx * cx + cy * cy + cz * cz)
      if cl > 0.001 then cx, cy, cz = cx / cl, cy / cl, cz / cl end
      -- widths in the bolt's own units, scaled with it (the game's quads are in the scaled space)
      local h0, h1 = 0.5 * p.w0, 0.5 * p.w1
      local k0x, k0y, k0z = cx * h0 * sx, cy * h0 * sy, cz * h0 * sz
      local k1x, k1y, k1z = cx * h1 * sx, cy * h1 * sy, cz * h1 * sz
      out[#out + 1] = {
        { ux + k0x, uy + k0y, uz + k0z, 0, 0 }, { ux - k0x, uy - k0y, uz - k0z, 1, 0 },
        { lx - k1x, ly - k1y, lz - k1z, 1, 1 }, { lx + k1x, ly + k1y, lz + k1z, 0, 1 } }
    end
  end
  return out
end

-- the camera's eye from a view-projection matrix (row-major 4x4 as ModelMesh builds it): the point where
-- clip x, y and w are all 0
function M.eyeOf(m)
  local a = { { m[1], m[2], m[3], -m[4] }, { m[5], m[6], m[7], -m[8] }, { m[13], m[14], m[15], -m[16] } }
  local function det3(r1, r2, r3)
    return r1[1] * (r2[2] * r3[3] - r2[3] * r3[2]) - r1[2] * (r2[1] * r3[3] - r2[3] * r3[1]) + r1[3] * (r2[1] * r3[2] - r2[2] * r3[1])
  end
  local d = det3(a[1], a[2], a[3])
  if math.abs(d) < 1e-12 then return nil end
  local function col(k)
    local r = {}
    for i = 1, 3 do r[i] = { a[i][1], a[i][2], a[i][3] }; r[i][k] = a[i][4] end
    return det3(r[1], r[2], r[3]) / d
  end
  return { col(1), col(2), col(3) }
end

-- draw every live bolt of a command over the battle view (screen space, additive)
local meshCache
function M.draw(e, img, ox, oy, oz, vp, view)
  local t0 = love.timer and love.timer.getTime and love.timer.getTime()
  local eye = M.eyeOf(vp)
  if not eye then return end
  local vx, vy, vw, vh = view.x, view.y, view.w, view.h
  local function toScreen(x, y, z)
    local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
    local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
    local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if cw <= 1e-3 then return nil end
    return vx + (cx / cw * 0.5 + 0.5) * vw, vy + (0.5 - cy / cw * 0.5) * vh
  end
  local verts = {}
  for _, b in ipairs(e.bolts) do
    if b.live then
      local col = b.col
      local r, g, bl, a = col[1] / 255, col[2] / 255, col[3] / 255, col[4] / 255
      for _, q in ipairs(M.quads(e, b, ox, oy, oz, eye)) do
        local s = {}
        for i = 1, 4 do
          local x, y = toScreen(q[i][1], q[i][2], q[i][3])
          if not x then s = nil; break end
          s[i] = { x, y, q[i][4], q[i][5], r, g, bl, a }
        end
        if s then
          verts[#verts + 1] = s[1]; verts[#verts + 1] = s[2]; verts[#verts + 1] = s[3]
          verts[#verts + 1] = s[1]; verts[#verts + 1] = s[3]; verts[#verts + 1] = s[4]
          M.stats.quads = M.stats.quads + 1
        end
      end
    end
  end
  if #verts == 0 then return end
  local g = love.graphics
  local mesh = meshCache
  if not mesh or mesh:getVertexCount() < #verts then
    mesh = g.newMesh(math.max(#verts, 1200), "triangles", "stream")
    meshCache = mesh
  end
  mesh:setVertices(verts)
  mesh:setDrawRange(1, #verts)
  if img then mesh:setTexture(img) else mesh:setTexture() end
  g.push("all")
  g.setShader()
  g.setBlendMode("add", "alphamultiply")
  g.setScissor(vx, vy, vw, vh)
  g.setColor(1, 1, 1, 1)
  g.draw(mesh)
  g.pop()
  M.stats.drawn = M.stats.drawn + 1
  if t0 then
    local ms = (love.timer.getTime() - t0) * 1000
    if ms > (M.stats.maxMs or 0) then M.stats.maxMs = ms end
  end
end

return M
