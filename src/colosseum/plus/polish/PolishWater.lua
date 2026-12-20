-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 12: NATURAL WATER OUTLINES (user, 2026-12-19: "not every water or dive section should be
-- circular"). A SURF pool / DIVE patch (hm/HmObstacles kind `water` / `deep`) was a circle of radius r - drawn as a disc
-- (hm/HmModels), blocking as a circle (hm/HmSurf), tested as a circle. An obstacle with a `shape` record now has an
-- IRREGULAR outline inside that circle - lobed shores, a cove, a rocky point - and EVERYTHING follows it: the drawn
-- water (a fan over the outline) with a SHORE / FOAM band outside it, the on-foot block (a radial collider:
-- hm/HmGround.pushShape `rf`), the "in the water" / "on the dive patch" tests, the SURF bump and entry point.
--
--   { id = "pond", kind = "water", x, z, r = 30,
--     shape = {                     -- (absent / false, or round = true: the old circle - built fountains, basins)
--       seed = 3,                   -- the outline's variation (default: from the position)
--       lobes = { 2, 3, 5 },        -- harmonics of the shore (default three picked from the seed)
--       amp = 0.26,                 -- how far the shore pulls in from r (0..0.6; r stays the outer bound)
--       cove = { deg, depth, width }?, -- a cove biting in at a bearing (deg from +x, toward +z), depth share of r
--       point = { deg, len, width }?,  -- a rocky point jutting in
--       contain = { { x, z, r } }?, -- circles (world) that must stay inside (a DIVE patch in its pool)
--       outline = { { x, z }, ... }? -- an explicit polygon (local to x / z) instead of the harmonics
--     } }
-- Shared (any agent): M.shaped(def), M.radiusAt(def, ang), M.inside(def, x, z, cx?, cz?), M.ring(def, n?, cx?, cz?),
-- M.fan(def, emit) - the outline's triangles (local) for a custom water mesh, M.shore(def, w, emit) - the band outside.
-- Pure Lua (no love.*).

local M = {}
M.stats = { shaped = 0 }
M.N = 96 -- outline samples
local floor, min, max, sqrt, sin, cos, atan2, pi = math.floor, math.min, math.max, math.sqrt, math.sin, math.cos, math.atan2 or math.atan, math.pi

local function hash(a, b, c) local n = sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453; return n - floor(n) end

function M.shaped(def)
  return type(def) == "table" and def.shape and def.shape ~= false and not def.round and def.model ~= false and (type(def.shape) ~= "table" or not def.shape.round) or false
end

local function inPoly(P, x, z)
  local inside, j = false, #P
  for i = 1, #P do
    local xi, zi, xj, zj = P[i][1], P[i][2], P[j][1], P[j][2]
    if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi) + xi) then inside = not inside end
    j = i
  end
  return inside
end

-- the outline as M.N radii (cached on the def)
local function table_(def)
  local r = def.r or 24
  local k = type(def.shape) == "table" and def.shape or {}
  local key = r .. "|" .. tostring(def.x) .. "|" .. tostring(def.z)
  local c = def._water12
  if c and c.key == key then return c end
  local N = M.N
  local R = {}
  if k.outline then
    for i = 0, N - 1 do
      local a = i / N * 2 * pi
      local dx, dz = cos(a), sin(a)
      local best = 0
      for d = 0, r * 1.5, 0.5 do if inPoly(k.outline, dx * d, dz * d) then best = d end end
      R[i] = best
    end
  else
    local seed = k.seed or floor(hash(def.x or 0, def.z or 0, r) * 1000)
    local lobes = k.lobes or { 2 + floor(hash(seed, 1, 2) * 2), 3 + floor(hash(seed, 2, 3) * 3), 6 + floor(hash(seed, 3, 4) * 4) }
    local amp = k.amp or 0.26
    local ph = { hash(seed, 4, 1) * 2 * pi, hash(seed, 5, 1) * 2 * pi, hash(seed, 6, 1) * 2 * pi }
    local w = { 1, 0.55, 0.22 }
    for i = 0, N - 1 do
      local a = i / N * 2 * pi
      local s, tw = 0, 0
      for h = 1, #lobes do s = s + w[h] * sin(lobes[h] * a + ph[h]); tw = tw + w[h] end
      local f = 0.5 + 0.5 * s / tw -- 0..1
      local rr = r * (1 - amp * (1 - f))
      local function bite(spec, sign)
        if not spec then return end
        local da = math.abs(((a - math.rad(spec[1])) + pi) % (2 * pi) - pi)
        local wid = math.rad(spec[3] or 30)
        if da < wid then local t = 0.5 + 0.5 * cos(da / wid * pi); rr = rr - sign * r * (spec[2] or 0.3) * t end
      end
      bite(k.cove, 1); bite(k.point, 1)
      R[i] = max(r * 0.3, min(r, rr))
    end
  end
  -- circles that must stay inside (a DIVE patch in its pool): the far edge along each sample's ray
  for _, cc in ipairs(k.contain or {}) do
    local ox, oz = cc[1] - (def.x or 0), cc[2] - (def.z or 0)
    for i = 0, N - 1 do
      local a = i / N * 2 * pi
      local dx, dz = cos(a), sin(a)
      local t = ox * dx + oz * dz
      local q = (ox * ox + oz * oz) - t * t
      local rad = (cc[3] + 3) ^ 2 - q
      if rad >= 0 then local far = t + sqrt(rad); if far > R[i] then R[i] = far end end
    end
  end
  -- a soft shore: the radii blurred round the ring (no sudden spur where a cove / point / contained patch meets the lobes)
  for _ = 1, (k.soft or 3) do
    local B = {}
    for i = 0, N - 1 do B[i] = (R[(i - 1) % N] + 2 * R[i] + R[(i + 1) % N]) / 4 end
    for i = 0, N - 1 do R[i] = B[i] end
  end
  for _, cc in ipairs(k.contain or {}) do -- (re-assert the contained patches after the blur)
    local ox, oz = cc[1] - (def.x or 0), cc[2] - (def.z or 0)
    for i = 0, N - 1 do
      local a = i / N * 2 * pi
      local dx, dz = cos(a), sin(a)
      local t = ox * dx + oz * dz
      local rad = (cc[3] + 3) ^ 2 - ((ox * ox + oz * oz) - t * t)
      if rad >= 0 then local far = t + sqrt(rad); if far > R[i] then R[i] = far end end
    end
  end
  c = { key = key, R = R }
  def._water12 = c
  M.stats.shaped = M.stats.shaped + 1
  return c
