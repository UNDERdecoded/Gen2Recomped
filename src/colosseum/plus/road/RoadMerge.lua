-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 4: MERGED STATIC DECOR (the road's 450-500 draw calls, round 3's open item).
--
-- Round 3 drew every roadside / biome / seabed piece as its own field actor: one CmdlMesh draw per actor and one
-- GPU draw per material part - 300-600 pieces, ~1.4 parts each. Here the static pieces are BAKED, at the road's enter
-- (behind its held fade), into one mesh per (cell, model, reach): every copy's vertices moved by its actor's own world
-- matrix (position, facing, the actor scale) and its normals by the matrix's 3 x 3 - the static path the models agent's
-- JOBJ_INSTANCE copies use (models/Instance12: copies baked into the mesh, not drawn one by one). A merged group draws
-- like one model with an identity world: ONE draw per material part for the whole group, through CmdlMesh:draw and so
-- through every wrapper on it (Gfx variants, MatAnim, TEV stages, TexAlpha) - the copied parts keep their images,
-- diffuse, TEV / alpha fields; the per-frame light (RoadDecor.light, the dark volcanic rocks) is read from the source
-- model at draw time.
--   * cells are the terrain's own chunks (Terrain.CHUNK = 2,048 u); a group is drawn while the camera is within its
--     reach (the members' drawFar, RoadDecor.DRAW_FAR, LOW x 0.6 as RoadDecor.update) of the group's box;
--   * not merged (stay actors): skinned models, billboards, material-animated meshes, meshes with a GfxLayers uv
--     stream, an item box (RoadFinds: it opens), anything marked `noMerge`, and a model with one copy in a cell;
--   * the source vertex data is read back from the model's LÖVE mesh (Mesh:getVertex / getVertexMap) once per model;
--     the merged buffers are written through FFI into ByteData (no per-vertex Lua tables).
-- Nothing from the disc is stored: the merged meshes are built at run time from the pieces cut at run time.

local M = {}
M.ENABLED = true
M.CELL = 2048
M.MIN = 2            -- copies of a model in a cell before they are merged
M.MAX_VERTS = 60000  -- per merged mesh (uint32 indices; a bigger group is split)
M.stats = { groups = 0, merged = 0, kept = 0, verts = 0, buildMs = 0, drawn = 0, calls = 0, skipped = {} }

local function skip(why) M.stats.skipped[why] = (M.stats.skipped[why] or 0) + 1 end

-- can this actor's model be baked? (pure on the model's fields)
function M.mergeable(a)
  if a.noMerge or a.find or a.hidden == "find" then return false, "find" end
  local m = a.m
  local cm = m and m.mesh
  if not (cm and cm.mesh and cm.parts and #cm.parts > 0) then return false, "no mesh" end
  if cm.skin then return false, "skinned" end
  if cm._bill then return false, "billboard" end
  if cm.matAnim or cm._maHide then return false, "matanim" end
  if cm.gxlUvMesh then return false, "layers" end
  return true
end

-- the source geometry of a model (read back once): { n, pos, uv, col, nrm, idx }
local function source(cm)
  if cm._mergeSrc ~= nil then return cm._mergeSrc or nil end
  local ok, src = pcall(function()
    local mesh = cm.mesh
    local n = mesh:getVertexCount()
    local map = mesh:getVertexMap()
    if not map or #map == 0 then return nil end
    local v = {}
    for i = 1, n do v[i] = { mesh:getVertex(i) } end
    return { n = n, v = v, map = map }
  end)
  cm._mergeSrc = (ok and src) or false
  if not ok then M.lastError = tostring(src) end
  return cm._mergeSrc or nil
end

-- world matrix of an actor (row-major 16): FieldActor:world (or the decor's scaled override)
local function worldOf(a)
  local ok, w = pcall(a.world, a)
  if ok and type(w) == "table" then return w end
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return { c, 0, s, a.x, 0, 1, 0, a.y, -s, 0, c, a.z, 0, 0, 0, 1 }
end

-- bake one group: members = { actors } sharing a model -> a CmdlMesh-like object (world space)
function M.bake(members)
  local cm0 = members[1].m.mesh
  local src = source(cm0)
  if not src then return nil, "no source" end
  local ffi = require("ffi")
  local nv, ni = src.n * #members, #src.map * #members
  local vbd = love.data.newByteData(nv * 28)
  local fp = ffi.cast("float*", vbd:getFFIPointer())
  local bp = ffi.cast("uint8_t*", vbd:getFFIPointer())
  local bx0, by0, bz0, bx1, by1, bz1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  local function b(x) x = math.floor(x * 255 + 0.5); if x < 0 then return 0 elseif x > 255 then return 255 end return x end
  for k, a in ipairs(members) do
    local w = worldOf(a)
    local m11, m12, m13, m14 = w[1], w[2], w[3], w[4]
    local m21, m22, m23, m24 = w[5], w[6], w[7], w[8]
    local m31, m32, m33, m34 = w[9], w[10], w[11], w[12]
    local base = (k - 1) * src.n
    for i = 1, src.n do
      local s = src.v[i]
      local x, y, z = s[1], s[2], s[3]
      local wx = m11 * x + m12 * y + m13 * z + m14
      local wy = m21 * x + m22 * y + m23 * z + m24
      local wz = m31 * x + m32 * y + m33 * z + m34
      if wx < bx0 then bx0 = wx end; if wx > bx1 then bx1 = wx end
      if wy < by0 then by0 = wy end; if wy > by1 then by1 = wy end
      if wz < bz0 then bz0 = wz end; if wz > bz1 then bz1 = wz end
      local o = (base + i - 1) * 7
      fp[o], fp[o + 1], fp[o + 2] = wx, wy, wz
      fp[o + 3], fp[o + 4] = s[4] or 0, s[5] or 0
      local ob = o * 4 + 20
      bp[ob], bp[ob + 1], bp[ob + 2], bp[ob + 3] = b(s[6] or 1), b(s[7] or 1), b(s[8] or 1), b(s[9] or 1)
      -- the normal: unpacked (0..1 -> -1..1), turned by the 3 x 3, renormalised, packed again
      local nx, ny, nz = (s[10] or 0.5) * 2 - 1, (s[11] or 1) * 2 - 1, (s[12] or 0.5) * 2 - 1
      local tx, ty, tz = m11 * nx + m12 * ny + m13 * nz, m21 * nx + m22 * ny + m23 * nz, m31 * nx + m32 * ny + m33 * nz
      local l = math.sqrt(tx * tx + ty * ty + tz * tz)
      if l > 1e-6 then tx, ty, tz = tx / l, ty / l, tz / l end
      bp[ob + 4], bp[ob + 5], bp[ob + 6], bp[ob + 7] = b(tx * 0.5 + 0.5), b(ty * 0.5 + 0.5), b(tz * 0.5 + 0.5), b(s[13] or 1)
    end
  end
  -- indices part by part (every copy of part 1, then every copy of part 2 ...): one draw range per part
  local ibd = love.data.newByteData(ni * 4)
  local ip = ffi.cast("uint32_t*", ibd:getFFIPointer())
  local parts = {}
  local w = 0
  local map = src.map
  local ordered = {}
  for _, p in ipairs(cm0.parts) do ordered[#ordered + 1] = p end
  table.sort(ordered, function(x, y) return x.first < y.first end)
  for _, p in ipairs(ordered) do
    local first = w
    for k = 1, #members do
      local off = (k - 1) * src.n
      for j = p.first, p.first + p.count - 1 do
        ip[w] = map[j] - 1 + off
        w = w + 1
      end
    end
    local np = {}
    for key, val in pairs(p) do np[key] = val end
    np.first, np.count, np.src = first + 1, w - first, p
    np.centroid, np.depth = nil, nil
    parts[#parts + 1] = np
  end
  local mesh = love.graphics.newMesh(require("src.colosseum.render.CmdlMesh").FORMAT, nv, "triangles", "static")
  mesh:setVertices(vbd)
  mesh:setVertexMap(ibd, "uint32")
  vbd:release(); ibd:release()
  -- keep CmdlMesh's own part order (opaque first)
  table.sort(parts, function(x, y)
    if x.translucent ~= y.translucent then return not x.translucent end
    return x.first < y.first
  end)
  local CM = require("src.colosseum.render.CmdlMesh")
  local obj = setmetatable({ info = cm0.info, parts = parts, mesh = mesh, vertices = nv, triangles = ni / 3, merged = true,
    tevParts = cm0.tevParts }, CM)
  return obj, { bx0, by0, bz0, bx1, by1, bz1 }
end

-- ---- road5: ACROSS MODELS - one draw per MATERIAL per cell ----------------------------------------------------------
-- Round 4 merged copies of ONE model; an outpost's kit buildings are distinct models (20-48 parts each) that wear the
-- same kit textures, so each still cost one draw per part. A cell's static pieces of DIFFERENT models are now baked
-- together and their parts grouped by a MATERIAL KEY (every render field of the part: image, colour, uv matrix, blend,
-- cull, flags, env, TEV records ...): parts whose keys match draw as one range. Anything the key cannot compare by value
-- (a TEV record, any per-model table) is compared by identity, so such parts only join copies of their own model.
-- Groups are per (cell, reach, light class): the light a model is drawn with (RoadDecor.light: original pieces get
-- a lifted copy; RoadBiomeFx's dark volcanic rocks) must be the same for every member.
M.CROSS = true
-- the roadside DECOR too (road5 kit, P legs at MEDIUM, cache 71: per-model groups 174 / 249 / 211 / 258 / 267 draws on
-- R1 / R5 / R6 / R8 / R9, across models 161 / 234 / 200 / 261 / 260): CROSS_DECOR = false keeps round 4's per-model groups
M.CROSS_DECOR = true
local SKIPKEY = { first = true, count = true, centroid = true, depth = true, src = true, _maStamp = true, _maRest = true }
local function valKey(v)
  local t = type(v)
  if t == "number" then return ("%.5g"):format(v) end
  if t == "string" or t == "boolean" then return tostring(v) end
  if t == "table" then
    local n = #v
    local ok = n > 0 and n <= 8
    if ok then for i = 1, n do if type(v[i]) ~= "number" then ok = false; break end end end
    if ok and next(v, n > 0 and n or nil) == nil then
      local o = {}
      for i = 1, n do o[i] = ("%.5g"):format(v[i]) end
      return "[" .. table.concat(o, ",") .. "]"
    end
  end
  return tostring(v)
end
function M.partKey(p)
  local ks = {}
  for k in pairs(p) do if type(k) == "string" and not SKIPKEY[k] then ks[#ks + 1] = k end end
  table.sort(ks)
  local o = {}
  for i, k in ipairs(ks) do o[i] = k .. "=" .. valKey(p[k]) end
  return table.concat(o, ";")
end
-- the light class of a decor / prop actor (members of one cross-model group share it)
function M.lightClass(a)
  if a.darkRock then return "dark" end
  local m = a.m
  if m and m.piece and m.piece.original then return "orig" end
  return "disc"
end

-- bake members of ANY models into one mesh, parts merged by material key -> CmdlMesh-like object, box
function M.bakeMulti(members)
  local ffi = require("ffi")
  local F2 = require("src.colosseum.plus.polish.FloorTex2") -- cpfloor2
  local srcs, nv, ni = {}, 0, 0
  local order = {}
  for _, a in ipairs(members) do
    local cm = a.m.mesh
    local src = srcs[cm]
    if src == nil then src = source(cm) or false; srcs[cm] = src end
    if src then nv = nv + src.n; ni = ni + #src.map; order[#order + 1] = a end
  end
  if #order == 0 then return nil, "no source" end
  local vbd = love.data.newByteData(nv * 28)
  local fp = ffi.cast("float*", vbd:getFFIPointer())
  local bp = ffi.cast("uint8_t*", vbd:getFFIPointer())
  local bx0, by0, bz0, bx1, by1, bz1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  local function b(x) x = math.floor(x * 255 + 0.5); if x < 0 then return 0 elseif x > 255 then return 255 end return x end
  local bases = {}
  local base = 0
  for k, a in ipairs(order) do
    local src = srcs[a.m.mesh]
    bases[k] = base
    local w = worldOf(a)
    local m11, m12, m13, m14 = w[1], w[2], w[3], w[4]
    local m21, m22, m23, m24 = w[5], w[6], w[7], w[8]
    local m31, m32, m33, m34 = w[9], w[10], w[11], w[12]
    local slab, half = F2.slab(a) -- cpfloor2: laid floor pieces (foundations, boards): not one and the same tile over and over
    if half then m11, m21, m31, m13, m23, m33 = -m11, -m21, -m31, -m13, -m23, -m33 end
    for i = 1, src.n do
      local s = src.v[i]
      local x, y, z = s[1], s[2], s[3]
      local wx = m11 * x + m12 * y + m13 * z + m14
      local wy = m21 * x + m22 * y + m23 * z + m24
      local wz = m31 * x + m32 * y + m33 * z + m34
      local k = slab and slab(wx, wz) or 1
      if wx < bx0 then bx0 = wx end; if wx > bx1 then bx1 = wx end
      if wy < by0 then by0 = wy end; if wy > by1 then by1 = wy end
      if wz < bz0 then bz0 = wz end; if wz > bz1 then bz1 = wz end
      local o = (base + i - 1) * 7
      fp[o], fp[o + 1], fp[o + 2] = wx, wy, wz
      fp[o + 3], fp[o + 4] = s[4] or 0, s[5] or 0
      local ob = o * 4 + 20
      bp[ob], bp[ob + 1], bp[ob + 2], bp[ob + 3] = b((s[6] or 1) * k), b((s[7] or 1) * k), b((s[8] or 1) * k), b(s[9] or 1) -- cpfloor2: * k
      local nx, ny, nz = (s[10] or 0.5) * 2 - 1, (s[11] or 1) * 2 - 1, (s[12] or 0.5) * 2 - 1
      local tx, ty, tz = m11 * nx + m12 * ny + m13 * nz, m21 * nx + m22 * ny + m23 * nz, m31 * nx + m32 * ny + m33 * nz
      local l = math.sqrt(tx * tx + ty * ty + tz * tz)
      if l > 1e-6 then tx, ty, tz = tx / l, ty / l, tz / l end
      bp[ob + 4], bp[ob + 5], bp[ob + 6], bp[ob + 7] = b(tx * 0.5 + 0.5), b(ty * 0.5 + 0.5), b(tz * 0.5 + 0.5), b(s[13] or 1)
    end
    base = base + src.n
  end
  -- the material buckets: key -> { rep part, list of (member index, part) }
  local buckets, korder = {}, {}
  local keyOf = {}
  for k, a in ipairs(order) do
    for _, p in ipairs(a.m.mesh.parts) do
      local key = keyOf[p]
      if not key then key = M.partKey(p); keyOf[p] = key end
      local bk = buckets[key]
      if not bk then bk = { rep = p, list = {} }; buckets[key] = bk; korder[#korder + 1] = key end
      bk.list[#bk.list + 1] = k
      bk.list[#bk.list + 1] = p
    end
  end
  local ibd = love.data.newByteData(ni * 4)
  local ip = ffi.cast("uint32_t*", ibd:getFFIPointer())
  local parts = {}
  local w = 0
  for _, key in ipairs(korder) do
    local bk = buckets[key]
    local first = w
    for i = 1, #bk.list, 2 do
      local k, p = bk.list[i], bk.list[i + 1]
      local map = srcs[order[k].m.mesh].map
      local off = bases[k]
      for j = p.first, p.first + p.count - 1 do
        ip[w] = map[j] - 1 + off
        w = w + 1
      end
    end
    local np = {}
    for kk, val in pairs(bk.rep) do np[kk] = val end
    np.first, np.count, np.src = first + 1, w - first, bk.rep
    np.centroid, np.depth = nil, nil
    parts[#parts + 1] = np
  end
  local mesh = love.graphics.newMesh(require("src.colosseum.render.CmdlMesh").FORMAT, nv, "triangles", "static")
  mesh:setVertices(vbd)
  mesh:setVertexMap(ibd, "uint32")
  vbd:release(); ibd:release()
  table.sort(parts, function(x, y)
    if x.translucent ~= y.translucent then return not x.translucent end
    return x.first < y.first
  end)
  local CM = require("src.colosseum.render.CmdlMesh")
  local cm0 = order[1].m.mesh
  local obj = setmetatable({ info = cm0.info, parts = parts, mesh = mesh, vertices = nv, triangles = ni / 3, merged = true,
    cross = true, tevParts = cm0.tevParts }, CM)
  obj.memberAt = setmetatable({}, { __mode = "k" }) -- cpres1: each member's vertex range (M.detach collapses one: a harvested decor node)
  for k, a in ipairs(order) do obj.memberAt[a] = { bases[k], srcs[a.m.mesh].n } end
  M.stats.crossParts = (M.stats.crossParts or 0) + #parts
  return obj, { bx0, by0, bz0, bx1, by1, bz1 }
end

-- road5: the cross-model plan - (cell, reach, light class) groups; members split by vertex budget
function M.planCross(list, drawFar, cell)
  cell = cell or M.CELL
  local cells, order = {}, {}
  for _, a in ipairs(list or {}) do
    local ok, why = M.mergeable(a)
    if ok then
      local cx, cz = math.floor(a.x / cell), math.floor(a.z / cell)
      local far = a.drawFar or drawFar or 5200
      local key = ("%d,%d|%s|%s"):format(cx, cz, M.lightClass(a), tostring(far))
      local g = cells[key]
      if not g then g = { members = {}, m = a.m, far = far, cx = cx, cz = cz, cross = true }; cells[key] = g; order[#order + 1] = g end
      g.members[#g.members + 1] = a
    else skip(why) end
  end
  if cell == M.CELL and M.WIDE and M.WIDE > 1 then -- (a piece alone in its cell: grouped again over wider cells)
    local keep, lone = {}, {}
    for _, g in ipairs(order) do
      if #g.members >= M.MIN then keep[#keep + 1] = g else for _, a in ipairs(g.members) do lone[#lone + 1] = a end end
    end
    for _, g in ipairs(M.planCross(lone, drawFar, cell * M.WIDE)) do g.wide = true; keep[#keep + 1] = g end
    order = keep
  end
  return order
end
-- bake a cross plan into draw groups (split at MAX_VERTS); marks members merged
function M.bakeCross(order)
  local groups = {}
  for _, g in ipairs(order) do
    if #g.members >= M.MIN then
      local chunk, nv = {}, 0
      local function flush()
        if #chunk >= M.MIN then
          do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; if RP and RP._entering then RP.yieldPoint() end end -- road9: a staged enter gives the frame back between bakes
          local ok, obj, box = pcall(M.bakeMulti, chunk)
          if ok and obj then
            groups[#groups + 1] = { obj = obj, box = box, m = chunk[1].m, far = g.far, n = #chunk, members = chunk }
            for _, a in ipairs(chunk) do a.merged = true end
            M.stats.merged = M.stats.merged + #chunk
            M.stats.verts = M.stats.verts + obj.vertices
          else M.lastError = tostring(obj); skip("bake") end
        end
        chunk, nv = {}, 0
      end
      for _, a in ipairs(g.members) do
        local src = source(a.m.mesh)
        local n = src and src.n or 0
        if nv + n > M.MAX_VERTS and #chunk > 0 then flush() end
        chunk[#chunk + 1] = a
        nv = nv + n
      end
      flush()
    end
  end
  return groups
end

-- pure (tests): the decor's mergeable actors grouped by (cell, model, reach), in first-seen order:
-- { { members = { actors }, m = model, far = reach } }; the others are counted in M.stats.skipped
M.WIDE = 4            -- a model left alone in its cell is grouped again over cells this many times wider
function M.plan(decor, drawFar, cell)
  cell = cell or M.CELL
  local cells, order = {}, {}
  for _, a in ipairs(decor or {}) do
    local ok, why = M.mergeable(a)
    if ok then
      local cx, cz = math.floor(a.x / cell), math.floor(a.z / cell)
      local far = a.drawFar or drawFar or 5200
      local key = ("%d,%d|%s|%s"):format(cx, cz, tostring(a.m), tostring(far))
      local g = cells[key]
      if not g then g = { members = {}, m = a.m, far = far, cx = cx, cz = cz }; cells[key] = g; order[#order + 1] = g end
      g.members[#g.members + 1] = a
    else skip(why) end
  end
  -- road4b: the scattered pieces (one of a model in a cell) grouped again over wider cells
  if cell == M.CELL and M.WIDE and M.WIDE > 1 then
    local keep, lone = {}, {}
    for _, g in ipairs(order) do
      if #g.members >= M.MIN then keep[#keep + 1] = g else for _, a in ipairs(g.members) do lone[#lone + 1] = a end end
    end
    for _, g in ipairs(M.plan(lone, drawFar, cell * M.WIDE)) do g.wide = true; keep[#keep + 1] = g end
    order = keep
  end
  return order
end

-- the road's enter (RoadPatch.enterSegment, after the decor): bake every static group
function M.build(st)
  st.merge = nil
  if not M.ENABLED or not st or not st.decor or #st.decor == 0 then return 0 end
  local t0 = love.timer.getTime()
  local D = require("src.colosseum.plus.road.RoadDecor")
  local cross = M.CROSS and M.CROSS_DECOR
  local order = cross and {} or M.plan(st.decor, D.DRAW_FAR) -- road5: across models (M.planCross) below when CROSS_DECOR
  local groups = cross and M.bakeCross(M.planCross(st.decor, D.DRAW_FAR)) or {}
  for _, g in ipairs(order) do
    if #g.members >= M.MIN then
      local cm = g.m.mesh
      local src = source(cm)
      local per = src and src.n or 0
      local chunk = math.max(1, math.floor(M.MAX_VERTS / math.max(1, per)))
      for s = 1, #g.members, chunk do
        local part = {}
        for k = s, math.min(#g.members, s + chunk - 1) do part[#part + 1] = g.members[k] end
        if #part >= M.MIN then
          local ok, obj, box = pcall(M.bake, part)
          if ok and obj then
            groups[#groups + 1] = { obj = obj, box = box, m = g.m, far = g.far, n = #part }
            for _, a in ipairs(part) do a.merged = true end
            M.stats.merged = M.stats.merged + #part
            M.stats.verts = M.stats.verts + obj.vertices
          else
            M.lastError = tostring(obj); skip("bake")
          end
        end
      end
    end
  end
  for _, a in ipairs(st.decor) do if not a.merged then M.stats.kept = M.stats.kept + 1 end end
  M.stats.groups = M.stats.groups + #groups
  st.merge = { groups = groups, ms = (love.timer.getTime() - t0) * 1000 }
  M.stats.buildMs = st.merge.ms
  return #groups
end

-- cpres1 (CPLUS-RES-1): take one actor out of the road's baked decor - its vertices in the merged mesh are collapsed to one
-- point (zero-area triangles: nothing drawn), so the actor can draw by itself (shake / shrink / hide: a harvested decor node,
-- outpost/DecorNodes1). The rest of the batch is untouched. -> true when the actor is no longer in any baked mesh.
function M.detach(st, a)
  if not (st and a) then return false end
  local ffi = require("ffi")
  for _, mg in ipairs({ st.merge, st.mergeProps }) do
    for _, g in ipairs(mg and mg.groups or {}) do
      local r = g.obj and g.obj.memberAt and g.obj.memberAt[a]
      if r then
        local n = r[2]
        local ok = pcall(function()
          local bd = love.data.newByteData(n * 28)
          local fp = ffi.cast("float*", bd:getFFIPointer())
          for i = 0, n * 7 - 1 do fp[i] = 0 end
          for i = 0, n - 1 do fp[i * 7], fp[i * 7 + 1], fp[i * 7 + 2] = a.x or 0, -1e4, a.z or 0 end
          g.obj.mesh:setVertices(bd, r[1] + 1)
          bd:release()
        end)
        if not ok then return false end
        g.obj.memberAt[a] = nil
        M.stats.detached = (M.stats.detached or 0) + 1
        return true
      end
    end
  end
  return true -- (not in a baked mesh: it already draws alone)
end

-- road6 (draw calls): a group wholly behind the camera or wholly outside its side planes is not drawn (the scene
-- pass's view matrix, as RoadStream.visible does for terrain chunks; never a pass with `noCull` - the shadow map).
-- A group's bounding sphere: its box's centre and half diagonal.
M.CULL = true
M.CULL_TAN = 1.25
function M.visibleBox(view, b)
  local x, y, z = (b[1] + b[4]) * 0.5, (b[2] + b[5]) * 0.5, (b[3] + b[6]) * 0.5
  local hx, hy, hz = (b[4] - b[1]) * 0.5, (b[5] - b[2]) * 0.5, (b[6] - b[3]) * 0.5
  local r = math.sqrt(hx * hx + hy * hy + hz * hz)
  local xc = view[1] * x + view[2] * y + view[3] * z + view[4]
  local zc = view[9] * x + view[10] * y + view[11] * z + view[12]
  local depth = -zc
  if depth < -r then return false end
  if math.abs(xc) - r > math.max(0, depth) * M.CULL_TAN then return false end
  return true
end

-- draw every merged group within reach of the camera (RoadPatch.draw3d, with the decor)
function M.draw(st, f, vp, view, opts, which)
  local mg = st and (which == "props" and st.mergeProps or st.merge)
  if not mg then return 0 end
  local c = f.camTarget or { st.x or 0, 0, st.z or 0 }
  local low = st.lowDecor
  local calls, drawn = 0, 0
  local cullView = M.CULL and view and not (opts and opts.noCull) and view or nil -- road6
  local culled = 0
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view = view
  o.noSort = true
  for _, g in ipairs(mg.groups) do
    local b = g.box
    local dx = math.max(b[1] - c[1], 0, c[1] - b[4])
    local dz = math.max(b[3] - c[3], 0, c[3] - b[6])
    local reach = low and g.far * 0.6 or g.far
    if dx * dx + dz * dz <= reach * reach and cullView and not M.visibleBox(cullView, b) then culled = culled + 1 -- road6: behind / beside the camera
    elseif dx * dx + dz * dz <= reach * reach then
      -- the per-frame fields of the source parts (RoadDecor.light's diffuseLit, a dark rock's lights)
      for _, p in ipairs(g.obj.parts) do
        local s = p.src
        if s then p.diffuseLit, p.diffuse, p.image = s.diffuseLit, s.diffuse, s.image end
      end
      o.lights = g.m.rec and g.m.rec.lights
      calls = calls + (g.obj:draw(vp, o) or 0)
      drawn = drawn + 1
    end
  end
  if which == "props" then M.stats.propDrawn, M.stats.propCalls, M.stats.propCulled = drawn, calls, culled else M.stats.drawn, M.stats.calls, M.stats.culled = drawn, calls, culled end
  return calls
end

-- the road's + PROPS and outpost KIT BUILDINGS (field actors PlusField places in f.npcs: street lamps, bushes, kit
-- buildings - each a static model of up to ~50 material parts): baked the same way, per (cell, model). PlusField can
-- re-place its actors (a condition changed): the set is re-baked when its signature (models + spots) changes. People,
-- anything skinned or animated, and anything hidden stay actors.
function M.propSig(list)
  local n, sx, sz = 0, 0, 0
  for _, a in ipairs(list) do n = n + 1; sx = sx + a.x * (n % 7 + 1); sz = sz + a.z * (n % 5 + 1) end
  -- road5: + the actors themselves - PlusField re-places props as NEW actors on the same spots (a room re-entry, a
  -- condition re-check): with positions alone the old bake was kept, the new actors were never marked merged and drew
  -- one by one beside the stale group (R9's scrapyard: the lamps, the engine, the scrap piles)
  local ids = {}
  for i, a in ipairs(list) do ids[i] = tostring(a) end
  return ("%d:%.1f:%.1f:%s"):format(n, sx, sz, table.concat(ids, ","))
end
function M.props(st, f)
  if not M.ENABLED or not (st and f and f.npcs) then return end
  local D60 = package.loaded["src.colosseum.render.gfx.GfxDroid60"] -- droid60: a prop that moves (the tide) stays an actor: it had the whole set baked again every frame
  local list = {}
  for _, a in ipairs(f.npcs) do
    a.merged = nil
    if rawget(a, "_mergeDraw") then rawset(a, "draw", nil); rawset(a, "_mergeDraw", nil) end -- road5: back to its own draw (re-marked below)
    if not a.hidden and a ~= st.rider and a.x and not a.trainer and not a.talk and M.mergeable(a) and not (a.m.anims and a.clip) and not (D60 and D60.mover(a)) then list[#list + 1] = a end
  end
  local sig = M.propSig(list)
  local pm = st.mergeProps
  if not pm or pm.sig ~= sig then
    if pm then for _, g in ipairs(pm.groups) do if g.obj and g.obj.mesh then pcall(g.obj.mesh.release, g.obj.mesh) end end end
    local t0 = love.timer.getTime()
    pm = { sig = sig, groups = {} }
    if M.CROSS then pm.groups = M.bakeCross(M.planCross(list, 3400)) else -- road5: the outpost's kit buildings / props across models
    for _, g in ipairs(M.plan(list, 3400)) do
      if #g.members >= M.MIN then
        local ok, obj, box = pcall(M.bake, g.members)
        if ok and obj then pm.groups[#pm.groups + 1] = { obj = obj, box = box, m = g.m, far = g.far, n = #g.members, members = g.members } end
      end
    end
    end
    pm.ms = (love.timer.getTime() - t0) * 1000
    st.mergeProps = pm
    M.stats.propBakes = (M.stats.propBakes or 0) + 1
  end
  for _, g in ipairs(pm.groups) do for _, a in ipairs(g.members) do a.merged = true end end
  if M.SHADOW_MERGED then M.shadowCasters(pm) end
end

-- road5: the SHADOW PASS (render/gfx/Gfx: every field person / prop is a caster, drawn per cascade) still drew every
-- merged prop and kit building on its own - an outpost's buildings cost their full part count twice more a frame. A
-- merged member's own draw is only ever called by that pass (the scene skips merged actors), so: the group's first
-- member draws the whole baked group (world-space vertices: the light's matrix as it is), the others draw nothing.
M.SHADOW_MERGED = true
function M.shadowCasters(pm)
  for _, g in ipairs(pm.groups) do
    for k, a in ipairs(g.members) do
      rawset(a, "_mergeDraw", true)
      if k == 1 then
        local obj = g.obj
        rawset(a, "draw", function(_, vp, view, opts)
          if not obj.mesh then return 0 end
          local o = {}
          for kk, v in pairs(opts or {}) do o[kk] = v end
          o.view, o.noSort = view, true
          M.stats.shadowGroups = (M.stats.shadowGroups or 0) + 1
          return obj:draw(vp, o)
        end)
      else
        rawset(a, "draw", function() return 0 end)
      end
    end
  end
end

function M.release(st)
  local pm = st and st.mergeProps
  if pm then for _, g in ipairs(pm.groups) do for _, a in ipairs(g.members or {}) do if rawget(a, "_mergeDraw") then rawset(a, "draw", nil); rawset(a, "_mergeDraw", nil) end end end end -- road5
  if pm then for _, g in ipairs(pm.groups) do if g.obj and g.obj.mesh then pcall(g.obj.mesh.release, g.obj.mesh); g.obj.mesh = nil end end; st.mergeProps = nil end
  local mg = st and st.merge
  if not mg then return end
  for _, g in ipairs(mg.groups) do if g.obj and g.obj.mesh then pcall(g.obj.mesh.release, g.obj.mesh); g.obj.mesh = nil end end
  st.merge = nil
end

return M
