-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- batch1 (CPLUS-BATCH-1, 2026-12-23; user: "In Colosseum+ use dynamic batching to reduce the draw calls").
--
-- THE + ROOMS' STATIC PROPS IN BATCHES. On a road segment the roadside decor and the + props / kit buildings were already
-- baked (road/RoadMerge, ROAD rounds 4-6); the + ROOMS (towns, isles, caves, gyms, the day-care ... every room drawn by
-- hm/HmGround) still drew every placed + prop as its own actor: one CmdlMesh draw per prop and one GPU draw per material
-- part, and the shadow pass drew each again per cascade. Here those props are baked, per (cell, light set) group, into
-- one world-space vertex buffer whose parts are merged across models by material key (RoadMerge.partKey: image, colour,
-- uv matrix, blend, cull, TEV ...): one draw per material per group.
--   * WHO is batched (M.candidate): a PlusField actor (a.plus) that is static, visible, no talk / trainer, no clip, not
--     skinned / billboard / material-animated / layered (RoadMerge.mergeable), no translucent part (their order across
--     props must stay the per-actor order), no draw of its own (rawget(a, "draw"): tints, door rules, hides), no fade, no
--     look-at, and no canopy screen door (legends/CanopyFade pieces in a canopyFade room).
--   * THE SAME PICTURE: the vertices are the actor's own (its world matrix: position, facing, scale), the parts keep every
--     render field; a group draws with the lights its members draw with (the model's rec.lights - part of the group key),
--     at night through NightLights' own rule (the prop set for unlit pieces, the lamp-lit pieces drawn one by one that
--     frame); the per-part centres the next-gen light culling / sky test read (Sky23 c23 / GfxPbr3 reach3) are measured
--     again in world space. Batches are culled by their box (a pure gain: the props were never culled before).
--   * CHANGES: every frame (before the room's first draw, so the shadow pass sees it) each batch checks its members
--     (hidden, moved, turned, re-modelled, given a draw of its own); a changed batch is dissolved and its members draw
--     one by one until the next plan (every PLAN_EVERY frames, or at once when the actor list changes) bakes them again.
--   * THE SHADOW PASS: a batched member's own draw is only reached by the shadow / spot passes (the scene skips merged
--     actors): the batch's first member draws the whole batch there, the others nothing (RoadMerge.shadowCasters).
--   * OFF: Batch1.OFF = true (or BATCH1OFF=1 in the environment) - every batch dissolved, the + props draw as before.
-- Nothing from the disc is stored: the batches are built at run time from the player's own models.

local M = {}
M.OFF = os.getenv and os.getenv("BATCH1OFF") == "1" or false
M.CELL = 256          -- a + room is ~300-900 u across: cells this wide keep the box culling useful
M.MIN = 2             -- members before a group is baked
M.MAX_VERTS = 60000   -- per batch (uint32 indices)
M.PLAN_EVERY = 45     -- frames between plans (new / returning props join a batch)
M.CULL_TAN = 2.0      -- horizontal half-angle tangent of the box cull (wide fov / wide screens stay inside)
M.stats = { batches = 0, members = 0, calls = 0, culled = 0, drawn = 0, fallback = 0, bakes = 0, bakeMs = 0, dissolved = 0, plans = 0 }
M.state = nil

local function RM() return require("src.colosseum.plus.road.RoadMerge") end

