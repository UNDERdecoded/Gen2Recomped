-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 5: THE SAND-CRAWLER drawn (chapter E13 / LQ17, COLOSSEUM_PLUS.md 31.14). ORIGINAL geometry
-- built in code (the disc has no such machine): a rust-and-ochre armoured hull on two long track units whose cleats run
-- with the drive, a sloped bow with a dozer blade, the bridge house forward with lit slit windows and a searchlight, two
-- stacks aft that smoke, deck rails, the Cipher remnant's violet stripe; the stern RAMP lowers when it parks; dust off the
-- tracks while it moves. Also the SIGNAL POSTS' beams (a lit lamp throws its beam where the lens faces) and, for the
-- crawler's own decks (spire.deck), THE DESERT GOING BY: dune ground far below the rails drifting aft.
-- Called from plus/spire/SpireLook.draw3d (this line's own pass) with its vertex lists.
-- Original code, no disc data.

local Rules = require("src.colosseum.plus.spire.CrawlerRules")

local M = {}
M.stats = { hull = 0, posts = 0, desert = 0 }
local sin, cos, floor, min, max, pi, sqrt = math.sin, math.cos, math.floor, math.min, math.max, math.pi, math.sqrt
local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end

-- colours
local RUST = { 0.52, 0.34, 0.24, 1 }
local OCHRE = { 0.66, 0.5, 0.32, 1 }
local DARK = { 0.18, 0.16, 0.15, 1 }
local STEEL = { 0.4, 0.4, 0.42, 1 }
local VIOLET = { 0.42, 0.22, 0.58, 1 }

-- a box in the crawler's local frame (x across, y up, z along the drive), placed by W
local function LB(v, box, W, x0, y0, z0, x1, y1, z1, c)
  local n0 = #v
  box(v, { x0, y0, z0, x1, y1, z1 }, c)
  local done = {} -- (quad pushes two corners twice: the same table - move each once)
  for q = n0 + 1, #v do
    local p = v[q]
    if not done[p] then done[p] = true; p[1], p[2], p[3] = W(p[1], p[2], p[3]) end
  end
end
local function LQ(v, quad, W, a, b, c2, d, col)
  local function P(q) local x, y, z = W(q[1], q[2], q[3]); return { x, y, z, 0, 0, col[1], col[2], col[3], col[4] or 1 } end
  quad(v, P(a), P(b), P(c2), P(d))
end

-- the hull at pose (x, z, dx, dz); t = time, s = arc length (the cleats), ramp = 0..1 lowered
function M.hull(v, w, cl, quad, box, tube, c, x, z, dx, dz, t, s, ramp, moving, y0)
  y0 = y0 or 0
  local L, Wd = c.len or 220, c.wid or 100
  -- local -> world: lz along (dx, dz), lx across (dz, -dx)
  local function W(lx, ly, lz) return x + dz * lx + dx * lz, y0 + ly, z - dx * lx + dz * lz end
  local hl, hw = L / 2, Wd / 2
  -- the track units (dark, with cleats running aft as it drives)
  for _, sd in ipairs({ -1, 1 }) do
    local xa, xb = sd > 0 and hw - 26 or -hw, sd > 0 and hw or -hw + 26
    LB(v, box, W, xa, 0, -hl + 6, xb, 26, hl - 6, DARK)
    -- the drive wheels' hubs on the outer face
    for k = 0, 5 do
      local zz = -hl + 22 + k * (L - 44) / 5
      local xo = sd > 0 and xb or xa
      LB(v, box, W, xo - (sd > 0 and 0 or 2), 6, zz - 7, xo + (sd > 0 and 2 or 0), 20, zz + 7, STEEL)
    end
    -- cleats over the top run (they move aft while it drives)
    local sp = 14
    local off = (s or 0) % sp
    for k = 0, floor((L - 12) / sp) do
      local zz = -hl + 6 + ((k * sp - off) % (L - 12))
      LB(v, box, W, xa + 1, 26, zz, xb - 1, 28.4, zz + 5, { 0.3, 0.28, 0.26, 1 })
    end
  end
  -- the hull body: a long armoured box on the tracks, its bow sloped down to a dozer blade
  LB(v, box, W, -hw + 20, 22, -hl + 14, hw - 20, 70, hl - 46, RUST)
  -- panel bands + the violet stripe down both flanks
  for _, sd in ipairs({ -1, 1 }) do
    local xs = sd * (hw - 20)
    LB(v, box, W, xs - 0.8, 44, -hl + 16, xs + 0.8, 50, hl - 48, VIOLET)
    for k = 0, 6 do
      local zz = -hl + 20 + k * (L - 70) / 6
      LB(v, box, W, xs - 0.9, 24, zz, xs + 0.9, 68, zz + 2, { 0.36, 0.24, 0.17, 1 })
    end
  end
  -- the sloped bow (front plate) and the dozer blade
  LQ(v, quad, W, { -hw + 20, 70, hl - 46 }, { hw - 20, 70, hl - 46 }, { hw - 20, 30, hl - 4 }, { -hw + 20, 30, hl - 4 }, OCHRE)
  LQ(v, quad, W, { -hw + 20, 22, hl - 46 }, { -hw + 20, 70, hl - 46 }, { -hw + 20, 30, hl - 4 }, { -hw + 20, 22, hl - 4 }, RUST)
  LQ(v, quad, W, { hw - 20, 22, hl - 46 }, { hw - 20, 70, hl - 46 }, { hw - 20, 30, hl - 4 }, { hw - 20, 22, hl - 4 }, RUST)
  LB(v, box, W, -hw - 4, 2, hl - 4, hw + 4, 22, hl + 4, STEEL)
  for k = -3, 3 do LB(v, box, W, k * 14 - 1, 2, hl + 4, k * 14 + 1, 20, hl + 6, DARK) end
  -- the bridge house forward: slit windows lit, a searchlight on its roof
  LB(v, box, W, -hw + 30, 70, hl - 110, hw - 30, 108, hl - 56, OCHRE)
  LB(v, box, W, -hw + 26, 108, hl - 114, hw - 26, 112, hl - 52, RUST)
  for k = -3, 3 do
    local xx = k * 9
    LB(w, box, W, xx - 3, 92, hl - 55.6, xx + 3, 98, hl - 55, { 1, 0.78, 0.42, 0.7 })
  end
  for _, sd in ipairs({ -1, 1 }) do LB(w, box, W, sd * (hw - 30) - (sd > 0 and 0 or 0.6), 92, hl - 100, sd * (hw - 30) + (sd > 0 and 0.6 or 0), 98, hl - 66, { 1, 0.78, 0.42, 0.6 }) end
  LB(v, box, W, -6, 112, hl - 70, 6, 122, hl - 60, STEEL)
  LB(w, box, W, -4, 114, hl - 59.6, 4, 120, hl - 59, { 1, 1, 0.85, 0.9 })
  -- the searchlight's pool on the sand ahead
  do
    local cx, cy, cz = W(0, 1.2, hl + 80)
    local r = 46
    quad(w, { cx - r, cy, cz - r, 0, 0, 1, 0.95, 0.75, 0.22 }, { cx + r, cy, cz - r, 1, 0, 1, 0.95, 0.75, 0.22 },
      { cx + r, cy, cz + r, 1, 1, 1, 0.95, 0.75, 0.22 }, { cx - r, cy, cz + r, 0, 1, 1, 0.95, 0.75, 0.22 })
  end
  -- the deck rails along both sides of the roof, the hatch, crates lashed down
  for _, sd in ipairs({ -1, 1 }) do
    LB(v, box, W, sd * (hw - 22) - 1, 70, -hl + 16, sd * (hw - 22) + 1, 80, hl - 112, STEEL)
    for k = 0, 8 do
      local zz = -hl + 16 + k * (L - 128) / 8
      LB(v, box, W, sd * (hw - 22) - 1, 70, zz, sd * (hw - 22) + 1, 80, zz + 2, STEEL)
    end
  end
  LB(v, box, W, -14, 70, -10, 14, 74, 18, STEEL)
  LB(v, box, W, -30, 70, -hl + 40, -12, 84, -hl + 60, { 0.48, 0.4, 0.3, 1 })
  LB(v, box, W, 10, 70, -hl + 34, 30, 80, -hl + 52, { 0.45, 0.38, 0.28, 1 })
  -- the stacks aft, smoking
  for _, sd in ipairs({ -1, 1 }) do
    local sx, sz = sd * 22, -hl + 84
    local bx, by, bz = W(sx, 70, sz)
    local tx, ty, tz = W(sx, 128, sz)
    tube(v, { { bx, by, bz }, { tx, ty, tz } }, 7, { 0.28, 0.26, 0.25, 1 }, 8)
    LB(v, box, W, sx - 8, 128, sz - 8, sx + 8, 132, sz + 8, VIOLET)
    for k = 1, 7 do
      local age = ((t * 0.5 + k / 7 + (sd > 0 and 0.37 or 0)) % 1)
      local px, py, pz = W(sx + sin(k * 3.1 + sd) * 6 * age, 134 + age * 90, sz - age * (moving and 70 or 14))
      local r = 10 + age * 30
      local al = 0.5 * (1 - age)
      local g = 0.32 + 0.1 * hash(k, sd, 3)
      quad(cl, { px - r, py, pz - r, 0, 0, g, g * 0.95, g * 0.9, al }, { px + r, py, pz - r, 1, 0, g, g * 0.95, g * 0.9, al },
        { px + r, py, pz + r, 1, 1, g, g * 0.95, g * 0.9, al }, { px - r, py, pz + r, 0, 1, g, g * 0.95, g * 0.9, al })
    end
  end
  -- the stern: its ramp, hinged at the deck's rear lip; lowered (0..1) onto the sand
  do
    local ang = (1 - (ramp or 0)) * (pi / 2) -- 0 = down on the sand, pi/2 = up
    local len = Rules.RAMP + 6
    local hy, hz = 24, -hl + 14
    local ey, ez = hy - len * cos(ang) * (24 / len) - 0, hz - len * cos(ang)
    ey = hy + (len * sin(ang)) - (1 - sin(ang)) * hy * 0.98
    LQ(v, quad, W, { -22, hy, hz }, { 22, hy, hz }, { 22, ey, ez }, { -22, ey, ez }, STEEL)
    for k = 1, 6 do
      local f0 = k / 7
      local yy, zz = hy + (ey - hy) * f0, hz + (ez - hz) * f0
      LB(v, box, W, -22, yy, zz - 1, 22, yy + 1.4, zz + 1, DARK)
    end
    -- the stern door behind it (dark when the ramp is down, a lamp over it)
    LB(v, box, W, -24, 22, -hl + 12.5, 24, 66, -hl + 13.5, (ramp or 0) > 0.5 and { 0.05, 0.04, 0.05, 1 } or RUST)
    LB(w, box, W, -4, 68, -hl + 12, 4, 72, -hl + 13, (ramp or 0) > 0.5 and { 0.4, 1, 0.5, 0.8 } or { 1, 0.3, 0.2, 0.8 })
  end
  -- dust off the tracks while it drives
  if moving then
    for _, sd in ipairs({ -1, 1 }) do
      for k = 1, 8 do
        local age = ((t * 0.8 + k / 8 + (sd > 0 and 0.5 or 0)) % 1)
        local px, py, pz = W(sd * (hw - 12) + sd * age * 30, 4 + age * 26, -hl - age * 80)
        local r = 12 + age * 34
        local al = 0.34 * (1 - age)
        quad(cl, { px - r, py, pz - r, 0, 0, 0.86, 0.74, 0.56, al }, { px + r, py, pz - r, 1, 0, 0.86, 0.74, 0.56, al },
          { px + r, py, pz + r, 1, 1, 0.86, 0.74, 0.56, al }, { px - r, py, pz + r, 0, 1, 0.86, 0.74, 0.56, al })
      end
    end
  end
  M.stats.hull = M.stats.hull + 1
end

-- rayquaza6: with the crawler's MODEL in the room (library_r6 pieces, placed by CrawlerField) only the moving parts are drawn
-- here: the tread links running over both track units, the stern RAMP on its hinges (deck plate, ribs, side rails, hinge
-- knuckles, the two chains from the fairleads), the stacks' smoke, the searchlights' pools ahead, dust off the tracks.
-- Frame: lx across (+ = the model's +X), lz along the drive (bow +) = -(the model's Y), y up.
function M.overlay(v, w, cl, quad, box, tube, c, x, z, dx, dz, t, s, ramp, moving, y0)
  y0 = y0 or 0
  local function W(lx, ly, lz) return x + dz * lx + dx * lz, y0 + ly, z - dx * lx + dz * lz end
  local function LBx(list, x0, y0b, z0, x1, y1, z1, col) LB(list, box, W, x0, y0b, z0, x1, y1, z1, col) end
  -- the tread links over the top runs (moving aft while it drives) and along the bottom runs' outer edge
  local sp, L = 8, 182
  local off = (s or 0) % sp
  for _, cx in ipairs({ -38, 38 }) do
    for k = 0, math.floor(L / sp) do
      local lz = -L / 2 + ((k * sp - off) % L)
      LBx(v, cx - 12.4, 29.2, lz - 1.6, cx + 12.4, 30.4, lz + 1.6, (k % 2 == 0) and { 0.22, 0.2, 0.19, 1 } or { 0.34, 0.31, 0.28, 1 })
      local lz2 = L / 2 - ((k * sp - off) % L)
      LBx(v, cx - 12.4, 2.0, lz2 - 1.4, cx + 12.4, 2.6, lz2 + 1.4, { 0.3, 0.27, 0.24, 1 })
    end
  end
  -- THE RAMP: hinged at the ramp bay's foot (lz -103, y 22), 40 long, 44 wide; up = closing the bay, down = on the sand
  do
    local k = ramp or 0
    local hz, hy, len = -103.5, 22, 40
    local th = (1 - k) * math.rad(90) - k * math.asin(hy / len)       -- straight up (closing the bay) .. down onto the sand
    local ez, ey = hz - math.cos(th) * len, hy + math.sin(th) * len
    local function at(lx, f) return lx, hy + (ey - hy) * f, hz + (ez - hz) * f end
    local plate = { 0.42, 0.4, 0.38, 1 }
    local function QP(list, a1, b1, c1, d1, col)
      local function V(p) local wx, wy, wz = W(p[1], p[2], p[3]); return { wx, wy, wz, 0, 0, col[1], col[2], col[3], 1 } end
      quad(list, V(a1), V(b1), V(c1), V(d1))
      quad(list, V(d1), V(c1), V(b1), V(a1))
    end
    local ax, ay, az = at(-22, 0); local bx, by, bz = at(22, 0); local cxp, cy, cz = at(22, 1); local dxp, dy, dz2 = at(-22, 1)
    QP(v, { ax, ay, az }, { bx, by, bz }, { cxp, cy, cz }, { dxp, dy, dz2 }, plate)
    -- traction ribs across the plate, side rails along its edges, the lip at its foot
    for r = 1, 9 do
      local f0 = r / 10
      local lx0, ry, rz = at(-21, f0)
      local rx1 = 21
      local nyz = 0.9
      QP(v, { lx0, ry + nyz, rz - 0.8 }, { rx1, ry + nyz, rz - 0.8 }, { rx1, ry + nyz, rz + 0.8 }, { lx0, ry + nyz, rz + 0.8 }, { 0.26, 0.25, 0.24, 1 })
    end
    for _, sx in ipairs({ -22, 22 }) do
      local _, y1, z1 = at(sx, 0); local _, y2, z2 = at(sx, 1)
      QP(v, { sx, y1, z1 }, { sx, y2, z2 }, { sx, y2 + 3, z2 }, { sx, y1 + 3, z1 }, { 0.3, 0.27, 0.24, 1 })
      -- the hinge knuckles at the foot of the bay
      for hk = 0, 2 do LBx(v, sx * (0.2 + hk * 0.3) - 2.4, hy - 2.4, hz - 2.4, sx * (0.2 + hk * 0.3) + 2.4, hy + 2.4, hz + 2.4, { 0.32, 0.33, 0.35, 1 }) end
    end
    -- the chains: from the stern's fairleads (lx +-30, y 66) down to the ramp's tip corners, sagging, link by link
    for _, sx in ipairs({ -1, 1 }) do
      local p0 = { sx * 30, 66, -104.5 }
      local _, ty, tz = at(sx * 21, 1)
      local p1 = { sx * 21, ty + 2, tz }
      local n = 14
      for i = 0, n - 1 do
        local f0, f1 = i / n, (i + 1) / n
        local sag = 6 * k
        local function C(f) return p0[1] + (p1[1] - p0[1]) * f, p0[2] + (p1[2] - p0[2]) * f - sag * 4 * f * (1 - f), p0[3] + (p1[3] - p0[3]) * f end
        local a1, a2, a3 = C(f0); local b1, b2, b3 = C(f1)
        local ma, mb, mc = W(a1, a2, a3); local na, nb, nc = W(b1, b2, b3)
        tube(v, { { ma, mb, mc }, { na, nb, nc } }, (i % 2 == 0) and 0.55 or 0.4, { 0.2, 0.2, 0.21, 1 }, 4)
      end
    end
  end
  -- the stacks' smoke (model stacks at +-22, 80 aft, their caps at y 119)
  for _, sd in ipairs({ -1, 1 }) do
    local sx, sz = sd * 22, -80
    for k = 1, 8 do
      local age = ((t * 0.45 + k / 8 + (sd > 0 and 0.37 or 0)) % 1)
      local px, py, pz = W(sx + math.sin(k * 3.1 + sd) * 6 * age, 121 + age * 100, sz - age * (moving and 80 or 18))
      local r = 9 + age * 34
      local al = 0.5 * (1 - age)
      local g = 0.3 + 0.1 * hash(k, sd, 3)
      quad(cl, { px - r, py, pz - r, 0, 0, g, g * 0.95, g * 0.9, al }, { px + r, py, pz - r, 1, 0, g, g * 0.95, g * 0.9, al },
        { px + r, py, pz + r, 1, 1, g, g * 0.95, g * 0.9, al }, { px - r, py, pz + r, 0, 1, g, g * 0.95, g * 0.9, al })
    end
  end
  -- the searchlights (on the bridge's roof, ahead) and their pools on the sand
  for _, sd in ipairs({ -1, 1 }) do
    local cx2, cy2, cz2 = W(sd * 30, 1.2, 150)
    local r = 34
    quad(w, { cx2 - r, cy2, cz2 - r, 0, 0, 1, 0.95, 0.75, 0.2 }, { cx2 + r, cy2, cz2 - r, 1, 0, 1, 0.95, 0.75, 0.2 },
      { cx2 + r, cy2, cz2 + r, 1, 1, 1, 0.95, 0.75, 0.2 }, { cx2 - r, cy2, cz2 + r, 0, 1, 1, 0.95, 0.75, 0.2 })
  end
  -- dust off both tracks while it drives
  if moving then
    for _, sd in ipairs({ -1, 1 }) do
      for k = 1, 10 do
        local age = ((t * 0.8 + k / 10 + (sd > 0 and 0.5 or 0)) % 1)
        local px, py, pz = W(sd * 40 + sd * age * 34, 4 + age * 30, -110 - age * 90)
        local r = 12 + age * 38
        local al = 0.36 * (1 - age)
        quad(cl, { px - r, py, pz - r, 0, 0, 0.86, 0.74, 0.56, al }, { px + r, py, pz - r, 1, 0, 0.86, 0.74, 0.56, al },
          { px + r, py, pz + r, 1, 1, 0.86, 0.74, 0.56, al }, { px - r, py, pz + r, 0, 1, 0.86, 0.74, 0.56, al })
      end
    end
  end
  M.stats.hull = M.stats.hull + 1
end

-- the signal posts' beams: a lit post throws its beam where the lens faces
function M.posts(w, quad, box, c, store, CF, t)
  local n = 0
  for _, p in ipairs(c.posts or {}) do
    local lens = CF.lensOf(store, p)
    local f = Rules.FACES[lens + 1]
    local lit = CF.litOf(store, p)
    local y = 34
    -- the lens's housing glints the way it faces (always), the beam only when lit
    box(w, { p.x + f[1] * 4 - 2, y - 2, p.z + f[2] * 4 - 2, p.x + f[1] * 4 + 2, y + 2, p.z + f[2] * 4 + 2 }, lit and { 1, 0.85, 0.4, 0.9 } or { 0.5, 0.5, 0.55, 0.5 })
    if lit then
      local L = 150
      local px, pz = -f[2], f[1]
      for k = 0, 2 do
        local wd = 3 + k * 5
        local al = (0.3 - k * 0.08) * (0.85 + 0.15 * sin(t * 6))
        local ax, az = p.x + f[1] * 6, p.z + f[2] * 6
        local bx, bz = p.x + f[1] * L, p.z + f[2] * L
        quad(w, { ax - px * wd * 0.3, y, az - pz * wd * 0.3, 0, 0, 1, 0.9, 0.55, al }, { ax + px * wd * 0.3, y, az + pz * wd * 0.3, 1, 0, 1, 0.9, 0.55, al },
          { bx + px * wd, y - 6, bz + pz * wd, 1, 1, 1, 0.9, 0.55, al * 0.2 }, { bx - px * wd, y - 6, bz - pz * wd, 0, 1, 1, 0.9, 0.55, al * 0.2 })
      end
      n = n + 1
    end
  end
  M.stats.posts = n
end

-- the desert going by under a deck's rails: dune shading drifting aft (deck = { y, speed, dir = { dx, dz }, x0, z0, x1, z1,
-- hole = { x0, z0, x1, z1 } } - the deck itself, nothing drawn under it)
function M.desert(a, quad, d, t)
  local y = d.y or -110
  local spd = d.speed or 70
  local dir = d.dir or { 0, -1 }
  local X0, Z0, X1, Z1 = d.x0 or -1400, d.z0 or -1400, d.x1 or 1400, d.z1 or 1400
  local N = d.n or 36
  local ox, oz = dir[1] * spd * t, dir[2] * spd * t
  local function dune(x, z)
    local u, w = x - ox, z - oz
    local h = 0.5 + 0.22 * sin(u * 0.011 + w * 0.004) + 0.16 * sin(w * 0.017 - u * 0.006 + 1.3) + 0.08 * sin((u + w) * 0.03)
    return h
  end
  local function V(x, z)
    local h = dune(x, z)
    local dist = sqrt(x * x + z * z)
    local k = min(1, max(0, (dist - 500) / 900))
    local r, g, b = 0.5 + 0.44 * h, 0.38 + 0.36 * h, 0.24 + 0.24 * h -- (rayquaza5: more contrast - the dunes read as moving)
    local sr, sg, sb = 0.9, 0.82, 0.7
    return { x, y + h * 26, z, 0, 0, r + (sr - r) * k, g + (sg - g) * k, b + (sb - b) * k, 1 }
  end
  local hole = d.hole
  -- rocks and scrub drifting by (they wrap round the field: the crawler never stops)
  local span = (Z1 - Z0)
  for k = 1, (d.rocks or 70) do
    local rx = X0 + hash(k, 3, 17) * (X1 - X0)
    local rz = Z0 + ((hash(k, 5, 19) * span + dir[2] * spd * t) % span)
    rx = X0 + ((rx - X0 + dir[1] * spd * t) % (X1 - X0))
    if not (hole and rx > hole[1] - 30 and rx < hole[3] + 30 and rz > hole[2] - 30 and rz < hole[4] + 30) then
      local r = 6 + hash(k, 7, 23) * 16
      local yy = y + dune(rx, rz) * 26
      local dark = 0.5 + 0.2 * hash(k, 9, 29)
      local sc = k % 3 == 0 and { 0.42 * dark, 0.4 * dark, 0.22 * dark } or { 0.62 * dark, 0.45 * dark, 0.33 * dark }
      quad(a, { rx - r, yy + 1, rz - r * 0.7, 0, 0, sc[1], sc[2], sc[3], 1 }, { rx + r, yy + 1, rz - r * 0.6, 1, 0, sc[1], sc[2], sc[3], 1 },
        { rx + r * 0.8, yy + 1, rz + r * 0.7, 1, 1, sc[1], sc[2], sc[3], 1 }, { rx - r * 0.9, yy + 1, rz + r * 0.5, 0, 1, sc[1], sc[2], sc[3], 1 })
    end
  end
  for i = 0, N - 1 do
    for j = 0, N - 1 do
      local ax, bx = X0 + (X1 - X0) * i / N, X0 + (X1 - X0) * (i + 1) / N
      local az, bz = Z0 + (Z1 - Z0) * j / N, Z0 + (Z1 - Z0) * (j + 1) / N
      if not (hole and ax >= hole[1] and bx <= hole[3] and az >= hole[2] and bz <= hole[4]) then
        quad(a, V(ax, az), V(bx, az), V(bx, bz), V(ax, bz))
      end
    end
  end
  M.stats.desert = M.stats.desert + 1
