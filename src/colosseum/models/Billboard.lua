-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- BILLBOARD JOINTS (models round 2). The JObj flags (flags >> 9) & 7 name a billboard
-- kind (sysdolphin: 1 BILLBOARD, 2 VBILLBOARD, 3 HBILLBOARD, 4 RBILLBOARD; 0x2000
-- PBILLBOARD): the joint's model-view rotation is replaced at draw time so it faces the
-- camera, its scale kept. On the disc: 19 .pkx (ESPEON's, SCEPTILE's leaves, CHIMECHO,
-- SHUPPET's ...) and 2 characters. What the port does, per draw of a skinned model with
-- such joints (CmdlMesh.draw, opts.view = the model-view matrix): the joint's world
-- rotation becomes view^-1 * scale (1, 4: screen-aligned; 4 keeps the joint's own z roll),
-- or turns about its own y (2) / x (3) axis to face the viewer; its subtree follows; the
-- palette is rebuilt and sent again.
-- Round 4: kinds 1-2 and PBILLBOARD FROM CODE (B.rotation); round 5: kinds 3 (H) and 4 (R) FROM CODE too.

local B = {}
B.OFF = false
B.stats = { models = 0, draws = 0 }

local floor, sqrt = math.floor, math.sqrt

function B.kind(flags)
  return floor((flags or 0) / 0x200) % 8 -- r4: 0x2000 (PBILLBOARD) alone draws no billboard (0x80197B6C)
end
function B.persp(flags) return floor((flags or 0) / 0x2000) % 2 == 1 end

function B.attach(cm)
  local sk = cm and cm.skin and cm.skin.skeleton
  if not sk or cm._bill ~= nil then return false end
  cm._bill = false
  local list = {}
  for i, j in ipairs(sk.joints) do
    local k = B.kind(j.flags)
    if k > 0 then
      local sub = {}
      for d = i + 1, sk.n do
        local p, anc = sk.joints[d].parent or 0, false
        local g = 0
        while p and p > 0 and g < 512 do g = g + 1; if p == i then anc = true; break end; p = sk.joints[p].parent or 0 end
        if anc then sub[#sub + 1] = d end
      end
      list[#list + 1] = { i = i, kind = k, sub = sub, rz = j.r and j.r[3] or 0, persp = B.persp(j.flags) }
    end
  end
  if #list == 0 then return false end
  cm._bill = list
  B.stats.models = B.stats.models + 1
  return true
end

local function inv3(m)
  local a, b, c, d, e, f, g, h, i = m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9]
  local A, Bc, C = e * i - f * h, -(d * i - f * g), d * h - e * g
  local det = a * A + b * Bc + c * C
  if math.abs(det) < 1e-12 then return nil end
  local r = 1 / det
  return { A * r, -(b * i - c * h) * r, (b * f - c * e) * r,
    Bc * r, (a * i - c * g) * r, -(a * f - c * d) * r,
    C * r, -(a * h - b * g) * r, (a * e - b * d) * r }
end
local function norm(x, y, z) local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 0, 0 end; return x / l, y / l, z / l end

-- the new world rotation (3x3, row-major) of a billboard joint. r4: FROM CODE - the JObj's
-- model-view set-up 0x80197B6C (mv = view x jobj.mtx, 0x800A2D98) dispatches on flags & 0xE00:
-- 0x200 0x80198038, 0x400 0x80198B20, 0x600 0x801985E0, 0x800 0x80197C70 (any other value with
-- 0x2000 alone: no billboard). The facing vector f is (0, 0, 1) in view space (towards the eye
-- plane), or with PBILLBOARD (0x2000) -normalize(the joint's view position) (towards the eye):
--   1: y0 = mv col 1 / |col 1|, x = y0 x f (sx / |x|), y = f x x (sy / |y|), z = f * sz
--   2: y = mv col 1 as is, x = y0 x f (sx / |x|), z = x x y0 (sz / |z|)  (|x| ~ 0: mv unchanged)
--   3: (r5, 0x801985E0 read in full) x kept as is, z = x0 x up, y = z x x0 (up: see the kind-3 branch)
--   4: (r5, 0x80197C70 read in full) T * RotZ(the joint's current z rotation) * Scale(column lengths)
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function len(a) return sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3]) end
local EPS = 1e-10
function B.rotation(kind, W, V, rz, persp)
  -- model-view rotation of the joint now
  local mv = {}
  for r = 0, 2 do for c = 0, 2 do mv[r * 3 + c + 1] = V[r * 4 + 1] * W[c + 1] + V[r * 4 + 2] * W[4 + c + 1] + V[r * 4 + 3] * W[8 + c + 1] end end
  local sx = sqrt(mv[1] ^ 2 + mv[4] ^ 2 + mv[7] ^ 2)
  local sy = sqrt(mv[2] ^ 2 + mv[5] ^ 2 + mv[8] ^ 2)
  local sz = sqrt(mv[3] ^ 2 + mv[6] ^ 2 + mv[9] ^ 2)
  local f = { 0, 0, 1 }
  if persp then
    local p = { V[1] * W[4] + V[2] * W[8] + V[3] * W[12] + V[4], V[5] * W[4] + V[6] * W[8] + V[7] * W[12] + V[8], V[9] * W[4] + V[10] * W[8] + V[11] * W[12] + V[12] }
    local l = len(p)
    if l > 1e-6 then f = { -p[1] / l, -p[2] / l, -p[3] / l } end
  end
  local ax, ay, az -- the joint's axes in view space (unit)
  if kind == 1 or kind == 2 then
    local y0 = { mv[2] / (sy + EPS), mv[5] / (sy + EPS), mv[8] / (sy + EPS) }
    local x = cross(y0, f)
    local lx = len(x)
    if lx < 1e-6 then return nil end
    ax = { x[1] / lx, x[2] / lx, x[3] / lx }
    if kind == 1 then
      local y = cross(f, ax)
      local ly = len(y) + EPS
      ay, az = { y[1] / ly, y[2] / ly, y[3] / ly }, f
    else
      local z = cross(ax, y0)
      local lz = len(z) + EPS
      ay, az = y0, { z[1] / lz, z[2] / lz, z[3] / lz }
    end
  elseif kind == 3 then
    -- r5 FROM CODE, HBILLBOARD 0x801985E0: x = mv col 0 kept as it is; up = view (0, 1, 0), or with
    -- PBILLBOARD the up vector square to the eye ray in its vertical plane, normalize(-tx*ty/(e+d), e+d,
    -- -tz*ty/(e+d)) with d = |(tx, tz)|; z = x0 x up (|z| ~ 0: mv unchanged), y = z x x0, each scaled by
    -- the joint's own column length (sz / |z|, sy / (e + |y|))
    local x0 = { mv[1] / (sx + EPS), mv[4] / (sx + EPS), mv[7] / (sx + EPS) }
    local up = { 0, 1, 0 }
    if persp then
      local tx, ty, tz = V[1] * W[4] + V[2] * W[8] + V[3] * W[12] + V[4], V[5] * W[4] + V[6] * W[8] + V[7] * W[12] + V[8], V[9] * W[4] + V[10] * W[8] + V[11] * W[12] + V[12]
      local d = sqrt(tx * tx + tz * tz) + EPS
      up = { -tx * ty / d, d, -tz * ty / d }
      local lu = len(up)
      if lu > 0 then up = { up[1] / lu, up[2] / lu, up[3] / lu } end
    end
    local z = cross(x0, up)
    local lz = len(z)
    if lz < EPS then return nil end
    az = { z[1] / lz, z[2] / lz, z[3] / lz }
    local y = cross(z, x0)
    local ly = len(y) + EPS
    ay = { y[1] / ly, y[2] / ly, y[3] / ly }
    ax = x0
  else
    -- r5 FROM CODE, RBILLBOARD 0x80197C70: mv = T(mv's translation) * RotZ(the joint's CURRENT z rotation,
    -- JObj +0x24) * Scale(the three column lengths): the joint keeps only its own roll, in view space
    local c, s = math.cos(rz or 0), math.sin(rz or 0)
    ax, ay, az = { c, s, 0 }, { -s, c, 0 }, { 0, 0, 1 }
  end
  -- view-space rotation with scale (columns = axes * scale)
  local R = { ax[1] * sx, ay[1] * sy, az[1] * sz, ax[2] * sx, ay[2] * sy, az[2] * sz, ax[3] * sx, ay[3] * sy, az[3] * sz }
  local Vi = inv3({ V[1], V[2], V[3], V[5], V[6], V[7], V[9], V[10], V[11] })
  if not Vi then return nil end
  local out = {}
  for r = 0, 2 do for c2 = 0, 2 do
    out[r * 3 + c2 + 1] = Vi[r * 3 + 1] * R[c2 + 1] + Vi[r * 3 + 2] * R[3 + c2 + 1] + Vi[r * 3 + 3] * R[6 + c2 + 1]
  end end
  return out
end

local rel = {}
function B.apply(cm, view)
  local list = cm._bill
  local skin = cm.skin
  local sk = skin and skin.skeleton
  if not (list and sk and view) or B.OFF then return end
  local S = require("src.colosseum.Skeleton")
  local world = sk.world
  for _, b in ipairs(list) do
    local W = world[b.i]
    local ch = sk.chan and sk.chan[b.i]
    local R = B.rotation(b.kind, W, view, (ch and ch[3]) or b.rz, b.persp) -- r5: the joint's current z rotation (kind 4)
    if R then
      local old = { W[1], W[2], W[3], W[4], W[5], W[6], W[7], W[8], W[9], W[10], W[11], W[12] }
      W[1], W[2], W[3], W[5], W[6], W[7], W[9], W[10], W[11] = R[1], R[2], R[3], R[4], R[5], R[6], R[7], R[8], R[9]
      if #b.sub > 0 then
        local inv = S.inverse34(old)
        for _, d in ipairs(b.sub) do
          S.mul34(rel, inv, world[d])
          local nw = {}
          S.mul34(nw, W, rel)
          for q = 1, 12 do world[d][q] = nw[q] end
        end
      end
    end
  end
  sk:_palette()
  if skin.mode == "gpu" and skin.bonePtr then
    local p, pal = skin.bonePtr, sk.pal
    for i = 1, skin.np * 12 do p[i - 1] = pal[i] end
  elseif skin._skinCpu then
    skin:_skinCpu(sk.pal)
  end
  B.stats.draws = B.stats.draws + 1
end

return B
