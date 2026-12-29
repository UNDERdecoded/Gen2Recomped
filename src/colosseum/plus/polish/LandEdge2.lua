-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap2 (CPLUS-MAPS-2, 2026-12-29; user: "double check each map looks well fitting its theme with the right look"):
-- WHERE A MAP ENDS. Two shared repairs, both only for the DRAWN room (collision, triggers, props untouched):
--
-- 1. THE LAND'S EDGE (ground.landEdge = { ... }): an open-air room used to end in rows of untextured orange steps and
--    cones (umbral/WashBackdrop's banks: 40,000 triangles that looked like toy blocks). Here the room's own rock, in the
--    room's own disc picture BY REFERENCE, stands round it as one worn cliff: scree at the foot, a broken lower wall, a
--    ledge, a set-back upper wall, buttresses and gullies along it, beds of light and dark stone, the ground's own cover
--    on the ledges. The camera's side stays open: the ground simply runs on. About 4,000 triangles, one draw.
--      landEdge = { rock = surface name | record, cover = surface, h = { lower, upper }, tint = { r, g, b },
--                   coverTint = { r, g, b }, seed = n, south = u (how far the ground runs on), notch = { { x, z, w } } }
-- 2. THE FLOOR'S EDGE (M.trim): a cave / dome room of ocean/OceanShape laid its floor picture under the WHOLE rectangle of the map;
--    past the rock it showed as pale strips and tiles hanging in the dark. The disc's caves end in black there: the
--    floor is kept under the walks and a little way into the rock, and nowhere else. `ground.floorKeep` (u) sets the
--    width, false leaves the room as it was.
-- Built once when the room loads; nothing per frame. M.ON = false: as before.

local M = {}
M.ON = true
M.KEEP = 20          -- u of floor kept past a walk's edge (under the rock's foot)
M.CURB = { h = 7, w = 13 }  -- the curb along the camera's side of a built room (the floor's saw-toothed rim)
M.CROWNS = true      -- crowns of the faces turned away from the camera left out
M.stats = { edges = 0, tris = 0, trims = 0, cells = 0, curbs = 0 }
local floor, min, max, abs, sqrt, sin, cos, pi = math.floor, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.pi

local function noise(x, z, s) return require("src.colosseum.plus.polish.PolishSculpt").vnoise(x, z, s) end -- 0..1, unit cells
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end