end

-- THE SHATTERED TANK (the vault: what broke out of it went west - E14): a jagged ring of glass teeth round the tank's
-- base, its upper half gone, shards fanned out over the floor away from the break (deck.shards = { { x, z, r, h, dir } })
function M.shards(a, quad, d)
  for si, sh in ipairs(d.shards or {}) do
    local r, h = sh.r or 26, sh.h or 80
    local n = 18
    local col = { 0.7, 0.82, 0.92 }
    for k = 0, n - 1 do
      local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
      local t0 = h * (0.12 + 0.5 * hash(k, si, 41) ^ 2)
      local t1 = h * (0.12 + 0.5 * hash(k + 1, si, 41) ^ 2)
      local tm = (t0 + t1) / 2 + h * 0.25 * hash(k, si, 43)
      local x0, z0 = sh.x + cos(a0) * r, sh.z + sin(a0) * r
      local x1, z1 = sh.x + cos(a1) * r, sh.z + sin(a1) * r
      local xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
      local al = 0.32
      quad(a, { x0, 3, z0, 0, 0, col[1], col[2], col[3], al }, { x1, 3, z1, 1, 0, col[1], col[2], col[3], al },
        { x1, 3 + t1, z1, 1, 1, col[1], col[2], col[3], al * 0.7 }, { xm, 3 + tm, zm, 0, 1, col[1], col[2], col[3], al * 0.6 })
      quad(a, { x0, 3, z0, 0, 0, col[1], col[2], col[3], al }, { xm, 3 + tm, zm, 0, 1, col[1], col[2], col[3], al * 0.6 },
        { x0, 3 + t0, z0, 1, 1, col[1], col[2], col[3], al * 0.7 }, { x0, 3 + t0, z0, 1, 1, col[1], col[2], col[3], al * 0.7 })
    end
    -- the shards on the floor, fanned toward the break
    local dir = sh.dir or 0
    for k = 1, 40 do
      local ang = math.rad(dir) + (hash(k, si, 7) - 0.5) * 1.6
      local dist = r + 6 + hash(k, si, 9) * 90
      local px, pz = sh.x + sin(ang) * dist, sh.z + cos(ang) * dist
      local s1 = 2 + hash(k, si, 11) * 5
      local rot = hash(k, si, 13) * 6.28
      local cx, sx = cos(rot) * s1, sin(rot) * s1
      quad(a, { px - cx, 1.2, pz - sx, 0, 0, 0.85, 0.92, 1, 0.5 }, { px + sx * 0.5, 1.2, pz - cx * 0.5, 1, 0, 0.85, 0.92, 1, 0.5 },
        { px + cx, 1.2, pz + sx, 1, 1, 0.85, 0.92, 1, 0.5 }, { px - sx * 0.4, 1.2, pz + cx * 0.4, 0, 1, 0.85, 0.92, 1, 0.5 })
    end
  end