-- ---- who is batched (pure on the actor's fields) ----------------------------------------------------------------------
function M.candidate(a, f, canopy)
  if type(a) ~= "table" or not a.plus or a.hidden or not a.x then return false, "kind" end
  if f and a == f.player then return false, "player" end
  if a.trainer or a.talk or (type(a.plus) == "table" and (a.plus.talk or a.plus.trainer)) then return false, "person" end
  if a.fade ~= nil or a.look51 or a.rot39 then return false, "fx" end
  local own = rawget(a, "draw")
  if own ~= nil and not rawget(a, "_b1Draw") then return false, "owndraw" end
  if rawget(a, "world") ~= nil then return false, "ownworld" end -- (a matrix of its own may move without x / z changing)
  local ok, why = RM().mergeable(a)
  if not ok then return false, why end
  if a.m.anims and a.clip then return false, "clip" end
  for _, p in ipairs(a.m.mesh.parts) do if p.translucent then return false, "translucent" end end
  do local FF = package.loaded["src.colosseum.plus.fx.FlameFx"]; if FF and FF.kindOf and FF.kindOf(a) then return false, "flame" end end -- league4: a flame prop (the plaza's fire-bowl pylons) draws itself: its MOLTRES flame rides its draw (plus/fx/FlameFx)
  if canopy and type(a.plus) == "table" then
    local okC, CF = pcall(require, "src.colosseum.plus.legends.CanopyFade")
    if okC and CF.fades(a.plus) then return false, "canopy" end
  end
  return true
end

-- the group key of a candidate: its cell and the light set it draws with
-- ... and its ROTATION: the material shaders light a model with its MODEL-space normals against the world's light
-- directions, and turn them by the draw's model-view (viewRot) for the env / sphere maps and the next-gen normal buffer;
-- a batch keeps the members' own normals and draws with the camera view x their common 3 x 3 - the same numbers per pixel
local function worldOf(a)
  local ok, w = pcall(a.world, a)
  if ok and type(w) == "table" then return w end
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return { c, 0, s, a.x, 0, 1, 0, a.y, -s, 0, c, a.z, 0, 0, 0, 1 }
end
function M.rotKey(w)
  return ("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f"):format(w[1], w[2], w[3], w[5], w[6], w[7], w[9], w[10], w[11])
end
-- batch2: a model NONE of whose parts is lit by its lights (no diffuseLit part) reads its normal only through
-- viewRot * n (sphere / env maps, the next-gen shading + normal buffer): with the normals baked ROTATED into world space
-- and the batch drawn with viewRot = the camera view, vn = view x (R n) = the member's own (view x R) x n - so members
-- of ANY facing share a batch. (A lit part dots the MODEL-space n with the world's light directions: those keep rotKey.)
-- At night NightLights lights unlit parts (Batch1.draw's `flip`): a mixed-facing batch then draws one by one.
M.ROTFREE = true -- batch2
function M.rotFree(cm) -- batch2
  if not M.ROTFREE or type(cm) ~= "table" or not cm.parts then return false end -- batch2
  if cm._b2Free ~= nil then return cm._b2Free end -- batch2
  local free = true -- batch2
  for _, p in ipairs(cm.parts) do if p.diffuseLit then free = false; break end end -- batch2
  cm._b2Free = free -- batch2
  return free -- batch2
end -- batch2
function M.groupKey(a, cell)
  cell = cell or M.CELL
  local rec = a.m.rec
  local pc = a.m.piece
  return ("%d,%d|%s|%s|%s"):format(math.floor(a.x / cell), math.floor(a.z / cell), tostring(rec and rec.lights),
    pc and (pc.original and "o" or "d") or "n", M.rotFree(a.m.mesh) and "w" or M.rotKey(worldOf(a))) -- batch2: "w" = world normals, any facing
end

-- ---- the bake (RoadMerge.bakeMulti's layout + world-space part measures) -----------------------------------------------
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
  return cm._mergeSrc or nil
end
M._source = source

-- the material key of a part in a batch: RoadMerge.partKey's fields minus the per-model MEASURES (centre / reach / extents
-- in the model's own space: not render state - re-measured in world space after the bake) and, when the part's uv matrix
-- is baked into its vertices (M.UVBAKE), minus uvScale / uvOffset (the batch part draws with { 1, 1 } / { 0, 0 })
M.UVBAKE = true
local SKIP = { first = true, count = true, centroid = true, depth = true, src = true, _maStamp = true, _maRest = true,
  c23 = true, extent = true, near23 = true, reach3 = true, ext3 = true, _p3 = true, sorted = true, sky23 = true,
  dome1 = true } -- sky1: Sky23's dome measure (model space) is not render state
-- droid605: droid60's part boxes (bb60) and droid604's notes of the last draw had come into the key since: no two models shared a
-- draw any more. The batch's parts get boxes of their own (GfxPbr3.measure), used by GfxDroid60's cull. false = as it was (kit A/B)
M.JOIN605 = true
local SKIP605 = { bb60 = true, _and1Box = true, origLit = true, dt604 = true, dw604 = true, dh604 = true, _gxPlain = true, _gxR = true, _gxG = true, _gxB = true, _gxA = true }
local function clean605(np) if M.JOIN605 then for k in pairs(SKIP605) do np[k] = nil end end end
local function valKey(v)
  local t = type(v)
  if t == "number" then return ("%.5g"):format(v) end
  if t == "string" or t == "boolean" then return tostring(v) end
  if t == "table" then
    local n = #v
    local ok = n > 0 and n <= 8
    if ok then for i = 1, n do if type(v[i]) ~= "number" then ok = false; break end end end
    if ok and next(v, n) == nil then
      local o = {}
      for i = 1, n do o[i] = ("%.5g"):format(v[i]) end
      return "[" .. table.concat(o, ",") .. "]"
    end
  end
  return tostring(v)
end
function M.partKey(p, uvBaked)
  local ks = {}
  for k in pairs(p) do
    if type(k) == "string" and not SKIP[k] and not (M.JOIN605 and SKIP605[k]) and not (uvBaked and (k == "uvScale" or k == "uvOffset")) then ks[#ks + 1] = k end
  end
  table.sort(ks)
  local o = {}
  for i, k in ipairs(ks) do o[i] = k .. "=" .. valKey(p[k]) end
  if uvBaked then o[#o + 1] = "uvBaked" end
  return table.concat(o, ";")
end
-- per model: the part each vertex belongs to (nil = a vertex shared by parts with different uv matrices: no uv bake)
local function vertexParts(cm, src)
  if cm._b1vp ~= nil then return cm._b1vp or nil end
  local vp = {}
  local ok = true
  for _, p in ipairs(cm.parts) do
    local sc, of = p.uvScale or { 1, 1 }, p.uvOffset or { 0, 0 }
    for j = p.first, p.first + p.count - 1 do
      local v = src.map[j]
      local q = vp[v]
      if q and q ~= p then
        local s2, o2 = q.uvScale or { 1, 1 }, q.uvOffset or { 0, 0 }
        if s2[1] ~= sc[1] or s2[2] ~= sc[2] or o2[1] ~= of[1] or o2[2] ~= of[2] then ok = false; break end
      end
      vp[v] = p
    end
    if not ok then break end
  end
  cm._b1vp = ok and vp or false
  return ok and vp or nil
end
M._vertexParts = vertexParts

function M.bake(members, dyn) -- batch2: dyn = a STREAMING batch (moving props, M.restream rewrites it per frame)
  local ffi = require("ffi")
  local srcs, nv, ni, order = {}, 0, 0, {}
  for _, a in ipairs(members) do
    local cm = a.m.mesh
    local src = srcs[cm]
    if src == nil then src = source(cm) or false; srcs[cm] = src end
    if src then nv = nv + src.n; ni = ni + #src.map; order[#order + 1] = a end
  end
  if #order < M.MIN then return nil, "no source" end
  local vbd = love.data.newByteData(nv * 28)
  local fp = ffi.cast("float*", vbd:getFFIPointer())
  local bp = ffi.cast("uint8_t*", vbd:getFFIPointer())
  local bx0, by0, bz0, bx1, by1, bz1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  local floor, sqrt = math.floor, math.sqrt
  local function b(x) x = floor(x * 255 + 0.5); if x < 0 then return 0 elseif x > 255 then return 255 end return x end
  local wfree = M.rotFree(order[1].m.mesh) -- batch2: world-space normals (groupKey "w": every member rotation-free)
  local bases, base = {}, 0
  for k, a in ipairs(order) do
    local src = srcs[a.m.mesh]
    bases[k] = base
    local vparts = M.UVBAKE and vertexParts(a.m.mesh, src) or nil
    local w = worldOf(a)
    local m11, m12, m13, m14 = w[1], w[2], w[3], w[4]
    local m21, m22, m23, m24 = w[5], w[6], w[7], w[8]
    local m31, m32, m33, m34 = w[9], w[10], w[11], w[12]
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
      local u, v = s[4] or 0, s[5] or 0
      local vpp = vparts and vparts[i]
      if vpp then -- batch1: the part's uv matrix baked (the shader's uv * uvScale + uvOffset, done here once)
        local sc, of = vpp.uvScale, vpp.uvOffset
        if sc then u, v = u * sc[1], v * sc[2] end
        if of then u, v = u + of[1], v + of[2] end
      end
      fp[o + 3], fp[o + 4] = u, v
      local ob = o * 4 + 20
      bp[ob], bp[ob + 1], bp[ob + 2], bp[ob + 3] = b(s[6] or 1), b(s[7] or 1), b(s[8] or 1), b(s[9] or 1)
      -- the normal as the member's own (model space: the batch draws with view x the members' common rotation)
      if wfree then -- batch2: the normal turned by the member's world 3 x 3 (as its own draw's viewRot did), re-encoded
        local nx, ny, nz = (s[10] or 0.5) * 2 - 1, (s[11] or 1) * 2 - 1, (s[12] or 0.5) * 2 - 1 -- batch2
        local rx, ry, rz = m11 * nx + m12 * ny + m13 * nz, m21 * nx + m22 * ny + m23 * nz, m31 * nx + m32 * ny + m33 * nz -- batch2
        local l = sqrt(rx * rx + ry * ry + rz * rz); if l > 1e-6 then rx, ry, rz = rx / l, ry / l, rz / l end -- batch2
        bp[ob + 4], bp[ob + 5], bp[ob + 6], bp[ob + 7] = b(rx * 0.5 + 0.5), b(ry * 0.5 + 0.5), b(rz * 0.5 + 0.5), b(s[13] or 1) -- batch2
      else -- batch2
      bp[ob + 4], bp[ob + 5], bp[ob + 6], bp[ob + 7] = b(s[10] or 0.5), b(s[11] or 1), b(s[12] or 0.5), b(s[13] or 1)
      end -- batch2
    end
    base = base + src.n
  end
  local w0 = worldOf(order[1])
  local rot = { w0[1], w0[2], w0[3], 0, w0[5], w0[6], w0[7], 0, w0[9], w0[10], w0[11], 0, 0, 0, 0, 1 }
  if wfree then rot = nil end -- batch2: world normals: viewRot = the camera view itself
  -- material buckets across models (M.partKey), in first-seen order
  local buckets, korder, keyOf = {}, {}, {}
  local at605 = { ways = {} } -- droid605
  for k, a in ipairs(order) do
    local baked = M.UVBAKE and vertexParts(a.m.mesh, srcs[a.m.mesh]) ~= nil
    for _, p in ipairs(a.m.mesh.parts) do
      local key = keyOf[p]
      if not key then key = M.partKey(p, baked); keyOf[p] = key end
      if M.JOIN605 then -- droid605: a model's parts, and touching neighbours, keep their order (road/RoadMerge)
        if at605.k ~= k then at605.k, at605.at = k, 1 end
        at605.touch = at605.touch or RM().touch(function(i) return worldOf(order[i]) end)
        key, at605.at = RM().inOrder(at605.ways, key, at605.touch.least(k, p, at605.at), #korder); at605.touch.note(k, at605.at)
      end
      local bk = buckets[key]
      if not bk then bk = { rep = p, list = {}, baked = baked }; buckets[key] = bk; korder[#korder + 1] = key end
      bk.list[#bk.list + 1] = k
      bk.list[#bk.list + 1] = p
    end
  end
  local ibd = love.data.newByteData(ni * 4)
  local ip = ffi.cast("uint32_t*", ibd:getFFIPointer())
  local parts, w = {}, 0
  for _, key in ipairs(korder) do
    local bk = buckets[key]
    local first = w
    for i = 1, #bk.list, 2 do
      local k, p = bk.list[i], bk.list[i + 1]
      local map = srcs[order[k].m.mesh].map
      local off = bases[k]
      for j = p.first, p.first + p.count - 1 do ip[w] = map[j] - 1 + off; w = w + 1 end
    end
    local np = {}
    for kk, val in pairs(bk.rep) do np[kk] = val end
    np.first, np.count, np.src = first + 1, w - first, bk.rep
    if bk.baked then np.uvScale, np.uvOffset = { 1, 1 }, { 0, 0 } end -- (baked into the vertices)
    np.centroid, np.depth, np.c23, np.extent, np.near23, np.reach3, np.ext3, np._p3 = nil, nil, nil, nil, nil, nil, nil, nil
    clean605(np) -- droid605
    parts[#parts + 1] = np
  end
  -- the per-part measures in WORLD space (the source parts' are in their model's space)
  local function get(k) local v = ip[k]; if v and v < nv then return fp[v * 7], fp[v * 7 + 1], fp[v * 7 + 2] end end
  pcall(function() require("src.colosseum.models.Sky23").measure(parts, get) end)
  pcall(function() require("src.colosseum.render.gfx.GfxPbr3").measure(parts, get) end)
  local CM = require("src.colosseum.render.CmdlMesh")
  local mesh = love.graphics.newMesh(CM.FORMAT, nv, "triangles", dyn and "stream" or "static") -- batch2: stream for dyn
  mesh:setVertices(vbd)
  mesh:setVertexMap(ibd, "uint32")
  if dyn then ibd:release() else vbd:release(); ibd:release() end -- batch2: a dyn batch keeps its vertex bytes (M.restream)
  local cm0 = order[1].m.mesh
  local obj = setmetatable({ info = cm0.info, parts = parts, mesh = mesh, vertices = nv, triangles = ni / 3, merged = true,
    cross = true, batch1 = true, tevParts = cm0.tevParts, rot = rot, wfree = wfree, _bb60mesh = M.JOIN605 and not dyn and mesh or nil }, CM) -- batch2: wfree; droid605: _bb60mesh (the boxes above are this mesh's; never a batch that moves)
  if dyn then obj._vbd, obj._bases, obj._srcs, obj._nv = vbd, bases, srcs, nv end -- batch2
  return obj, { bx0, by0, bz0, bx1, by1, bz1 }, order
end

-- batch2: DYNAMIC BATCHING - small MOVING props (bobbing buoys, swaying flags) sharing materials: one streaming batch whose
-- positions / normals are re-transformed on the CPU from each member's current world matrix in the frames any member moved
-- (uv / colour / index buffer stay as baked). Only rotation-free models (world normals: M.rotFree), each at most
-- M.DYN_SMALL vertices, at most M.DYN_MAX_VERTS per batch (the per-frame CPU cost). The per-part light-reach measures stay
-- the bake's (the props move a few units). Off with M.DYN = false (they then stay actors, as in batch1).
M.DYN = true -- batch2
M.DYN_SMALL = 1500 -- batch2
M.DYN_MAX_VERTS = 8000 -- batch2
M.stats.restreams, M.stats.dynBatches = 0, 0 -- batch2
function M.restream(g) -- batch2
  local obj = g.obj
  if not (obj and obj._vbd and obj.mesh) then return false end
  local ffi = require("ffi")
  local fp = ffi.cast("float*", obj._vbd:getFFIPointer())
  local bp = ffi.cast("uint8_t*", obj._vbd:getFFIPointer())
  local floor, sqrt = math.floor, math.sqrt
  local function b(x) x = floor(x * 255 + 0.5); if x < 0 then return 0 elseif x > 255 then return 255 end return x end
  local bx0, by0, bz0, bx1, by1, bz1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  for k, a in ipairs(g.members) do
    local src, base = obj._srcs[a.m.mesh], obj._bases[k]
    if not (src and base) then return false end
    local w = worldOf(a)
    local m11, m12, m13, m14 = w[1], w[2], w[3], w[4]
    local m21, m22, m23, m24 = w[5], w[6], w[7], w[8]
    local m31, m32, m33, m34 = w[9], w[10], w[11], w[12]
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
      local nx, ny, nz = (s[10] or 0.5) * 2 - 1, (s[11] or 1) * 2 - 1, (s[12] or 0.5) * 2 - 1
      local rx, ry, rz = m11 * nx + m12 * ny + m13 * nz, m21 * nx + m22 * ny + m23 * nz, m31 * nx + m32 * ny + m33 * nz
      local l = sqrt(rx * rx + ry * ry + rz * rz); if l > 1e-6 then rx, ry, rz = rx / l, ry / l, rz / l end
      local ob = o * 4 + 20
      bp[ob + 4], bp[ob + 5], bp[ob + 6] = b(rx * 0.5 + 0.5), b(ry * 0.5 + 0.5), b(rz * 0.5 + 0.5)
    end
  end
  obj.mesh:setVertices(obj._vbd)
  g.box = { bx0, by0, bz0, bx1, by1, bz1 }
  M.stats.restreams = M.stats.restreams + 1
  return true
end

-- ---- batch2: the ROOM GROUND MESH (hm/HmGround's dressed ground: the isles' 171 chunk parts = 3 pictures) -----------------
-- Its parts differ only by per-chunk uv matrix, DIFFUSE colour and zBias: the uv matrix and the diffuse are baked into the
-- vertices (uv, vertex colour: the shader's texel * colour * diffuse), so same-picture parts with the same zBias / render
-- state merge into one draw. A translucent part is a fence: parts merge only within the runs between translucent parts
-- (the draw order around them stays). Refused (nil: the room draws as before) when a vertex is shared by parts with
-- different uv / diffuse, a diffuse is above 1, or the mesh is animated / skinned / layered. Cached on the mesh.
M.ROOM = true -- batch2
local roomMesh0 -- batch2
function M.roomMesh(cm) -- batch2: never throws into the room's draw
  if not M.ROOM or M.OFF or type(cm) ~= "table" then return nil end
  if cm._b2room ~= nil then return cm._b2room or nil end
  local ok, r = pcall(roomMesh0, cm)
  if not ok then cm._b2room = false; M.roomWhy = "error " .. tostring(r); return nil end
  return r
end
roomMesh0 = function(cm) -- batch2
  cm._b2room = false
  M.roomWhy = "kind"
  if not (cm.mesh and cm.parts and #cm.parts > 1) or cm.skin or cm.matAnim or cm._maHide or cm.gxlUvMesh or cm._bill then return nil end
  -- batch2: the buckets = runs of CONSECUTIVE same-key parts in the draw order (CmdlMesh: opaque by `first`, then the
  -- translucent ones; each translucent part alone) - no part changes its place, so coplanar ties (lequal) resolve as before
  local ordered = {}
  for _, p in ipairs(cm.parts) do if not p.translucent then ordered[#ordered + 1] = p end end
  table.sort(ordered, function(a, b) return a.first < b.first end)
  for _, p in ipairs(cm.parts) do if p.translucent then ordered[#ordered + 1] = p end end
  local buckets, korder, prevKey = {}, {}, nil
  for i, p in ipairs(ordered) do
    local key
    if p.translucent then key = "x" .. i
    else local d0 = p.diffuse; p.diffuse = nil; key = M.partKey(p, true); p.diffuse = d0 end
    if key ~= prevKey or p.translucent then korder[#korder + 1] = #korder + 1; buckets[#korder] = { rep = p, list = {} } end
    prevKey = key
    local bk = buckets[#korder]
    bk.list[#bk.list + 1] = p
  end
  M.roomWhy = ("nothing merges (%d runs of %d parts: per-part zfight sub-ranks?)"):format(#korder, #cm.parts)
  if #korder >= #cm.parts then return nil end
  local src = source(cm)
  M.roomWhy = "no source"
  if not src then return nil end
  local function dif(p) local d = p.diffuse or { 1, 1, 1, 1 }; return d[1] or 1, d[2] or 1, d[3] or 1, d[4] or 1 end
  local own = {}
  for _, p in ipairs(cm.parts) do
    local r, g, b, a = dif(p)
    M.roomWhy = ("diffuse > 1 (%.3f %.3f %.3f %.3f)"):format(r, g, b, a)
    if r > 1 or g > 1 or b > 1 or a > 1 then return nil end
    M.roomWhy = "gxDiffuse / matAnim part"
    if p.gxDiffuse or p.matAnim then return nil end
    local sc, of = p.uvScale or { 1, 1 }, p.uvOffset or { 0, 0 }
    for j = p.first, p.first + p.count - 1 do
      local v = src.map[j]
      local q = own[v]
      if q and q ~= p then
        local s2, o2 = q.uvScale or { 1, 1 }, q.uvOffset or { 0, 0 }
        local r2, g2, b2, a2 = dif(q)
        M.roomWhy = "a vertex shared by parts with different uv / diffuse"
        if s2[1] ~= sc[1] or s2[2] ~= sc[2] or o2[1] ~= of[1] or o2[2] ~= of[2] or r2 ~= r or g2 ~= g or b2 ~= b or a2 ~= a then return nil end
      end
      own[v] = p
    end
  end
  local ffi = require("ffi")
  local nv = src.n
  local vbd = love.data.newByteData(nv * 28)
  local fp = ffi.cast("float*", vbd:getFFIPointer())
  local bp = ffi.cast("uint8_t*", vbd:getFFIPointer())
  local floor = math.floor
  local function b(x) x = floor(x * 255 + 0.5); if x < 0 then return 0 elseif x > 255 then return 255 end return x end
  for i = 1, nv do
    local s = src.v[i]
    local p = own[i]
    local u, v = s[4] or 0, s[5] or 0
    local r, g, bb, a = 1, 1, 1, 1
    if p then
      local sc, of = p.uvScale, p.uvOffset
      if sc then u, v = u * sc[1], v * sc[2] end
      if of then u, v = u + of[1], v + of[2] end
      r, g, bb, a = dif(p)
    end
    local o = (i - 1) * 7
    fp[o], fp[o + 1], fp[o + 2], fp[o + 3], fp[o + 4] = s[1], s[2], s[3], u, v
    local ob = o * 4 + 20
    bp[ob], bp[ob + 1], bp[ob + 2], bp[ob + 3] = b((s[6] or 1) * r), b((s[7] or 1) * g), b((s[8] or 1) * bb), b((s[9] or 1) * a)
    bp[ob + 4], bp[ob + 5], bp[ob + 6], bp[ob + 7] = b(s[10] or 0.5), b(s[11] or 1), b(s[12] or 0.5), b(s[13] or 1)
  end
  local ni = 0
  for _, p in ipairs(cm.parts) do ni = ni + p.count end
  local ibd = love.data.newByteData(ni * 4)
  local ip = ffi.cast("uint32_t*", ibd:getFFIPointer())
  local parts, w = {}, 0
  for _, key in ipairs(korder) do
    local bk = buckets[key]
    local first = w
    for _, p in ipairs(bk.list) do for j = p.first, p.first + p.count - 1 do ip[w] = src.map[j] - 1; w = w + 1 end end
    local np = {}
    for kk, val in pairs(bk.rep) do np[kk] = val end
    np.first, np.count, np.src = first + 1, w - first, bk.rep
    np.uvScale, np.uvOffset, np.diffuse = { 1, 1 }, { 0, 0 }, { 1, 1, 1, 1 }
    np.centroid, np.depth, np.c23, np.extent, np.near23, np.reach3, np.ext3, np._p3, np.sky23 = nil, nil, nil, nil, nil, nil, nil, nil, nil
    clean605(np) -- droid605
    parts[#parts + 1] = np
  end
  local function get(k) local v = ip[k]; if v and v < nv then return fp[v * 7], fp[v * 7 + 1], fp[v * 7 + 2] end end
  pcall(function() require("src.colosseum.models.Sky23").measure(parts, get) end)
  pcall(function() require("src.colosseum.render.gfx.GfxPbr3").measure(parts, get) end)
  local CM = require("src.colosseum.render.CmdlMesh")
  local okM, mesh = pcall(love.graphics.newMesh, CM.FORMAT, nv, "triangles", "static")
  if not okM then vbd:release(); ibd:release(); return nil end
  mesh:setVertices(vbd)
  mesh:setVertexMap(ibd, "uint32")
  vbd:release(); ibd:release()
  local obj = setmetatable({ info = cm.info, parts = parts, mesh = mesh, vertices = nv, triangles = ni / 3, merged = true,
    cross = true, batch1 = true, b2room = true, tevParts = cm.tevParts, _bb60mesh = M.JOIN605 and mesh or nil }, CM) -- droid605: _bb60mesh
  local SKIPO = { _box60 = true, _warm60 = true, _out60 = true, _gxList = true, _ncl = true, --[[ droid605: notes of the original's own draws ]] mesh = true, parts = true, sorted = true, _mergeSrc = true, _b1vp = true, _b2room = true, _b2Free = true, vertices = true, triangles = true }
  for k, v in pairs(cm) do if obj[k] == nil and not SKIPO[k] then obj[k] = v end end -- the model's own flags (hasNoCast, ...) as on the original
  cm._b2room = obj
  M.roomWhy = "ok"
  M.stats.roomParts, M.stats.roomDraws = #cm.parts, #parts
  return obj
end
function M.roomRelease(cm) -- batch2
  local o = type(cm) == "table" and cm._b2room
  if o and o.mesh then pcall(o.mesh.release, o.mesh); o.mesh = nil end
  if type(cm) == "table" then cm._b2room = nil end
end

-- ---- batch2: placed INSTANCES (the + battle stages' pieces: PlusStage inst = { mesh, M }) -------------------------------
-- -> batches { obj, box, n, rot }, singles (the instances drawn as before: translucent / animated / no source / alone).
-- Grouped by rotation-freedom ("w": any facing, world normals) else the exact rotation; split by M.MAX_VERTS.
function M.bakeInstances(list) -- batch2
  local groups, korder, single, out = {}, {}, {}, {} -- batch2
  for _, it in ipairs(list or {}) do -- batch2
    local cm = it.mesh -- batch2
    local ok = type(cm) == "table" and RM().mergeable({ m = { mesh = cm } }) -- batch2
    if ok then for _, p in ipairs(cm.parts) do if p.translucent then ok = false; break end end end -- batch2
    if ok and not source(cm) then ok = false end -- batch2
    if ok then -- batch2
      local Mx = it.M -- batch2
      local key = M.rotFree(cm) and "w" or M.rotKey(Mx) -- batch2
      local g = groups[key]; if not g then g = {}; groups[key] = g; korder[#korder + 1] = key end -- batch2
      g[#g + 1] = { m = { mesh = cm }, x = Mx[4], y = Mx[8], z = Mx[12], world = function() return Mx end, _it = it } -- batch2
    else single[#single + 1] = it end -- batch2
  end -- batch2
  for _, key in ipairs(korder) do -- batch2
    local list2, chunks, chunk, nv = groups[key], {}, {}, 0 -- batch2
    for _, a in ipairs(list2) do -- batch2
      local n = source(a.m.mesh).n -- batch2
      if nv + n > M.MAX_VERTS and #chunk > 0 then chunks[#chunks + 1] = chunk; chunk, nv = {}, 0 end -- batch2
      chunk[#chunk + 1] = a; nv = nv + n -- batch2
    end -- batch2
    if #chunk > 0 then chunks[#chunks + 1] = chunk end -- batch2
    for _, c in ipairs(chunks) do -- batch2
      local okB, obj, box = false, nil, nil -- batch2
      if #c >= M.MIN then okB, obj, box = pcall(M.bake, c) end -- batch2
      if okB and obj then out[#out + 1] = { obj = obj, box = box, n = #c, rot = obj.rot } -- batch2
      else if okB == false and obj then M.lastError = tostring(obj) end; for _, a in ipairs(c) do single[#single + 1] = a._it end end -- batch2
    end -- batch2
  end -- batch2
  return out, single -- batch2
end -- batch2

-- ---- the plan: candidates grouped by key, split by vertex budget ------------------------------------------------------
function M.plan(f, canopy, moving)
  local groups, korder, why = {}, {}, {}
  for _, a in ipairs(f.npcs or {}) do
    local ok, w = M.candidate(a, f, canopy)
    local dyn = false -- batch2
    if ok and moving and moving[a] then
      local src = M.DYN and M.rotFree(a.m.mesh) and source(a.m.mesh) -- batch2: small rotation-free movers -> a streaming batch
      if src and src.n <= M.DYN_SMALL then dyn = true else ok, w = false, "moving" end -- batch2
    end
    if ok then
      local key = (dyn and "dyn|" or "") .. M.groupKey(a) -- batch2: dyn groups apart
      local g = groups[key]
      if not g then g = {}; groups[key] = g; korder[#korder + 1] = key end
      g[#g + 1] = a
    else why[w] = (why[w] or 0) + 1 end
  end
  local out = {}
  for _, key in ipairs(korder) do
    local list = groups[key]
    if #list >= M.MIN then
      local chunk, nv, part = {}, 0, 0
      local isDyn = key:sub(1, 4) == "dyn|" -- batch2
      local cap = isDyn and M.DYN_MAX_VERTS or M.MAX_VERTS -- batch2
      for _, a in ipairs(list) do
        local src = source(a.m.mesh)
        local n = src and src.n or 0
        if nv + n > cap and #chunk > 0 then part = part + 1; out[#out + 1] = { key = key .. "#" .. part, members = chunk, dyn = isDyn }; chunk, nv = {}, 0 end -- batch2: cap / dyn
        chunk[#chunk + 1] = a
        nv = nv + n
      end
      if #chunk > 0 then part = part + 1; out[#out + 1] = { key = key .. "#" .. part, members = chunk, dyn = isDyn } end -- batch2: dyn
    end
  end
  return out, why
end

local function sigOf(members)
  local o = {}
  for i, a in ipairs(members) do o[i] = tostring(a) end
  return table.concat(o, ",")
end

-- ---- member bookkeeping -------------------------------------------------------------------------------------------------
local function snap(a, s) s = s or {}; s[1], s[2], s[3], s[4], s[5], s[6] = a.x, a.y, a.z, a.facing, a.m, a.scale; return s end -- cpsalv5: s = refill in place
-- cpsalv5: the per-frame draw options / view x rotation in tables kept on the batch (were new each draw; obj:draw reads
-- them at once and keeps nothing)
local function optsInto(g, slot, opts) -- cpsalv5
  local o = g[slot]
  if not o then o = {}; g[slot] = o else for k in pairs(o) do o[k] = nil end end
  if opts then for k, v in pairs(opts) do o[k] = v end end
  return o
end
local function mul4into(g, a, b) -- cpsalv5 (ModelMesh.mul4 into g._vr)
  local o = g._vr
  if not o then o = {}; g._vr = o end
  for r = 0, 3 do for c = 0, 3 do
    o[r * 4 + c + 1] = a[r * 4 + 1] * b[c + 1] + a[r * 4 + 2] * b[4 + c + 1] + a[r * 4 + 3] * b[8 + c + 1] + a[r * 4 + 4] * b[12 + c + 1]
  end end
  return o
end
local function moved(a, s) return a.x ~= s[1] or a.y ~= s[2] or a.z ~= s[3] or a.facing ~= s[4] or a.m ~= s[5] or a.scale ~= s[6] end

local function dissolve(g)
  for _, a in ipairs(g.members or {}) do
    if rawget(a, "_b1Draw") then rawset(a, "draw", nil); rawset(a, "_b1Draw", nil) end
    if rawget(a, "_b1") == g then rawset(a, "_b1", nil) end
  end
  if g.obj and g.obj.mesh then pcall(g.obj.mesh.release, g.obj.mesh); g.obj.mesh = nil end
  if g.obj and g.obj._vbd then pcall(g.obj._vbd.release, g.obj._vbd); g.obj._vbd = nil end -- batch2: a dyn batch's vertex bytes
  g.dead = true
end

-- the shadow / spot passes: the first member draws the whole batch, the others nothing
local function arm(g)
  for k, a in ipairs(g.members) do
    rawset(a, "_b1", g) -- (the scene loop skips it; not `merged`: NightLights must still find the lamp-lit ones)
    rawset(a, "_b1Draw", true)
    if k == 1 then
      rawset(a, "draw", function(_, vp, view, opts)
        local obj = g.obj
        if g.dead or not (obj and obj.mesh) then return 0 end
        local o = optsInto(g, "_ao", opts) -- cpsalv5 (was a new table per shadow / spot pass)
        o.view, o.noSort = view, true
        return obj:draw(vp, o) or 0
      end)
    else
      rawset(a, "draw", function() return 0 end)
    end
  end
end

function M.release(st)
  st = st or M.state
  if not st then return end
  for _, g in ipairs(st.groups or {}) do dissolve(g) end
  st.groups = {}
  if st == M.state then M.state = nil end
end

-- ---- every frame, before the room's first draw (HmGround.draw3d) --------------------------------------------------------
function M.prepare(f)
  if M.OFF then if M.state then M.release() end; return end
  if not (f and f.npcs and f.rec) then return end
  local st = M.state
  if st and (st.f ~= f or st.rec ~= f.rec or st.room ~= f.room) then M.release(st); st = nil end
  if not st then
    local pr = f.rec.plusRoom
    local g = pr and type(pr.ground) == "table" and pr.ground
    st = { f = f, rec = f.rec, room = f.room, groups = {}, frame = 0, canopy = g and g.canopyFade and true or false, moving = setmetatable({}, { __mode = "k" }) }
    M.state = st
    st.nextPlan = 0
  end
  st.frame = st.frame + 1
  -- members still as baked?
  local live = st.spare or {} -- cpsalv5: two lists swapped frame to frame (was a new one each frame)
  for k = #live, 1, -1 do live[k] = nil end -- cpsalv5
  for _, g in ipairs(st.groups) do
    local bad, re = false, false -- batch2: re = a dyn batch to re-stream
    for i, a in ipairs(g.members) do
      if g.dyn and a.m == g.snaps[i][5] and moved(a, g.snaps[i]) then re = true; snap(a, g.snaps[i]) -- cpsalv5 (in place) -- batch2: a mover of a streaming batch
      elseif moved(a, g.snaps[i]) then bad = true; st.moving[a] = true -- (it moves: a bobbing buoy, a swaying sign - batch2: next plan puts it in a streaming batch)
      elseif a.hidden or a.fade ~= nil or (rawget(a, "draw") ~= nil and not rawget(a, "_b1Draw")) then bad = true end
    end
    if re and not bad and not M.restream(g) then bad = true end -- batch2
    if bad then dissolve(g); M.stats.dissolved = M.stats.dissolved + 1; st.nextPlan = math.min(st.nextPlan, st.frame + 2) else live[#live + 1] = g end
  end
  st.spare = st.groups -- cpsalv5
  st.groups = live
  local n = #f.npcs
  if n ~= st.n or f.npcs[1] ~= st.first or f.npcs[n] ~= st.last then st.n, st.first, st.last = n, f.npcs[1], f.npcs[n]; st.nextPlan = math.min(st.nextPlan, st.frame) end
  if st.frame >= st.nextPlan then
    st.nextPlan = st.frame + M.PLAN_EVERY
    M.replan(st, f)
  end
  local pr6 = f.props -- (the game's own door models are drawn between the room and the batches: their soft edges would need what is behind)
  local S64 = require("src.colosseum.render.gfx.GfxScene64") -- droid604
  if S64.PRE and f.room and f.room.hmGround and not (pr6 and (pr6.ambient or S64.anySoft(pr6.list))) then S64.ahead(M.ahead604, st) end -- droid604
end

-- droid604: the batches M.draw will draw with this view -> list (render/gfx/GfxScene64: depth first; a batch lit one by one tonight
-- stands on the same spots)
function M.ahead604(st, view, list)
  if M.OFF or M.state ~= st then return end
  for _, g in ipairs(st.groups) do
    local b = g.box
    if not g.dead and g.obj and g.obj.mesh and not g.dyn and M.visible(view, b) and math.max(b[4] - b[1], b[5] - b[2], b[6] - b[3]) >= 24 then list[#list + 1] = g.obj end
  end
end

function M.replan(st, f)
  M.stats.plans = M.stats.plans + 1
  local plan, why = M.plan(f, st.canopy, st.moving)
  st.why = why
  local have = {}
  for _, g in ipairs(st.groups) do have[g.key] = g end
  -- cpsalv5: the same members under a NEW key (the key carries tostring(rec.lights): a light set rebuilt as a new table
  -- renamed every group it lit, and each was re-baked on every plan - the camp's ~5 bakes a plan). The bake holds no
  -- light (Batch1.draw reads the rep's lights each frame), so a live batch of exactly these members is kept, re-keyed.
  local bySig = {}
  for _, g in ipairs(st.groups) do bySig[g.sig] = g; if g.psig then bySig[g.psig] = g end end
  local keep, t0 = {}, love.timer.getTime()
  local wanted = {}
  for _, p in ipairs(plan) do
    local sig = sigOf(p.members)
    local g = have[p.key]
    if not (g and (g.sig == sig or g.psig == sig)) then -- cpsalv5: re-key a live batch of exactly these members
      local g2 = bySig[sig]
      if g2 and not wanted[g2] and not g2.dead and (g2.dyn or false) == (p.dyn or false) then
        if g and g ~= g2 and not wanted[g] then dissolve(g); wanted[g] = true end
        g2.key = p.key; g = g2; M.stats.rekeyed = (M.stats.rekeyed or 0) + 1
      end
    end
    local mineSig -- cpsalv5: the plan's members less those another live batch holds (what a bake would take now)
    if g and g.psig and g.sig ~= sig and g.psig ~= sig then
      local mine = {}
      for _, a in ipairs(p.members) do local b = rawget(a, "_b1"); if b == nil or b == g then mine[#mine + 1] = a end end
      mineSig = sigOf(mine)
    end
    if g and (g.sig == sig or g.psig == sig or (mineSig ~= nil and g.psig == mineSig)) then keep[#keep + 1] = g; wanted[g] = true -- cpsalv5: psig = the list it was baked from (members held by another batch, or with no source, left out made the two differ: the SALVAGE-5 GC audit saw ~4 of the camp's groups re-baked on every plan, 24 bakes / 240 frames)
    else
      if g then dissolve(g); wanted[g] = true end
      -- members of another live batch keep theirs (a batch only takes free actors)
      local free = {}
      for _, a in ipairs(p.members) do if not rawget(a, "_b1") then free[#free + 1] = a end end
      if #free >= M.MIN then
        local ok, obj, box, order = pcall(M.bake, free, p.dyn) -- batch2: p.dyn = a streaming batch
        if ok and obj then
          local ng = { key = p.key, sig = sigOf(order), psig = sigOf(free), --[[ cpsalv5: psig ]] obj = obj, box = box, members = order, snaps = {}, rep = order[1], dyn = p.dyn or nil } -- batch2: dyn
          for i, a in ipairs(order) do ng.snaps[i] = snap(a) end
          arm(ng)
          keep[#keep + 1] = ng
          wanted[ng] = true
          M.stats.bakes = M.stats.bakes + 1
        else M.lastError = tostring(obj) end
      end
    end
  end
  for _, g in ipairs(st.groups) do if not wanted[g] then dissolve(g) end end
  st.groups = keep
  M.stats.bakeMs = (love.timer.getTime() - t0) * 1000
  local nm = 0
  for _, g in ipairs(keep) do nm = nm + #g.members end
  M.stats.batches, M.stats.members = #keep, nm
  local nd = 0; for _, g in ipairs(keep) do if g.dyn then nd = nd + 1 end end; M.stats.dynBatches = nd -- batch2
end

-- box cull (RoadMerge.visibleBox with a wider side test)
function M.visible(view, b)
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

-- ---- the scene pass (HmGround.draw3d, before the people) ----------------------------------------------------------------
function M.draw(f, vp, view, opts)
  local st = M.state
  if M.OFF or not st or st.f ~= f then return 0 end
  local NL = package.loaded["src.colosseum.plus.lights.NightLights"]
  local cur = NL and NL.cur
  if cur and cur.f ~= f then cur = nil end
  local calls, drawn, culled, fb = 0, 0, 0, 0
  for _, g in ipairs(st.groups) do
    if not g.dead and g.obj and g.obj.mesh then
      if view and not M.visible(view, g.box) then culled = culled + 1
      else
        local lit = false
        if cur and cur.litActors then for _, a in ipairs(g.members) do if cur.litActors[a] then lit = true; break end end end
        if not lit and cur and g.obj.wfree and NL.actorLights and not (g.rep.m.rec and g.rep.m.rec.lights) then -- batch2: night lights would light the unlit parts (flip) with MODEL normals: one by one
          local okL, l = pcall(NL.actorLights, g.rep, nil); if okL and l then lit = true end -- batch2
        end -- batch2
        if lit then
          -- a lamp reaches one of them tonight: NightLights lights it per actor - the batch draws one by one this frame
          fb = fb + 1
          for _, a in ipairs(g.members) do
            local own = rawget(a, "draw")
            rawset(a, "draw", nil)
            local ok, r = pcall(a.draw, a, vp, view, opts)
            rawset(a, "draw", own)
            if ok then calls = calls + (r or 0) end
          end
        else
          local rep = g.rep
          local rec = rep.m.rec
          local base = rec and rec.lights
          local lights = base
          local flip = false
          if cur and NL.actorLights then
            local okL, l = pcall(NL.actorLights, rep, base)
            if okL and l then lights = l; flip = base == nil end
          end
          for _, p in ipairs(g.obj.parts) do
            local s = p.src
            if s then
              p.diffuse, p.image = s.diffuse, s.image
              if flip and not s.diffuseLit and not s.keepUnlit then p.diffuseLit = true else p.diffuseLit = s.diffuseLit end
            end
          end
          local o = optsInto(g, "_o", opts) -- cpsalv5 (was a new table + mul4's new matrix per batch per frame)
          o.view, o.noSort, o.lights = (view and g.obj.rot) and mul4into(g, view, g.obj.rot) or view, true, lights -- (viewRot = view x the members' rotation, as each member's own draw)
          local ok, r = pcall(g.obj.draw, g.obj, vp, o)
          if ok then calls = calls + (r or 0) else M.lastError = tostring(r) end
          drawn = drawn + 1
        end
      end
    end
  end
  M.stats.calls, M.stats.drawn, M.stats.culled, M.stats.fallback = calls, drawn, culled, fb
  return calls
end

return M
