-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ZFIGHT round 1: the COPLANAR-OVERLAP SCANNER (user 2026-12-19: "some textures on the objects and walls in the
-- new areas created for colosseum+ are flickering like they're overlapping").
--
-- Z-fighting = two visible surfaces in the same plane, facing the same way, overlapping: the depth test cannot order them
-- and the winner changes per pixel / per frame as the camera moves. This scans TRIANGLES (the room builders' own vertex
-- buffers: 12 floats a vertex - x, y, z, u, v, r, g, b, a, nx, ny, nz - three vertices a triangle, as hm/HmModels writes):
--   * the plane of each triangle (its geometric normal, the offset along it), bucketed (M.EPS_D u, M.EPS_N);
--   * pairs in one bucket (or the next offset bucket: M.EPS_D apart at most) whose normals agree (same facing, dot >
--     M.SAME) and whose areas overlap by more than M.MIN_AREA u^2 in the plane (convex clip of the two triangles);
--   * opposite-facing pairs are back-to-back faces (two boxes touching) - hidden inside, never counted.
-- Pure Lua (no love.*): the content test runs it over every + room's built geometry.

local M = {}
M.EPS_D = 0.015     -- u: two planes closer than this fight (a 24-bit depth buffer at the field's near 2 resolves ~0.003 u at
                    -- 300 u from the camera, ~0.01 u at 600 u)
M.EPS_N = 0.02      -- normal bucket step
M.SAME = 0.999      -- same facing
M.MIN_AREA = 0.5    -- u^2 of overlap worth a flicker
M.CELL = 24         -- u: the in-plane hash grid
M.STRIDE = 12       -- floats a vertex

local abs, sqrt, floor, min, max = math.abs, math.sqrt, math.floor, math.min, math.max

-- triangles of a buffer -> list of { a, b, c (points), n (unit normal), d, tag, col }
function M.tris(verts, tag, out, stride, rank)
  out = out or {}
  stride = stride or M.STRIDE
  local n = #verts
  local per = stride * 3
  for i = 1, n - per + 1, per do
    local ax, ay, az = verts[i], verts[i + 1], verts[i + 2]
    local bx, by, bz = verts[i + stride], verts[i + stride + 1], verts[i + stride + 2]
    local cx, cy, cz = verts[i + 2 * stride], verts[i + 2 * stride + 1], verts[i + 2 * stride + 2]
    local ux, uy, uz = bx - ax, by - ay, bz - az
    local vx, vy, vz = cx - ax, cy - ay, cz - az
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    if l > 1e-6 then
      nx, ny, nz = nx / l, ny / l, nz / l
      -- the facing the builder meant (its vertex normal), so a quad wound either way keeps its side
      local vnx, vny, vnz = verts[i + 9] or 0, verts[i + 10] or 0, verts[i + 11] or 0
      if vnx * nx + vny * ny + vnz * nz < 0 then nx, ny, nz = -nx, -ny, -nz end
      out[#out + 1] = { ax, ay, az, bx, by, bz, cx, cy, cz, nx = nx, ny = ny, nz = nz, d = nx * ax + ny * ay + nz * az, area = l / 2,
        tag = tag, rank = rank or 0, xlu = (type(tag) == "string" and tag:find("/xlu", 1, true) ~= nil) or nil, col = (verts[i + 5] or 0) * 65536 + (verts[i + 6] or 0) * 256 + (verts[i + 7] or 0), a = verts[i + 8] }
    end
  end
  return out
end

-- 2D projection axes of a normal (drop its largest component)
local function axes(t)
  local ax, ay, az = abs(t.nx), abs(t.ny), abs(t.nz)
  if ay >= ax and ay >= az then return 1, 3 elseif ax >= az then return 2, 3 else return 1, 2 end
end
local function pt(t, k, i, j) local o = (k - 1) * 3; return { t[o + i], t[o + j] } end

-- convex polygon clip (Sutherland-Hodgman) of poly by triangle edges (ccw made sure)
local function area2(p)
  local s = 0
  for k = 1, #p do local a, b = p[k], p[k % #p + 1]; s = s + a[1] * b[2] - b[1] * a[2] end
  return s / 2
end
local function clip(poly, tri)
  if area2(tri) < 0 then tri = { tri[1], tri[3], tri[2] } end
  local out = poly
  for e = 1, 3 do
    local a, b = tri[e], tri[e % 3 + 1]
    local inp = out
    out = {}
    if #inp == 0 then break end
    local function side(p) return (b[1] - a[1]) * (p[2] - a[2]) - (b[2] - a[2]) * (p[1] - a[1]) end
    for k = 1, #inp do
      local p, q = inp[k], inp[k % #inp + 1]
      local sp, sq = side(p), side(q)
      if sp >= 0 then out[#out + 1] = p end
      if (sp >= 0) ~= (sq >= 0) then
        local t = sp / (sp - sq)
        out[#out + 1] = { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t }
      end
    end
  end
  return out
end
function M.overlap(t1, t2)
  local i, j = axes(t1)
  local p1 = { pt(t1, 1, i, j), pt(t1, 2, i, j), pt(t1, 3, i, j) }
  local p2 = { pt(t2, 1, i, j), pt(t2, 2, i, j), pt(t2, 3, i, j) }
  if area2(p1) < 0 then p1 = { p1[1], p1[3], p1[2] } end
  local c = clip(p1, p2)
  if #c < 3 then return 0 end
  -- back to true area (the projection shrank it by the dropped axis' normal component)
  local nn = (i == 1 and j == 3) and abs(t1.ny) or ((i == 2 and j == 3) and abs(t1.nx) or abs(t1.nz))
  return abs(area2(c)) / max(nn, 1e-6)
end

local function key(nx, ny, nz, db)
  -- one number: the normal's three steps (-50..50 -> 0..100) and the offset step
  local a, b, c = floor(nx / M.EPS_N + 0.5) + 60, floor(ny / M.EPS_N + 0.5) + 60, floor(nz / M.EPS_N + 0.5) + 60
  return ((a * 128 + b) * 128 + c) * 4194304 + (db + 2097152)
end

-- the coplanar overlapping same-facing pairs of a triangle list
-- opts.skip(t1, t2) -> true to ignore a pair (e.g. the same tag allowed); opts.maxPairs (default 200) -> stop
-- -> list of { t1, t2, area }, plus the pair count total
function M.scan(list, opts)
  opts = opts or {}
  local buckets = {}
  for idx, t in ipairs(list) do
    t.idx = idx
    t.db = floor(t.d / M.EPS_D + 0.5)
    local k = key(t.nx, t.ny, t.nz, t.db)
    local b = buckets[k]
    if not b then b = {}; buckets[k] = b end
    b[#b + 1] = t
  end
  local found, total = {}, 0
  local maxPairs = opts.maxPairs or 200
  local CELL = M.CELL
  -- -- tfail1: no global `seen` hash of pair keys (it made tidewrack_atoll's 155k triangles take ~110 s). A pair is
  -- tested only in the ONE grid cell holding the min corner of its two in-plane boxes' overlap, and only if those boxes
  -- overlap with positive width both ways (else the clipped area is 0, never > MIN_AREA). Same pairs, same totals.
  for _, b in pairs(buckets) do
    -- this bucket and the next offset bucket up (planes EPS_D apart fall into neighbours)
    local t0 = b[1]
    local i, j = axes(t0)
    local up = buckets[key(t0.nx, t0.ny, t0.nz, t0.db + 1)]
    local all = b
    if up then all = {}; for _, t in ipairs(b) do all[#all + 1] = t end; for _, t in ipairs(up) do all[#all + 1] = t end end
    if #all > 1 then
      -- in-plane grid (cells keyed by one number)
      local grid = {}
      local nb = #b                                   -- tfail1: all[1..nb] = this bucket, the rest = the one above
      local U0, U1, V0, V1 = {}, {}, {}, {}           -- tfail1
      for ti, t in ipairs(all) do                     -- tfail1
        local u0, u1 = min(t[i], t[3 + i], t[6 + i]), max(t[i], t[3 + i], t[6 + i])
        local v0, v1 = min(t[j], t[3 + j], t[6 + j]), max(t[j], t[3 + j], t[6 + j])
        U0[ti], U1[ti], V0[ti], V1[ti] = u0, u1, v0, v1  -- tfail1
        for cu = floor(u0 / CELL), floor(u1 / CELL) do
          for cv = floor(v0 / CELL), floor(v1 / CELL) do
            local c = cu * 65536 + cv
            local g = grid[c]
            if not g then g = {}; grid[c] = g end
            for _, ui in ipairs(g) do                 -- tfail1: g holds indexes into all
              -- two of the bucket above meet in that bucket's own pass -- tfail1
              local ou0, ov0 = max(u0, U0[ui]), max(v0, V0[ui])  -- tfail1
              if (ti <= nb or ui <= nb) and ou0 < min(u1, U1[ui]) and ov0 < min(v1, V1[ui])
                and floor(ou0 / CELL) == cu and floor(ov0 / CELL) == cv then  -- tfail1
                local u = all[ui]                     -- tfail1
                if abs(u.d - t.d) <= M.EPS_D and t.nx * u.nx + t.ny * u.ny + t.nz * u.nz > M.SAME
                  -- two blended (translucent) surfaces never fight: no depth write, drawn in a fixed order
                  and not (t.xlu and u.xlu) and not (opts.skip and opts.skip(t, u))
                  -- two layers of different depth RANK (plus/zfight/ZBias) are ordered by the draw: no fight
                  and (opts.ranks == false or t.rank == u.rank) then
                  local a = M.overlap(t, u)
                  if a > M.MIN_AREA then
                    total = total + 1
                    if #found < maxPairs then found[#found + 1] = { t, u, a } end
                  end
                end
              end
            end
            g[#g + 1] = ti                            -- tfail1
          end
        end
      end
    end
  end
  return found, total
end

-- a short line for a pair
function M.describe(p)
  local t, u, a = p[1], p[2], p[3]
  local cx = (t[1] + t[4] + t[7]) / 3
  local cy = (t[2] + t[5] + t[8]) / 3
  local cz = (t[3] + t[6] + t[9]) / 3
  return ("%s x %s at (%.0f %.1f %.0f) n(%.2f %.2f %.2f) dz %.3f area %.1f"):format(tostring(t.tag), tostring(u.tag), cx, cy, cz, t.nx, t.ny, t.nz, abs(t.d - u.d), a)
end

return M
