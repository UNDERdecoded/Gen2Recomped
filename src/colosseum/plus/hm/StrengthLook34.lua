-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STRENGTH r2 (COLOSSEUM_PLUS.md 34.7): the LOOK of the STRENGTH sites - ORIGINAL procedural models built at run time,
-- skinned with the ROOM's OWN rock (its ground.dress wall / floor sub-texture, BY REFERENCE: hm/HmDress.resolve - the
-- player's cache, nothing shipped), so a boulder in the ore line is ore-line rock and one in the siding is siding stone:
--   boulder   a rounded, lumpy boulder (a noise-displaced sphere, 12 x 22 facets), its rock texture mirrored over it,
--             darker toward its foot (contact shade)
--   pit       one 24 u crevice CELL: an irregular broken lip (jittered outward only, so cells join), rock walls going
--             down 26 u into a darkness gradient, a black floor; drawn ON TOP of the room's floor with the depth test
--             off (the floor is one opaque surface - a hole cannot be cut in it), the camera-side wall left out. A cell's
--             edge shared with another open cell is left open (the cells read as one chasm); filled neighbours close it
--   fill      the boulder's crown flush in the floor, a ring of broken rubble round it
--   rubble    a cell's broken lip: rock chunks along its outer edges (depth-tested, over the pit)
--   ledge     a STEP site's ledge face: a rock face plate the ledge's width with a pale broken lip, the stair's last
--             tread hanging from the top, a dark gap where the stair has fallen away (where the boulder goes), the
--             fallen treads in heaps either side
-- Falls back to vertex colours where the room has no dress (or a test has no texture cache).

local Models = require("src.colosseum.plus.hm.HmModels")

local M = {}
M.DEPTH = 26          -- u a crevice drops (the drawn depth)
M.BOULDER_R = 11
M.stats = { built = 0, skinned = 0, plain = 0, err = nil }

local sin, cos, floor, abs, pi, sqrt = math.sin, math.cos, math.floor, math.abs, math.pi, math.sqrt

-- deterministic hash noise in [0, 1)
local function hash(a, b, c)
  local n = sin(a * 12.9898 + b * 78.233 + (c or 0) * 37.719) * 43758.5453
  return n - floor(n)
end
M.hash = hash

-- the room's rock skin (its dress wall, else floor, else trim)
function M.skin(f)
  if not (f and f.rec and f.texCache) then return nil end
  if f._s34skinRoom == f.room and f._s34skin ~= nil then return f._s34skin or nil end
  local def = f.rec.plusRoom and type(f.rec.plusRoom.ground) == "table" and f.rec.plusRoom.ground
  local dress = def and def.dress
  local sk
  if dress then
    local D = require("src.colosseum.plus.hm.HmDress")
    for _, k in ipairs({ "wall", "floor", "trim" }) do
      if dress[k] and not sk then local ok, s = pcall(D.resolve, f, dress[k]); if ok and s then sk = s end end
    end
  end
  f._s34skinRoom, f._s34skin = f.room, sk or false
  return sk
end

-- a mirrored coordinate into [0, 1] (no seams where the texture repeats)
local function tri(t) t = t % 2; if t > 1 then t = 2 - t end; return t end
local function uvOf(sk, a, b) if not sk then return 0, 0 end; local r = sk.rect; return r[1] + (r[2] - r[1]) * tri(a), r[3] + (r[4] - r[3]) * tri(b) end

local function vert(B, p, uv, c, n)
  local v, k = B.v, B.n
  v[k + 1], v[k + 2], v[k + 3] = p[1], p[2], p[3]
  v[k + 4], v[k + 5] = uv[1], uv[2]
  v[k + 6], v[k + 7], v[k + 8], v[k + 9] = c[1], c[2], c[3], c[4] or 255
  v[k + 10], v[k + 11], v[k + 12] = n[1], n[2], n[3]
  B.n = k + 12
end
local function normal(a, b, c)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local l = sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-9 then return { 0, 1, 0 } end
  return { nx / l, ny / l, nz / l }