end

-- THE CARGO WELL (the top deck's open hold): a dark pit under the catwalk - the hatch coaming round it, the drop into the
-- hold's dark, the cargo net slung across (deck.well = { x0, z0, x1, z1, y })
function M.well(a, quad, box, w, t)
  local x0, z0, x1, z1, y = w[1], w[2], w[3], w[4], w.y or 0.6
  -- the dark: a gradient from the rims to black in the middle
  local N = 8
  for i = 0, N - 1 do
    for j = 0, N - 1 do
      local function V(u, v)
        local x, z = x0 + (x1 - x0) * u, z0 + (z1 - z0) * v
        local e = math.min(u, 1 - u, v, 1 - v) * 2
        local k = 0.16 * (1 - math.min(1, e * 2.2))
        return { x, y, z, 0, 0, 0.04 + k, 0.035 + k * 0.8, 0.03 + k * 0.6, 1 }
      end
      quad(a, V(i / N, j / N), V((i + 1) / N, j / N), V((i + 1) / N, (j + 1) / N), V(i / N, (j + 1) / N))
    end
  end
  -- the coaming (a raised steel lip round the opening) and the net's ropes
  local lip = { 0.3, 0.28, 0.27, 1 }
  box(a, { x0 - 3, y, z0 - 3, x1 + 3, 10, z0 }, lip); box(a, { x0 - 3, y, z1, x1 + 3, 10, z1 + 3 }, lip)
  box(a, { x0 - 3, y, z0, x0, 10, z1 }, lip); box(a, { x1, y, z0, x1 + 3, 10, z1 }, lip)
  local sag = 1.6 + 0.4 * sin(t * 2.1)
  for k = 1, 9 do
    local u = k / 10
    local x = x0 + (x1 - x0) * u
    quad(a, { x - 0.5, 6.5 - sag, z0, 0, 0, 0.55, 0.48, 0.36, 1 }, { x + 0.5, 6.5 - sag, z0, 1, 0, 0.55, 0.48, 0.36, 1 },
      { x + 0.5, 6.5 - sag, z1, 1, 1, 0.55, 0.48, 0.36, 1 }, { x - 0.5, 6.5 - sag, z1, 0, 1, 0.55, 0.48, 0.36, 1 })
    local z = z0 + (z1 - z0) * u
    quad(a, { x0, 6.5 - sag, z - 0.5, 0, 0, 0.55, 0.48, 0.36, 1 }, { x1, 6.5 - sag, z - 0.5, 1, 0, 0.55, 0.48, 0.36, 1 },
      { x1, 6.5 - sag, z + 0.5, 1, 1, 0.55, 0.48, 0.36, 1 }, { x0, 6.5 - sag, z + 0.5, 0, 1, 0.55, 0.48, 0.36, 1 })
  end
end

-- rayquaza6: WEAR on the crawler's floors (deck.wear = { { x, z, rx, rz, kind, y?, rot? } }): soft-edged ovals drawn just over
-- the floor - SAND drifted in (tan, ragged), OIL (near black, glossy rim), WORN steel (paler, the walked lanes), RUST bloom
M.WEAR = { sand = { 0.82, 0.7, 0.5, 0.7 }, oil = { 0.06, 0.05, 0.05, 0.72 }, worn = { 0.62, 0.6, 0.58, 0.32 }, rust = { 0.55, 0.28, 0.16, 0.45 } }
function M.wear(a, quad, d)
  for i, wv in ipairs(d.wear or {}) do
    local col = M.WEAR[wv.kind or wv[5] or "sand"] or M.WEAR.sand
    local x, z, rx, rz = wv[1], wv[2], wv[3], wv[4]
    local y = (wv.y or 0) + 0.35 + i * 0.002
    local rot = math.rad(wv.rot or 0)
    local cr, sr = cos(rot), sin(rot)
    local n = 14
    local function P(k, f)
      local ang = k / n * 2 * pi
      local rag = (wv.kind == "sand" or (wv[5] == "sand")) and (0.8 + 0.35 * hash(i, k, 7)) or (0.9 + 0.15 * hash(i, k, 9))
      local lx, lz = math.cos(ang) * rx * f * rag, math.sin(ang) * rz * f * rag
      return x + lx * cr - lz * sr, z + lx * sr + lz * cr
    end
    for k = 0, n - 1 do
      local ax, az = P(k, 0.55); local bx, bz = P(k + 1, 0.55)
      local cx, cz = P(k + 1, 1.0); local dx, dz = P(k, 1.0)
      -- the core (two triangles per wedge to the centre) and the soft rim to alpha 0
      quad(a, { x, y, z, 0, 0, col[1], col[2], col[3], col[4] }, { ax, y, az, 0, 0, col[1], col[2], col[3], col[4] },
        { bx, y, bz, 0, 0, col[1], col[2], col[3], col[4] }, { x, y, z, 0, 0, col[1], col[2], col[3], col[4] })
      quad(a, { ax, y, az, 0, 0, col[1], col[2], col[3], col[4] }, { bx, y, bz, 0, 0, col[1], col[2], col[3], col[4] },
        { cx, y, cz, 0, 0, col[1], col[2], col[3], 0 }, { dx, y, dz, 0, 0, col[1], col[2], col[3], 0 })
    end
  end
end

-- the steam jets: a white column while one puffs (rising, spreading), a faint wisp between, a red tell 0.4 s before
function M.steam(cl, w, quad, d, CF, store)
  local t = CF.deck.t or 0
  for i, v in ipairs(d.vents or {}) do
    local on = CF.ventOn(v, t, store)
    local per, dur = v.period or 3, v.dur or 1.2
    local ph = (t + (v.phase or 0)) % per
    local shut = CF.ventShut(v, store)
    local n = on and 9 or 3
    for k = 1, n do
      local age = ((t * (on and 1.6 or 0.5) + k / n) % 1)
      local py = 2 + age * (on and 70 or 26)
      local r = (v.r or 18) * (on and (0.4 + age * 0.9) or (0.2 + age * 0.4))
      local al = (on and 0.55 or 0.16) * (1 - age)
      if shut then al = al * 0.25 end -- (a shut bank only breathes a wisp)
      local px, pz = v.x + sin(k * 2.3 + i) * 3 * age, v.z + cos(k * 1.7 + i) * 3 * age
      quad(cl, { px - r, py, pz - r, 0, 0, 0.95, 0.95, 0.95, al }, { px + r, py, pz - r, 1, 0, 0.95, 0.95, 0.95, al },
        { px + r, py, pz + r, 1, 1, 0.95, 0.95, 0.95, al }, { px - r, py, pz + r, 0, 1, 0.95, 0.95, 0.95, al })
    end
    -- the tell: the grate glows red just before a puff
    if not on and ph > per - 0.45 and CF.ventOn(v, t + 0.45, store) then
      local r = (v.r or 18) * 0.6
      quad(w, { v.x - r, 1.4, v.z - r, 0, 0, 1, 0.35, 0.2, 0.5 }, { v.x + r, 1.4, v.z - r, 1, 0, 1, 0.35, 0.2, 0.5 },
        { v.x + r, 1.4, v.z + r, 1, 1, 1, 0.35, 0.2, 0.5 }, { v.x - r, 1.4, v.z + r, 0, 1, 1, 0.35, 0.2, 0.5 })
    end
  end
end

return M
