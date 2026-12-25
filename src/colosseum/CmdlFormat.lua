-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- .CMDL: ONE CACHED MODEL, READY TO UPLOAD.
--
-- What the importer writes for every room and model, so a launch never
-- decodes a HAL DAT again: the vertex buffer is already in the GPU layout
-- LÖVE's newMesh takes, the index buffer is already u16/u32, and the
-- materials are draw ranges into it (one draw call per material). No Lua
-- table per vertex anywhere on the load path -- love.data.newByteData +
-- Mesh:setVertices / setVertexMap copy it straight in.
--
-- Layout, little-endian (the CPU order of every target):
--   0x00 "CMDL"            0x04 u32 format version (1)
--   0x08 u32 vertex count  0x0C u32 index count
--   0x10 u32 index size (2 or 4)
--   0x14 u32 material count
--   0x18 u32 vertex stride (28)
--   0x1C u32 flags (0; bit 0 reserved for skinning data)
--   0x20 f32 x3 bounds min  0x2C f32 x3 bounds max
--   0x38 u32 texture count  0x3C u32 offset of the vertex buffer
--   0x40 u32 offset of the index buffer
--   0x44 u32 offset of the material table  0x48 u32 offset of the texture names
--   0x4C u32 joint count (version 2; 0 = static)
--   0x50 u32 offset of the joint table   0x54 u32 offset of the skin buffer
--   0x58 u32 palette size                0x5C u32 offset of the palette
--   (flags bit 0 = skinned: all four are set)
--   joints, 96 bytes each, depth-first (child before next: the AnimJoint
--     order): i32 parent (1-based, 0 = root), u32 JObj flags,
--     f32 x3 rotation, f32 x3 scale, f32 x3 translation, u32 0,
--     f32 x12 inverse bind matrix (3x4 row-major; the JObj's own, or the
--     inverse of its rest world) -- skinned vertices are in bind space
--   palette: u16 per entry, the 1-based joint each skin index means
--     (only joints that some vertex follows), padded to 4 bytes
--   skin buffer: per vertex u8 x4 palette index, u8 x4 weight (sum 255) --
--     a second vertex stream next to the main one (attachAttribute)
--   materials, 32 bytes each (version 1) / 48 (version 2):
--     u32 first index, u32 index count, i32 texture slot (-1 none),
--     u8 x4 diffuse RGBA, u32 flags (bit 0 translucent, bits 1-2 wrap S,
--     bits 3-4 wrap T; v2: bit 5 the base map is sphere-mapped (a
--     reflection map used alone), bits 8-11 the environment map's colour
--     op (HSD TObj: 3 blend, 4 modulate, 7 add); round 4 / cacheVersion 3:
--     bits 12-13 the PObjs' GX cull mode (1 front, 2 back -- materials are
--     split by it)), f32 uv scale S,
--     f32 uv scale T, u32 render mode; v2 adds i32 environment texture
--     slot (-1 none), f32 uv translate S, f32 uv translate T, u32 (round 18) the base
--     map's TObj colour op + the PEDesc blend: 0 none, else 0x100000 | colormap << 16 |
--     dst << 8 | src << 4 | type
--   texture names: 32 ASCII bytes each (the texture's cache hash)
--   vertex buffer: per vertex f32 x3 position, f32 x2 uv, u8 x4 colour,
--     u8 x4 normal (n * 127.5 + 127.5; w = 0)
--   index buffer: u16 or u32 per index, triangles
--
-- A file may be wrapped as "CMDZ" + lz4 (love.data) of the whole thing.

local F = {}

F.MAGIC, F.ZMAGIC = "CMDL", "CMDZ"
-- 2 = round 3: optional skeleton + skin stream (version 1 files still parse)
F.VERSION = 2
F.JOINT = 96
F.SKIN_STRIDE = 8
F.MAX_PALETTE = 255
F.STRIDE = 28
F.HEADER = 0x60
F.MATERIAL = 48 -- version 2 (version 1 files: 32)

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

local floor, char, byte = math.floor, string.char, string.byte

local function u32le(v) v = v % 4294967296; return char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256) end
local function u32at(s, o) local a, b, c, d = byte(s, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216 end

-- one scratch union (a ctype per call would exhaust LuaJIT's ctype table)
local F32U = hasFfi and ffi.new("union { float f; uint8_t b[4]; }") or nil

-- IEEE single <-> number without FFI (tests, consoles)
local function f32le(x)
  if F32U then
    F32U.f = x
    return char(F32U.b[0], F32U.b[1], F32U.b[2], F32U.b[3])
  end
  if x ~= x then return u32le(0x7FC00000) end
  local sign = 0
  if x < 0 or (x == 0 and 1 / x < 0) then sign = 0x80000000; x = -x end
  if x == math.huge then return u32le(sign + 0x7F800000) end
  if x == 0 then return u32le(sign) end
  local m, e = math.frexp(x) -- x = m * 2^e, 0.5 <= m < 1
  e = e + 126
  if e <= 0 then
    m = floor(m * 2 ^ (23 + e) + 0.5); e = 0
  else
    m = floor((m * 2 - 1) * 8388608 + 0.5)
    if m >= 8388608 then m = 0; e = e + 1 end
  end
  if e >= 255 then return u32le(sign + 0x7F800000) end
  return u32le(sign + e * 8388608 + m)
end
local function f32at(s, o)
  local v = u32at(s, o)
  local sign = v >= 0x80000000 and -1 or 1
  local e = floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return m == 0 and sign * math.huge or 0 / 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
F.f32le, F.f32at, F.u32le, F.u32at = f32le, f32at, u32le, u32at

local function clampByte(v)
  v = floor(v + 0.5)
  if v < 0 then return 0 elseif v > 255 then return 255 end
  return v
end

-- WRAP: GX 0 clamp, 1 repeat, 2 mirror
local function matFlags(m)
  local tex = m.texture
  local f = m.translucent and 1 or 0
  if tex then f = f + (tex.wrapS or 1) % 4 * 2 + (tex.wrapT or 1) % 4 * 8
  else f = f + 1 * 2 + 1 * 8 end
  if tex and tex.sphere then f = f + 32 end
  if m.env then f = f + ((m.env.colorOp or 7) % 16) * 256 end
  if m.cull then f = f + (m.cull % 4) * 4096 end
  if m.zFlags then f = f + m.zFlags end -- models r14: bits 14+ the z mode + alpha test (models/ZMode14)
  return f
end

-- Build a .cmdl from an HsdScene result (meshes with 12-number vertices).
-- texSlot(tex) -> 32-char texture name (or nil to drop the texture).
-- Returns bytes, info { verts, indices, materials, triangles, bmin, bmax, textures = {names} }.
function F.build(res, texSlot)
  local names, slotOf = {}, {}
  local mats = {}
  -- vertex dedupe per model: the key is the packed 28-byte vertex itself
  local vbuf, vcount, vcap = nil, 0, 0
  local vparts = {} -- non-FFI path: list of packed strings
  local keyOf = {}
  local idx, icount = {}, 0
  local inf = math.huge
  local mn, mx = { inf, inf, inf }, { -inf, -inf, -inf }
  local tmp, fview
  if hasFfi then
    tmp = ffi.new("uint8_t[28]")
    fview = ffi.cast("float*", tmp)
  end
  -- SKIN (res.skel from HsdScene opts.skin): per vertex up to 4 joints
  local skel = res.skel
  local skinned = skel and #skel.joints > 0
  if skinned then
    for _, m in ipairs(res.meshes) do if not m.skin then skinned = false end end
  end
  local palette, palOf, skinParts = {}, {}, {}
  local palOwner = {} -- models: palette slot -> the envelope owner whose model matrix a clip animates (models/Skin43)
  local gls = require("src.colosseum.render.gfx.GfxLayersImport").begin(res) -- gfx: extra TObj layers (nil: build unchanged)
  local skinCache = setmetatable({}, { __mode = "k" })
  local function skinBytes(inf)
    local s = inf and skinCache[inf]
    if s then return s end
    local js, ws = {}, {}
    if inf then
      -- merge repeated joints, keep the 4 heaviest, renormalise to 255
      local acc, order = {}, {}
      for k = 1, #inf, 2 do
        local ix = skel.index[inf[k]]
        if ix and inf.owner and skel.ownerAnim and skel.ownerAnim[inf.owner] and skel.index[inf.owner] then ix = ix + 65536 * skel.index[inf.owner] end -- models: one slot per (joint, animated owner)
        local w = inf[k + 1] or 0
        if ix and w == w and w > 0 then
          if not acc[ix] then acc[ix] = 0; order[#order + 1] = ix end
          acc[ix] = acc[ix] + w
        end
      end
      table.sort(order, function(a, b) if acc[a] ~= acc[b] then return acc[a] > acc[b] end return a < b end)
      local total = 0
      for k = 1, math.min(4, #order) do total = total + acc[order[k]] end
      local left = 255
      for k = 1, math.min(4, #order) do
        local ix = order[k]
        local slot = palOf[ix]
        if not slot then
          slot = #palette
          palette[slot + 1] = ix % 65536
          if ix >= 65536 then palOwner[slot + 1] = floor(ix / 65536) end -- models
          palOf[ix] = slot
        end
        local q = k == math.min(4, #order) and left or floor(acc[ix] / total * 255 + 0.5)
        if q > left then q = left end
        left = left - q
        js[k], ws[k] = slot, q
      end
    end
    if #js == 0 then
      -- no influence recorded: follow the first joint
      local slot = palOf[1]
      if not slot then slot = #palette; palette[slot + 1] = 1; palOf[1] = slot end
      js[1], ws[1] = slot, 255
    end
    for k = #js + 1, 4 do js[k], ws[k] = js[1], 0 end
    s = char(js[1] % 256, js[2] % 256, js[3] % 256, js[4] % 256, ws[1], ws[2], ws[3], ws[4])
    if inf then skinCache[inf] = s end
    return s
  end
  local function ensure(n)
    if n <= vcap then return end
    local cap = math.max(1024, vcap * 2, n)
    local nb = ffi.new("uint8_t[?]", cap * 28)
    if vbuf then ffi.copy(nb, vbuf, vcount * 28) end
    vbuf, vcap = nb, cap
  end
  local function slotFor(tex)
    local name = tex and texSlot and texSlot(tex)
    if not name then return -1 end
    local slot = slotOf[name]
    if not slot then slot = #names; names[#names + 1] = name; slotOf[name] = slot end
    return slot
  end
  for _, m in ipairs(res.meshes) do
    local tex = m.texture
    local slot = slotFor(tex)
    local envSlot = slotFor(m.env)
    local first = icount
    local v = m.verts
    local sk = skinned and m.skin or nil
    local swy = v.sway -- foliage1: the road ground cover's per-vertex sway bytes -> the normal's w byte (road/Foliage1; else 0)
    for i = 1, #v, 12 do
      local x, y, z = v[i], v[i + 1], v[i + 2]
      if x ~= x then x = 0 end; if y ~= y then y = 0 end; if z ~= z then z = 0 end
      if x < mn[1] then mn[1] = x end; if x > mx[1] then mx[1] = x end
      if y < mn[2] then mn[2] = y end; if y > mx[2] then mx[2] = y end
      if z < mn[3] then mn[3] = z end; if z > mx[3] then mx[3] = z end
      local key
      local r, g, b, a = clampByte(v[i + 5]), clampByte(v[i + 6]), clampByte(v[i + 7]), clampByte(v[i + 8])
      local nx, ny, nz = clampByte(v[i + 9] * 127.5 + 127.5), clampByte(v[i + 10] * 127.5 + 127.5), clampByte(v[i + 11] * 127.5 + 127.5)
      if hasFfi then
        fview[0], fview[1], fview[2], fview[3], fview[4] = x, y, z, v[i + 3], v[i + 4]
        tmp[20], tmp[21], tmp[22], tmp[23] = r, g, b, a
        tmp[24], tmp[25], tmp[26], tmp[27] = nx, ny, nz, swy and swy[(i - 1) / 12 + 1] or 0 -- foliage1
        key = ffi.string(tmp, 28)
      else
        key = f32le(x) .. f32le(y) .. f32le(z) .. f32le(v[i + 3]) .. f32le(v[i + 4])
          .. char(r, g, b, a, nx, ny, nz, swy and swy[(i - 1) / 12 + 1] or 0) -- foliage1
      end
      local sb
      if sk then
        sb = skinBytes(sk[(i - 1) / 12 + 1] or nil)
        key = key .. sb
      end
      local ux = gls and m.uvx and m.uvx[(i - 1) / 12 + 1] or nil; if ux then key = key .. gls.key(ux) end -- gfx: the layers' UVs part of the vertex
      local id = keyOf[key]
      if not id then
        id = vcount
        keyOf[key] = id
        if hasFfi then ensure(vcount + 1); ffi.copy(vbuf + vcount * 28, tmp, 28)
        else vparts[#vparts + 1] = key:sub(1, 28) end
        if sb then skinParts[vcount + 1] = sb end
        vcount = vcount + 1
        if gls then gls.put(vcount, ux) end -- gfx
      end
      icount = icount + 1
      idx[icount] = id
    end
    if icount > first then
      local d = m.diffuse or { 255, 255, 255, 255 }
      local us, ut = 1, 1
      if tex and tex.repeatS and tex.scaleS and math.abs(tex.scaleS) > 1e-6 then us = tex.repeatS / tex.scaleS end
      if tex and tex.repeatT and tex.scaleT and math.abs(tex.scaleT) > 1e-6 then ut = tex.repeatT / tex.scaleT end
      mats[#mats + 1] = { first = first, count = icount - first, slot = slot,
        r = clampByte(d[1]), g = clampByte(d[2]), b = clampByte(d[3]), a = clampByte(d[4]),
        flags = matFlags(m) - ((m.env and envSlot < 0) and ((m.env.colorOp or 7) % 16) * 256 or 0),
        us = us, ut = ut, renderMode = m.renderMode or 0,
        env = envSlot, ts = tex and tex.transS or 0, tt = tex and tex.transT or 0, pe = m.pe or 0 }
      if gls and m.layers then gls.mat(#mats, m.layers, slotFor) end -- gfx: the material's extra layers (trailer)
    end
  end
  if vcount == 0 then mn, mx = { 0, 0, 0 }, { 0, 0, 0 } end
  local isize = vcount > 65535 and 4 or 2
  -- index buffer
  local ibytes
  if hasFfi then
    local ib = ffi.new(isize == 2 and "uint16_t[?]" or "uint32_t[?]", math.max(1, icount))
    for i = 1, icount do ib[i - 1] = idx[i] end
    ibytes = ffi.string(ib, icount * isize)
  else
    local parts = {}
    for i = 1, icount do
      local v = idx[i]
      parts[i] = isize == 2 and char(v % 256, floor(v / 256)) or u32le(v)
    end
    ibytes = table.concat(parts)
  end
  local vbytes = hasFfi and (vcount > 0 and ffi.string(vbuf, vcount * 28) or "") or table.concat(vparts)
  -- tables
  local mt = {}
  for i, m in ipairs(mats) do
    mt[i] = u32le(m.first) .. u32le(m.count) .. u32le(m.slot < 0 and 0xFFFFFFFF or m.slot)
      .. char(m.r, m.g, m.b, m.a) .. u32le(m.flags) .. f32le(m.us) .. f32le(m.ut) .. u32le(m.renderMode)
      .. u32le(m.env < 0 and 0xFFFFFFFF or m.env) .. f32le(m.ts == m.ts and m.ts or 0) .. f32le(m.tt == m.tt and m.tt or 0) .. u32le(m.pe or 0)
  end
  local nt = {}
  for i, n in ipairs(names) do nt[i] = (n .. string.rep("\0", 32)):sub(1, 32) end
  if skinned and (#palette == 0 or #palette > F.MAX_PALETTE or vcount == 0) then skinned = false end
  local jt, pt = {}, {}
  if skinned then
    for i, j in ipairs(skel.joints) do
      jt[i] = u32le(j.parent or 0) .. u32le(j.flags or 0)
        .. f32le(j.r[1]) .. f32le(j.r[2]) .. f32le(j.r[3])
        .. f32le(j.s[1]) .. f32le(j.s[2]) .. f32le(j.s[3])
        .. f32le(j.t[1]) .. f32le(j.t[2]) .. f32le(j.t[3]) .. (j.ikLen and f32le(j.ikLen) or u32le(0)) -- models: +44 the IK hint length (0 = none)
      local ib = j.invBind or { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
      local q = {}
      for k = 1, 12 do q[k] = f32le(ib[k] == ib[k] and ib[k] or 0) end
      jt[i] = jt[i] .. table.concat(q)
    end
    for i, ix in ipairs(palette) do pt[i] = char(ix % 256, floor(ix / 256) % 256) end
    if #pt % 2 == 1 then pt[#pt + 1] = "\0\0" end
  end
  local jtBytes, ptBytes = table.concat(jt), table.concat(pt)
  local matOff = F.HEADER
  local texOff = matOff + #mats * F.MATERIAL
  local jOff = texOff + #names * 32
  local pOff = jOff + #jtBytes
  local vOff = pOff + #ptBytes
  vOff = vOff + (4 - vOff % 4) % 4
  local iOff = vOff + #vbytes
  local pad1 = string.rep("\0", vOff - (pOff + #ptBytes))
  local sOff = iOff + #ibytes
  local pad2 = string.rep("\0", (4 - sOff % 4) % 4)
  sOff = sOff + #pad2
  local sbytes = skinned and table.concat(skinParts, "", 1, vcount) or ""
  local header = table.concat({
    F.MAGIC, u32le(F.VERSION), u32le(vcount), u32le(icount), u32le(isize), u32le(#mats),
    u32le(F.STRIDE), u32le(skinned and 1 or 0),
    f32le(mn[1]), f32le(mn[2]), f32le(mn[3]), f32le(mx[1]), f32le(mx[2]), f32le(mx[3]),
    u32le(#names), u32le(vOff), u32le(iOff), u32le(matOff), u32le(texOff),
    u32le(skinned and #skel.joints or 0), u32le(skinned and jOff or 0), u32le(skinned and sOff or 0),
    u32le(skinned and #palette or 0), u32le(skinned and pOff or 0),
    string.rep("\0", F.HEADER - 0x60),
  })
  local bytes = header .. table.concat(mt) .. table.concat(nt) .. jtBytes .. ptBytes .. pad1 .. vbytes .. ibytes
  if skinned then bytes = bytes .. pad2 .. sbytes end
  if gls then bytes = gls.trailer(bytes, vcount) end -- gfx: GfxLayersImport's trailer (layers + per-vertex UVs)
  return bytes, { verts = vcount, indices = icount, triangles = floor(icount / 3), materials = #mats,
    bmin = mn, bmax = mx, textures = names, bytes = #bytes,
    joints = skinned and #skel.joints or 0, palette = skinned and #palette or 0, palOwner = skinned and next(palOwner) and palOwner or nil } -- models: palOwner
end

-- Optional lz4 wrapper (love.data). Returns the stored bytes.
function F.compress(bytes)
  if love and love.data and love.data.compress then
    local ok, c = pcall(love.data.compress, "string", "lz4", bytes)
    if ok and type(c) == "string" and #c + 4 < #bytes then return F.ZMAGIC .. c end
  end
  return bytes
end

function F.decompress(stored)
  if type(stored) ~= "string" then return nil, "no data" end
  if stored:sub(1, 4) == F.ZMAGIC then
    if not (love and love.data and love.data.decompress) then return nil, "compressed model needs love.data" end
    local ok, d = pcall(love.data.decompress, "string", "lz4", stored:sub(5))
    if not ok then return nil, d end
    return d
  end
  return stored
end

-- Parse a .cmdl (uncompressed bytes). Returns a table with the header,
-- materials, texture names and the byte ranges of both buffers (0-based
-- offsets into `bytes`, so the caller can slice or point at them).
function F.parse(bytes)
  if type(bytes) ~= "string" or #bytes < F.HEADER or bytes:sub(1, 4) ~= F.MAGIC then
    return nil, "not a CMDL model"
  end
  local m = {
    version = u32at(bytes, 4), vertexCount = u32at(bytes, 8), indexCount = u32at(bytes, 12),
    indexSize = u32at(bytes, 16), stride = u32at(bytes, 0x18), flags = u32at(bytes, 0x1C),
    bmin = { f32at(bytes, 0x20), f32at(bytes, 0x24), f32at(bytes, 0x28) },
    bmax = { f32at(bytes, 0x2C), f32at(bytes, 0x30), f32at(bytes, 0x34) },
    vertexOffset = u32at(bytes, 0x3C), indexOffset = u32at(bytes, 0x40),
    materials = {}, textures = {},
  }
  if m.version ~= F.VERSION and m.version ~= 1 then return nil, "CMDL version " .. m.version .. " (want " .. F.VERSION .. ")" end
  if m.stride ~= F.STRIDE or (m.indexSize ~= 2 and m.indexSize ~= 4) then return nil, "bad CMDL layout" end
  local nm, nt = u32at(bytes, 0x14), u32at(bytes, 0x38)
  local mo, to = u32at(bytes, 0x44), u32at(bytes, 0x48)
  if m.indexOffset + m.indexCount * m.indexSize > #bytes or m.vertexOffset + m.vertexCount * 28 > m.indexOffset then
    return nil, "truncated CMDL"
  end
  local msize = m.version >= 2 and F.MATERIAL or 32
  for i = 0, nm - 1 do
    local o = mo + i * msize
    local slot = u32at(bytes, o + 8)
    local flags = u32at(bytes, o + 16)
    local mat = {
      first = u32at(bytes, o), count = u32at(bytes, o + 4),
      texture = slot ~= 0xFFFFFFFF and slot or nil,
      diffuse = { byte(bytes, o + 13, o + 16) },
      translucent = flags % 2 == 1, wrapS = floor(flags / 2) % 4, wrapT = floor(flags / 8) % 4,
      uvScale = { f32at(bytes, o + 20), f32at(bytes, o + 24) }, renderMode = u32at(bytes, o + 28),
      sphere = floor(flags / 32) % 2 == 1, envOp = floor(flags / 256) % 16,
      cull = floor(flags / 4096) % 4,
      zmode = floor(flags / 16384), -- models r14: models/ZMode14 (0 = not recorded)
    }
    if msize >= 48 then
      local es = u32at(bytes, o + 32)
      mat.env = es ~= 0xFFFFFFFF and es or nil
      mat.uvOffset = { f32at(bytes, o + 36), f32at(bytes, o + 40) }
      -- round 18: the base map's colour op + the PEDesc's blend (0 = none / older files):
      -- 0x100000 | colormap << 16 | dst << 8 | src << 4 | type
      local pe = u32at(bytes, o + 44)
      if pe >= 0x100000 then
        mat.pe = { type = pe % 16, src = math.floor(pe / 16) % 16, dst = math.floor(pe / 256) % 16, colormap = math.floor(pe / 65536) % 16 }
        mat.alphamap = math.floor(pe / 0x1000000) % 16 - 1 -- models r5: the base map's ALPHAMAP (-1 = not recorded: older caches)
      end
    end
    m.materials[i + 1] = mat
  end
  for i = 0, nt - 1 do
    m.textures[i + 1] = (bytes:sub(to + i * 32 + 1, to + i * 32 + 32):gsub("%z+$", ""))
  end
  -- version 2 skin section
  if m.version >= 2 and m.flags % 2 == 1 then
    local nj, jo, so, np, po = u32at(bytes, 0x4C), u32at(bytes, 0x50), u32at(bytes, 0x54), u32at(bytes, 0x58), u32at(bytes, 0x5C)
    if jo + nj * F.JOINT > #bytes or po + np * 2 > #bytes or so + m.vertexCount * F.SKIN_STRIDE > #bytes or np == 0 then
      return nil, "truncated CMDL skin"
    end
    local joints = {}
    for i = 0, nj - 1 do
      local o = jo + i * F.JOINT
      joints[i + 1] = { parent = u32at(bytes, o), flags = u32at(bytes, o + 4),
        r = { f32at(bytes, o + 8), f32at(bytes, o + 12), f32at(bytes, o + 16) },
        s = { f32at(bytes, o + 20), f32at(bytes, o + 24), f32at(bytes, o + 28) },
        t = { f32at(bytes, o + 32), f32at(bytes, o + 36), f32at(bytes, o + 40) }, invBind = {} }
      do local v = f32at(bytes, o + 44); if v ~= 0 and v == v then joints[i + 1].ikLen = v end end -- models: HsdEffector
      for k = 0, 11 do joints[i + 1].invBind[k + 1] = f32at(bytes, o + 48 + k * 4) end
    end
    local pal = {}
    for i = 0, np - 1 do local a, b = byte(bytes, po + i * 2 + 1, po + i * 2 + 2); pal[i + 1] = a + b * 256 end
    m.skin = { joints = joints, palette = pal, offset = so }
  end
  return m
end

return F