end
-- a textured triangle (world-ish UVs from the points: planar by its normal, scale `ts` u per texture)
local function tri3(B, sk, a, b, c, ca, cb, cc, ts)
  local n = normal(a, b, c)
  ts = ts or 28
  local function uv(p)
    if abs(n[2]) > 0.6 then return { uvOf(sk, p[1] / ts, p[3] / ts) } end
    if abs(n[1]) > abs(n[3]) then return { uvOf(sk, p[3] / ts, -p[2] / ts) } end
    return { uvOf(sk, p[1] / ts, -p[2] / ts) }
  end
  vert(B, a, uv(a), ca, n); vert(B, b, uv(b), cb or ca, n); vert(B, c, uv(c), cc or ca, n)
end
local function quad(B, sk, p1, p2, p3, p4, c1, c2, c3, c4, ts)
  tri3(B, sk, p1, p2, p3, c1, c2, c3, ts)
  tri3(B, sk, p1, p3, p4, c1, c3, c4 or c1, ts)
end
M.quad, M.tri3 = quad, tri3

local function shade(c, k) return { math.max(0, math.min(255, c[1] * k)), math.max(0, math.min(255, c[2] * k)), math.max(0, math.min(255, c[3] * k)), c[4] } end

-- a rock chunk (an irregular 6-sided lump) at (x, y, z), size s
local function chunk(B, sk, x, y, z, s, seed, tint)
  local n = 6
  local top, base = {}, {}
  for i = 0, n - 1 do
    local a = i / n * 2 * pi + hash(seed, i) * 0.6
    local r = s * (0.75 + 0.45 * hash(seed, i, 2))
    base[#base + 1] = { x + sin(a) * r, y, z + cos(a) * r }
    top[#top + 1] = { x + sin(a) * r * 0.62, y + s * (0.55 + 0.5 * hash(seed, i, 3)), z + cos(a) * r * 0.62 }
  end
  local apex = { x + (hash(seed, 9) - 0.5) * s * 0.4, y + s * (0.9 + 0.4 * hash(seed, 8)), z + (hash(seed, 7) - 0.5) * s * 0.4 }
  local c = tint or { 210, 200, 188 }
  for i = 1, n do
    local j = i % n + 1
    quad(B, sk, base[i], base[j], top[j], top[i], shade(c, 0.7), shade(c, 0.7), c, c, 10)
    tri3(B, sk, top[i], top[j], apex, c, c, shade(c, 1.1), 10)
  end
end
M.chunk = chunk

-- ---- builders (buffers) -------------------------------------------------------------------------------------------------
-- the boulder: centre y = R, radius R, lumps by `seed`; the rock texture mirrored round it
function M.boulderBuf(sk, seed, R)
  R = R or M.BOULDER_R
  local B = Models.buf()
  local lat, lon = 12, 22
  local P = {}
  for i = 0, lat do
    P[i] = {}
    local th = i / lat * pi
    for j = 0, lon do
      local ph = (j % lon) / lon * 2 * pi
      local nx, ny, nz = sin(th) * sin(ph), cos(th), sin(th) * cos(ph)
      local lump = 1 + 0.09 * (hash(seed, floor(i / 2), floor((j % lon) / 2)) - 0.5) + 0.05 * sin(ph * 3 + seed) * sin(th * 2)
      local r = R * lump
      local y = R + ny * r * 0.93
      if y < 0.6 then y = 0.6 + (y - 0.6) * 0.15 end -- (it sits on its flattened foot)
      P[i][j] = { nx * r, y, nz * r, i / lat, j / lon }
    end
  end
  for i = 0, lat - 1 do
    for j = 0, lon - 1 do
      local a, b, c, d = P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]
      local function col(p) local k = 0.52 + 0.48 * math.min(1, p[2] / (R * 1.1)); return { 236 * k, 230 * k, 222 * k, 255 } end
      local function uv(p) return { uvOf(sk, p[5] * 2, p[4] * 1.2) } end
      for _, t in ipairs({ { a, b, c }, { a, c, d } }) do
        local n = normal(t[1], t[3], t[2])
        -- (outward: the sphere's centre is (0, R, 0))
        local cx, cy, cz = (t[1][1] + t[2][1] + t[3][1]) / 3, (t[1][2] + t[2][2] + t[3][2]) / 3 - R, (t[1][3] + t[2][3] + t[3][3]) / 3
        if n[1] * cx + n[2] * cy + n[3] * cz < 0 then n = { -n[1], -n[2], -n[3] } end
        for _, p in ipairs(t) do vert(B, p, uv(p), col(p), n) end
      end
    end
  end
  return B
end

-- one crevice cell's PIT (depth-test off): `open` = { n = bool, s, e, w } edges shared with another open cell
function M.pitBuf(sk, seed, open, depth)
  depth = depth or M.DEPTH
  local B = Models.buf()
  local h = 12
  -- the lip outline (jittered outward on closed edges only), 6 points per edge, clockwise from the north-west corner
  local function edgePts(e)
    local out = {}
    for k = 0, 5 do
      local t = k / 6
      local x, z
      if e == "n" then x, z = -h + 2 * h * t, -h elseif e == "e" then x, z = h, -h + 2 * h * t
      elseif e == "s" then x, z = h - 2 * h * t, h else x, z = -h, h - 2 * h * t end
      local j = open[e] and 0 or (1.2 + 3.2 * hash(seed, k, e:byte()))
      if k == 0 then j = open[e] and 0 or 1.5 end
      if e == "n" then z = z - j elseif e == "e" then x = x + j elseif e == "s" then z = z + j else x = x - j end
      out[#out + 1] = { x, z, e }
    end
    return out
  end
  local ring = {}
  for _, e in ipairs({ "n", "e", "s", "w" }) do for _, p in ipairs(edgePts(e)) do ring[#ring + 1] = p end end
  -- strength3 (the R9 chasm read as dark mush in cave light): the floor of the drop holds a faint warm glow at its
  -- middle (dust caught in the dark), black at its foot; a PALE worn lip on the floor round the closed edges
  local BLACK = { 12, 10, 9, 255 }
  local GLOW = { 70, 56, 42, 255 }
  local cy = -depth
  for i = 1, #ring do
    local a, b = ring[i], ring[i % #ring + 1]
    tri3(B, sk, { 0, cy, 0 }, { b[1] * 0.8, cy, b[2] * 0.8 }, { a[1] * 0.8, cy, a[2] * 0.8 }, GLOW, BLACK, BLACK)
  end
  local LIP = { 236, 222, 200, 255 }
  for i = 1, #ring do
    local a, b = ring[i], ring[i % #ring + 1]
    if a[3] == b[3] and not open[a[3]] then
      local function out(p, k)
        local nx, nz = 0, 0
        if p[3] == "n" then nz = -1 elseif p[3] == "s" then nz = 1 elseif p[3] == "e" then nx = 1 else nx = -1 end
        return { p[1] + nx * k, 0.16, p[2] + nz * k }
      end
      quad(B, sk, { a[1], 0.16, a[2] }, { b[1], 0.16, b[2] }, out(b, 2.6), out(a, 2.6), LIP, LIP, shade(LIP, 0.8), shade(LIP, 0.8), 8)
    end
  end
  -- the walls: lip (0) -> mid (-0.45 depth, a ledge of strata) -> foot; a darkness gradient; the camera side (s) left out,
  -- then the sides, the far (north) wall last (the one the camera sees)
  local order = { "s", "w", "e", "n" }
  for _, side in ipairs(order) do
    if not open[side] then
      for i = 1, #ring do
        local a, b = ring[i], ring[i % #ring + 1]
        if a[3] == side then
          local function at(p, f2, y) return { p[1] * f2, y, p[2] * f2 } end
          local top = { 238, 224, 204, 255 } -- (strength3: a lighter rim so the gap reads in a dark cave)
          local mid = { 92, 82, 72, 255 }
          local low = { 26, 22, 20, 255 }
          local m1 = 0.93 + 0.04 * hash(seed, i, 5)
          quad(B, sk, at(a, 1, 0.12), at(b, 1, 0.12), at(b, m1, -depth * 0.45), at(a, m1, -depth * 0.45), top, top, mid, mid, 16)
          quad(B, sk, at(a, m1, -depth * 0.45), at(b, m1, -depth * 0.45), at(b, 0.8, -depth), at(a, 0.8, -depth), mid, mid, low, low, 16)
        end
      end
    end
  end
  B.ring = ring
  return B
end

-- the broken lip of a cell: rock chunks along its closed edges (depth-tested)
function M.rimBuf(sk, seed, open)
  local B = Models.buf()
  local h = 12
  for _, e in ipairs({ "n", "e", "s", "w" }) do
    if not open[e] then
      for k = 0, 4 do
        local t = -h + 2.4 + k * (2 * h - 4.8) / 4 + (hash(seed, k, e:byte()) - 0.5) * 2.5
        local off = h + 1.6 + hash(seed, k, 11) * 2.2
        local x, z
        if e == "n" then x, z = t, -off elseif e == "s" then x, z = t, off elseif e == "e" then x, z = off, t else x, z = -off, t end
        local s = 1.2 + 1.6 * hash(seed, k, e:byte() + 3)
        chunk(B, sk, x, 0, z, s, seed * 31 + k * 7 + e:byte(), { 220, 208, 194 })
      end
    end
  end
  return B
end

-- a filled cell: the boulder's crown flush in the floor, a ring of broken rubble round it
function M.fillBuf(sk, seed)
  local B = Models.buf()
  local R = M.BOULDER_R
  local lat, lon = 4, 20
  local P = {}
  for i = 0, lat do
    P[i] = {}
    local th = i / lat * 0.62
    for j = 0, lon do
      local ph = (j % lon) / lon * 2 * pi
      local lump = 1 + 0.08 * (hash(seed, i, j % lon) - 0.5)
      P[i][j] = { sin(th) * sin(ph) * R * lump, 0.15 + (cos(th) - cos(0.62)) * R * 0.32, sin(th) * cos(ph) * R * lump, i, j / lon }
    end
  end
  for i = 0, lat - 1 do
    for j = 0, lon - 1 do
      local a, b, c, d = P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]
      local function col(p) local k = 0.95 - p[4] * 0.06; return { 226 * k, 220 * k, 210 * k, 255 } end
      tri3(B, sk, a, c, b, col(a), col(c), col(b), 18)
      tri3(B, sk, a, d, c, col(a), col(d), col(c), 18)
    end
  end
  for k = 1, 14 do
    local a = k / 14 * 2 * pi + hash(seed, k) * 0.3
    local r = R + 0.6 + hash(seed, k, 2) * 2.2
    chunk(B, sk, sin(a) * r, 0, cos(a) * r, 0.9 + hash(seed, k, 4) * 1.5, seed * 17 + k, { 200, 188, 172 })
  end
  return B
end

-- a STEP site's ledge face (local frame: the ledge toward +z, its face at z = 12; width w, height hh)
function M.ledgeBuf(sk, seed, w, hh)
  local B = Models.buf()
  w = w or 48
  local hw = w / 2
  local zf = 11.7
  local rock = { 214, 200, 184, 255 }
  local dark = { 120, 108, 96, 255 }
  -- the face (strata bands), the gap's dark recess in the middle (x -11..11, below the hanging tread)
  local bands = math.max(2, floor(hh / 5))
  for k = 0, bands - 1 do
    local y0, y1 = hh * k / bands, hh * (k + 1) / bands
    local c = (k % 2 == 0) and rock or shade(rock, 0.88)
    for _, seg in ipairs({ { -hw, -11 }, { 11, hw } }) do
      quad(B, sk, { seg[1], y0, zf }, { seg[2], y0, zf }, { seg[2], y1, zf }, { seg[1], y1, zf }, shade(c, 0.8), shade(c, 0.8), c, c, 14)
    end
  end
  -- the recess: where the stair stood - dark, rough, stepped back into the ledge
  local REC = { 44, 38, 34, 255 }
  quad(B, sk, { -11, 0, zf + 5 }, { 11, 0, zf + 5 }, { 11, hh - 4, zf + 5 }, { -11, hh - 4, zf + 5 }, REC, REC, shade(REC, 1.6), shade(REC, 1.6), 12)
  quad(B, sk, { -11, 0, zf }, { -11, 0, zf + 5 }, { -11, hh - 4, zf + 5 }, { -11, hh - 4, zf }, dark, REC, REC, dark, 12)
  quad(B, sk, { 11, 0, zf + 5 }, { 11, 0, zf }, { 11, hh - 4, zf }, { 11, hh - 4, zf + 5 }, REC, dark, dark, REC, 12)
  quad(B, sk, { -11, 0.05, zf }, { 11, 0.05, zf }, { 11, 0.05, zf + 5 }, { -11, 0.05, zf + 5 }, REC, REC, REC, REC, 12)
  -- the pale broken lip along the top edge
  for k = 0, 7 do
    local x0, x1 = -hw + w * k / 8, -hw + w * (k + 1) / 8
    local j = hash(seed, k) * 1.4
    local LIP = { 246, 236, 220, 255 }
    quad(B, sk, { x0, hh - 0.8 - j, zf - 0.9 }, { x1, hh - 0.8 - j, zf - 0.9 }, { x1, hh + 0.5, zf - 0.9 }, { x0, hh + 0.5, zf - 0.9 }, shade(LIP, 0.85), shade(LIP, 0.85), LIP, LIP, 10)
    quad(B, sk, { x0, hh + 0.5, zf - 0.9 }, { x1, hh + 0.5, zf - 0.9 }, { x1, hh + 0.5, zf + 1.5 }, { x0, hh + 0.5, zf + 1.5 }, LIP, LIP, LIP, LIP, 10)
  end
  -- the stair's last tread, hanging from the lip over the gap (broken off unevenly)
  local T = { 232, 220, 204, 255 }
  local tz0, ty = zf - 6, hh - 3.5
  quad(B, sk, { -9, hh + 0.3, tz0 }, { 9, hh + 0.3, tz0 }, { 9, hh + 0.3, zf }, { -9, hh + 0.3, zf }, T, T, T, T, 10)
  for k = 0, 5 do
    local x0, x1 = -9 + 3 * k, -9 + 3 * (k + 1)
    local jy = ty - hash(seed, k, 21) * 2.5
    quad(B, sk, { x0, jy, tz0 }, { x1, jy, tz0 }, { x1, hh + 0.3, tz0 }, { x0, hh + 0.3, tz0 }, shade(T, 0.7), shade(T, 0.7), T, T, 10)
  end
  -- the fallen treads either side of the gap (the slot itself stays clear for the boulder)
  for k = 1, 9 do
    local side = (k % 2 == 0) and 1 or -1
    local x = side * (13 + hash(seed, k, 31) * 8)
    local z = -8 + hash(seed, k, 32) * 18
    chunk(B, sk, x, 0, z, 1.4 + hash(seed, k, 33) * 2.2, seed * 13 + k, { 222, 210, 194 })
  end
  return B
end

-- ---- the HOLE: the room's floor is one opaque surface, so a pit's opening is "cut" in the DEPTH buffer each frame -
-- its outline projected to the screen and drawn there with the colour writes off and the depth pushed to the far
-- plane (love's own 2D transform, a tiny shader that only moves z); the pit's walls and floor then draw with the
-- normal depth test: seen through the opening, hidden by the floor everywhere else (no stencil buffer needed)
M.HOLE_GLSL = [[
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
  p.z = p.w * 0.99995;
  return p;
}
]]
function M.holeShader()
  if M._holeSh == nil then
    local ok, sh = pcall(love.graphics.newShader, M.HOLE_GLSL)
    M._holeSh = ok and sh or false
    if not ok then M.stats.err = "hole shader: " .. tostring(sh) end
  end
  return M._holeSh or nil
end
-- draw the opening of a pit actor `a` (its model's ring, local x / z) into the depth buffer of the bound canvas
function M.drawHole(a, vp)
  local g = love.graphics
  local ring = a and a.m and a.m.ring
  if not (ring and vp) then return false end
  local cv = g.getCanvas()
  local w, h
  if type(cv) == "table" then cv = cv[1] end
  if cv and cv.getDimensions then w, h = cv:getDimensions() else w, h = g.getDimensions() end
  local P = require("src.colosseum.plus.hm.HmAnim").project
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  local pts = {}
  for _, q in ipairs(ring) do
    -- (FieldActor:world(): x' = c x + s z, z' = -s x + c z)
    local wx, wz = a.x + c * q[1] + s * q[2], a.z - s * q[1] + c * q[2]
    local sx, sy = P(vp, wx, (a.y or 0) + 0.13, wz, w, h)
    if not sx then return false end
    pts[#pts + 1] = { sx, sy }
  end
  local sh = M.holeShader()
  if not sh then return false end
  local verts = {}
  local cx, cy = 0, 0
  for _, p in ipairs(pts) do cx, cy = cx + p[1] / #pts, cy + p[2] / #pts end
  for i = 1, #pts do
    local p1, p2 = pts[i], pts[i % #pts + 1]
    verts[#verts + 1] = { cx, cy }; verts[#verts + 1] = { p1[1], p1[2] }; verts[#verts + 1] = { p2[1], p2[2] }
  end
  local mesh = M._holeMesh
  if not mesh or mesh:getVertexCount() ~= #verts then mesh = g.newMesh(#verts, "triangles", "stream"); M._holeMesh = mesh end
  mesh:setVertices(verts)
  g.push("all")
  g.origin()
  g.setShader(sh)
  g.setColorMask(false, false, false, false)
  g.setDepthMode("always", true)
  g.draw(mesh)
  g.pop()
  M.stats.holes = (M.stats.holes or 0) + 1
  return true
end

-- ---- models (cached per field / room; textured when the room has a dress) ---------------------------------------------
function M.model(f, key, build, zAlways, stone) -- smash2: + stone, a skin of the caller's own
  f = f or {}
  if f.hmModelsRoom ~= f.room then f.hmModels = nil; f.hmModelsRoom = f.room end
  f.hmModels = f.hmModels or {}
  local sk = stone or M.skin(f)
  local k = "s34L/" .. key .. "@" .. tostring(sk and sk.tex or "-") .. tostring(f.texCache)
  if f.hmModels[k] then return f.hmModels[k] end
  local B = build(sk)
  if B.n == 0 then return nil end
  local lo, hi = Models.bounds(B)
  local mesh, why
  if sk then
    local ok, m2 = pcall(function()
      local Cmdl = require("src.colosseum.CmdlFormat")
      local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = sk.tex, wrapS = 0, wrapT = 0 } },
        B.extra and { verts = B.extra.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } or nil } }, -- smash2: + a part in plain colours (a crack's lines)
        function(t) return t and t.name or nil end)
      return require("src.colosseum.render.CmdlMesh").fromBytes(bytes, f.texCache)
    end)
    if ok and m2 then mesh = m2; M.stats.skinned = M.stats.skinned + 1 else why = tostring(m2); M.stats.err = why end
  end
  if not mesh then
    -- no dress / no cache: vertex colours only (the texture coordinates are ignored)
    mesh, why = Models.mesh(B)
    M.stats.plain = M.stats.plain + 1
  end
  if mesh and zAlways then
    -- drawn over the room's floor (a hole the floor cannot show): no depth test, depth written (render/CmdlMesh's
    -- per-part zRec - models r14)
    for _, p in ipairs(mesh.parts or {}) do p.zRec, p.zFunc, p.zWrite = true, "always", true end
  end
  M.stats.built = M.stats.built + 1
  local m = { rec = { file = "plus_hm:" .. k, name = "plus_hm:" .. k, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS },
    mesh = mesh, err = why, clips = {}, speeds = {}, tris = B.n / 36, ring = B.ring }
  f.hmModels[k] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2
  return m
end

local function seedOf(s) local n = 0; for i = 1, #tostring(s) do n = (n * 31 + tostring(s):byte(i)) % 9973 end; return n + 1 end
M.seedOf = seedOf
function M.boulder(f, id) local sd = seedOf(id); return M.model(f, "boulder/" .. sd, function(sk) return M.boulderBuf(sk, sd) end, nil, require("src.colosseum.plus.hm.SmashRock").stone(f)) end -- smash2: + a stone where the room has none (was plain grey)
local function openKey(o) return (o.n and "n" or "") .. (o.e and "e" or "") .. (o.s and "s" or "") .. (o.w and "w" or "") end
function M.pit(f, id, open) local sd = seedOf(id); return M.model(f, "pit/" .. sd .. "/" .. openKey(open), function(sk) return M.pitBuf(sk, sd, open) end) end
function M.rim(f, id, open) local sd = seedOf(id); return M.model(f, "rim/" .. sd .. "/" .. openKey(open), function(sk) return M.rimBuf(sk, sd, open) end) end
function M.fill(f, id) local sd = seedOf(id); return M.model(f, "fill/" .. sd, function(sk) return M.fillBuf(sk, sd) end) end
function M.ledge(f, id, w, h) local sd = seedOf(id); return M.model(f, ("ledge/%d/%d/%d"):format(sd, w or 48, h or 16), function(sk) return M.ledgeBuf(sk, sd, w, h) end) end

return M
