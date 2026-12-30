-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ MODELS FROM BLENDER: glTF 2.0 binary (.glb) -> the port's own
-- cache formats (.cmdl + .canm), drawn by the port's renderer like any disc
-- model (field actors, REMASTER / next-gen paths, lights, LOD).
--
-- Only ORIGINAL models made for COLOSSEUM+ go through here (repo:
-- src/colosseum/plus/data/models/*.glb, listed in a `models` data record).
-- Disc models are never converted or written: the guard (M.guard) refuses a
-- .glb whose geometry or textures match the player's imported disc.
--
-- What is read (glTF 2.0, the subset Blender's exporter writes):
--   * meshes: POSITION, NORMAL, TEXCOORD_0, COLOR_0, JOINTS_0 / WEIGHTS_0,
--     indices (or none), triangles only (mode 4);
--   * materials: pbrMetallicRoughness.baseColorFactor (linear -> sRGB for the
--     port's gamma-space shaders), baseColorTexture (embedded PNG / JPEG via
--     a bufferView), sampler wrap, alphaMode BLEND (translucent) / MASK;
--   * nodes: TRS or matrix; static meshes are baked into model space;
--   * one skin per model: joints in depth-first order (parents first, the
--     .cmdl joint order), rest TRS as HSD r / s / t (rotation as Euler X, Y,
--     Z with local = T * Rz * Ry * Rx * S, Skeleton.lua's rule), inverse bind
--     matrices as 3x4;
--   * animations: each clip is resampled at 60 fps on whole frames and
--     written as HSD LIN keys (float values) per changing channel, so
--     HsdAnim / Skeleton play it unchanged (STEP / LINEAR / CUBICSPLINE in).
-- Units: 1 glTF unit = 1 field unit (the Blender scripts work in field units),
-- times a per-model `scale`.
--
-- The converted files live in the SAVE folder (colosseum_plus/models/<id>.*,
-- with a meta file keyed by the .glb's SHA-1), never in the repo or the disc
-- cache. Textures get "plus" + 28 hex names and are handed to the field's
-- TexCache directly (images table), so no disc texture name can collide.

local Cmdl = require("src.colosseum.CmdlFormat")
local Canm = require("src.colosseum.CanmFormat")

local M = {}

M.LIMITS = {
  bytes = 2 * 1024 * 1024, -- one .glb
  texSide = 1024,          -- texture width / height
  textures = 8,            -- per model
  joints = 64,
  verts = 60000,           -- after de-duplication
  tris = 60000,
  clips = 16,
  frames = 1200,           -- per clip (20 s at 60 fps)
}
M.FPS = 60
M.SAVE_DIR = "colosseum_plus/models/"
M.MESH_FILE_PREFIX = "plus:"
M.GUARD_SIMILAR = 0.9 -- share of normalised vertex positions that counts as "the same model"
M.GUARD_MAX_CANDIDATES = 200
M.GUARD_MIN_TRIS = 24 -- below this a model is a primitive (a box, a card): its shape is not compared (a cube would match any disc box)
M.GUARD_MAX_TEXTURES = 4000 -- same-size disc textures compared per image (8 x 8 thumbnails: ~0.25 ms each)

local floor, sqrt, atan2, asin, abs = math.floor, math.sqrt, math.atan2 or math.atan, math.asin, math.abs
local byte, char = string.byte, string.char
local u32at, f32at = Cmdl.u32at, Cmdl.f32at

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

-- ---- hashing ------------------------------------------------------------------------
local function hexOf(s) return (s:gsub(".", function(c) return ("%02x"):format(byte(c)) end)) end
function M.sha1(s)
  if love and love.data and love.data.hash then return hexOf(love.data.hash("sha1", s)) end
  return require("src.colosseum.Sha1Stream").hash(s)
end

-- ---- GLB container ------------------------------------------------------------------
-- -> { json = table, bin = string } or nil, err
function M.parseGlb(bytes)
  if type(bytes) ~= "string" or #bytes < 20 then return nil, "not a .glb (too short)" end
  if bytes:sub(1, 4) ~= "glTF" then return nil, "not a .glb (no glTF magic)" end
  if u32at(bytes, 4) ~= 2 then return nil, "glTF container version " .. u32at(bytes, 4) .. " (want 2)" end
  local total = u32at(bytes, 8)
  if total > #bytes then return nil, "truncated .glb" end
  local o, jsonText, bin = 12, nil, nil
  for _ = 1, 16 do
    if o + 8 > total then break end
    local len, typ = u32at(bytes, o), u32at(bytes, o + 4)
    local body = bytes:sub(o + 9, o + 8 + len)
    if #body < len then return nil, "truncated .glb chunk" end
    if typ == 0x4E4F534A then jsonText = body elseif typ == 0x004E4942 then bin = body end
    o = o + 8 + len
  end
  if not jsonText then return nil, ".glb has no JSON chunk" end
  local ok, j = pcall(require("src.link.Json").decode, jsonText)
  if not ok or type(j) ~= "table" then return nil, "bad glTF JSON: " .. tostring(j) end
  if type(j.asset) ~= "table" or tostring(j.asset.version):sub(1, 1) ~= "2" then return nil, "not glTF 2.0" end
  return { json = j, bin = bin or "" }
end

-- glTF arrays are 0-based indices into 1-based Lua lists
local function at(list, i) return type(list) == "table" and type(i) == "number" and list[i + 1] or nil end

local COMP = { [5120] = { 1, "s8" }, [5121] = { 1, "u8" }, [5122] = { 2, "s16" }, [5123] = { 2, "u16" },
  [5125] = { 4, "u32" }, [5126] = { 4, "f32" } }
local NCOMP = { SCALAR = 1, VEC2 = 2, VEC3 = 3, VEC4 = 4, MAT4 = 16 }

-- bytes of a bufferView (the .glb's BIN chunk only: external buffers are refused)
local function viewBytes(g, vi)
  local v = at(g.json.bufferViews, vi)
  if not v then return nil, "bufferView " .. tostring(vi) .. " missing" end
  local b = at(g.json.buffers, v.buffer or 0)
  if b and b.uri then return nil, "external buffers are not allowed (embed everything: .glb)" end
  local off = v.byteOffset or 0
  if off + v.byteLength > #g.bin then return nil, "bufferView past the BIN chunk" end
  return g.bin, off, v.byteLength, v.byteStride
end

-- an accessor -> flat Lua list of numbers, components per element
function M.accessor(g, ai)
  local a = at(g.json.accessors, ai)
  if not a then return nil, "accessor " .. tostring(ai) .. " missing" end
  local nc = NCOMP[a.type]
  local ct = COMP[a.componentType]
  if not (nc and ct) then return nil, "accessor type " .. tostring(a.type) .. "/" .. tostring(a.componentType) end
  local out = {}
  if a.bufferView == nil then for i = 1, a.count * nc do out[i] = 0 end; return out, nc end
  local s, base, len, stride = viewBytes(g, a.bufferView)
  if not s then return nil, base end
  base = base + (a.byteOffset or 0)
  local size = ct[1]
  stride = stride or size * nc
  if base + (a.count - 1) * stride + size * nc > #s then return nil, "accessor past its data" end
  local kind, norm = ct[2], a.normalized
  local p = hasFfi and ffi.cast("const uint8_t*", s) or nil
  local n = 0
  for i = 0, a.count - 1 do
    local o = base + i * stride
    for c = 0, nc - 1 do
      local q = o + c * size
      local v
      if kind == "f32" then v = p and ffi.cast("const float*", p + q)[0] or f32at(s, q)
      elseif kind == "u8" then v = byte(s, q + 1); if norm then v = v / 255 end
      elseif kind == "s8" then v = byte(s, q + 1); if v >= 128 then v = v - 256 end; if norm then v = math.max(v / 127, -1) end
      elseif kind == "u16" then v = byte(s, q + 1) + byte(s, q + 2) * 256; if norm then v = v / 65535 end
      elseif kind == "s16" then v = byte(s, q + 1) + byte(s, q + 2) * 256; if v >= 32768 then v = v - 65536 end; if norm then v = math.max(v / 32767, -1) end
      else v = u32at(s, q) end
      n = n + 1
      out[n] = v
    end
  end
  return out, nc
end

-- ---- matrices: 3x4 row-major (Skeleton.lua's layout) --------------------------------
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
local function mul(a, b)
  local o = {}
  for r = 0, 2 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    o[r * 4 + 1] = a1 * b[1] + a2 * b[5] + a3 * b[9]
    o[r * 4 + 2] = a1 * b[2] + a2 * b[6] + a3 * b[10]
    o[r * 4 + 3] = a1 * b[3] + a2 * b[7] + a3 * b[11]
    o[r * 4 + 4] = a1 * b[4] + a2 * b[8] + a3 * b[12] + a4
  end
  return o
end
M.mul34 = mul

local function quatMat(x, y, z, w)
  local n = sqrt(x * x + y * y + z * z + w * w)
  if n < 1e-12 then return 1, 0, 0, 0, 1, 0, 0, 0, 1 end
  x, y, z, w = x / n, y / n, z / n, w / n
  return 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
         2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
         2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)
end

function M.trsMatrix(t, q, s)
  t, q, s = t or { 0, 0, 0 }, q or { 0, 0, 0, 1 }, s or { 1, 1, 1 }
  local r11, r12, r13, r21, r22, r23, r31, r32, r33 = quatMat(q[1], q[2], q[3], q[4])
  return { r11 * s[1], r12 * s[2], r13 * s[3], t[1],
           r21 * s[1], r22 * s[2], r23 * s[3], t[2],
           r31 * s[1], r32 * s[2], r33 * s[3], t[3] }
end

-- Euler for R = Rz * Ry * Rx (HSD / Skeleton.lua): rx, ry, rz in radians
function M.eulerOf(r11, r12, r13, r21, r22, r23, r31, r32, r33)
  local sy = -r31
  if sy > 1 then sy = 1 elseif sy < -1 then sy = -1 end
  local ry = asin(sy)
  if abs(sy) > 0.99999 then
    return 0, ry, atan2(-r12, r22) -- gimbal: put the whole turn in z
  end
  return atan2(r32, r33), ry, atan2(r21, r11)
end

-- 3x4 -> t, euler r, s (no shear)
function M.decompose(m)
  local sx = sqrt(m[1] * m[1] + m[5] * m[5] + m[9] * m[9])
  local sy = sqrt(m[2] * m[2] + m[6] * m[6] + m[10] * m[10])
  local sz = sqrt(m[3] * m[3] + m[7] * m[7] + m[11] * m[11])
  -- a mirrored matrix: put the flip in x
  local det = m[1] * (m[6] * m[11] - m[7] * m[10]) - m[2] * (m[5] * m[11] - m[7] * m[9]) + m[3] * (m[5] * m[10] - m[6] * m[9])
  if det < 0 then sx = -sx end
  local ix, iy, iz = sx ~= 0 and 1 / sx or 0, sy ~= 0 and 1 / sy or 0, sz ~= 0 and 1 / sz or 0
  local rx, ry, rz = M.eulerOf(m[1] * ix, m[2] * iy, m[3] * iz, m[5] * ix, m[6] * iy, m[7] * iz, m[9] * ix, m[10] * iy, m[11] * iz)
  return { m[4], m[8], m[12] }, { rx, ry, rz }, { sx, sy, sz }
end

-- Skeleton.lua's local matrix T * Rz * Ry * Rx * S (to check a round trip)
function M.hsdMatrix(r, s, t)
  local o = {}
  require("src.colosseum.Skeleton").trs(o, r[1], r[2], r[3], s[1], s[2], s[3], t[1], t[2], t[3])
  return o
end

local function inverse34(m) return require("src.colosseum.Skeleton").inverse34(m) end

local function nodeLocal(n)
  if type(n.matrix) == "table" and #n.matrix == 16 then
    local c = n.matrix -- column-major 4x4
    return { c[1], c[5], c[9], c[13], c[2], c[6], c[10], c[14], c[3], c[7], c[11], c[15] }
  end
  return M.trsMatrix(n.translation, n.rotation, n.scale)
end

-- world matrices + parents of every node (scene roots from the default scene)
local function nodeWorlds(j)
  local nodes = j.nodes or {}
  local parent, world = {}, {}
  for i, n in ipairs(nodes) do for _, c in ipairs(n.children or {}) do parent[c + 1] = i end end
  local function w(i, depth)
    if world[i] then return world[i] end
    if depth > 64 then error("node tree too deep (a cycle?)", 0) end
    local l = nodeLocal(nodes[i])
    local p = parent[i]
    world[i] = p and mul(w(p, depth + 1), l) or l
    return world[i]
  end
  for i = 1, #nodes do w(i, 0) end
  return world, parent
end

-- ---- colour -------------------------------------------------------------------------
local function toSrgb(c)
  c = math.max(0, math.min(1, c or 1))
  if c <= 0.0031308 then return c * 12.92 end
  return 1.055 * c ^ (1 / 2.4) - 0.055
end

-- PNG / JPEG size from the header (no decode; tests run without love.image)
function M.imageSize(s)
  if s:sub(1, 8) == "\137PNG\r\n\26\n" and #s >= 24 then
    local function be(o) local a, b, c, d = byte(s, o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
    return be(16), be(20), "png"
  end
  if s:sub(1, 2) == "\255\216" then
    local o = 3
    while o + 9 <= #s do
      if byte(s, o) ~= 255 then break end
      local mk = byte(s, o + 1)
      local len = byte(s, o + 2) * 256 + byte(s, o + 3)
      if mk >= 0xC0 and mk <= 0xC3 then
        return byte(s, o + 7) * 256 + byte(s, o + 8), byte(s, o + 5) * 256 + byte(s, o + 6), "jpeg"
      end
      o = o + 2 + len
    end
    return nil, nil, "jpeg"
  end
  return nil
end

local WRAP = { [33071] = 0, [10497] = 1, [33648] = 2 }

-- ---- conversion ---------------------------------------------------------------------
-- bytes (.glb) -> result {
--   cmdl = bytes (uncompressed), canm = bytes | nil, info (CmdlFormat info),
--   textures = { { name, bytes (png/jpeg), w, h } }, clips = { names }, joints,
--   bmin, bmax, sha1, warnings }  or nil, errors (list)
-- opts: { scale = n, loop = bool (default true), id = "name" }
function M.convert(bytes, opts)
  opts = opts or {}
  local L = M.LIMITS
  local errs, warns = {}, {}
  local function err(s) errs[#errs + 1] = s end
  if type(bytes) ~= "string" then return nil, { "no .glb bytes" } end
  if #bytes > L.bytes then err((".glb is %d bytes (limit %d)"):format(#bytes, L.bytes)) ; return nil, errs end
  local g, perr = M.parseGlb(bytes)
  if not g then return nil, { perr } end
  local j = g.json
  for bi, b in ipairs(j.buffers or {}) do
    if b.uri then err(("buffer %d is external (%s): export as .glb with everything embedded"):format(bi - 1, tostring(b.uri):sub(1, 40))) end
  end
  for _, e in ipairs(j.extensionsRequired or {}) do err("needs glTF extension " .. tostring(e) .. " (not supported: export without compression / Draco)") end
  if #errs > 0 then return nil, errs end
  local scale = tonumber(opts.scale) or 1
  local world = nodeWorlds(j)
  -- textures
  local texList, texOf = {}, {}
  local function textureFor(ti)
    if ti == nil then return nil end
    if texOf[ti] ~= nil then return texOf[ti] or nil end
    local t = at(j.textures, ti)
    local img = t and at(j.images, t.source)
    if not img then warns[#warns + 1] = "texture " .. ti .. " has no image"; texOf[ti] = false; return nil end
    if img.uri then err("image " .. tostring(img.name or t.source) .. " is external (" .. tostring(img.uri):sub(1, 40) .. "): embed it"); texOf[ti] = false; return nil end
    local s, off, len = viewBytes(g, img.bufferView)
    if not s then err(tostring(off)); texOf[ti] = false; return nil end
    local data = s:sub(off + 1, off + len)
    local w, h, kind = M.imageSize(data)
    if not kind then err("image " .. tostring(img.name) .. " is not PNG / JPEG"); texOf[ti] = false; return nil end
    if w and h and (w > L.texSide or h > L.texSide) then err(("image %s is %dx%d (limit %d)"):format(tostring(img.name), w, h, L.texSide)) end
    local smp = at(j.samplers, t.sampler) or {}
    local name = "plus" .. M.sha1(data):sub(1, 28)
    local rec = { name = name, bytes = data, w = w, h = h, kind = kind, image = img.name,
      wrapS = WRAP[smp.wrapS or 10497] or 1, wrapT = WRAP[smp.wrapT or 10497] or 1 }
    texOf[ti] = rec
    local seen = false
    for _, r in ipairs(texList) do if r.name == name then seen = true end end
    if not seen then texList[#texList + 1] = rec end
    return rec
  end
  -- the skin (one per model)
  local skin = j.skins and j.skins[1]
  if j.skins and #j.skins > 1 then warns[#warns + 1] = #j.skins .. " skins: only the first is used" end
  local skel, jointNodes
  if skin then
    local jl = skin.joints or {}
    if #jl > L.joints then err(("%d joints (limit %d)"):format(#jl, L.joints)); return nil, errs end
    local isJoint = {}
    for k, nidx in ipairs(jl) do isJoint[nidx + 1] = k end
    -- depth-first order (parents first): walk from each root joint
    local nodes = j.nodes
    local parentOf = {}
    for i, n in ipairs(nodes) do for _, c in ipairs(n.children or {}) do parentOf[c + 1] = i end end
    local function jointParent(i)
      local p = parentOf[i]
      while p and not isJoint[p] do p = parentOf[p] end
      return p
    end
    local order, index = {}, {}
    local function visit(i)
      order[#order + 1] = i; index[i] = #order
      local function kids(n)
        for _, c in ipairs(nodes[n].children or {}) do
          local ci = c + 1
          if isJoint[ci] then visit(ci) else kids(ci) end
        end
      end
      kids(i)
    end
    for k, nidx in ipairs(jl) do
      local i = nidx + 1
      if not jointParent(i) and not index[i] then visit(i) end
    end
    local ibm = skin.inverseBindMatrices and M.accessor(g, skin.inverseBindMatrices) or nil
    skel = { joints = {}, index = {} }
    jointNodes = order
    for ji, i in ipairs(order) do
      local n = nodes[i]
      local p = jointParent(i)
      local l = nodeLocal(n)
      if not p and parentOf[i] then l = mul(world[parentOf[i]], l) end -- a non-joint parent (the armature object): folded in
      if scale ~= 1 then l[4], l[8], l[12] = l[4] * scale, l[8] * scale, l[12] * scale end
      local t, r, s = M.decompose(l)
      local ib = IDENT
      local k = isJoint[i]
      if ibm and k and #ibm >= k * 16 then
        local o = (k - 1) * 16
        ib = { ibm[o + 1], ibm[o + 5], ibm[o + 9], ibm[o + 13] * scale,
               ibm[o + 2], ibm[o + 6], ibm[o + 10], ibm[o + 14] * scale,
               ibm[o + 3], ibm[o + 7], ibm[o + 11], ibm[o + 15] * scale }
      end
      skel.joints[ji] = { parent = p and index[p] or 0, flags = 0, r = r, s = s, t = t, invBind = ib, node = i - 1, name = n.name }
      skel.index[i - 1] = ji -- key: the glTF node index (CmdlFormat's skin lists name joints by key)
    end
  end
  -- meshes
  local res = { meshes = {}, skel = skel, stats = {} }
  for ni, n in ipairs(j.nodes or {}) do
    local mesh = n.mesh ~= nil and at(j.meshes, n.mesh)
    if mesh then
      local skinned = skel and n.skin ~= nil
      local W = world[ni]
      if skinned then W = IDENT end -- glTF: a skinned mesh ignores its node transform
      for pi, prim in ipairs(mesh.primitives or {}) do
        local where = ("mesh %s primitive %d"):format(tostring(mesh.name or n.mesh), pi - 1)
        if (prim.mode or 4) ~= 4 then err(where .. ": only triangles (mode 4)")
        elseif prim.extensions and prim.extensions.KHR_draco_mesh_compression then err(where .. ": Draco compression is not supported")
        else
          local A = prim.attributes or {}
          local pos = A.POSITION and M.accessor(g, A.POSITION)
          if not pos then err(where .. ": no POSITION") else
            local nrm = A.NORMAL and M.accessor(g, A.NORMAL) or nil
            local uv = A.TEXCOORD_0 and M.accessor(g, A.TEXCOORD_0) or nil
            local col, ccomp = nil, nil
            if A.COLOR_0 then col, ccomp = M.accessor(g, A.COLOR_0) end
            local jn = skinned and A.JOINTS_0 and M.accessor(g, A.JOINTS_0) or nil
            local wt = skinned and A.WEIGHTS_0 and M.accessor(g, A.WEIGHTS_0) or nil
            local idx = prim.indices ~= nil and M.accessor(g, prim.indices) or nil
            local nv = #pos / 3
            if not idx then idx = {}; for k = 1, nv do idx[k] = k - 1 end end
            local mat = at(j.materials, prim.material) or {}
            local pbr = mat.pbrMetallicRoughness or {}
            local f = pbr.baseColorFactor or { 1, 1, 1, 1 }
            local tex = pbr.baseColorTexture and textureFor(pbr.baseColorTexture.index) or nil
            if pbr.baseColorTexture and (pbr.baseColorTexture.texCoord or 0) ~= 0 then warns[#warns + 1] = where .. ": base colour uses TEXCOORD_" .. pbr.baseColorTexture.texCoord .. " (TEXCOORD_0 is read)" end
            local m = {
              verts = {}, diffuse = { toSrgb(f[1]) * 255, toSrgb(f[2]) * 255, toSrgb(f[3]) * 255, (f[4] or 1) * 255 },
              texture = tex and { name = tex.name, wrapS = tex.wrapS, wrapT = tex.wrapT } or nil,
              translucent = mat.alphaMode == "BLEND",
              renderMode = (type(mat.name) == "string" and mat.name:find("^lib_cph2_.-_[gv][le][oi][wn]$")) and 0 or 4, -- DIFFUSE: lit by the model's light set (rec.lights) like the disc's people -- cphome2: a gem's *_glow / *_vein material = unlit (shines at night too)
              cull = 0, -- both faces drawn (Blender's winding vs GX cull mapping: see CmdlMesh)
              skin = skinned and {} or nil,
            }
            local v, sk = m.verts, m.skin
            local n12 = 0
            for k = 1, #idx do
              local vi = idx[k]
              if vi >= nv then err(where .. ": index past the vertices"); break end
              local x, y, z = pos[vi * 3 + 1], pos[vi * 3 + 2], pos[vi * 3 + 3]
              local nx, ny, nz = 0, 1, 0
              if nrm then nx, ny, nz = nrm[vi * 3 + 1], nrm[vi * 3 + 2], nrm[vi * 3 + 3] end
              -- into model space (static: the node's world; skinned: as stored)
              local X = W[1] * x + W[2] * y + W[3] * z + W[4]
              local Y = W[5] * x + W[6] * y + W[7] * z + W[8]
              local Z = W[9] * x + W[10] * y + W[11] * z + W[12]
              local NX = W[1] * nx + W[2] * ny + W[3] * nz
              local NY = W[5] * nx + W[6] * ny + W[7] * nz
              local NZ = W[9] * nx + W[10] * ny + W[11] * nz
              local nl = sqrt(NX * NX + NY * NY + NZ * NZ)
              if nl > 1e-9 then NX, NY, NZ = NX / nl, NY / nl, NZ / nl end
              local r, gg, b, a = 255, 255, 255, 255
              if col then
                local o = vi * ccomp
                r, gg, b = toSrgb(col[o + 1]) * 255, toSrgb(col[o + 2]) * 255, toSrgb(col[o + 3]) * 255
                if ccomp == 4 then a = col[o + 4] * 255 end
              end
              local u, t = 0, 0
              if uv then u, t = uv[vi * 2 + 1], uv[vi * 2 + 2] end
              v[n12 + 1], v[n12 + 2], v[n12 + 3] = X * scale, Y * scale, Z * scale
              v[n12 + 4], v[n12 + 5] = u, t
              v[n12 + 6], v[n12 + 7], v[n12 + 8], v[n12 + 9] = r, gg, b, a
              v[n12 + 10], v[n12 + 11], v[n12 + 12] = NX, NY, NZ
              n12 = n12 + 12
              if sk then
                local inf = {}
                if jn and wt then
                  local wsum = 0
                  for c = 1, 4 do wsum = wsum + (wt[vi * 4 + c] or 0) end
                  for c = 1, 4 do
                    local w = wt[vi * 4 + c] or 0
                    if w > 0 and wsum > 0 then
                      local node = skin.joints[(jn[vi * 4 + c] or 0) + 1]
                      if node ~= nil then inf[#inf + 1] = node; inf[#inf + 1] = w / wsum end
                    end
                  end
                end
                sk[#sk + 1] = inf
              end
            end
            res.meshes[#res.meshes + 1] = m
          end
        end
      end
    end
  end
  if #res.meshes == 0 then err("no triangle meshes") end
  if #texList > L.textures then err(("%d textures (limit %d)"):format(#texList, L.textures)) end
  if #errs > 0 then return nil, errs end
  -- a model skinned only in part: CmdlFormat needs every mesh skinned (else it stores it static)
  if skel then for _, m in ipairs(res.meshes) do if not m.skin then warns[#warns + 1] = "a mesh without the skin: the model is stored static" end end end
  local cmdl, info = Cmdl.build(res, function(tex) return tex.name end)
  if info.verts > L.verts then err(("%d vertices (limit %d)"):format(info.verts, L.verts)) end
  if info.triangles > L.tris then err(("%d triangles (limit %d)"):format(info.triangles, L.tris)) end
  if #errs > 0 then return nil, errs end
  -- animations -> .canm
  local canm, clipNames = nil, {}
  if skel and info.joints > 0 and j.animations and #j.animations > 0 then
    if #j.animations > L.clips then err(("%d animations (limit %d)"):format(#j.animations, L.clips)); return nil, errs end
    local clips = {}
    for ai, an in ipairs(j.animations) do
      local c, cerr = M.bakeClip(g, an, skel, jointNodes, world, scale, opts.loop ~= false)
      if not c then err(("animation %s: %s"):format(tostring(an.name or ai), tostring(cerr))) else
        clips[#clips + 1] = c; clipNames[#clipNames + 1] = an.name or ("clip" .. ai)
      end
    end
    if #errs > 0 then return nil, errs end
    canm = Canm.build(clips, #skel.joints)
  end
  return { cmdl = cmdl, canm = canm, info = info, textures = texList, clips = clipNames, joints = info.joints,
    bmin = info.bmin, bmax = info.bmax, sha1 = M.sha1(bytes), warnings = warns, bytes = #bytes }
end

-- ---- animation bake ------------------------------------------------------------------
local function sampleChannel(times, values, ncomp, interp, t)
  local n = #times
  if n == 0 then return nil end
  local cubic = interp == "CUBICSPLINE"
  local function val(k) -- k 1-based key
    local o = cubic and ((k - 1) * 3 + 1) * ncomp or (k - 1) * ncomp
    local out = {}
    for c = 1, ncomp do out[c] = values[o + c] end
    return out
  end
  if t <= times[1] then return val(1) end
  if t >= times[n] then return val(n) end
  local k = 1
  while k < n and times[k + 1] < t do k = k + 1 end
  local a, b = val(k), val(k + 1)
  if interp == "STEP" then return a end
  local u = (t - times[k]) / math.max(1e-9, times[k + 1] - times[k])
  local out = {}
  if ncomp == 4 then -- quaternion: nlerp on the short way
    local d = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
    local sgn = d < 0 and -1 or 1
    local l = 0
    for c = 1, 4 do out[c] = a[c] * (1 - u) + b[c] * sgn * u; l = l + out[c] * out[c] end
    l = sqrt(l)
    if l > 0 then for c = 1, 4 do out[c] = out[c] / l end end
    return out
  end
  for c = 1, ncomp do out[c] = a[c] + (b[c] - a[c]) * u end
  return out
end

local function packed(v)
  local s = ""
  repeat
    local b = v % 128
    v = floor(v / 128)
    if v > 0 then b = b + 128 end
    s = s .. char(b)
  until v == 0
  return s
end

-- frames: list of values at whole frames 0..N -> HSD LIN key bytes (collinear keys dropped)
function M.encodeKeys(values, eps)
  eps = eps or 1e-4
  local keep = { 1 }
  for i = 2, #values - 1 do
    local p = keep[#keep]
    local a, b = values[p], values[i + 1]
    local lin = a + (b - a) * (i - p) / (i + 1 - p)
    local ok = true
    -- every skipped frame between p and i + 1 must stay on the line
    for k = p + 1, i do
      local lk = a + (b - a) * (k - p) / (i + 1 - p)
      if abs(lk - values[k]) > eps then ok = false; break end
    end
    if not ok or abs(lin - values[i]) > eps then keep[#keep + 1] = i end
  end
  if #values > 1 then keep[#keep + 1] = #values end
  local out = {}
  for n, i in ipairs(keep) do
    local nxt = keep[n + 1]
    out[#out + 1] = char(0x02) .. Cmdl.f32le(values[i]) .. packed(nxt and (nxt - i) or 0)
  end
  return table.concat(out), #keep
end

function M.bakeClip(g, an, skel, jointNodes, world, scale, loop)
  local j = g.json
  local L = M.LIMITS
  local chans = {} -- node index (0-based) -> { translation, rotation, scale }
  local tEnd = 0
  for _, ch in ipairs(an.channels or {}) do
    local tg = ch.target or {}
    local smp = at(an.samplers, ch.sampler)
    if smp and tg.node ~= nil and (tg.path == "translation" or tg.path == "rotation" or tg.path == "scale") then
      local times = M.accessor(g, smp.input)
      local vals, nc = M.accessor(g, smp.output)
      if times and vals then
        chans[tg.node] = chans[tg.node] or {}
        chans[tg.node][tg.path] = { times = times, values = vals, nc = nc, interp = smp.interpolation or "LINEAR" }
        if times[#times] and times[#times] > tEnd then tEnd = times[#times] end
      end
    end
  end
  local frames = floor(tEnd * M.FPS + 0.5)
  if frames < 1 then return nil, "no keys" end
  if frames > L.frames then return nil, ("%d frames (limit %d)"):format(frames, L.frames) end
  local nodes = j.nodes
  local tracks = {}
  for ji, jt in ipairs(skel.joints) do
    local ni = jt.node
    local cs = chans[ni]
    if cs then
      local n = nodes[ni + 1]
      local parentFold
      if jt.parent == 0 then
        -- the same fold as the rest pose: a non-joint parent's world
        local pi
        for i, nd in ipairs(nodes) do for _, c in ipairs(nd.children or {}) do if c == ni then pi = i end end end
        parentFold = pi and world[pi] or nil
      end
      local series = { {}, {}, {}, {}, {}, {}, {}, {}, {} }
      local prev
      for f = 0, frames do
        local t = f / M.FPS
        local T = cs.translation and sampleChannel(cs.translation.times, cs.translation.values, 3, cs.translation.interp, t) or n.translation
        local R = cs.rotation and sampleChannel(cs.rotation.times, cs.rotation.values, 4, cs.rotation.interp, t) or n.rotation
        local S = cs.scale and sampleChannel(cs.scale.times, cs.scale.values, 3, cs.scale.interp, t) or n.scale
        local l = M.trsMatrix(T, R, S)
        if parentFold then l = mul(parentFold, l) end
        l[4], l[8], l[12] = l[4] * scale, l[8] * scale, l[12] * scale
        local tt, rr, ss = M.decompose(l)
        if prev then -- keep Euler angles continuous (no 2 pi jumps)
          for c = 1, 3 do
            local d = rr[c] - prev[c]
            while d > math.pi do rr[c] = rr[c] - 2 * math.pi; d = d - 2 * math.pi end
            while d < -math.pi do rr[c] = rr[c] + 2 * math.pi; d = d + 2 * math.pi end
          end
        end
        prev = rr
        local row = { rr[1], rr[2], rr[3], tt[1], tt[2], tt[3], ss[1], ss[2], ss[3] }
        for c = 1, 9 do series[c][f + 1] = row[c] end
      end
      local rest = { jt.r[1], jt.r[2], jt.r[3], jt.t[1], jt.t[2], jt.t[3], jt.s[1], jt.s[2], jt.s[3] }
      for c = 1, 9 do
        local s = series[c]
        local moves = false
        for k = 1, #s do if abs(s[k] - rest[c]) > 1e-5 then moves = true; break end end
        if moves then
          local kb = M.encodeKeys(s)
          tracks[#tracks + 1] = { joint = ji, channel = c, vfmt = 0, sfmt = 0, start = 0, bytes = kb }
        end
      end
    end
  end
  return { frames = frames, loop = loop, set = 1, tracks = tracks }
end

-- ---- the disc guard ------------------------------------------------------------------
-- A COLOSSEUM+ model must be original. The guard compares a converted model
-- against the player's imported disc (read only, numbers only, nothing kept):
--   geometry: cached disc models / rooms whose triangle count is within 2 %
--     are read and their vertex positions, normalised to their bounds and
--     quantised (1/512), compared as sets; >= GUARD_SIMILAR shared -> refused;
--   textures: disc textures of the same width x height are decoded and
--     compared as 8 x 8 colour thumbnails; a near match -> refused (needs
--     love.image to decode ours; skipped with a note otherwise).
-- env = { index = import index, cache = ColosseumCache (read) }; returns ok, why, stats
local function positionSet(bytes, vcount, voff, bmin, bmax, cap)
  local set, n = {}, 0
  local ex, ey, ez = math.max(1e-6, bmax[1] - bmin[1]), math.max(1e-6, bmax[2] - bmin[2]), math.max(1e-6, bmax[3] - bmin[3])
  local p = hasFfi and ffi.cast("const uint8_t*", bytes) or nil
  local step = math.max(1, floor(vcount / (cap or 20000)))
  for i = 0, vcount - 1, step do
    local o = voff + i * 28
    local x, y, z
    if p then local f = ffi.cast("const float*", p + o); x, y, z = f[0], f[1], f[2]
    else x, y, z = f32at(bytes, o), f32at(bytes, o + 4), f32at(bytes, o + 8) end
    local k = floor((x - bmin[1]) / ex * 512 + 0.5) .. "," .. floor((y - bmin[2]) / ey * 512 + 0.5) .. "," .. floor((z - bmin[3]) / ez * 512 + 0.5)
    if not set[k] then set[k] = true; n = n + 1 end
  end
  return set, n
end
M.positionSet = positionSet

function M.similarity(a, na, b, nb)
  if na == 0 or nb == 0 then return 0 end
  local shared = 0
  for k in pairs(a) do if b[k] then shared = shared + 1 end end
  return shared / math.max(na, nb)
end

local function thumb(rgba, w, h)
  -- 8 x 8 mean colour cells (rgba: string w*h*4)
  local out = {}
  local p = hasFfi and ffi.cast("const uint8_t*", rgba) or nil
  for cy = 0, 7 do
    for cx = 0, 7 do
      local x0, x1 = floor(cx * w / 8), math.max(floor(cx * w / 8) + 1, floor((cx + 1) * w / 8))
      local y0, y1 = floor(cy * h / 8), math.max(floor(cy * h / 8) + 1, floor((cy + 1) * h / 8))
      local r, g, b, n = 0, 0, 0, 0
      for y = y0, math.min(h, y1) - 1, math.max(1, floor((y1 - y0) / 4)) do
        for x = x0, math.min(w, x1) - 1, math.max(1, floor((x1 - x0) / 4)) do
          local o = (y * w + x) * 4
          if p then r, g, b = r + p[o], g + p[o + 1], b + p[o + 2]
          else local a1, a2, a3 = byte(rgba, o + 1, o + 3); r, g, b = r + a1, g + a2, b + a3 end
          n = n + 1
        end
      end
      n = math.max(1, n)
      out[#out + 1] = r / n; out[#out + 1] = g / n; out[#out + 1] = b / n
    end
  end
  return out
end
M.thumb = thumb

local function thumbDiff(a, b)
  local s = 0
  for i = 1, #a do s = s + abs(a[i] - b[i]) end
  return s / #a
end

local function discRgba(cache, hash, rec)
  local Tex = require("src.colosseum.TexCodec")
  if rec.k == "dxt" then
    local s = cache:read("assets/generated/t/" .. hash .. ".dds")
    if not s then return nil end
    local data = Tex.decodeDxt1(s:sub(129, 128 + Tex.dxt1Size(rec.w, rec.h)), rec.w, rec.h)
    if type(data) ~= "string" and data.getString then data = data:getString() end
    return data
  end
  local s = cache:read("assets/generated/t/" .. hash .. ".rgba")
  if not s then return nil end
  local data = Tex.unpackRgba(s, false)
  if type(data) ~= "string" and data and data.getString then data = data:getString() end
  return data
end

function M.guard(conv, env)
  local st = { models = 0, textures = 0, capped = false, notes = {} }
  if not (env and env.index and env.cache) then return true, "no disc index to compare against", st end
  local ours = Cmdl.parse(conv.cmdl)
  if not ours then return false, "the converted model does not parse", st end
  local aSet, an = positionSet(conv.cmdl, ours.vertexCount, ours.vertexOffset, ours.bmin, ours.bmax)
  local tris = conv.info.triangles
  local lists = { env.index.models or {}, env.index.rooms or {} }
  if tris < M.GUARD_MIN_TRIS then lists = {}; st.notes[#st.notes + 1] = ("geometry: %d triangles is a primitive, not compared"):format(tris) end
  local seenFile = {}
  for _, list in ipairs(lists) do
    for _, rec in ipairs(list) do
      if rec.file and rec.tris and not seenFile[rec.file] and abs(rec.tris - tris) <= math.max(1, tris * 0.02) then
        seenFile[rec.file] = true
        if st.models >= M.GUARD_MAX_CANDIDATES then st.capped = true; break end
        st.models = st.models + 1
        local b = Cmdl.decompress(env.cache:read(rec.file) or "")
        local m = b and Cmdl.parse(b)
        if m then
          local bSet, bn = positionSet(b, m.vertexCount, m.vertexOffset, m.bmin, m.bmax)
          local sim = M.similarity(aSet, an, bSet, bn)
          if sim >= M.GUARD_SIMILAR then
            return false, ("geometry matches a disc model (%s %s, %d%% of positions)"):format(tostring(rec.archive), tostring(rec.name), floor(sim * 100)), st
          end
        end
      end
    end
  end
  if st.capped then st.notes[#st.notes + 1] = "geometry: compared the first " .. M.GUARD_MAX_CANDIDATES .. " candidates" end
  -- textures
  local textures = env.index.textures or {}
  for _, t in ipairs(conv.textures or {}) do
    local okI, rgba, w, h = pcall(function()
      local id = love.image.newImageData(love.filesystem.newFileData(t.bytes, "t." .. (t.kind or "png")))
      return id:getString(), id:getWidth(), id:getHeight()
    end)
    if not okI then st.notes[#st.notes + 1] = "texture " .. t.name .. ": not decoded here (" .. tostring(rgba):sub(1, 60) .. "), compared by size only"
    else
      local mine = thumb(rgba, w, h)
      local n = 0
      for hash, rec in pairs(textures) do
        if rec.w == w and rec.h == h then
          n = n + 1
          if n > M.GUARD_MAX_TEXTURES then st.capped = true; st.notes[#st.notes + 1] = "texture " .. t.name .. ": compared the first " .. M.GUARD_MAX_TEXTURES; break end
          st.textures = st.textures + 1
          local th4 = env.thumbs4 and env.thumbs4[hash] -- hitch1: the worker (assets/GlbStore4) decodes each disc texture once for all models
          if th4 == nil then
            local okD, d = pcall(discRgba, env.cache, hash, rec)
            th4 = okD and d and #d >= w * h * 4 and thumb(d, w, h) or false
            if env.thumbs4 then env.thumbs4[hash] = th4 end
          end
          if th4 and thumbDiff(mine, th4) < 3 then -- hitch1
            return false, ("texture %s matches disc texture %s"):format(tostring(t.image or t.name), hash), st
          end
        end
      end
    end
  end
  return true, nil, st
end

-- ---- the save-folder cache + runtime models -----------------------------------------
local function fsWrite(path, data)
  if not (love and love.filesystem) then return false end
  local dir = path:match("^(.*)/[^/]*$")
  if dir then pcall(love.filesystem.createDirectory, dir) end
  return pcall(love.filesystem.write, path, data)
end
local function fsRead(path)
  if not (love and love.filesystem) then return nil end
  local ok, s = pcall(love.filesystem.read, path)
  return ok and type(s) == "string" and s or nil
end

M.state = { converted = {}, log = {} }
local function log(s)
  local l = M.state.log
  l[#l + 1] = s
  if #l > 60 then table.remove(l, 1) end
  pcall(function() require("src.core.Logger").info("colosseum+ models: %s", s) end)
end
M.logLine = log

-- serialise the small meta table (strings / numbers / booleans / lists)
local function ser(v, ind)
  ind = ind or ""
  if type(v) == "table" then
    local parts = {}
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      local kk = type(k) == "number" and ("[" .. k .. "]") or ("[" .. ("%q"):format(k) .. "]")
      parts[#parts + 1] = ind .. "  " .. kk .. " = " .. ser(v[k], ind .. "  ")
    end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. ind .. "}"
  elseif type(v) == "string" then return ("%q"):format(v)
  else return tostring(v) end
end

-- def = the `models` record entry { id, file, scale?, loop? }; reads the .glb from the
-- repo data dir (love.filesystem), converts unless the save cache has this SHA-1,
-- guards against the disc, writes the save cache. -> conv or nil, errors
M.FOLIAGE2_OLD = { ["models/lib_dry_grass.glb"] = "models/lib_dry_grass_r4.glb", ["models/lib_desert_shrub.glb"] = "models/lib_desert_shrub_r4.glb", ["models/lib_prickly_pear.glb"] = "models/lib_prickly_pear_r4.glb", ["models/lib_reeds.glb"] = "models/lib_reeds_r4.glb" } -- foliage2: FOLIAGE2OFF=1 = the round-4 plant files
M.CPMODEL1 = os.getenv("CPMODEL1OFF") ~= "1" -- cpmodel1: the re-made props (files *_cpm1.glb); false / CPMODEL1OFF=1 = each one's older file, same ids and bounds
function M.CPMODEL1_OLD(file) return (tostring(file):gsub("_cpm1%.glb$", ".glb")) end -- cpmodel1
M.CPMODEL2 = os.getenv("CPMODEL2OFF") ~= "1" -- cpmodel2: the second batch (files *_cpm2.glb) and its far versions (assets/PieceLod); false / CPMODEL2OFF=1 = the older files, same ids and bounds
function M.CPMODEL2_OLD(file) return (tostring(file):gsub("_lod_cpm2%.glb$", ".glb"):gsub("_cpm2%.glb$", ".glb")) end -- cpmodel2
M.CPMODEL2_NEW = { lib_lab_sign = true, lib_lab_column = true, lib_lab_scanner = true, lib_lab_core = true, lib_lab_crate = true, lib_sick_bed = true, lib_lab_column_lod = true, lib_lab_scanner_lod = true, lib_lab_core_lod = true, lib_sick_bed_lod = true } -- cpmodel2: pieces with no older file
M.CPMODEL3 = os.getenv("CPMODEL3OFF") ~= "1" -- cpmodel3: the third batch (files *_cpm3.glb) and the far versions made with it (of MODELS-1's pieces too); false / CPMODEL3OFF=1 = the older files, same ids and bounds
function M.CPMODEL3_OLD(file) return (tostring(file):gsub("_lod_cpm3%.glb$", ".glb"):gsub("_cpm3%.glb$", ".glb")) end -- cpmodel3
M.CPMODEL4 = os.getenv("CPMODEL4OFF") ~= "1" -- cpmodel4: the fourth batch (files *_cpm4.glb) and its far versions; false / CPMODEL4OFF=1 = the older files, same ids and bounds
function M.CPMODEL4_OLD(file) return (tostring(file):gsub("lib_sign_cells_cpm4%.glb$", "lib_sign_cells_cpm3.glb"):gsub("_lod_cpm4%.glb$", ".glb"):gsub("_cpm4%.glb$", ".glb")) end -- cpmodel4
M.CPMODEL5 = os.getenv("CPMODEL5OFF") ~= "1" -- cpmodel5: the fifth batch (files *_cpm5.glb: the ORRE RAIL's car, the coast, the mine, the boards) and its far versions; false / CPMODEL5OFF=1 = the older files, same ids and bounds
function M.CPMODEL5_OLD(file) return (tostring(file):gsub("_lod_cpm5%.glb$", ".glb"):gsub("_cpm5%.glb$", ".glb")) end -- cpmodel5
M.CPMODEL6 = os.getenv("CPMODEL6OFF") ~= "1" -- cpmodel6: the sixth batch (files *_cpm6.glb: AERIE II's machines, the road gate, the observatory, the stall, the pylon + nine pieces whose blocks had lost their colour) and its far versions; false / CPMODEL6OFF=1 = the older files, same ids and bounds
function M.CPMODEL6_OLD(file) return (tostring(file):gsub("_lod_cpm6b?%.glb$", ".glb"):gsub("_cpm6b?%.glb$", ".glb")) end -- cpmodel6 (6b: a second try under a new name)
M.CPMODEL7 = os.getenv("CPMODEL7OFF") ~= "1" -- cpmodel7: the seventh and last batch (files *_cpm7.glb: the AERIE wreck's dais and debris, the statues' pedestals, the roads' scrub, rocks and trees) and its far versions; false / CPMODEL7OFF=1 = the older files, same ids and bounds
function M.CPMODEL7_OLD(file) return (tostring(file):gsub("_lod_cpm7%.glb$", ".glb"):gsub("_cpm7%.glb$", ".glb")) end -- cpmodel7
M.CPMODEL3_NEW = { lib_sign_dock = true, lib_sign_slides = true, lib_sign_cells = true, lib_sign_hall = true, lib_sign_tower = true } -- cpmodel3: pieces with no older file
M.CPCMOD2 = os.getenv("CPCMOD2OFF") ~= "1" -- cpcmod2: the AERIE wreck's loose pieces (*_cc2.glb) + the THREE CROWNS perches (lib_perch*_cpw8.glb) and their far versions; false / CPCMOD2OFF=1 = the older files, same ids and bounds
M.CPCMOD2_FILES = { ["models/lib_perch_cpw8.glb"] = "models/lib_perch_cpw3.glb", ["models/lib_perch_snow_cpw8.glb"] = "models/lib_perch_snow_cpw3.glb", ["models/lib_perch_storm_cpw8.glb"] = "models/lib_perch_storm_cpp2.glb", ["models/lib_perch_ember_cpw8.glb"] = "models/lib_perch_ember_cpp2.glb" } -- cpcmod2
function M.CPCMOD2_OLD(file) file = tostring(file); return M.CPCMOD2_FILES[(file:gsub("_lod_cpw8%.glb$", "_cpw8.glb"))] or (file:gsub("_lod_cc2%.glb$", "_ci5.glb"):gsub("_cc2%.glb$", "_ci5.glb")) end -- cpcmod2
M.convert4 = M.convert -- hitch1: (GlbStore4 asks whether another one was put in its place)
M.STAT4 = true -- hitch1: a model used again in this session: its .glb is not read and hashed again while size and date are the same
function M.prepare(def, env)
  env = env or {}
  local base = env.base or "src/colosseum/plus/data/"
  local file = (os.getenv("FOLIAGE2OFF") == "1" and M.FOLIAGE2_OLD[def.file]) or def.file -- foliage2
  if not M.CPMODEL7 then file = M.CPMODEL7_OLD(file) end -- cpmodel7
  if not M.CPMODEL6 then file = M.CPMODEL6_OLD(file) end -- cpmodel6
  if not M.CPMODEL5 then file = M.CPMODEL5_OLD(file) end -- cpmodel5
  if not M.CPMODEL4 then file = M.CPMODEL4_OLD(file) end -- cpmodel4
  if not M.CPMODEL3 and not M.CPMODEL3_NEW[def.id] then file = M.CPMODEL3_OLD(file) end -- cpmodel3
  if not M.CPCMOD2 then file = M.CPCMOD2_OLD(file) end -- cpcmod2
  if not M.CPMODEL1 then file = M.CPMODEL1_OLD(file) end -- cpmodel1
  if not M.CPMODEL2 and not M.CPMODEL2_NEW[def.id] then file = M.CPMODEL2_OLD(file) end -- cpmodel2
  local stat4 -- hitch1
  if M.STAT4 and not env.readGlb and love and love.filesystem and love.filesystem.getInfo then
    local okS, fi = pcall(love.filesystem.getInfo, base .. file)
    stat4 = okS and fi and fi.modtime and fi.size and (base .. file .. "|" .. fi.modtime .. "|" .. fi.size) or nil
    local h4 = stat4 and M.state.converted[def.id]
    if h4 and h4.stat4 == stat4 and h4.opt == ("scale=%s loop=%s"):format(tostring(def.scale or 1), tostring(def.loop ~= false)) then h4.mtime = fi.modtime; return h4 end
  end
  local glb = env.readGlb and env.readGlb(base .. file) or fsRead(base .. file) -- foliage2: file (was def.file)
  if not glb then return nil, { "missing " .. base .. tostring(file) } end -- foliage2
  local sha = M.sha1(glb)
  if not env.mtime and love and love.filesystem then
    local okI, fi = pcall(love.filesystem.getInfo, base .. file) -- foliage2
    env.mtime = okI and fi and fi.modtime or nil
  end
  local opt = ("scale=%s loop=%s"):format(tostring(def.scale or 1), tostring(def.loop ~= false)) -- conversion options (a change converts again)
  local hit = M.state.converted[def.id]
  if hit and hit.sha1 == sha and hit.opt == opt then hit.mtime = env.mtime or hit.mtime; return hit end
  -- the save folder's copy of an earlier conversion of the same bytes
  local metaSrc = fsRead(M.SAVE_DIR .. def.id .. ".meta.lua")
  local conv
  if metaSrc then
    local okM, meta = pcall(function() local f = load(metaSrc, "meta", "t", {}); return f and f() end)
    if okM and type(meta) == "table" and meta.sha1 == sha and meta.opt == opt and meta.guard == "ok" and meta.cacheVersion == env.cacheVersion then
      local cm = fsRead(M.SAVE_DIR .. def.id .. ".cmdl")
      local ca = meta.canm and fsRead(M.SAVE_DIR .. def.id .. ".canm") or nil
      local texs, good = {}, cm ~= nil
      for _, t in ipairs(meta.textures or {}) do
        local b = fsRead(M.SAVE_DIR .. t.name .. "." .. (t.kind or "png"))
        if not b then good = false end
        texs[#texs + 1] = { name = t.name, kind = t.kind, w = t.w, h = t.h, bytes = b, image = t.image }
      end
      if good then
        cm = Cmdl.decompress(cm)
        ca = ca and Canm.decompress(ca) or nil
        local info = Cmdl.parse(cm)
        conv = { cmdl = cm, canm = ca, textures = texs, sha1 = sha, clips = meta.clips or {}, fromSave = true,
          info = { triangles = math.floor((info and info.indexCount or 0) / 3), verts = info and info.vertexCount or 0, joints = meta.joints or 0 },
          bmin = info and info.bmin, bmax = info and info.bmax, warnings = {} }
      end
    end
  end
  if not conv and env.peek4 then return nil, { "not converted yet" } end -- hitch1: (GlbStore4.want only asks)
  if not conv and not M.WORKER4 and not env.settled4 and M.convert == M.convert4 then -- hitch1: made by the worker thread where that saves a long frame (assets/GlbStore4)
    local okG, G4 = pcall(require, "src.colosseum.plus.assets.GlbStore4")
    if okG and G4.ON then
      local okS, r, e4 = pcall(G4.settle, M, def, env)
      if okS and r == "saved" then env.settled4 = true; return M.prepare(def, env) end
      if okS and r == "failed" then return nil, e4 end
    end
  end
  if not conv then
    local errs
    local t0 = os.clock()
    conv, errs = M.convert(glb, { scale = def.scale, loop = def.loop, id = def.id })
    if conv then conv.convertMs = (os.clock() - t0) * 1000 end
    if not conv then return nil, errs end
    local t1 = os.clock()
    local ok, why, st = M.guard(conv, env)
    conv.guardStats = st
    conv.guardMs = (os.clock() - t1) * 1000
    if not ok then return nil, { "REFUSED: " .. tostring(why) } end
    -- the save cache (the port's own formats)
    fsWrite(M.SAVE_DIR .. def.id .. ".cmdl", Cmdl.compress(conv.cmdl))
    if conv.canm then fsWrite(M.SAVE_DIR .. def.id .. ".canm", Canm.compress(conv.canm)) end
    local tl = {}
    for _, t in ipairs(conv.textures) do
      fsWrite(M.SAVE_DIR .. t.name .. "." .. (t.kind or "png"), t.bytes)
      tl[#tl + 1] = { name = t.name, kind = t.kind, w = t.w, h = t.h, image = t.image }
    end
    fsWrite(M.SAVE_DIR .. def.id .. ".meta.lua", "return " .. ser({ id = def.id, file = def.file, sha1 = sha, opt = opt, guard = "ok",
      cacheVersion = env.cacheVersion, textures = tl, clips = conv.clips, joints = conv.info.joints, canm = conv.canm ~= nil,
      verts = conv.info.verts, tris = conv.info.triangles }))
    log(("%s: converted %s (%d tris, %d joints, %d clips, %d textures) in %.0f ms, guard %d models / %d textures in %.0f ms"):format(def.id, def.file,
      conv.info.triangles, conv.info.joints or 0, #conv.clips, #conv.textures, conv.convertMs or 0, st and st.models or 0, st and st.textures or 0, conv.guardMs or 0))
  end
  conv.def = def
  conv.opt = opt
  conv.mtime = env.mtime
  conv.stat4 = stat4 -- hitch1
  M.state.converted[def.id] = conv
  return conv
end

M.LIGHTS = { amb = { 0.5, 0.48, 0.45 }, inf = { { 0.35, 0.8, 0.45, 0.62, 0.6, 0.55 } } }

-- the model for a field (FieldActor.model's shape: { rec, mesh, anims, clips, speeds })
-- id: "plus:<id>" or "<id>"; content: PlusContent result (its models list)
function M.fieldModel(field, id, content, env)
  id = tostring(id):gsub("^plus:", "")
  local def = content and content.models and content.models[id]
  if not def then return nil, "no + model " .. id .. " (models data)" end
  env = env or {}
  env.index = env.index or field.index
  env.cache = env.cache or field.cache
  env.cacheVersion = env.cacheVersion or (field.index and field.index.cacheVersion)
  local conv, errs = M.prepare(def, env)
  if not conv then
    local why = type(errs) == "table" and table.concat(errs, "; ") or tostring(errs)
    log(id .. ": " .. why)
    return nil, why
  end
  field.models = field.models or {}
  local key = M.MESH_FILE_PREFIX .. id .. "@" .. conv.sha1:sub(1, 12) .. "/" .. tostring(conv.opt)
  local m = field.models[key]
  if m then return m end
  -- textures straight into the field's TexCache (released with the room)
  local tc = field.texCache
  if tc and love and love.graphics then
    for _, t in ipairs(conv.textures) do
      if tc.images[t.name] == nil then
        local ok, img = pcall(function()
          local i = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(t.bytes, t.name .. "." .. (t.kind or "png"))), { mipmaps = true })
          i:setFilter("linear", "linear"); pcall(i.setMipmapFilter, i, "linear")
          return i
        end)
        tc.images[t.name] = ok and img or false
        if ok and img then local D62 = require("src.colosseum.render.gfx.GfxDroid60"); if D62.pngSolid(t.bytes) then D62.solid[img] = true end end -- droid602
        if not ok then log(id .. ": texture " .. t.name .. ": " .. tostring(img)) end
      end
    end
  end
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local mesh, merr = CmdlMesh.fromBytes(conv.cmdl, tc)
  local rec = { file = key, name = "plus:" .. id, archive = "plus", plus = true, bmin = conv.bmin, bmax = conv.bmax,
    lights = M.LIGHTS, anim = conv.canm and key or nil, cmdl1 = conv.cmdl } -- collfit1: (Pieces.fieldModel reads the outline, then lets it go)
  m = { rec = rec, mesh = mesh, err = merr, clips = {}, speeds = {} }
  if mesh and conv.canm and mesh.skin then
    local parsed, aerr = Canm.parse(conv.canm)
    m.anims, m.animErr = parsed, aerr
  end
  field.models[key] = m
  return m
end

-- hot reload: has any converted model's .glb changed on disk? (love.filesystem modtime)
function M.changed(content, base)
  if not (love and love.filesystem and content and content.models) then return false end
  base = base or "src/colosseum/plus/data/"
  for id, def in pairs(content.models) do
    local i = love.filesystem.getInfo(base .. ((os.getenv("FOLIAGE2OFF") == "1" and M.FOLIAGE2_OLD[def.file]) or def.file)) -- foliage2: the file prepare read
    local mt = i and i.modtime
    local c = M.state.converted[id]
    if c and mt and c.mtime and mt ~= c.mtime then return true, id end
  end
  return false
end

return M
