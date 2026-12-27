-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro11; the user: "Raikou looks like he's floating"): GROUND A POSED MODEL ON ITS
-- LOWEST SKINNED VERTEX. The actors were lifted by the bind pose's box (rec.bmin): Raikou's rest skeleton is broken and
-- its clips (and the CpiRig bends) move the paws well away from the bind box, so it hovered. Here the CURRENT pose's
-- lowest vertex (palette + ops, model units) is found each frame:
--   * a candidate set (the vertices that were ever near the bottom) is skinned every frame - cheap;
--   * one slice (1/SLICES) of all vertices is skinned per frame to catch a new pose's low points (they join the set);
--   * the first call skins every vertex once.
-- Returns lowY (model units) and the contact centroid (x, z: the mean of the vertices within NEAR of the bottom).
-- Works in the GPU mode (the palette rows in skin.bonePtr) and the CPU mode (the skinned work copy). Original code.
-- cpintro11

local ffi = require("ffi")
local M = {}
M.SLICES, M.NEAR, M.MAXC = 8, 0.6, 400
M.stats = { calls = 0, full = 0, added = 0 }

-- posed y (and x, z) of vertex v; P = palette floats (0-based, 12 per entry, row-major 3x4)
local function posed(sk, P, v)
  local bf = sk.bf
  local fo = v * 7
  if not P then local wf = sk.wf; return wf[fo + 1], wf[fo], wf[fo + 2] end
  local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
  local skin = sk.sp
  local so = v * 8
  local px, py, pz = 0, 0, 0
  for k = 0, 3 do
    local w = skin[so + 4 + k]
    if w > 0 then
      w = w / 255
      local b = skin[so + k] * 12
      px = px + w * (P[b] * x + P[b + 1] * y + P[b + 2] * z + P[b + 3])
      py = py + w * (P[b + 4] * x + P[b + 5] * y + P[b + 6] * z + P[b + 7])
      pz = pz + w * (P[b + 8] * x + P[b + 9] * y + P[b + 10] * z + P[b + 11])
    end
  end
  return py, px, pz
end

-- a = an intro actor (a.m.mesh posed this frame). -> lowY, cx, cz (model units) or nil
local lowY
function M.lowY(a)
  local t0 = love and love.timer and love.timer.getTime()
  local y, cx, cz = lowY(a)
  if t0 then local ms = (love.timer.getTime() - t0) * 1000; if ms > (M.stats.maxMs or 0) then M.stats.maxMs = ms end end
  return y, cx, cz
end
function lowY(a)
  local skin = a and a.m and a.m.mesh and a.m.mesh.skin
  if not (skin and skin.basePtr and skin.skinPtr and skin.n) then return nil end
  local g = a.ground
  if not g or g.skin ~= skin then
    g = { skin = skin, cand = {}, inC = {}, slice = 0, n = skin.n,
      bf = ffi.cast("float*", skin.basePtr), sp = skin.skinPtr }
    a.ground = g
  end
  g.wf = skin.workPtr and ffi.cast("float*", skin.workPtr) or nil
  local P = nil
  if skin.mode == "gpu" then P = skin.bonePtr; if P == nil then return nil end
  elseif not g.wf then return nil end
  M.stats.calls = M.stats.calls + 1
  local n = g.n
  local lo = math.huge
  local first, last
  if #g.cand == 0 then first, last = 0, n - 1; M.stats.full = M.stats.full + 1
  else
    local per = math.ceil(n / M.SLICES)
    first = g.slice * per; last = math.min(n - 1, first + per - 1)
    g.slice = (g.slice + 1) % M.SLICES
  end
  -- the candidates (reused arrays: no garbage per frame - the per-frame tables caused GC hitches with the JIT off)
  g.ys, g.fv, g.fy = g.ys or {}, g.fv or {}, g.fy or {}
  local ys, fv, fy = g.ys, g.fv, g.fy
  local nc = #g.cand
  for i = 1, nc do local y = posed(g, P, g.cand[i]); ys[i] = y; if y < lo then lo = y end end
  -- this frame's slice: low vertices join the candidates
  local nf = 0
  for v = first, last do
    if not g.inC[v] then
      local y = posed(g, P, v)
      if y < lo + M.NEAR * 3 then nf = nf + 1; fv[nf] = v; fy[nf] = y end
      if y < lo then lo = y end
    end
  end
  if lo == math.huge then return nil end
  local lim = lo + M.NEAR * 3
  for i = 1, nf do
    local v, y = fv[i], fy[i]
    if y <= lim and #g.cand < M.MAXC then g.cand[#g.cand + 1] = v; g.inC[v] = true; ys[#g.cand] = y; M.stats.added = M.stats.added + 1 end
  end
  -- the contact centroid
  local sx, sz, c = 0, 0, 0
  for i = 1, #g.cand do
    if ys[i] and ys[i] <= lo + M.NEAR then local _, x, z = posed(g, P, g.cand[i]); sx, sz, c = sx + x, sz + z, c + 1 end
  end
  if c == 0 then return lo, nil, nil end
  return lo, sx / c, sz / c
end

return M
