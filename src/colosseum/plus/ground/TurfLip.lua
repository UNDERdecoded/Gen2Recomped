-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- grasslip1 (user: "the lip of some of the island have grass that is extending like a plane beyond the cliff edge").
-- A raised tier of ocean/OceanShape with smooth tops was drawn from two lines: its top from the tier's whole outline, its
-- rock from short runs of that line whose bulges went up to 8 u INTO the land and which broke off at corners - the turf
-- hung out as a thin sheet. Here both come from the same points, the top's own outline: the rock (its top edge a hand
-- under the turf, its bulges only outward) and a short LIP that rolls the turf over the edge and down onto the rock.
-- Drawn only: collision, water and shore stay as they are. Pure; M.ON = false: as before.
local M = { ON = true, DROP = 8 } -- DROP: a step up to this tall is a shore slope or a low ledge (OceanRock)
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
local function LC() return require("src.colosseum.plus.light.LightCave") end

-- the stretches of a top's outline that stand over lower ground: lists of { x, z, nx, nz, s, base, ramp, head } (n = outward)
function M.stretches(grid, tp)
  local P, h, c = tp.pts, tp.h, grid.c
  local Q = {} -- the outline's own corners and, on a long side, points on that side: the lip and the top share every edge
  for k = 1, #P - 1 do
    local a, b = P[k], P[k + 1]
    local l = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    if l > 1e-6 then local n = max(1, floor(l / 5 + 0.5)); for i = 0, n - 1 do Q[#Q + 1] = { a[1] + (b[1] - a[1]) * i / n, a[2] + (b[2] - a[2]) * i / n } end end
  end
  local n, s, any = #Q, 0, false
  if n < 3 then return {} end
  for k = 1, n do
    local p, a, b = Q[k], Q[(k - 2) % n + 1], Q[k % n + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = max(1e-9, sqrt(dx * dx + dz * dz))
    p[3], p[4], p[5] = dz / l, -dx / l, s
    s = s + sqrt((b[1] - p[1]) ^ 2 + (b[2] - p[2]) ^ 2)
    local base, ramp, head
    for _, r in ipairs({ 0.6, 1.1, 1.7 }) do
      local i, j = floor((p[1] + p[3] * c * r - grid.x0) / c) + 1, floor((p[2] + p[4] * c * r - grid.z0) / c) + 1
      local v = grid.H[i] and grid.H[i][j]
      if v and grid.R[i] and grid.R[i][j] then ramp, base = true, min(base or 0, 0) -- (a stair: the rock goes down behind and beside it)
      elseif v and v < h then base = min(base or v, v) end
    end
    for _, q in ipairs(tp.heads or {}) do -- (on the very line of a stair's head: the turf ends flush with the top tread, no lip there)
      if p[1] > q[1] - 0.05 and p[1] < q[3] + 0.05 and p[2] > q[2] - 0.05 and p[2] < q[4] + 0.05 then head, ramp, base = true, true, min(base or 0, 0) end
    end
    local own = false -- (a lower top that runs on under a higher one right up to its edge: the higher one's rock stands there)
    for _, r in ipairs({ 0.6, 1.1, 1.7 }) do
      local i, j = floor((p[1] - p[3] * c * r - grid.x0) / c) + 1, floor((p[2] - p[4] * c * r - grid.z0) / c) + 1
      local v = grid.H[i] and grid.H[i][j]
      if v and v <= h then own = true end
    end
    if base and own and h - base > M.DROP then p.base, p.ramp, p.head, any = base, ramp, head, true end
  end
  if not any then return {} end
  local out, run, first = {}, nil, nil
  for k = 1, n do if not Q[k].base then first = k; break end end
  for i = 0, n - 1 do
    local p = Q[((first or 1) - 1 + i) % n + 1]
    if p.base then if not run then run = {}; out[#out + 1] = run end; run[#run + 1] = p else run = nil end
  end
  if not first then local q = {}; for k, v in pairs(Q[1]) do q[k] = v end; q[5] = s; out[1][#out[1] + 1] = q end -- (all round: closed)
  for i = #out, 1, -1 do if #out[i] < 3 then table.remove(out, i) end end
  return out
end

-- how far the rock stands out of the outline at a height y (never under the turf by more than a hand)
function M.rockOut(p, y, h, rec)
  local amp, t = rec.amp or 6, (h - y) / max(1, h - p.base) -- (t: 0 at the turf, 1 at the foot)
  local nz = LC().fbm(p[5] / (rec.scale or 18), y / (rec.scale or 18), rec.seed or 3)
  -- (from 1.4 u down it stands on the line or outside it: a lower top that shares the outline never shows as a plate)
  local o = -0.7 + 0.8 * smooth((h - y - 0.4) / 1.0) + smooth((h - y - 1) / 6) * max(0, amp * 0.55 * (nz - 0.3) + 1.6 * t)
  if p.head then return -0.05 end
  if p.ramp then o = min(o, -0.7) end -- (beside a stair: nothing into its steps)
  return o
end

local LIP = { { -1.6, 0.04 }, { 0, 0.02 }, {  0.55, 0.22 }, { 0.95, 0.85 }, { 0.85, 1.6 } }
-- (the first row lies a hair under the top, 1.6 u in: the top's own pieces follow a bent edge in short steps, no slit between them)
-- the lip's rows at one point: { x, y, z, outward share of the normal }; the last one lies in the rock
function M.lipRow(p, y, h, rec)
  local k = min(1, (h - p.base) / 14) * (p.head and 0 or 1) -- (none at a stair's head)
  local R = {}
  for i, r in ipairs(LIP) do local o = r[1] * (i == 1 and 1 or k * (p.ramp and 0.2 or 1)); R[i] = { p[1] + p[3] * o, y - (i < 3 and r[2] or r[2] * k), p[2] + p[4] * o, max(0, i - 2) / 4 } end
  local d = (2.0 + 2.2 * LC().hash(floor(p[5] * 0.31), 7, rec.seed or 3)) * k
  local o = p.head and 0 or M.rockOut(p, y - d, h, rec) - 0.35
  R[6] = { p[1] + p[3] * o, y - d, p[2] + p[4] * o, 0.8 }
  return R
end

local function put(v, p, u, w, c, n)
  local m = #v
  v[m + 1], v[m + 2], v[m + 3], v[m + 4], v[m + 5], v[m + 6], v[m + 7], v[m + 8], v[m + 9], v[m + 10], v[m + 11], v[m + 12] = p[1], p[2], p[3], u, w, c[1], c[2], c[3], 255, n[1], n[2], n[3]
end
-- the rock of one stretch, the same lists LightCave.shellVerts gives (12 numbers a corner)
function M.rock(v, run, h, rec, rect)
  local tile, tint = rec.tile or 48, rec.tint or { 236, 236, 236 }
  local top = math.huge; for _, p in ipairs(run) do top = min(top, p.base) end
  local rows = max(3, floor((h - top) / 5 + 0.5))
  local G = {}
  for i, p in ipairs(run) do
    G[i] = {}
    for k = 0, rows do
      local t = k / rows
      local y = p.base - 2 + (h - (p.head and 0 or 0.45) - p.base + 2) * t
      local o = M.rockOut(p, y, h, rec)
      local u, w = LC().uvOf(rect, p[5] / tile, (y - top) / tile)
      local m = (0.62 + 0.38 * smooth(t / 0.15)) * (1 - 0.3 * smooth((t - 0.86) / 0.14)) * (0.9 + 0.2 * LC().fbm(p[5] / 18, y / 18, rec.seed or 3))
      G[i][k] = { p[1] + p[3] * o, y, p[2] + p[4] * o, u = u, w = w, c = { min(255, floor(tint[1] * m)), min(255, floor(tint[2] * m)), min(255, floor(tint[3] * m)) } }
    end
  end
  local function nrm(i, k)
    local a, b, c, d = G[max(1, i - 1)][k], G[min(#run, i + 1)][k], G[i][max(0, k - 1)], G[i][min(rows, k + 1)]
    local ax, ay, az, bx, by, bz = b[1] - a[1], b[2] - a[2], b[3] - a[3], d[1] - c[1], d[2] - c[2], d[3] - c[3]
    local x, y, z = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return { run[i][3], 0, run[i][4] } end
    if x * run[i][3] + z * run[i][4] < 0 then l = -l end
    return { x / l, y / l, z / l }
  end
  for i = 1, #run do for k = 0, rows do G[i][k].n = nrm(i, k) end end
  for i = 1, #run - 1 do for k = 0, rows - 1 do
    local a, b, c, d = G[i][k], G[i + 1][k], G[i + 1][k + 1], G[i][k + 1]
    for _, q in ipairs({ a, b, c, a, c, d }) do put(v, q, q.u, q.w, q.c, q.n) end
  end end
  return v
end
-- the lip as quads: fn(a, b, c, d) with corners { x, y, z, r, g, b, nx, ny, nz }, counter-clockwise from outside
function M.lip(run, y, h, rec, fn)
  local prev
  for i, p in ipairs(run) do
    local R = M.lipRow(p, y, h, rec)
    for k, q in ipairs(R) do
      local s, c = q[4], floor(({ 255, 255, 250, 228, 190, 128 })[k])
      q[4], q[5], q[6], q[7], q[8], q[9] = c, c, c, p[3] * s, sqrt(1 - s * s), p[4] * s
    end
    if prev then for k = 1, 5 do fn(prev[k], prev[k + 1], R[k + 1], R[k]) end end
    prev = R
  end
end

-- the ready stretches of a room: { { tp, y, run, rec } ... }; `recOf(h)` = the tier's rock record (nil: none)
function M.room(oc, recOf)
  local out = {}
  if not (M.ON and oc and oc._tops and oc._grid) then return out end
  for ti, tp in ipairs(oc._tops) do
    local rec = recOf(tp.h, ti)
    if rec then for _, run in ipairs(M.stretches(oc._grid, tp)) do out[#out + 1] = { tp = tp, ti = ti, y = tp.h + 0.05 + ti * 0.002, run = run, rec = rec } end end
  end
  return out
end
-- the rock record of a tier out of the room's own ledge data (ocean.shape.ledge, its byTier)
function M.recOf(oc)
  local sh = oc and oc.shape or {}
  return function(h, ti)
    if not sh.smoothTops then return nil end
    local lg = sh.ledge or {}
    local bt = require("src.colosseum.plus.ocean.OceanRock").tierLook(lg, h)
    local function g(k) if bt and bt[k] ~= nil then return bt[k] end return lg[k] end
    if (g("amp") or 5) <= 0 then return nil end -- (a built side - planks, plates - stands straight already)
    return { amp = g("amp") or 5, scale = g("scale") or 18, tile = g("tile") or (sh.face or {}).tile, tint = g("tint") or (sh.face or {}).tint, seed = ((sh.face or {}).seed or 7) + ti * 13, bt = bt, strata = g("strata"), tex = g("tex") }
  end
end
return M
