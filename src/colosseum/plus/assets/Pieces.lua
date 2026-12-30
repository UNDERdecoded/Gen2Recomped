-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 1): the RUN-TIME PIECE CUTTER (COLOSSEUM_PLUS.md 17).
--
-- A "piece" is one object of a disc room (a palm, a crate stack, a lamp post, a fence run) that a
-- + room can place on its own, like a prop. NOTHING of the disc is in the repo: a piece is a CUT
-- DEFINITION (plain Lua data in assets/catalog/<theme>.lua: the source room's name, a box, optional
-- material numbers, a pivot, a scale, a collision shape, tags) and the cut is made here AT RUN TIME
-- from the player's own imported cache (the room's .cmdl), into memory only.
--
-- Colosseum's rooms are ONE static mesh each (the importer bakes every joint into one .cmdl, one
-- draw range per material, the room's textures one packed atlas), so a cut works on triangles:
--   * ISLANDS: the room's triangles are grouped into connected pieces of geometry (triangles that
--     share a vertex POSITION - the .cmdl splits vertices at UV / colour seams, positions do not);
--   * pick = "islands" (default): every island whose bounds lie inside the def's box (+ tol) -
--     the floor, walls and anything that runs out of the box are left behind;
--   * pick = "tris": every triangle whose centroid lies inside the box (for objects welded to the
--     room's ground mesh); mats = { material numbers } narrows either pick; drop = { boxes } removes;
--   * the cut is moved so its PIVOT ("base" = the bottom centre, "center", or a room point) is the
--     origin, turned by `yaw` (degrees) and scaled, and written as a small static .cmdl in memory
--     (the room's own vertex colours = its baked light, its materials, its atlas textures by name,
--     its TEV colour stages), which the field draws like any disc model.
-- Instancing: one cut per (piece, scale) per field (field.models), shared by every placement.

local Cmdl = require("src.colosseum.CmdlFormat")

local P = {}
P.VERSION = 2             -- bump when the cut changes (the in-memory key carries it) -- polish12: `also` selections (2)
P.TOL = 0.3               -- default box tolerance (u) for islands
P.MAX_ROOMS = 6           -- parsed rooms kept (each ~2-8 MB of arrays while kept)
P.stats = { cuts = 0, rooms = 0, cutMs = 0, roomMs = 0, misses = 0 }

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

local floor, byte, char = math.floor, string.byte, string.char
local min, max, huge = math.min, math.max, math.huge

local function u32le(v) v = v % 4294967296; return char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256) end
local function u32at(s, o) local a, b, c, d = byte(s, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216 end
local F32U = hasFfi and ffi.new("union { float f; uint8_t b[4]; }") or nil
local function f32le(x)
  if F32U then F32U.f = x; return char(F32U.b[0], F32U.b[1], F32U.b[2], F32U.b[3]) end
  -- (no FFI: plain IEEE pack)
  if x == 0 then return "\0\0\0\0" end
  local s = 0
  if x < 0 then s, x = 1, -x end
  local m, e = math.frexp(x)
  m = (m * 2 - 1) * 8388608; e = e + 126
  local v = s * 2147483648 + e * 8388608 + floor(m + 0.5)
  return u32le(v)
end
local function f32at(s, o)
  if F32U then local a, b, c, d = byte(s, o + 1, o + 4); F32U.b[0], F32U.b[1], F32U.b[2], F32U.b[3] = a, b, c, d; return F32U.f end
  local v = u32at(s, o)
  local sgn = v >= 2147483648 and -1 or 1
  local e = floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return 0 end
  return sgn * math.ldexp(1 + m / 8388608, e - 127)
end
P.f32at, P.f32le = f32at, f32le

-- ---- a room's geometry: positions, triangles, islands --------------------------------------------
-- bytes: an uncompressed .cmdl. -> geo { m (CmdlFormat.parse), nv, nt, pos(i) , tri(t) , triMat, island, islands }
function P.geo(bytes)
  local m, err = Cmdl.parse(bytes)
  if not m then return nil, err end
  local t0 = os.clock()
  local nv, nt = m.vertexCount, floor(m.indexCount / 3)
  local g = { m = m, bytes = bytes, nv = nv, nt = nt }
  -- positions (and the index buffer) as arrays
  local px, py, pz, ix
  if hasFfi then
    local base = ffi.cast("const uint8_t*", bytes)
    local vf = ffi.cast("const float*", base + m.vertexOffset)
    px, py, pz = ffi.new("float[?]", nv), ffi.new("float[?]", nv), ffi.new("float[?]", nv)
    for v = 0, nv - 1 do px[v], py[v], pz[v] = vf[v * 7], vf[v * 7 + 1], vf[v * 7 + 2] end
    ix = ffi.new("uint32_t[?]", nt * 3)
    if m.indexSize == 2 then
      local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
      for k = 0, nt * 3 - 1 do ix[k] = i16[k] end
    else
      local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
      for k = 0, nt * 3 - 1 do ix[k] = i32[k] end
    end
  else
    px, py, pz, ix = {}, {}, {}, {}
    for v = 0, nv - 1 do
      local o = m.vertexOffset + v * 28
      px[v], py[v], pz[v] = f32at(bytes, o), f32at(bytes, o + 4), f32at(bytes, o + 8)
    end
    for k = 0, nt * 3 - 1 do
      local o = m.indexOffset + k * m.indexSize
      ix[k] = m.indexSize == 2 and (byte(bytes, o + 1) + byte(bytes, o + 2) * 256) or u32at(bytes, o)
    end
  end
  g.px, g.py, g.pz, g.ix = px, py, pz, ix
  -- each triangle's material (1-based)
  local triMat = hasFfi and ffi.new("uint16_t[?]", nt) or {}
  for mi, mat in ipairs(m.materials) do
    local t1 = floor(mat.first / 3)
    for t = t1, t1 + floor(mat.count / 3) - 1 do if t < nt then triMat[t] = mi end end
  end
  g.triMat = triMat
  -- position ids: vertices with the same position (bytes 0..11 of the vertex) are one point
  local pid = hasFfi and ffi.new("int32_t[?]", nv) or {}
  local seen, np = {}, 0
  for v = 0, nv - 1 do
    local o = m.vertexOffset + v * 28
    local key = bytes:sub(o + 1, o + 12)
    local id = seen[key]
    if not id then id = np; np = np + 1; seen[key] = id end
    pid[v] = id
  end
  seen = nil
  -- union-find over position ids, joined by triangles
  local parent = hasFfi and ffi.new("int32_t[?]", np) or {}
  for i = 0, np - 1 do parent[i] = i end
  local function find(a)
    local r = a
    while parent[r] ~= r do r = parent[r] end
    while parent[a] ~= r do local nx = parent[a]; parent[a] = r; a = nx end
    return r
  end
  for t = 0, nt - 1 do
    local a, b, c = find(pid[ix[t * 3]]), find(pid[ix[t * 3 + 1]]), find(pid[ix[t * 3 + 2]])
    if a ~= b then parent[b] = a end
    c = find(c); a = find(a)
    if a ~= c then parent[c] = a end
  end
  -- islands: per triangle the root; bounds / counts / materials per island
  local island = hasFfi and ffi.new("int32_t[?]", nt) or {}
  local byRoot, islands = {}, {}
  for t = 0, nt - 1 do
    local r = find(pid[ix[t * 3]])
    local isl = byRoot[r]
    if not isl then
      isl = { n = 0, bmin = { huge, huge, huge }, bmax = { -huge, -huge, -huge }, mats = {} }
      islands[#islands + 1] = isl
      isl.index = #islands
      byRoot[r] = isl
    end
    island[t] = isl.index
    isl.n = isl.n + 1
    local mi = triMat[t]
    isl.mats[mi] = (isl.mats[mi] or 0) + 1
    local bn, bx = isl.bmin, isl.bmax
    for k = 0, 2 do
      local v = ix[t * 3 + k]
      local x, y, z = px[v], py[v], pz[v]
      if x < bn[1] then bn[1] = x end; if y < bn[2] then bn[2] = y end; if z < bn[3] then bn[3] = z end
      if x > bx[1] then bx[1] = x end; if y > bx[2] then bx[2] = y end; if z > bx[3] then bx[3] = z end
    end
  end
  g.island, g.islands = island, islands
  g.ms = (os.clock() - t0) * 1000
  return g
end

-- ---- selecting a def's triangles -------------------------------------------------------------------
local function inBox(b, x, y, z, tol)
  return x >= b[1] - tol and y >= b[2] - tol and z >= b[3] - tol and x <= b[4] + tol and y <= b[5] + tol and z <= b[6] + tol
end
P.inBox = inBox

local function setOf(list)
  if type(list) ~= "table" then return nil end
  local s = {}
  for _, v in ipairs(list) do s[v] = true end
  return next(s) and s or nil
end

-- -> list of triangle numbers (0-based), sorted by material
function P.select(g, def)
  local box = def.box
  if type(box) ~= "table" or #box ~= 6 then return nil, "a piece needs box = { x0, y0, z0, x1, y1, z1 }" end
  local tol = def.tol or P.TOL
  local mats, dropMats = setOf(def.mats), setOf(def.dropMats)
  local drop = def.drop
  local px, py, pz, ix = g.px, g.py, g.pz, g.ix
  local keepIsland
  if (def.pick or "islands") == "islands" then
    keepIsland = {}
    for _, isl in ipairs(g.islands) do
      local bn, bx = isl.bmin, isl.bmax
      if inBox(box, bn[1], bn[2], bn[3], tol) and inBox(box, bx[1], bx[2], bx[3], tol) then
        if not (def.minTris and isl.n < def.minTris) then keepIsland[isl.index] = true end
      end
    end
  end
  local out = {}
  for t = 0, g.nt - 1 do
    local mi = g.triMat[t]
    if (not mats or mats[mi]) and not (dropMats and dropMats[mi]) then
      local a, b, c = ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]
      local cx, cy, cz = (px[a] + px[b] + px[c]) / 3, (py[a] + py[b] + py[c]) / 3, (pz[a] + pz[b] + pz[c]) / 3
      local ok
      if keepIsland then ok = keepIsland[g.island[t]] else ok = inBox(box, cx, cy, cz, 0) end
      if ok and drop then
        for _, d in ipairs(drop) do if inBox(d, cx, cy, cz, 0) then ok = false; break end end
      end
      if ok then out[#out + 1] = t end
    end
  end
  -- polish12 (user bug: borrowed sanctuary pines had no leaves): `also = { { box = { ... }, mats = { ... }, pick? } }` adds
  -- further selections to the same cut at their own positions - a pine's LEAF SPRAYS (separate 5-triangle islands of the
  -- foliage material hanging off its boughs, outside the trunk's box) travel with it
  if type(def.also) == "table" and not def._also then
    local have = {}
    for _, t in ipairs(out) do have[t] = true end
    for _, a2 in ipairs(def.also) do
      local sub = { box = a2.box, mats = a2.mats, dropMats = a2.dropMats, pick = a2.pick, tol = a2.tol or def.tol, minTris = a2.minTris, _also = true }
      for _, t in ipairs(P.select(g, sub) or {}) do if not have[t] then have[t] = true; out[#out + 1] = t end end
    end
  end
  table.sort(out, function(p, q) local mp, mq = g.triMat[p], g.triMat[q]; if mp ~= mq then return mp < mq end return p < q end)
  return out
end

-- ---- the cut: a small static .cmdl -------------------------------------------------------------------
local function rotN(b1, b2, b3, c, s)
  local nx, ny, nz = b1 / 127.5 - 1, b2 / 127.5 - 1, b3 / 127.5 - 1
  local rx, rz = c * nx + s * nz, -s * nx + c * nz
  local function q(v) v = floor(v * 127.5 + 127.5 + 0.5); return v < 0 and 0 or (v > 255 and 255 or v) end
  return q(rx), q(ny), q(rz)
end

-- league4 ZFIGHT-2 (user: "tables with cactuses ... flashing texture overlap", "and some others in the area"): a cut piece
-- carries the disc's own coplanar layers - a decal / second material laid exactly on another face of the same model
-- (the Pokemon Center / mart counters' panels, the crates' labels, a pot's base on its shelf), and an up-facing layer at
-- its very base (a fountain's pool bottom, a case's foot plate, a stand's mat) that lies exactly ON the + room's floor.
-- On the disc the draw order settles the tie; here the depth test flickers. The cut settles it the same way:
--   * every up-facing triangle at the base (within M.ZBASE of the lowest point) is lifted M.ZLIFT u;
--   * of two same-facing overlapping triangles in one plane (plus/zfight/ZScan, M.ZEPS apart at most) the LATER one (the
--     disc's later draw - the layer on top) is pushed M.ZPUSH u along its normal.
-- A fixed triangle gets vertices of its own (its neighbours do not stretch). verts = { { x, y, z, rest } } (0-based idx).
P.ZFIX = true
P.ZBASE, P.ZLIFT, P.ZEPS, P.ZPUSH = 0.06, 0.06, 0.03, 0.04
P.stats.zfix = 0
function P.zfix(verts, idx, baseY)
  if not P.ZFIX or #idx < 3 then return 0 end
  local list = {}
  for i = 1, #idx - 2, 3 do
    local a, b, c = verts[idx[i] + 1], verts[idx[i + 1] + 1], verts[idx[i + 2] + 1]
    local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local l = math.sqrt(nx * nx + ny * ny + nz * nz)
    if l > 1e-6 then
      nx, ny, nz = nx / l, ny / l, nz / l
      list[#list + 1] = { a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], nx = nx, ny = ny, nz = nz,
        d = nx * a[1] + ny * a[2] + nz * a[3], area = l / 2, rank = 0, tag = i }
    end
  end
  local push = {}
  -- (the base: the disc's winding may face either way - a horizontal triangle at the base is lifted)
  for _, t in ipairs(list) do
    if math.abs(t.ny) > 0.95 and t[2] < baseY + P.ZBASE and t[5] < baseY + P.ZBASE and t[8] < baseY + P.ZBASE then
      push[t.tag] = { 0, P.ZLIFT, 0 }
    end
  end
  local okZ, ZS = pcall(require, "src.colosseum.plus.zfight.ZScan")
  if okZ and #list > 1 then
    local e0 = ZS.EPS_D
    ZS.EPS_D = P.ZEPS
    local okS, found = pcall(ZS.scan, list, { maxPairs = 100000 })
    ZS.EPS_D = e0
    if okS then
      for _, p in ipairs(found or {}) do
        local t = p[1].tag > p[2].tag and p[1] or p[2]
        if not push[t.tag] then push[t.tag] = { t.nx * P.ZPUSH, t.ny * P.ZPUSH, t.nz * P.ZPUSH } end
      end
    end
  end
  local n = 0
  for i, o in pairs(push) do
    for k = 0, 2 do
      local v = verts[idx[i + k] + 1]
      verts[#verts + 1] = { v[1] + o[1], v[2] + o[2], v[3] + o[3], v[4] }
      idx[i + k] = #verts - 1
    end
    n = n + 1
  end
  P.stats.zfix = P.stats.zfix + n
  return n
end

-- g: P.geo; def: the piece record; opts.scale (multiplies def.scale)
-- -> bytes, info { tris, verts, mats, bmin, bmax, pivot, matMap = { [new 1-based] = source 1-based } } | nil, why
function P.cut(g, def, opts)
  opts = opts or {}
  local t0 = os.clock()
  local tris, why = P.select(g, def)
  if not tris then return nil, why end
  if #tris == 0 then return nil, "the box holds no geometry" end
  local px, py, pz, ix, bytes, m = g.px, g.py, g.pz, g.ix, g.bytes, g.m
  -- bounds of the selection (the pivot)
  local bn, bx = { huge, huge, huge }, { -huge, -huge, -huge }
  for _, t in ipairs(tris) do
    for k = 0, 2 do
      local v = ix[t * 3 + k]
      local x, y, z = px[v], py[v], pz[v]
      bn[1], bn[2], bn[3] = min(bn[1], x), min(bn[2], y), min(bn[3], z)
      bx[1], bx[2], bx[3] = max(bx[1], x), max(bx[2], y), max(bx[3], z)
    end
  end
  local pv = def.pivot or "base"
  local ox, oy, oz
  if type(pv) == "table" then ox, oy, oz = pv[1], pv[2], pv[3]
  elseif pv == "center" then ox, oy, oz = (bn[1] + bx[1]) / 2, (bn[2] + bx[2]) / 2, (bn[3] + bx[3]) / 2
  else ox, oy, oz = (bn[1] + bx[1]) / 2, bn[2], (bn[3] + bx[3]) / 2 end
  local sc = (def.scale or 1) * (opts.scale or 1)
  local yaw = math.rad(def.yaw or 0)
  local cy, sy = math.cos(yaw), math.sin(yaw)
  -- vertices used, remapped; materials one per source material with triangles
  local remap, verts, nvOut = {}, {}, 0
  local idx, mats, matMap = {}, {}, {}
  local curMat, cur
  local obn, obx = { huge, huge, huge }, { -huge, -huge, -huge }
  for _, t in ipairs(tris) do
    local mi = g.triMat[t]
    if mi ~= curMat then
      curMat = mi
      cur = { src = mi, first = #idx, count = 0 }
      mats[#mats + 1] = cur
      matMap[#mats] = mi
    end
    for k = 0, 2 do
      local v = ix[t * 3 + k]
      local nv = remap[v]
      if not nv then
        nv = nvOut
        nvOut = nvOut + 1
        remap[v] = nv
        local o = m.vertexOffset + v * 28
        local x, y, z = (px[v] - ox) * sc, (py[v] - oy) * sc, (pz[v] - oz) * sc
        if yaw ~= 0 then x, z = cy * x + sy * z, -sy * x + cy * z end
        obn[1], obn[2], obn[3] = min(obn[1], x), min(obn[2], y), min(obn[3], z)
        obx[1], obx[2], obx[3] = max(obx[1], x), max(obx[2], y), max(obx[3], z)
        local rest = bytes:sub(o + 13, o + 24) -- uv (8) + colour (4)
        local n1, n2, n3, n4 = byte(bytes, o + 25, o + 28)
        if yaw ~= 0 then n1, n2, n3 = rotN(n1, n2, n3, cy, sy) end
        verts[#verts + 1] = { x, y, z, rest .. char(n1, n2, n3, n4) } -- league4: written after the z-fight pass (P.zfix)
      end
      idx[#idx + 1] = nv
    end
    cur.count = cur.count + 3
  end
  local nFix = P.zfix(verts, idx, obn[2])
  nvOut = #verts -- (the fixed triangles got vertices of their own)
  for k, vv in ipairs(verts) do verts[k] = f32le(vv[1]) .. f32le(vv[2]) .. f32le(vv[3]) .. vv[4] end
  -- the file
  local isz = nvOut < 65536 and 2 or 4
  local nm, ntx = #mats, #m.textures
  local mtOff = Cmdl.HEADER
  local msize = m.version >= 2 and Cmdl.MATERIAL or 32
  local ntOff = mtOff + nm * Cmdl.MATERIAL
  local vOff = ntOff + ntx * 32
  local iOff = vOff + nvOut * Cmdl.STRIDE
  local mo = u32at(bytes, 0x44)
  local mt = {}
  for k, mm in ipairs(mats) do
    local so = mo + (mm.src - 1) * msize
    local raw = bytes:sub(so + 1, so + msize)
    if msize < Cmdl.MATERIAL then raw = raw .. u32le(0xFFFFFFFF) .. f32le(0) .. f32le(0) .. u32le(0) end
    mt[k] = u32le(mm.first) .. u32le(mm.count) .. raw:sub(9)
  end
  local to = u32at(bytes, 0x48)
  local names = bytes:sub(to + 1, to + ntx * 32)
  local ib = {}
  if isz == 2 then for k, v in ipairs(idx) do ib[k] = char(v % 256, floor(v / 256)) end
  else for k, v in ipairs(idx) do ib[k] = u32le(v) end end
  local header = "CMDL" .. u32le(2) .. u32le(nvOut) .. u32le(#idx) .. u32le(isz) .. u32le(nm) .. u32le(Cmdl.STRIDE) .. u32le(0)
    .. f32le(obn[1]) .. f32le(obn[2]) .. f32le(obn[3]) .. f32le(obx[1]) .. f32le(obx[2]) .. f32le(obx[3])
    .. u32le(ntx) .. u32le(vOff) .. u32le(iOff) .. u32le(mtOff) .. u32le(ntOff)
    .. u32le(0) .. u32le(0) .. u32le(0) .. u32le(0) .. u32le(0)
  header = header .. string.rep("\0", Cmdl.HEADER - #header)
  local out = header .. table.concat(mt) .. names .. table.concat(verts) .. table.concat(ib)
  local ms = (os.clock() - t0) * 1000
  P.stats.cuts = P.stats.cuts + 1
  P.stats.cutMs = P.stats.cutMs + ms
  return out, { tris = #tris, verts = nvOut, mats = nm, bmin = obn, bmax = obx, pivot = { ox, oy, oz }, matMap = matMap,
    srcMin = bn, srcMax = bx, scale = sc, ms = ms, zfix = nFix } -- league4: zfix = triangles set apart (P.zfix)
end

-- ---- collision shape of a placed piece ----------------------------------------------------------------
-- def.coll: "none" | "auto" (default) | { "cyl", r = u } | { "box", w = half x, d = half z } | { "box" } (the cut's footprint)
-- info: the cut's info (bounds after pivot / scale). -> { kind = "none" | "cyl" | "box", r?, w?, d?, h }
function P.collision(def, info, scale)
  local c = def.coll
  scale = scale or 1
  local h = info and (info.bmax[2] - info.bmin[2]) or 10
  if c == "none" or c == false then return { kind = "none", h = h } end
  if type(c) == "table" and c[1] == "cyl" then return { kind = "cyl", r = (c.r or 4) * scale, h = h } end
  if type(c) == "table" and c[1] == "boxes" then -- polish3: several boxes in the piece's own units { x0, z0, x1, z1 } (a bridge's rails, not its deck)
    local list, X0, Z0, X1, Z1 = {}, huge, huge, -huge, -huge
    for k = 2, #c do
      local b = c[k]
      local x0, z0, x1, z1 = b[1] * scale, b[2] * scale, b[3] * scale, b[4] * scale
      list[#list + 1] = { cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, w = math.abs(x1 - x0) / 2, d = math.abs(z1 - z0) / 2 }
      X0, Z0, X1, Z1 = min(X0, x0), min(Z0, z0), max(X1, x1), max(Z1, z1)
    end
    if #list == 0 then return { kind = "none", h = h } end
    return { kind = "boxes", list = list, h = h, w = (X1 - X0) / 2, d = (Z1 - Z0) / 2, cx = (X0 + X1) / 2, cz = (Z0 + Z1) / 2 }
  end
  if type(c) == "table" and c[1] == "box" then
    if not c.w and info then -- { "box" }: the cut's own footprint, a little inside
      return { kind = "box", w = max(1, (info.bmax[1] - info.bmin[1]) / 2 * 0.92), d = max(1, (info.bmax[3] - info.bmin[3]) / 2 * 0.92), h = h,
        cx = (info.bmax[1] + info.bmin[1]) / 2, cz = (info.bmax[3] + info.bmin[3]) / 2 }
    end
    return { kind = "box", w = (c.w or 4) * scale, d = (c.d or 4) * scale, h = h, cx = (c.x or 0) * scale, cz = (c.z or 0) * scale,
      r = c.road and c.road * scale or nil } -- cpcoll1: r = the one circle a ROAD gives the piece (road/RoadDecor; assets/TrueColl)
  end
  -- auto: a cylinder inside the footprint (a palm's crown does not block, its trunk does: set r)
  if not info then return { kind = "cyl", r = 4, h = h } end
  local w, d = (info.bmax[1] - info.bmin[1]) / 2, (info.bmax[3] - info.bmin[3]) / 2
  return { kind = "cyl", r = max(1, min(40, min(w, d) * 0.85)), h = h }
end

-- a box collider in the room's XZ for a placement at (x, z) turned by f degrees -> { x0, z0, x1, z1 }
function P.boxAt(cs, x, z, f)
  local r = math.rad(f or 0)
  local c, s = math.cos(r), math.sin(r)
  local x0, z0, x1, z1 = huge, huge, -huge, -huge
  for _, k in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
    local lx, lz = (cs.cx or 0) + k[1] * cs.w, (cs.cz or 0) + k[2] * cs.d
    -- FieldActor:world() = T * Ry(f): x' = c x + s z, z' = -s x + c z
    local wx, wz = x + c * lx + s * lz, z - s * lx + c * lz
    x0, z0, x1, z1 = min(x0, wx), min(z0, wz), max(x1, wx), max(z1, wz)
  end
  return { x0, z0, x1, z1 }
end

-- ---- the KIT picker hand-off: a cut def from a material's UV rectangle ---------------------------------
-- g: P.geo; mat: 1-based material; uv = { u0, v0, u1, v1 } (0..1, the picker's island / rectangle).
-- The triangles of `mat` whose UV centre (wrapped into 0..1) lies in the rectangle are the object; when
-- their geometric islands are small (a prop of its own) the def picks those islands, else (welded to the
-- room's mesh) it picks the triangles of `mat` inside their bounds. -> def { box, pick, mats }, stats | nil, why
P.HANDOFF_ISLAND_MAX = 300
P.HANDOFF_MAX_EXTENT = 400
function P.fromUv(g, mat, uv)
  local m, bytes = g.m, g.bytes
  local px, py, pz, ix = g.px, g.py, g.pz, g.ix
  local hit, isl = 0, {}
  local bn, bx = { huge, huge, huge }, { -huge, -huge, -huge }
  for t = 0, g.nt - 1 do
    if g.triMat[t] == mat then
      local su, sv = 0, 0
      for k = 0, 2 do
        local o = m.vertexOffset + ix[t * 3 + k] * 28 + 12
        su, sv = su + f32at(bytes, o), sv + f32at(bytes, o + 4)
      end
      su, sv = su / 3, sv / 3
      su, sv = su - floor(su), sv - floor(sv)
      if su >= uv[1] and su <= uv[3] and sv >= uv[2] and sv <= uv[4] then
        hit = hit + 1
        isl[g.island[t]] = true
        for k = 0, 2 do
          local v = ix[t * 3 + k]
          bn[1], bn[2], bn[3] = min(bn[1], px[v]), min(bn[2], py[v]), min(bn[3], pz[v])
          bx[1], bx[2], bx[3] = max(bx[1], px[v]), max(bx[2], py[v]), max(bx[3], pz[v])
        end
      end
    end
  end
  if hit == 0 then return nil, "no triangle of material " .. tostring(mat) .. " uses that rectangle" end
  if max(bx[1] - bn[1], bx[3] - bn[3]) > P.HANDOFF_MAX_EXTENT then
    return nil, ("that rectangle is used across %d u of the room (a ground / wall texture): pick a smaller island"):format(floor(max(bx[1] - bn[1], bx[3] - bn[3])))
  end
  -- small islands: the whole objects they belong to
  local ib, ix2 = { huge, huge, huge }, { -huge, -huge, -huge }
  local small = true
  for i in pairs(isl) do
    local it = g.islands[i]
    if max(it.bmax[1] - it.bmin[1], it.bmax[3] - it.bmin[3]) > P.HANDOFF_ISLAND_MAX then small = false; break end
    for k = 1, 3 do ib[k] = min(ib[k], it.bmin[k]); ix2[k] = max(ix2[k], it.bmax[k]) end
  end
  local function r1(v) return floor(v * 10 + 0.5) / 10 end
  if small then
    return { box = { r1(ib[1] - 0.2), r1(ib[2] - 0.2), r1(ib[3] - 0.2), r1(ix2[1] + 0.2), r1(ix2[2] + 0.2), r1(ix2[3] + 0.2) }, pick = "islands" }, { tris = hit }
  end
  return { box = { r1(bn[1] - 0.1), r1(bn[2] - 0.1), r1(bn[3] - 0.1), r1(bx[1] + 0.1), r1(bx[2] + 0.1), r1(bx[3] + 0.1) }, pick = "tris", mats = { mat } }, { tris = hit }
end

-- ---- run time: rooms from the player's cache --------------------------------------------------------
P.rooms = {}       -- [room name] = geo (LRU of P.MAX_ROOMS)
P.order = {}

local function roomRec(index, name)
  for _, r in ipairs(index and index.rooms or {}) do if r.name == name then return r end end
  return nil
end
P.roomRec = roomRec

-- cache: ColosseumCache (read), index: the import index -> geo | nil, why
function P.roomGeo(cache, index, name)
  local g = P.rooms[name]
  if g then return g end
  local rec = roomRec(index, name)
  if not (rec and rec.file) then return nil, "room " .. tostring(name) .. " is not in the cache" end
  local stored = cache:read(rec.file)
  if not stored then return nil, "room " .. name .. ": missing " .. rec.file end
  local bytes, err = Cmdl.decompress(stored)
  if not bytes then return nil, err end
  local t0 = os.clock()
  local geo, gerr = P.geo(bytes)
  if not geo then return nil, gerr end
  geo.rec = rec
  P.stats.rooms = P.stats.rooms + 1
  P.stats.roomMs = P.stats.roomMs + (os.clock() - t0) * 1000
  P.rooms[name] = geo
  P.order[#P.order + 1] = name
  while #P.order > P.MAX_ROOMS do
    local old = table.remove(P.order, 1)
    P.rooms[old] = nil
  end
  return geo
end

function P.flush() P.rooms, P.order = {}, {} end

-- the TEV colour stages of the source room's materials, moved onto the cut's materials
local function attachTev(cache, rec, mesh, matMap)
  local ok = pcall(function()
    local TC = require("src.colosseum.models.TevColor")
    if TC.OFF then return end
    local TI = require("src.colosseum.models.TevImport")
    local path = rec.tev or TC.pathFor(rec.file)
    local b = path and cache:read(path)
    if type(b) ~= "string" then mesh.tevParts = 0; return end
    local entries = TI.parse(b)
    local inv = {}
    for newIx, src in pairs(matMap) do inv[src] = newIx end
    local moved = {}
    for _, e in ipairs(entries or {}) do
      local n = inv[e.mat]
      if n then moved[#moved + 1] = { mat = n, layer = e.layer, bytes = e.bytes } end
    end
    mesh.tevParts = nil
    TC.attachEntries(mesh, moved)
  end)
  return ok
end

-- field: the running field (cache, index, texCache, models); ref "theme.id"; scale (placement)
-- -> m (FieldActor.model's shape) | nil, why
function P.fieldModel(field, ref, scale, content, e)
  local Catalog = require("src.colosseum.plus.assets.Catalog")
  local def, theme = Catalog.get(ref)
  if not def then P.stats.misses = P.stats.misses + 1; return nil, "no piece " .. tostring(ref) end
  scale = scale or 1
  field.models = field.models or {}
  -- assets round 2: a BUILDING KIT piece (original geometry, the town's atlas by reference; e.kit overrides)
  if def.kit then return require("src.colosseum.plus.assets.BuildKit").fieldModel(field, ref, def, theme, scale, e) end
  if def.disc and not P.NO_DISC then
    -- assets round 4 (DISC FIRST): the game's own model, cut by reference under the original's id; the .glb only when
    -- the cut cannot be made (17.16)
    local ddef, dwhy = Catalog.discDef(def)
    local m, why
    if ddef then m, why = P.cutModel(field, ref, ddef, theme, scale) end
    if m then m.piece.discFor = def.model; return m end
    P.stats.discFallback = (P.stats.discFallback or 0) + 1
    if not def.model then return nil, why or dwhy end
  end
  if def.model then
    -- an ORIGINAL model of the library (Blender .glb through PlusModelImport, its own scale)
    local MI = require("src.colosseum.plus.PlusModelImport")
    local okM, m, mwhy = pcall(MI.fieldModel, field, def.model, content or P.content)
    if not okM then return nil, tostring(m) end
    if not m then return nil, mwhy end
    if def.lit ~= true then m.rec.lights = nil end -- drawn like the disc pieces: the light is baked into the vertex colours
    if not m.piece then
      local info = { bmin = m.rec.bmin or { -4, 0, -4 }, bmax = m.rec.bmax or { 4, 8, 4 } }
      m.piece = { def = def, info = info, coll = P.collision(def, info, 1), original = true }
      pcall(require("src.colosseum.plus.assets.CollFit").attach, m.piece, ref, m.rec.cmdl1) -- collfit1: its outline
      m.rec.cmdl1 = nil
    end
    if m.mesh and not m.zf2 then m.zf2 = true; pcall(function() local b0, b1 = m.rec.bmin, m.rec.bmax; require("src.colosseum.plus.zfight.ZBias").piece(m.mesh, b0 and b1 and b1[2] - b0[2] or 99) end) end -- cpzf2: our own models have a depth rank too
    return m
  end
  return P.cutModel(field, ref, def, theme, scale)
end

-- the cut of a disc piece def as a field model (shared per (ref, scale) in field.models) -> m | nil, why
function P.cutModel(field, ref, def, theme, scale)
  field.models = field.models or {}
  local key = ("piece:%s@%g/v%d"):format(ref, scale, P.VERSION)
  local hit = field.models[key]
  if hit and hit.tc == field.texCache then return hit end -- (a model made with an older TexCache would draw released images)
  local room = def.room or theme.room
  local g, why, bytes, info -- obuild3
  local okS3, S3 = pcall(require, "src.colosseum.plus.assets.PieceStore3") -- obuild3: a cut already made from this cache (kept in the player's save folder, or fresh from the worker) needs no room
  if okS3 and S3.ON then local okG, b3, i3, rec3 = pcall(S3.get, P, field, ref, def, room, scale); if okG and b3 then bytes, info, g = b3, i3, { rec = rec3 } end end
  if not bytes then
  g, why = P.roomGeo(field.cache, field.index, room)
  if not g then return nil, why end
  bytes, info = P.cut(g, def, { scale = scale })
  if not bytes then return nil, ref .. ": " .. tostring(info) end
  if okS3 and S3.ON then pcall(S3.put, P, field, ref, def, room, scale, bytes, info) end -- obuild3
  end
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local mesh, merr = CmdlMesh.fromBytes(bytes, field.texCache)
  if mesh then attachTev(field.cache, g.rec, mesh, info.matMap) end
  if mesh then pcall(function() require("src.colosseum.plus.polish.PieceAnimA").attach(field, g.rec, mesh, info.matMap) end) end -- polishA: the cut keeps its source materials' animation (the fountain's water, the roof cascade; plus/polish/PieceAnimA)
  if mesh then pcall(function() require("src.colosseum.models.TexAlpha").attach(mesh) end) end -- polish12 (user bug: the sanctuary pines lost their needles elsewhere): the base maps' ALPHAMAP rule, as CmdlMesh.load gives the home room (models/TexAlpha) - without it an opaque part was cut below texel alpha 0.3
  if mesh and def.twoSided then for _, pt in ipairs(mesh.parts or {}) do pt.cull = 0 end end -- offroad1 (user bug: "some of the big trees don't have their leaves"): a piece whose foliage plates are single-sided (the sanctuary pines' boughs / sprays, made for the disc's high camera) is drawn two-sided - from a road's low camera the plates were back faces, culled
  if mesh then pcall(function() require("src.colosseum.plus.zfight.ZBias").piece(mesh, info.bmax[2] - info.bmin[2]) end) end -- zfight1: a flat piece (rug, mat, grate) lies ON the floor: it wins the depth tie (plus/zfight/ZBias)
  if mesh then pcall(function() require("src.colosseum.render.gfx.GfxMatClass").tagPiece(ref, mesh) end) end -- gfxperf3: the Mt. Battle bushes' untextured see-through parts are foliage, not glass (render/gfx/GfxMatClass.FOLIAGE_PIECES)
  local rec = { file = key, name = key, archive = "piece", piece = ref, bmin = info.bmin, bmax = info.bmax }
  local m = { rec = rec, mesh = mesh, err = merr, clips = {}, speeds = {}, tc = field.texCache, piece = { def = def, info = info, coll = P.collision(def, info, scale) } }
  pcall(require("src.colosseum.plus.assets.CollFit").attach, m.piece, ref, bytes) -- collfit1: solid where you see it (a cut is made at the size it is drawn)
  field.models[key] = m
  return m
end

return P