-- ---- 1. the land's edge ---------------------------------------------------------------------------------------
-- the foot line as samples { x, z, nx, nz, k } (n = outward, k = 0 at the camera's end .. 1 along the room); pure
function M.line(def, spec)
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  local run = spec.south or 380
  local step = spec.step or 15
  local out = {}
  local function side(ax, az, bx, bz, nx, nz)
    local n = max(1, floor(sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) / step + 0.5))
    for i = 0, n do
      local t = i / n
      local z = az + (bz - az) * t
      out[#out + 1] = { ax + (bx - ax) * t, z, nx, nz, z > z1 and max(0, 1 - (z - z1) / run) or 1 }
    end
  end
  local function corner(x, z, a0, a1)
    for i = 1, 5 do local a = a0 + (a1 - a0) * i / 6; out[#out + 1] = { x, z, cos(a), sin(a), 1 } end
  end
  side(x0, z1 + run, x0, z0, -1, 0)
  corner(x0, z0, pi, 1.5 * pi)
  side(x0, z0, x1, z0, 0, -1)
  corner(x1, z0, 1.5 * pi, 2 * pi)
  side(x1, z0, x1, z1 + run, 1, 0)
  return out
end

-- rows outward from the foot: { out u, share of the lower wall, share of the upper wall, how rough }
M.ROWS = {
  { -7, -0.04, 0, 0.2 }, { 1, 0.05, 0, 0.6 }, { 9, 0.2, 0, 1 }, { 14, 0.46, 0, 1 }, { 18, 0.74, 0, 1 }, { 24, 0.98, 0, 0.9 }, { 32, 1.04, 0, 0.7 },
  { 52, 1.02, 0.04, 0.8 }, { 60, 1, 0.3, 1 }, { 66, 1, 0.66, 1 }, { 74, 1, 0.95, 1 }, { 88, 1, 1.05, 1 }, { 130, 1, 0.98, 1.4 }, { 190, 1, 0.9, 1.8 },
  -- the high country behind: a shallow saddle, then a far ridge (its height from M.FAR), falling away past it
  { 280, 1, 0.8, 1.2, 0 }, { 400, 1, 0.9, 1, 0.3 }, { 540, 1, 1, 1, 1 }, { 760, 1, 1, 1, 0.7 }, { 1100, 1, 1, 1, 0.2 },
}
M.FAR = 150
function M.grid(def, spec)
  local L = M.line(def, spec)
  local h1, h2 = (spec.h and spec.h[1]) or 46, (spec.h and spec.h[2]) or 44
  local seed = spec.seed or 7
  local function base(x, z) -- a raised tier along the edge lifts the foot
    local y = 0
    for _, l in ipairs(def.levels or {}) do
      if x >= l[1] - 12 and x <= l[3] + 12 and z >= l[2] - 12 and z <= l[4] + 12 then y = max(y, l[5] or 0) end
    end
    return y
  end
  local G = {}
  for i, s in ipairs(L) do
    local x, z, nx, nz, k = s[1], s[2], s[3], s[4], s[5]
    local yb = base(x, z)
    -- buttresses (they push the wall out and up) and gullies (they cut it down)
    local b = noise(x / 62, z / 62, seed)
    local g = noise(x / 34 + 9, z / 34, seed + 1)
    local gully = smooth((0.34 - g) / 0.2)
    for _, nt in ipairs(spec.notch or {}) do gully = max(gully, smooth(1.4 - sqrt((x - nt[1]) ^ 2 + (z - nt[2]) ^ 2) / (nt[3] or 60))) end
    local push = (0.5 - b) * 26 + gully * 16
    local lo = h1 * (0.72 + b * 0.62) * (1 - 0.45 * gully) * (0.35 + 0.65 * k)
    local up = h2 * (0.35 + 1.3 * noise(x / 95, z / 95 + 4, seed + 2)) * (1 - 0.7 * gully) * k * k
    local row = {}
    for r, d in ipairs(M.ROWS) do
      local v = d[1]
      if v > 0 then v = v + push * smooth(v / 26) + (1 - k) * 70 * smooth(v / 20) end
      local px, pz = x + nx * v, z + nz * v
      local rough = d[4]
      local y = yb + lo * d[2] + up * d[3]
      if d[5] then y = y + (spec.far or M.FAR) * d[5] * (0.45 + 1.1 * noise(px / 210, pz / 210, seed + 3)) * k end
      if r > 1 then
        y = y + (noise(px / 13, pz / 13, seed + 5) - 0.5) * 9 * rough * (r > 12 and 2.2 or 1)
        local j = (noise(px / 9 + 30, pz / 9 + y / 11, seed + 6) - 0.5) * 9 * min(1, rough)
        px, pz = px + nx * j - nz * j * 0.5, pz + nz * j + nx * j * 0.5
      end
      if r == 2 then y = max(y, yb + 0.5) end
      row[r] = { px, y, pz, yb }
    end
    G[i] = row
  end
  return G
end

local function sub(a, b) return a[1] - b[1], a[2] - b[2], a[3] - b[3] end
-- the corners' smooth normals
function M.normals(G)
  local N, nr = {}, #G[1]
  for i = 1, #G do
    N[i] = {}
    for r = 1, nr do
      local ax, ay, az = sub(G[min(#G, i + 1)][r], G[max(1, i - 1)][r])
      if ax * ax + ay * ay + az * az < 1e-4 then ax, ay, az = sub(G[min(#G, i + 2)][min(nr, r + 1)], G[max(1, i - 2)][min(nr, r + 1)]) end
      local bx, by, bz = sub(G[i][min(nr, r + 1)], G[i][max(1, r - 1)])
      -- (along the line x outward: up for a line walked with the land on its right)
      local x, y, z = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
      if y < 0 then x, y, z = -x, -y, -z end
      local l = sqrt(x * x + y * y + z * z); if l < 1e-6 then x, y, z, l = 0, 1, 0, 1 end
      N[i][r] = { x / l, y / l, z / l }
    end
  end
  return N
end

local BEDS = { 1.0, 0.8, 1.1, 0.88, 0.7, 1.04, 0.92 }
local function shade(p, n, yb, seed)
  local y = p[2] - yb
  local w = y + (noise(p[1] / 48, p[3] / 48, seed + 8) - 0.5) * 12
  local i = floor(w / 9.5)
  local t = smooth(((w / 9.5) - i - 0.62) / 0.38)
  local a, b = BEDS[i % #BEDS + 1], BEDS[(i + 1) % #BEDS + 1]
  local bed = a + (b - a) * t
  local flat = smooth((n[2] - 0.45) / 0.35)
  local k = (bed * (1 - flat) + 1.08 * flat) * (0.84 + 0.3 * noise(p[1] / 27, p[3] / 27, seed + 9))
  k = k * (0.6 + 0.4 * smooth(y / 16))                                            -- the foot's shade
  return k * (0.93 + 0.12 * max(0, n[1] * -0.46 + n[2] * 0.5 + n[3] * 0.5)), flat -- the towns' light, from the front left
end

local function put(v, n0, p, u, w, c, k, n)
  v[n0 + 1], v[n0 + 2], v[n0 + 3], v[n0 + 4], v[n0 + 5] = p[1], p[2], p[3], u, w
  v[n0 + 6], v[n0 + 7], v[n0 + 8], v[n0 + 9] = min(255, floor(c[1] * k)), min(255, floor(c[2] * k)), min(255, floor(c[3] * k)), 255
  v[n0 + 10], v[n0 + 11], v[n0 + 12] = n[1], n[2], n[3]
  return n0 + 12
end

function M.verts(def, spec, S)
  local triUV = require("src.colosseum.plus.polish.PolishSculpt").triUV
  local G = M.grid(def, spec)
  local N = M.normals(G)
  local seed = spec.seed or 7
  local v, n = {}, 0
  local tint, ctint = spec.tint or { 226, 214, 206 }, spec.coverTint or { 214, 210, 204 }
  local r = S.rect
  local function tri(i1, r1, i2, r2, i3, r3)
    local a, b, c = G[i1][r1], G[i2][r2], G[i3][r3]
    local ux, uy, uz = sub(b, a); local vx, vy, vz = sub(c, a)
    local fx, fy, fz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local l = sqrt(fx * fx + fy * fy + fz * fz)
    if l < 0.5 then return end
    local flip = fy < 0
    if flip then b, c = c, b; r2, r3 = r3, r2; i2, i3 = i3, i2; fx, fy, fz = -fx, -fy, -fz end
    local na, nb, nc = N[i1][r1], N[i2][r2], N[i3][r3]
    -- (the picture can't wrap: a far, big triangle takes a wider copy of it, never a smeared edge)
    local ext = max(max(a[1], b[1], c[1]) - min(a[1], b[1], c[1]), max(a[2], b[2], c[2]) - min(a[2], b[2], c[2]), max(a[3], b[3], c[3]) - min(a[3], b[3], c[3]))
    local tu = max(S.tile, ext * 1.02)
    local fu, fv = triUV({ a, b, c, na, nb, nc }, tu, max(tu, S.tile / max(0.05, S.aspect or 1)))
    for q, e in ipairs({ { a, na }, { b, nb }, { c, nc } }) do
      local p, nn = e[1], e[2]
      local k, flat = shade(p, nn, p[4], seed)
      -- the ground's cover (grass, ash, sand) lies on the ledges, thicker in the hollows, thinning to bare stone
      local w = flat * smooth((noise(p[1] / 24, p[3] / 24, seed + 11) - 0.25) / 0.5) * (p[2] - p[4] > 12 and 1 or 0.35)
      n = put(v, n, p, r[1] + (r[2] - r[1]) * fu[q], r[4] - (r[4] - r[3]) * fv[q],
        { tint[1] + (ctint[1] - tint[1]) * w, tint[2] + (ctint[2] - tint[2]) * w, tint[3] + (ctint[3] - tint[3]) * w }, k, nn)
    end
  end
  local nr = #G[1]
  for i = 1, #G - 1 do
    for r = 1, nr - 1 do
      if (i + r) % 2 == 0 then tri(i, r, i + 1, r, i + 1, r + 1); tri(i, r, i + 1, r + 1, i, r + 1)
      else tri(i, r, i + 1, r, i, r + 1); tri(i + 1, r, i + 1, r + 1, i, r + 1) end
    end
  end
  return v
end

-- the flat tops of the sunk / knee-high outer walls (a 24 u band of wall picture round the whole map) left out
function M.dropRim(def, parts)
  local top = def.landEdge and 1e9 or max(0, def.wallH or 0) + 0.05 -- (the land's own cliffs stand where the whole outer wall was)
  for _, p in ipairs(parts) do
    if p.surface == "wall" or p.surface == "trim" or p.surface == "band" then
      local v = p.verts
      local out, n = {}, 0
      for t = 1, #v, 36 do
        local below, w, e, no, s = true, true, true, true, true
        for q = t, t + 24, 12 do
          if v[q + 1] > top then below = false end
          if v[q] > def.x0 + 0.01 then w = false end
          if v[q] < def.x1 - 0.01 then e = false end
          if v[q + 2] > def.z0 + 0.01 then no = false end
          if v[q + 2] < def.z1 - 0.01 then s = false end
        end
        if not (below and (w or e or no or s)) then for k = t, t + 35 do n = n + 1; out[n] = v[k] end end
      end
      if n < #v then p.verts = out end
    end
  end
end

function M.edge(f, def, parts)
  local spec = def.landEdge
  if type(spec) ~= "table" then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local recs = {}
  for k, v in pairs(def.dress or {}) do recs[k] = v end
  for k, v in pairs((def.terrain and def.terrain.surfaces) or {}) do recs[k] = v end
  local function res(r, d) if type(r) == "string" then r = recs[r] end; return D.resolve(f, r or recs[d]) end
  local S = res(spec.rock, "wall")
  if not S then return parts end
  M.dropRim(def, parts)
  local rock = M.verts(def, spec, S)
  if #rock > 0 then parts[#parts + 1] = { verts = rock, tex = S.tex, surface = "land_edge" } end
  -- the camera's side: the ground runs on
  local FS = res(nil, "floor")
  if FS then
    local B = require("src.colosseum.plus.hm.HmModels").buf()
    local run, tile = spec.south or 380, FS.tile
    D.face(B, { def.x0 - 120, 0, def.z1 }, { 1, 0, 0 }, { 0, 0, 1 }, def.x1 - def.x0 + 240, run, tile, tile / max(0.05, FS.aspect), FS.rect, { 0, 1, 0 })
    parts[#parts + 1] = { verts = B.v, tex = FS.tex, surface = "floor" }
  end
  M.stats.edges = M.stats.edges + 1
  M.stats.tris = #rock / 36
  return parts
end

-- ground.floorTint = { r, g, b } (0..255, 255 = as it is): the floor picture in the place's own colour (grey ash, wet
-- cave sand): walks and walls told apart
M.FLOORS = { floor = true, ocean_tops = true }
function M.tint(f, def, parts)
  local t = def.floorTint
  if type(t) ~= "table" then return parts end
  for _, p in ipairs(parts) do
    if M.FLOORS[p.surface] then
      local v = p.verts
      for q = 6, #v, 12 do v[q], v[q + 1], v[q + 2] = floor(v[q] * t[1] / 255), floor(v[q + 1] * t[2] / 255), floor(v[q + 2] * t[3] / 255) end
    end
  end
  return parts
end

-- ---- 2. the floor's edge --------------------------------------------------------------------------------------
-- a cell test for the floor of an ocean/OceanShape room: true = a walk cell within `keep` u
function M.keeper(grid, keep)
  local H, c = grid.H, grid.c
  local n = math.ceil(keep / c)
  local memo = {}
  return function(x, z)
    local i, j = floor((x - grid.x0) / c) + 1, floor((z - grid.z0) / c) + 1
    local key = i * 4096 + j
    local m = memo[key]
    if m == nil then
      m = false
      for di = -n, n do
        local col = H[i + di]
        if col then for dj = -n, n do if col[j + dj] ~= nil and di * di + dj * dj <= n * n + 1 then m = true; break end end end
        if m then break end
      end
      memo[key] = m
    end
    return m
  end
end

-- the ground-level quads of a part (two triangles each, HmDress.face's order) cut to the cells the test keeps
function M.trimVerts(v, keep, cell)
  local out, n = {}, 0
  local dropped = 0
  for q = 1, #v, 72 do
    local a, b, c = q, q + 12, q + 24 -- p1 (a0, b0), p2 (a1, b0), p3 (a1, b1)
    local flat = v[q + 71] ~= nil and abs(v[a + 1]) < 0.6 and abs(v[b + 1] - v[a + 1]) < 0.01 and abs(v[c + 1] - v[a + 1]) < 0.01 and v[a + 2] == v[b + 2] and v[b] == v[c]
    if not flat then for k = q, min(#v, q + 71) do n = n + 1; out[n] = v[k] end
    else
      local xa, xb, za, zb = v[a], v[b], v[a + 2], v[c + 2]
      local nx, nz = max(1, math.ceil(abs(xb - xa) / cell - 1e-6)), max(1, math.ceil(abs(zb - za) / cell - 1e-6))
      local on, all = {}, true
      for i = 1, nx do on[i] = {}; for j = 1, nz do
        local k = keep(xa + (xb - xa) * (i - 0.5) / nx, za + (zb - za) * (j - 0.5) / nz)
        on[i][j] = k; if not k then all = false; dropped = dropped + 1 end
      end end
      if all then for k = q, q + 71 do n = n + 1; out[n] = v[k] end
      else
        local function corner(s, t)
          out[n + 1], out[n + 2], out[n + 3] = xa + (xb - xa) * s, v[a + 1], za + (zb - za) * t
          out[n + 4], out[n + 5] = v[a + 3] + (v[b + 3] - v[a + 3]) * s, v[b + 4] + (v[c + 4] - v[b + 4]) * t
          for k = 5, 11 do out[n + 1 + k] = v[a + k] end
          n = n + 12
        end
        for j = 1, nz do
          local i = 1
          while i <= nx do
            if on[i][j] then
              local e = i; while e < nx and on[e + 1][j] do e = e + 1 end
              local s0, s1, t0, t1 = (i - 1) / nx, e / nx, (j - 1) / nz, j / nz
              corner(s0, t0); corner(s1, t0); corner(s1, t1); corner(s0, t0); corner(s1, t1); corner(s0, t1)
              i = e + 1
            else i = i + 1 end
          end
        end
      end
    end
  end
  return out, dropped
end

function M.trim(f, def, parts)
  local pr = f.rec and f.rec.plusRoom
  local oc = pr and pr.ocean
  local grid = type(oc) == "table" and oc._grid
  if type(grid) ~= "table" or not grid.H or def.floorKeep == false or pr.underwater or pr.outdoors or pr.salvVista or (oc.shape and oc.shape.openEdge) then return parts end
  local face = oc.shape and oc.shape.face or {}
  if (def.wallH or 1) < 0 then M.dropRim(def, parts) end
  -- a rock face that looks away from the camera (its floor lies north of it) is not drawn from behind (polish/OneSide1),
  -- but its dark crown still was: long black planks hung across the picture. Those crowns go with their faces.
  if M.CROWNS then
    local LC, S = require("src.colosseum.plus.light.LightCave"), {}
    for _, run in ipairs(oc._faces or {}) do
      if run.kind ~= "ledge" and run.kind ~= "low" and #run.pts >= 2 then for _, s in ipairs((LC.sample(run.pts, 16))) do S[#S + 1] = s end end
    end
    for _, p in ipairs(parts) do
      if p.surface == "ocean_rock_top" and #S > 0 then
        local v, out, n = p.verts, {}, 0
        for t = 1, #v, 36 do
          local x, z = (v[t] + v[t + 12] + v[t + 24]) / 3, (v[t + 2] + v[t + 14] + v[t + 26]) / 3
          local bd, bz = 1e9, 0
          for i = 1, #S do local s = S[i]; local d = (s[1] - x) ^ 2 + (s[2] - z) ^ 2; if d < bd then bd, bz = d, s[4] end end
          if bz <= -0.3 then for k = t, t + 35 do n = n + 1; out[n] = v[k] end end -- (the side walls' crowns fanned out as shards too: only the back wall keeps its crown)
        end
        p.verts = out
      end
    end
  end
  local keep = M.keeper(grid, def.floorKeep or (face.noLip and 0) or M.KEEP) -- (a built room: the curb closes the rim)
  for i, p in ipairs(parts) do
    if face.capDark == nil and (p.surface == "ocean_cap" or p.surface == "ocean_fill") then -- black past the walls, as in the disc's rooms (a cave keeps a hint of its rock)
      local m = face.noLip and 0.22 or 0.45
      for q = 6, #p.verts, 12 do for k = q, q + 2 do p.verts[k] = floor(p.verts[k] * m) end end
    end
    if p.surface == "floor" and not p.translucent then
      local v, d = M.trimVerts(p.verts, keep, grid.c)
      if d > 0 then p.verts = v; M.stats.trims = M.stats.trims + 1; M.stats.cells = M.stats.cells + d end
    end
  end
  for i = #parts, 1, -1 do if #parts[i].verts == 0 then table.remove(parts, i) end end
  return parts
end

-- a built room's camera side (OceanRock `face.noLip`): the floor ended in 8 u saw teeth; a low steel curb along the
-- smoothed rim covers them, as the foot of the disc's own cut-away walls does
function M.curb(f, def, parts)
  local oc = f.rec and f.rec.plusRoom and f.rec.plusRoom.ocean
  local face = type(oc) == "table" and oc.shape and oc.shape.face
  if not face or not face.noLip or face.curb == false or not oc._faces then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local S = D.resolve(f, face.tex or (def.dress and def.dress.wall))
  if not S then return parts end
  local Shape = require("src.colosseum.plus.ocean.OceanShape")
  local C = type(face.curb) == "table" and face.curb or M.CURB
  local v, n = {}, 0
  local r = S.rect
  local triUV = require("src.colosseum.plus.polish.PolishSculpt").triUV
  local function tri(a, b, c, nn, col)
    local fu, fv = triUV({ a, b, c, nn, nn, nn }, S.tile, S.tile / max(0.05, S.aspect or 1))
    for q, p in ipairs({ a, b, c }) do n = put(v, n, p, r[1] + (r[2] - r[1]) * fu[q], r[4] - (r[4] - r[3]) * fv[q], col, 1, nn) end
  end
  local function quad(a, b, c, d, nn, col) tri(a, b, c, nn, col); tri(a, c, d, nn, col) end
  local t = face.tint or { 200, 206, 212 }
  local top, inn = { t[1], t[2], t[3] }, { t[1] * 0.62, t[2] * 0.62, t[3] * 0.62 }
  for _, run in ipairs(oc._faces) do
    if run.kind == "low" and #run.pts >= 2 then
      local P = require("src.colosseum.plus.light.LightCave").sample(run.pts, 10) -- { x, z, nx, nz } (n: away from the floor)
      local y = 0
      for _, d in ipairs({ -10, -18 }) do local s = P[floor(#P / 2) + 1]; y = max(y, Shape.tierAt(oc._grid, s[1] + s[3] * d, s[2] + s[4] * d) or 0) end
      for i = 1, #P - 1 do
        local a, b = P[i], P[i + 1]
        local function at(s, o, yy) return { s[1] + s[3] * o, y + yy, s[2] + s[4] * o } end
        local o0, o1 = -C.w * 0.45, C.w * 0.75
        local nn = { -a[3], 0, -a[4] }
        quad(at(a, o0, 0), at(b, o0, 0), at(b, o0, C.h), at(a, o0, C.h), nn, inn)
        quad(at(a, o0, C.h), at(b, o0, C.h), at(b, o1, C.h), at(a, o1, C.h), { 0, 1, 0 }, top)
        quad(at(a, o1, C.h), at(b, o1, C.h), at(b, o1, -30), at(a, o1, -30), { a[3], 0, a[4] }, inn)
      end
    end
  end
  if n > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "curb_steel", cull = 0 }; M.stats.curbs = M.stats.curbs + 1 end
  return parts
end

-- HmGround.dressParts (one "-- cpmap2" line, before polish/FloorTex1.extend)
function M.extend(f, def, parts)
  if not M.ON or type(parts) ~= "table" or type(def) ~= "table" then return parts end
  for _, k in ipairs({ "edge", "trim", "curb", "tint" }) do
    local ok, e = pcall(M[k], f, def, parts)
    if not ok then M.lastError = k .. ": " .. tostring(e) end
  end
  return parts
end

return M
