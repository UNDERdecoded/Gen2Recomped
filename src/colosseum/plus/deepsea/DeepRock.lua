-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEEP1: CLOSED ROCK for the deep places (rooms with a `deep` list and a traced `ocean.shape`). ocean/OceanRock draws a rock as a
-- shell along the walk's outline with a narrow, almost black lid: from the play camera, above, every pillar and every wall was an open black
-- hole. This lays ONE surface over all the rock of the raster: it rises from the shells' own top edge - tall where the wall is tall, low where
-- the rock lies between the camera and Wes - and rolls on as rough, lit reef rock to the room's edge. No hole, no black inside.
-- One line in HmGround.dressParts calls extend. The heights and colours are pure functions of the traced grid (tests/colosseum_deep1_test.lua).

local M = { OFF = false, stats = { builds = 0, tris = 0 } }
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
-- blackwall1 (user 2026-12-31: "Check other maps for the black jagged walls as well not just underwater"): the older traced caves, dry and wet,
-- had the same open black walls (seen in every room's picture, cutanim5/blackcheck): they get the closed rock too, without a `deep` list
M.ALSO, M.METAL = {}, { ["plus:lq05_airlock"] = 1.7 }
for id in ([[choir_heart da_salt1 da_salt2 tidewrack_cave vr_exit vr_lake vr_spring vr_sunken whirl_cave whirl_grotto
  lq05_shelf lq05_grotto lq05_spine lq05_trench choir_cave lq05_airlock]]):gmatch("%S+") do M.ALSO["plus:" .. id] = true end

-- points of the rock's outline with the height its shell reaches: { { x, z, h } }
-- (smallbugs: a shell stands on the walk next to it, so its top is that walk's height + the shell's: `foot`; without it the rock lay 50 u under
-- the walls of a high ledge and the caps showed through)
function M.rims(faces, face, foot)
  local out = {}
  for _, run in ipairs(faces or {}) do
    if run.kind ~= "ledge" then
      local h = run.kind == "low" and (face.low or 14) * 0.62 or (face.h or 90)
      for i = 1, #run.pts, 2 do out[#out + 1] = { run.pts[i][1], run.pts[i][2], h + (foot and foot(run.pts[i][1], run.pts[i][2]) or 0) } end
    end
  end
  return out
end
-- the rock's top at (x, z): near a rim that rim's height, farther in a blend of the rims around
function M.top(rims, x, z, noise)
  local sw, sh, best = 0, 0, 1e9
  for i = 1, #rims do
    local r = rims[i]
    local d2 = (r[1] - x) ^ 2 + (r[2] - z) ^ 2
    if d2 < best then best = d2 end
    local w = 1 / (d2 + 60) ^ 2
    sw, sh = sw + w, sh + w * r[3]
  end
  local d = sqrt(best)
  local h = sw > 0 and sh / sw or 60
  return max(6, h + (noise(x / 26, z / 26, 5) - 0.5) * min(26, 6 + d * 0.35) + (noise(x / 9, z / 9, 9) - 0.5) * 4), d
end
-- the rock cells as a height field -> flat vertex list (12 numbers each)
-- `step`: a built roof: level plates in steps of that height instead of rolling rock
function M.verts(g, faces, face, rect, uvOf, noise, step)
  local rims = M.rims(faces, face, require("src.colosseum.plus.ocean.OceanRock").footOf(g))
  local v = {}
  if #rims == 0 then return v end
  local H, c = g.H, g.c
  local pad = 3                                                       -- cells past the raster: the rock runs on under the haze
  local P = {}
  local function rock(i, j) local col = H[i]; return not (col and col[j] ~= nil) end
  local function at(i, j)
    local k = i * 4096 + j
    local p = P[k]
    if not p then
      local x, z = g.x0 + i * c, g.z0 + j * c
      local y, d = M.top(rims, x, z, noise)
      if step then y = max(6, floor(y / step + 0.5) * step - 3) end
      p = { x, y, z, d }; P[k] = p
    end
    return p
  end
  local T = face.tint or { 180, 190, 190 }
  local tile = c * 8 -- (the picture folds at whole cells: a fold inside a cell smeared it into a stretched strip)
  local function put(p, shade, up)
    local n = noise(p[1] / 40, p[3] / 40, 3)
    local m = shade * (0.50 + 0.22 * n) * (p[4] < 10 and 1.12 or 1)
    local u, w
    if up then u, w = uvOf(rect, (p[1] - g.x0 + p[3] - g.z0) / tile, p[2] / tile) else u, w = uvOf(rect, (p[1] - g.x0) / tile, (p[3] - g.z0) / tile) end -- (a wall: along it and by height)
    v[#v + 1] = p[1]; v[#v + 1] = p[2]; v[#v + 1] = p[3]; v[#v + 1] = u; v[#v + 1] = w
    v[#v + 1] = min(255, floor(T[1] * m)); v[#v + 1] = min(255, floor(T[2] * m)); v[#v + 1] = min(255, floor(T[3] * m)); v[#v + 1] = 255
    v[#v + 1] = 0; v[#v + 1] = 1; v[#v + 1] = 0
  end
  local function tri(a, b, d, ox, oz) -- ox, oz: a wall whose face looks along (-ox, -oz); without them the face looks up
    local ux, uy, uz, wx, wy, wz = b[1] - a[1], b[2] - a[2], b[3] - a[3], d[1] - a[1], d[2] - a[2], d[3] - a[3]
    local nx, ny, nz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
    local l = sqrt(nx * nx + ny * ny + nz * nz); if l < 1e-6 then return end
    if ox and nx * ox + nz * oz > 0 or not ox and ny < 0 then b, d = d, b; nx, ny, nz = -nx, -ny, -nz end
    local shade = 0.62 + 0.42 * max(ny / l, ox and 0.3 or 0) + 0.16 * (nz / l) - 0.10 * (nx / l)
    put(a, shade, ox); put(b, shade, ox); put(d, shade, ox)
    local n = #v
    for q = 0, 2 do v[n - q * 12 - 2], v[n - q * 12 - 1], v[n - q * 12] = nx / l, ny / l, nz / l end
  end
  for i = 1 - pad, g.nx + pad do
    for j = 1 - pad, g.nz + pad do
      if rock(i, j) then
        local a, b, q, d = at(i - 1, j - 1), at(i, j - 1), at(i, j), at(i - 1, j)
        tri(a, q, b); tri(a, d, q)
      end
    end
  end
  -- smallbugs: the rock's own INNER WALL behind the shells: from its edge at a walk down to that walk, leaning back into the rock (between a
  -- shell's bulging top and this edge the picture showed black holes)
  local H0 = function(i, j) local col = H[i]; return col and col[j] end
  local LEAN, ROW = 7, 36
  local function wall(p, q, h, ox, oz)
    if p[2] < h + 3 and q[2] < h + 3 then return end
    -- at once back behind the shell, then straight down in rows (the picture folds per point: no long stretched faces)
    local n = max(1, math.ceil((max(p[2], q[2]) - h - 1) / ROW))
    local a0, b0 = p, q
    for k = 0, n do
      local t = k == 0 and 0.06 or k / n
      if k == 0 or t > 0.06 then
        local a = { p[1] + ox, p[2] + (h + 1 - p[2]) * t, p[3] + oz, p[4] }
        local b = { q[1] + ox, q[2] + (h + 1 - q[2]) * t, q[3] + oz, q[4] }
        tri(a0, b0, b, ox, oz); tri(a0, b, a, ox, oz)
        a0, b0 = a, b
      end
    end
  end
  for i = 1 - pad, g.nx + pad do
    for j = 1 - pad, g.nz + pad do
      if rock(i, j) then
        local h = H0(i - 1, j); if h then wall(at(i - 1, j - 1), at(i - 1, j), h, LEAN, 0) end
        h = H0(i + 1, j); if h then wall(at(i, j - 1), at(i, j), h, -LEAN, 0) end
        h = H0(i, j - 1); if h then wall(at(i - 1, j - 1), at(i, j - 1), h, 0, LEAN) end
        h = H0(i, j + 1); if h then wall(at(i - 1, j), at(i, j), h, 0, -LEAN) end
      end
    end
  end
  -- ... and an APRON of coarse rock past the raster, falling away (the room's edge stood as a cut-out before a black nothing)
  local S, N = 4, 6
  local lo, ni, nj = 0, floor((g.nx + pad - 1) / S), floor((g.nz + pad - 1) / S)
  local Q = {}
  local function far(a, b)
    local k = (a + 64) * 4096 + b + 64
    local p = Q[k]
    if not p then
      local x, z = g.x0 + (lo + a * S) * c, g.z0 + (lo + b * S) * c
      local y, d = M.top(rims, x, z, noise)
      if step then y = max(6, floor(y / step + 0.5) * step - 3) end
      local out = max(0, -a, a - ni, -b, b - nj) * S * c
      p = { x, max(4, (b > nj and min(y, 40) or y) * (1 - out / 320) - 4), z, d }; Q[k] = p
    end
    return p
  end
  for a = -N, ni + N - 1 do
    for b = -N, nj + N - 1 do
      if a < 0 or b < 0 or a >= ni or b >= nj then
        local p, q, r, t = far(a, b), far(a + 1, b), far(a + 1, b + 1), far(a, b + 1)
        tri(p, r, q); tri(p, t, r)
      end
    end
  end
  return v
end

function M.extend(f, def, parts)
  if M.OFF or type(def) ~= "table" then return parts end
  local room = f and f.rec and f.rec.plusRoom
  local oc = room and room.ocean
  if not (room and (type(room.deep) == "table" or M.ALSO[f.rec.name]) and oc and oc._grid and oc._faces and oc.shape and oc.shape.face) then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local LC = require("src.colosseum.plus.light.LightCave")
  local S = D.resolve(f, oc.shape.face.crownTex or oc.shape.face.tex)
  if not S then return parts end
  -- a BUILT place (M.METAL): the same surface in its own plates, level instead of rolling
  local v = M.verts(oc._grid, oc._faces, oc.shape.face, S.rect, LC.uvOf, M.METAL[f.rec.name] and function() return 0.5 end or LC.vnoise, M.METAL[f.rec.name] and 18)
  if #v > 0 then -- smallbugs: only one rock is drawn: the shells' folded black lids, the old flat caps and the fill under them (OceanRock) leave
    for i = #parts, 1, -1 do local s = parts[i].surface; if s == "ocean_rock_top" or s == "ocean_cap" or s == "ocean_fill" then table.remove(parts, i) end end
    local k = M.METAL[f.rec.name] or 1
    if k ~= 1 then for i = 1, #v, 12 do for c = 5, 7 do v[i + c] = min(255, floor(v[i + c] * k)) end end end
  end
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "deep_rock_top" }; M.stats.builds, M.stats.tris = M.stats.builds + 1, #v / 36 end
  return parts
end
return M