end

function M.radiusAt(def, ang)
  if not M.shaped(def) then return def.r or 24 end
  local R = table_(def).R
  local N = M.N
  local t = ((ang % (2 * pi)) / (2 * pi)) * N
  local i = floor(t)
  local f = t - i
  return R[i % N] * (1 - f) + R[(i + 1) % N] * f
end

function M.inside(def, x, z, cx, cz)
  cx, cz = cx or def.x or 0, cz or def.z or 0
  local dx, dz = x - cx, z - cz
  local d2 = dx * dx + dz * dz
  if not M.shaped(def) then local r = def.r or 24; return d2 <= r * r end
  return sqrt(d2) <= M.radiusAt(def, atan2(dz, dx))
end

-- the outline points (world when cx / cz given, else local)
function M.ring(def, n, cx, cz)
  n = n or M.N
  local out = {}
  for i = 0, n - 1 do
    local a = i / n * 2 * pi
    local r = M.radiusAt(def, a)
    out[#out + 1] = { (cx or 0) + cos(a) * r, (cz or 0) + sin(a) * r }
  end
  return out
end

-- the water's triangles (local x / z): emit(p1, p2, p3) with p = { x, z }
function M.fan(def, emit, n)
  local ring = M.ring(def, n or 48)
  for i = 1, #ring do
    local a, b = ring[i], ring[i % #ring + 1]
    emit({ 0, 0 }, a, b)
  end
  return #ring
end
-- the shore band outside the outline (local): emit(inner1, inner2, outer2, outer1)
function M.shore(def, w, emit, n)
  local ring = M.ring(def, n or 48)
  local out = {}
  for i, p in ipairs(ring) do
    local l = sqrt(p[1] * p[1] + p[2] * p[2])
    local k = l > 1e-6 and (l + w) / l or 1
    out[i] = { p[1] * k, p[2] * k }
  end
  for i = 1, #ring do
    local j = i % #ring + 1
    emit(ring[i], ring[j], out[j], out[i])
  end
  return #ring
end

-- ---- the rooms (POLISH's own + areas / road rooms; applied at content load from polish/PolishEdge.apply) -------------
-- obstacle id -> shape spec. A shaped pool also gets `poly` (its outline in world coordinates): hm/HmSurf's outline path
-- (KYOGRE r2: inShape / distTo / polyRects colliders) then makes the shore the water for SURF, the on-foot block, the
-- bump and the entry point. Built round pieces (Phenac's basins, the fountain) stay round.
M.ROOMS = {
  ["plus:agate_daycare"] = { hill_pond = { seed = 4, amp = 0.3, cove = { 60, 0.22, 34 } } },
  ["plus:hm_lab"] = { lab_pool = { seed = 9, amp = 0.28, point = { 200, 0.2, 22 } }, lab_deep = { seed = 2, amp = 0.12 } },
  ["plus:oasis_r2"] = { oasis_pool = { seed = 6, amp = 0.16, cove = { 150, 0.1, 40 }, point = { 300, 0.08, 30 }, soft = 6, contain = { { -30, 0, 26 }, { 50, 60, 18 } } },
    oasis_deep = { seed = 12, amp = 0.2 }, oasis_deep2 = { seed = 13, amp = 0.2 } },
  ["plus:sea_cave"] = { tide_pool_w = { seed = 3, amp = 0.32 }, tide_pool_e = { seed = 8, amp = 0.3 } },
  ["plus:r2_grotto"] = { grotto_seep = { seed = 5, amp = 0.34, cove = { 90, 0.2, 40 } } },
  ["plus:r4_wellcave"] = { well_drip = { seed = 7, amp = 0.3 } },
  ["plus:r5_bankcave"] = { bank_seep = { seed = 11, amp = 0.34 } },
}
function M.apply(rec)
  local spec = rec and rec.id and M.ROOMS[rec.id]
  if not spec or rec._water12 then return 0 end
  rec._water12 = true
  local n = 0
  for _, o in ipairs(rec.obstacles or {}) do
    local s = o.id and spec[o.id]
    if s and (o.kind == "water" or o.kind == "deep") and not o.shape and not o.poly and o.model ~= false then
      o.shape = s
      if o.kind == "water" then o.poly = M.ring(o, 48, o.x, o.z) end -- (a dive patch keeps its circle collider: reached on the water only)
      n = n + 1
    end
  end
  M.stats.applied = (M.stats.applied or 0) + n
  return n
end

-- a model-cache signature for a shaped def (hm/HmModels caches models per kind + args)
M.REG = {}
function M.sig(def)
  local k = type(def.shape) == "table" and def.shape or {}
  local s = floor(hash((def.x or 0) + (k.seed or 0) * 7, (def.z or 0) + (k.amp or 0) * 100, def.r or 24) * 1e6)
  M.REG[s] = def
  return s
end

return M
