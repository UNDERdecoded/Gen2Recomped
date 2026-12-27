-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SYSDOLPHIN SCENE -> PLAIN MESH DATA (bind pose).
--
-- Walks a HalDat's "scene_data" root (or any JObj) and returns renderer-
-- neutral tables: no love.* here, so the import worker and tests can use it.
--
--   scene_data (SObjDesc): 0x00 JObjSet** (NULL-terminated), 0x04 camera,
--     0x08 lights**, 0x0C fog
--   JObjSet: 0x00 JObjDesc*, 0x04 AnimJoint**, 0x08 MatAnimJoint**, 0x0C ShapeAnim**
--   JObjDesc (0x40): 0x04 flags, 0x08 child, 0x0C next, 0x10 DObj,
--     0x14 rotation xyz, 0x20 scale xyz, 0x2C translation xyz,
--     0x38 inverse bind matrix (3x4 floats), 0x3C robj
--   DObjDesc: 0x04 next, 0x08 MObj, 0x0C PObj
--   MObjDesc: 0x04 render mode, 0x08 TObj, 0x0C material
--     material: ambient RGBA @0, diffuse RGBA @4, specular RGBA @8, alpha f32 @0xC
--   TObjDesc: 0x04 next, 0x08 texmap, 0x0C coord source, 0x1C scale xyz,
--     0x34 wrap s, 0x38 wrap t, 0x3C repeat s u8, 0x3D repeat t u8, 0x40 flags,
--     0x4C ImageDesc*, 0x50 TlutDesc*
--   ImageDesc: 0x00 data*, 0x04 u16 w, 0x06 u16 h, 0x08 u32 GX format
--   TlutDesc: 0x00 data*, 0x04 u32 GX tlut format, 0x0C u16 entries
--   PObjDesc: 0x04 next, 0x08 vertex attribute list*, 0x0C u16 flags,
--     0x0E u16 display list size (x32 bytes), 0x10 display list*,
--     0x14 JObj* / envelope list** (by flags & 0x3000)
--   vertex attribute (0x18): attr, index type, comp count, comp type,
--     u8 frac bits, u16 stride, data*; ends at attr 0xFF (GX_VA_NULL)
--
-- Result: { meshes = { { texture = tex|nil, diffuse = {r,g,b,a}, verts = {
--   x,y,z, u,v, r,g,b,a, nx,ny,nz, ... (12 numbers per vertex) }, count = n,
--   translucent = bool } }, textures = { key -> { w, h, format, rgba } },
--   joints = n, stats = {...} }

local Gx = require("src.colosseum.GxTexture")

local Scene = {}
Scene.SHAPE_SKIP_P4 = true -- xdplay4: shape-anim PObjs are not decoded (decodePObj); gcre38: in XD cache 38 (M6_out / M6_tower_top / ending_Scene04-05 prop sets); no Colosseum prop set has one (Colosseum stays 80)
Scene.SHAPE_REST_L1 = true -- gcre39: ON in XD cache 39 (Colosseum has no shape-anim prop part, stays 80); xdlight1: NEXT CACHE candidate (XD only; prop sets only): a shape-anim PObj decoded at its REST shape instead of skipped - M6_out set 10 j10 / j11 = GATEON PORT's inner-basin water (see decodePObj)

local GX_VA_PNMTXIDX, GX_VA_POS, GX_VA_NRM, GX_VA_CLR0, GX_VA_TEX0 = 0, 9, 10, 11, 13
local POBJ_TYPE_ENVELOPE = 0x2000

-- ---- matrices (row-major 3x4 as 12-number arrays) ---------------------------
local function mat(r, s, t)
  local sx, cx = math.sin(r[1]), math.cos(r[1])
  local sy, cy = math.sin(r[2]), math.cos(r[2])
  local sz, cz = math.sin(r[3]), math.cos(r[3])
  -- R = Rz * Ry * Rx
  local m00, m01, m02 = cy * cz, sx * sy * cz - cx * sz, cx * sy * cz + sx * sz
  local m10, m11, m12 = cy * sz, sx * sy * sz + cx * cz, cx * sy * sz - sx * cz
  local m20, m21, m22 = -sy, sx * cy, cx * cy
  return { m00 * s[1], m01 * s[2], m02 * s[3], t[1],
           m10 * s[1], m11 * s[2], m12 * s[3], t[2],
           m20 * s[1], m21 * s[2], m22 * s[3], t[3] }
end
local function mul(a, b)
  local o = {}
  for r = 0, 2 do
    for c = 0, 3 do
      local v = a[r * 4 + 1] * b[c + 1] + a[r * 4 + 2] * b[4 + c + 1] + a[r * 4 + 3] * b[8 + c + 1]
      if c == 3 then v = v + a[r * 4 + 4] end
      o[r * 4 + c + 1] = v
    end
  end
  return o
end
local IDENTITY = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
Scene.mat, Scene.mul = mat, mul

local function xform(m, x, y, z)
  return m[1] * x + m[2] * y + m[3] * z + m[4], m[5] * x + m[6] * y + m[7] * z + m[8],
         m[9] * x + m[10] * y + m[11] * z + m[12]
end
local function xformN(m, x, y, z)
  local nx, ny, nz = m[1] * x + m[2] * y + m[3] * z, m[5] * x + m[6] * y + m[7] * z, m[9] * x + m[10] * y + m[11] * z
  local l = math.sqrt(nx * nx + ny * ny + nz * nz)
  if l > 1e-8 then return nx / l, ny / l, nz / l end
  return 0, 1, 0
end

-- ---- vertex attribute reading -----------------------------------------------
local function readComp(dat, o, ctype, frac)
  local v
  if ctype == 0 then v = dat:u8(o)
  elseif ctype == 1 then v = dat:u8(o); if v >= 128 then v = v - 256 end
  elseif ctype == 2 then v = dat:u16(o)
  elseif ctype == 3 then v = dat:s16(o)
  else return dat:f32(o) end
  return v / 2 ^ frac
end
local COMP_BYTES = { [0] = 1, 1, 2, 2, 4 }

local function readColour(dat, o, ctype)
  if ctype == 0 then -- RGB565
    local v = dat:u16(o)
    return math.floor(v / 2048) % 32 * 255 / 31, math.floor(v / 32) % 64 * 255 / 63, v % 32 * 255 / 31, 255
  elseif ctype == 1 or ctype == 2 then return dat:u8(o), dat:u8(o + 1), dat:u8(o + 2), 255
  elseif ctype == 3 then
    local v = dat:u16(o)
    return math.floor(v / 4096) * 17, math.floor(v / 256) % 16 * 17, math.floor(v / 16) % 16 * 17, v % 16 * 17
  elseif ctype == 4 then
    local v = dat:u8(o) * 65536 + dat:u8(o + 1) * 256 + dat:u8(o + 2)
    local f = function(sh) return math.floor(v / 2 ^ sh) % 64 * 255 / 63 end
    return f(18), f(12), f(6), f(0)
  end
  return dat:u8(o), dat:u8(o + 1), dat:u8(o + 2), dat:u8(o + 3)
end
local COLOUR_BYTES = { [0] = 2, 3, 4, 2, 3, 4 }

local function attrList(dat, o)
  local list = {}
  for _ = 1, 32 do
    local a = dat:u32(o)
    if a == 0xFF then break end
    list[#list + 1] = {
      attr = a, itype = dat:u32(o + 4), cnt = dat:u32(o + 8), ctype = dat:u32(o + 12),
      frac = dat:u8(o + 16), stride = dat:u16(o + 18), data = dat:ptr(o + 20),
    }
    o = o + 0x18
  end
  return list
end

-- xdlight1: a ShapeSet's rest picks { pos = fn(dlIndex) -> array index, nrm = fn or nil, shapes, verts } or nil
-- (shape 0; each pick list holds one u8 / u16 per vertex - the index type of the desc's POS / NRM attr)
function Scene.shapeRest(dat, ss)
  if not ss then return nil end
  local ns, nv = dat:u16(ss + 2), dat:u32(ss + 4)
  if ns < 1 or nv < 1 or nv > 65535 then return nil end
  local function picks(descP, listP, attr, count)
    if not (descP and listP) then return nil end
    local it
    for _, a in ipairs(attrList(dat, descP)) do if a.attr == attr then it = a.itype end end
    local l0 = dat:ptr(listP)
    if not (l0 and (it == 2 or it == 3)) then return nil end
    return function(i)
      if i < 0 or i >= count then return i end
      return it == 3 and dat:u16(l0 + i * 2) or dat:u8(l0 + i)
    end
  end
  local pos = picks(dat:ptr(ss + 0x08), dat:ptr(ss + 0x0C), GX_VA_POS, nv)
  if not pos then return nil end
  local nn = dat:u32(ss + 0x10)
  local nrm = (nn > 0 and nn <= 65535) and picks(dat:ptr(ss + 0x14), dat:ptr(ss + 0x18), GX_VA_NRM, nn) or nil
  return { pos = pos, nrm = nrm, shapes = ns, verts = nv }
end

-- the size of a DIRECT attribute inside the display list
local function directSize(a)
  if a.attr <= 8 then return 1 end
  if a.attr == GX_VA_CLR0 or a.attr == GX_VA_CLR0 + 1 then return COLOUR_BYTES[a.ctype] or 4 end
  local n
  if a.attr == GX_VA_POS then n = a.cnt == 0 and 2 or 3
  elseif a.attr == GX_VA_NRM or a.attr == 25 then n = a.cnt == 0 and 3 or 9 -- models r10b: GX_VA_NBT (25) = normal + binormal + tangent, 9 components
  else n = a.cnt == 0 and 1 or 2 end
  return n * (COMP_BYTES[a.ctype] or 4)
end

-- ---- textures -----------------------------------------------------------------
-- opts.texDecode == false (the importer): no RGBA decode here -- the texture
-- carries where its GX bytes and palette are (`raw`, `rawOffset`, `rawSize`,
-- `tlut`) so the caller can hash, dedupe and transcode it once for the disc.
local function readTexture(dat, tobj, cache, stats, opts)
  local img = dat:ptr(tobj + 0x4C)
  if not img then return nil end
  local data = dat:ptr(img)
  if not data then return nil end
  local w, h, fmt = dat:u16(img + 4), dat:u16(img + 6), dat:u32(img + 8)
  local tlutPtr = dat:ptr(tobj + 0x50)
  local key = data .. ":" .. (tlutPtr or 0) .. ":" .. w .. "x" .. h .. ":" .. fmt
  local tex = cache[key]
  if tex == nil then
    local tlut
    if tlutPtr and dat:ptr(tlutPtr) then
      tlut = { data = dat.raw, offset = 0x20 + dat:ptr(tlutPtr), format = dat:u32(tlutPtr + 4), count = dat:u16(tlutPtr + 0xC) }
    end
    local rgba, err = nil, nil
    local lazy = opts and opts.texDecode == false
    if w > 0 and h > 0 and w <= 2048 and h <= 2048 then
      if lazy then
        if Gx.size(w, h, fmt) then rgba = false end
      else
        rgba, err = Gx.decode(dat.raw, 0x20 + data, w, h, fmt, tlut)
      end
    end
    if lazy and rgba == false then
      local n = Gx.size(w, h, fmt)
      tex = { key = key, w = w, h = h, format = fmt, formatName = Gx.FORMAT_NAMES[fmt],
        raw = dat.raw, rawOffset = 0x20 + data, rawSize = n, tlut = tlut }
      if tlut then tlut.size = math.max(1, tlut.count or 0) * 2 end
      stats.textures = stats.textures + 1
    elseif rgba then
      tex = { key = key, w = w, h = h, format = fmt, formatName = Gx.FORMAT_NAMES[fmt], rgba = rgba }
      stats.textures = stats.textures + 1
      stats.formats[Gx.FORMAT_NAMES[fmt] or tostring(fmt)] = (stats.formats[Gx.FORMAT_NAMES[fmt] or tostring(fmt)] or 0) + 1
    else
      tex = false
      stats.textureFailures = stats.textureFailures + 1
    end
    cache[key] = tex
  end
  if not tex then return nil end
  return {
    image = tex,
    wrapS = dat:u32(tobj + 0x34), wrapT = dat:u32(tobj + 0x38),
    repeatS = math.max(1, dat:u8(tobj + 0x3C)), repeatT = math.max(1, dat:u8(tobj + 0x3D)),
    flags = dat:u32(tobj + 0x40),
    -- texture-matrix scale (HSD: repeat / scale) and translation, kept for
    -- the renderer to try; round 1 drew with uv as stored
    scaleS = dat:f32(tobj + 0x1C), scaleT = dat:f32(tobj + 0x20),
    transS = dat:f32(tobj + 0x28), transT = dat:f32(tobj + 0x2C),
  }
end

-- ---- primitives ------------------------------------------------------------------
local PRIM = { [0x80] = "quads", [0x88] = "quads", [0x90] = "triangles", [0x98] = "strip", [0xA0] = "fan" }

local function decodePObj(dat, pobj, worldOf, bindOf, jointWorld, mesh, stats, ownerJ, skinOn, envModel) -- r39: envModel (Skin39)
  local attrs = attrList(dat, dat:ptr(pobj + 8) or 0)
  local flags = dat:u16(pobj + 0x0C)
  local dlSize = dat:u16(pobj + 0x0E) * 32
  local dl = dat:ptr(pobj + 0x10)
  if not dl or dlSize == 0 then return end
  local envelope = (flags % 0x4000) >= POBJ_TYPE_ENVELOPE and (flags % 0x4000) < 0x3000
  -- xdplay4: a SHAPE-ANIM PObj (type 0x1000): +0x14 is its ShapeSet, not a joint, and its positions are the shape
  -- set's blend - not decoded here. Read as a rigid PObj it came out as a 974-unit cone over XD's Gateon Port
  -- (M6_out set 10 j10 / j11: a see-through blue streaked sheet over the junk shop; Dolphin shows nothing). Skipped
  -- (Scene.SHAPE_SKIP_P4 = false: the old decode). Only while RoomProps.build decodes a room's prop set
  -- (Scene._p4props): character / POKeMON models keep the old decode. Import change: XD cache 38 (-- gcre38).
  -- xdlight1: HSD's ShapeSet (+0x14 of a shape-anim PObj): +0x02 u16 shape count, +0x04 u32 vertex count, +0x08 the
  -- vertex desc, +0x0C a list of per-shape INDEX lists (one u8 / u16 per vertex, the POS attr's index type) into the
  -- position array; the display list's POS index picks the entry of that list (pobj.c blends the shapes' picks into a
  -- buffer the DL indexes). Read rigid, the DL index went straight into the position array: the 974-unit "cone".
  -- SHAPE_REST_L1: shape 0 (the blend the file leaves at rest), owned by the PObj's joint; normals by the same rule.
  local shape0
  if Scene.SHAPE_REST_L1 and Scene._p4props and (flags % 0x4000) >= 0x1000 and (flags % 0x4000) < 0x2000 then
    shape0 = Scene.shapeRest(dat, dat:ptr(pobj + 0x14))
    if not shape0 then stats.shapeSkipped = (stats.shapeSkipped or 0) + 1; return end
    stats.shapeRest = (stats.shapeRest or 0) + 1
  end
  if not shape0 and Scene.SHAPE_SKIP_P4 and Scene._p4props and (flags % 0x4000) >= 0x1000 and (flags % 0x4000) < 0x2000 then stats.shapeSkipped = (stats.shapeSkipped or 0) + 1; return end -- xdplay4; xdlight1: not when decoded at rest
  local envs = {}
  -- round 17: the owner joint's SKELETON_ROOT flag (see the single-weight rule below)
  local ownerRoot = not ownerJ or math.floor(dat:u32(ownerJ + 4) / 2) % 2 == 1
  -- SKIN CAPTURE (opts.skin, round 3): per vertex the joints it follows, as
  -- a shared influence list { jointOffset, weight, ... } (an envelope's
  -- joints, or the one joint a rigid PObj hangs from)
  local envInf, rigidInf = skinOn and {} or nil, nil
  if envelope then
    local listPtr = dat:ptr(pobj + 0x14)
    for i = 0, 255 do
      local e = listPtr and dat:ptr(listPtr + i * 4)
      if not e then break end
      -- an envelope: (JObj*, f32 weight) pairs, ended by a NULL joint. The
      -- vertex is skinned by sum(weight * world * inverseBind) -- the bind
      -- pose then puts it back where the modeller left it.
      local acc
      local inf = envInf and {} or nil
      for k = 0, 15 do
        local j = dat:ptr(e + k * 8)
        if not j then break end
        local w = dat:f32(e + k * 8 + 4)
        local b = bindOf(j)
        if not acc then acc = {} for q = 1, 12 do acc[q] = 0 end end
        for q = 1, 12 do acc[q] = acc[q] + b[q] * w end
        if inf then inf[#inf + 1] = j; inf[#inf + 1] = w end
        if k == 0 and w >= 1 then break end -- models r11: the FIRST weight >= 1.0 -> that joint alone, the rest ignored (envelope setup 0x801AAEA8: fcmpo w, 1.0; Forretress [10:1, 12:1] drew x2)
      end
      -- ONE joint at full weight: the vertices are in that joint's LOCAL
      -- space (HSD loads the joint matrix itself, no inverse bind) -- found
      -- in round 3 on the field NPCs, whose heads and hands round 2 drew
      -- collapsed at the origin. Round 17: only when the PObj's owner joint
      -- is a SKELETON_ROOT (flag 0x2: the characters, the trainers' battle
      -- models) or the joint has no inverse bind; the POKeMON models' owner
      -- (flags 0x84 / 0x8C) is not, and their single-weight vertices are in
      -- the bind space like the rest (world * inverse bind) - checked on
      -- every model kind seen (owner 0x86 <-> PObj flag bit 1, owner 0x84 /
      -- 0x8C <-> PObj flag bit 0).
      local j1 = dat:ptr(e)
      if j1 and (not dat:ptr(e + 8) or dat:f32(e + 4) >= 1) and math.abs(dat:f32(e + 4) - 1) < 1e-4 -- models r11
          and (ownerRoot or not dat:ptr(j1 + 0x38)) then acc = worldOf(j1)
      elseif acc and envModel then acc = mul(acc, envModel); if inf then inf.owner = ownerJ end end -- r39: the envelope model matrix (Skin39); models: inf.owner (models/Skin43)
      envs[i] = acc or IDENTITY
      if envInf then envInf[i] = inf end
      stats.envelopes = stats.envelopes + 1
    end
  else
    -- type 0 with a joint: rigidly bound to that joint
    local j = (not shape0) and dat:ptr(pobj + 0x14) or nil -- xdlight1: a shape-anim PObj's +0x14 is its ShapeSet
    if j then jointWorld = worldOf(j) end
    if skinOn and (j or ownerJ) then rigidInf = { j or ownerJ, 1 } end
  end
  local skinList = skinOn and mesh.skin or nil
  local o, stop = dl, dl + dlSize
  local verts, n = mesh.verts, mesh.count
  local guard = 0
  while o < stop do
    guard = guard + 1
    if guard > 100000 then stats.dlGuard = stats.dlGuard + 1; break end
    local op = dat:u8(o)
    local kind = PRIM[op - op % 8]
    if op == 0 or not kind then break end
    local count = dat:u16(o + 1)
    o = o + 3
    local strip = {}
    for v = 1, count do
      local x, y, z, nx, ny, nz, u, t = 0, 0, 0, 0, 1, 0, 0, 0
      local r, g, b, a = 255, 255, 255, 255
      local xuv -- gfx: TEX1-TEX7 for the extra layers
      local m = jointWorld
      local inf = rigidInf
      for _, at in ipairs(attrs) do
        local idx, src
        if at.itype == 1 then
          if at.attr == GX_VA_PNMTXIDX then
            idx = dat:u8(o)
            if envelope then
              m = envs[math.floor(idx / 3)] or IDENTITY
              if envInf then inf = envInf[math.floor(idx / 3)] end
            end
          end
          src = o
          o = o + directSize(at)
        elseif at.itype == 2 then idx = dat:u8(o); o = o + 1
        elseif at.itype == 3 then idx = dat:u16(o); o = o + 2 end
        if shape0 and at.itype >= 2 then local sl = (at.attr == GX_VA_POS and shape0.pos) or (at.attr == GX_VA_NRM and shape0.nrm); if sl then idx = sl(idx) end end -- xdlight1: the rest shape's pick
        if at.itype >= 2 and at.data then src = at.data + idx * at.stride end
        if src and at.attr ~= GX_VA_PNMTXIDX and at.attr > 8 then
          local cb = COMP_BYTES[at.ctype] or 4
          if at.attr == GX_VA_POS then
            x = readComp(dat, src, at.ctype, at.frac); y = readComp(dat, src + cb, at.ctype, at.frac)
            if at.cnt == 1 then z = readComp(dat, src + cb * 2, at.ctype, at.frac) end
          elseif at.attr == GX_VA_NRM or at.attr == 25 then -- models r10b: GX_VA_NBT (25, the bump models' normal + binormal + tangent; normal first) - 153 PObjs in 24 POKeMON (Onix 17) lit with the default (0, 1, 0) normal
            -- normals: S8 -> /64, S16 -> /16384 (frac fixed by GX)
            local div = at.ctype == 1 and 64 or (at.ctype == 3 and 16384 or 1)
            local function rn(p) if at.ctype == 4 then return dat:f32(p) end
              return readComp(dat, p, at.ctype, 0) / div end
            nx, ny, nz = rn(src), rn(src + cb), rn(src + cb * 2)
          elseif at.attr == GX_VA_CLR0 then
            r, g, b, a = readColour(dat, src, at.ctype)
          elseif at.attr == GX_VA_TEX0 then
            u = readComp(dat, src, at.ctype, at.frac)
            if at.cnt == 1 then t = readComp(dat, src + cb, at.ctype, at.frac) end
          end
          if mesh.uvx and at.attr > GX_VA_TEX0 and at.attr <= GX_VA_TEX0 + 7 then local q = (at.attr - GX_VA_TEX0) * 2; xuv = xuv or {}; xuv[q - 1] = readComp(dat, src, at.ctype, at.frac); xuv[q] = at.cnt == 1 and readComp(dat, src + cb, at.ctype, at.frac) or 0 end -- gfx
        end
      end
      x, y, z = xform(m, x, y, z)
      nx, ny, nz = xformN(m, nx, ny, nz)
      strip[v] = { x, y, z, u, t, r, g, b, a, nx, ny, nz, inf }
      if xuv then strip[v][14] = xuv end -- gfx
    end
    local function emit(p)
      if skinList then skinList[n + 1] = p[13] or false end
      verts[#verts + 1] = p[1]; verts[#verts + 1] = p[2]; verts[#verts + 1] = p[3]
      verts[#verts + 1] = p[4]; verts[#verts + 1] = p[5]
      verts[#verts + 1] = p[6]; verts[#verts + 1] = p[7]; verts[#verts + 1] = p[8]; verts[#verts + 1] = p[9]
      verts[#verts + 1] = p[10]; verts[#verts + 1] = p[11]; verts[#verts + 1] = p[12]
      if mesh.uvx then mesh.uvx[n + 1] = require("src.colosseum.render.gfx.GfxLayersImport").slots(mesh.layers, p[14], p[4], p[5]) end -- gfx
      n = n + 1
    end
    if kind == "triangles" then
      for i = 1, count - 2, 3 do emit(strip[i]); emit(strip[i + 1]); emit(strip[i + 2]) end
    elseif kind == "strip" then
      for i = 1, count - 2 do
        if i % 2 == 1 then emit(strip[i]); emit(strip[i + 1]); emit(strip[i + 2])
        else emit(strip[i + 1]); emit(strip[i]); emit(strip[i + 2]) end
      end
    elseif kind == "fan" then
      for i = 2, count - 1 do emit(strip[1]); emit(strip[i]); emit(strip[i + 1]) end
    elseif kind == "quads" then
      for i = 1, count - 3, 4 do
        emit(strip[i]); emit(strip[i + 1]); emit(strip[i + 2])
        emit(strip[i]); emit(strip[i + 2]); emit(strip[i + 3])
      end
    end
    stats.primitives = stats.primitives + 1
  end
  mesh.count = n
end

-- Decode a JObj tree. Returns the result table described at the top.
function Scene.fromJObj(dat, rootJObj, opts)
  opts = opts or {}
  local stats = { joints = 0, dobjs = 0, pobjs = 0, primitives = 0, textures = 0,
    textureFailures = 0, formats = {}, dlGuard = 0, envelopes = 0 }
  local result = { meshes = {}, textures = {}, stats = stats }
  local worlds = {}
  local texCache = {}
  local meshByKey = {}
  local MA1 = require("src.colosseum.models.MatAnimSplit1") -- matanim1
  local matSig1 = MA1.signatures(dat) -- matanim1: mobj -> material-animation signature (nil = nothing animated / MATANIM1=0)
  -- the skeleton (opts.skin): joints numbered depth-first, child before
  -- next -- the order the AnimJoint tree walks (HsdAnim). opts.skel is
  -- shared across a DAT's model sets so their joints get one numbering.
  local skel = opts.skin and (opts.skel or { joints = {}, index = {} }) or nil
  if skel then result.skel = skel; skel.base = #skel.joints end
  if skel and opts.envAnimOwners then skel.ownerAnim = opts.envAnimOwners end -- models: owners whose envelope model matrix a clip animates (models/Skin43)
  -- pass 1: every joint's world matrix (envelopes name joints anywhere in
  -- the tree, also ones the draw walk reaches later)
  local jparent = {} -- r39: JObj -> parent JObj (Skin39)
  local Scl, scls = require("src.colosseum.models.HsdScl"), {} -- models: HSD's parent-scale compensation (0x801A3600)
  local fix16 = {} -- xd39o16 (opts.zeroScale16, XD only): a no-IB joint's rest world with its 0 rest-scale axes as 1 (its bind space)
  local function computeWorlds(j, parent, depth, parentIx, parentJ)
    local guard = 0
    while j and guard < 4096 and depth < 200 do
      guard = guard + 1
      if worlds[j] then return end
      jparent[j] = parentJ
      local r = { dat:f32(j + 0x14), dat:f32(j + 0x18), dat:f32(j + 0x1C) }
      local s = { dat:f32(j + 0x20), dat:f32(j + 0x24), dat:f32(j + 0x28) }
      local t = { dat:f32(j + 0x2C), dat:f32(j + 0x30), dat:f32(j + 0x34) }
      local lm = mat(r, s, t) -- models: + the parent's scl (HsdScl)
      local ps = parentJ and scls[parentJ] or nil
      if ps and not Scene.classicalOnly then Scl.compensate(lm, ps) end
      scls[j] = Scl.scl(dat:u32(j + 4), s[1], s[2], s[3], ps) or false
      local w = mul(parent, lm)
      local z16 = function(v) return math.abs(v) < 1e-3 end -- xd39o16: j62's rest scale is 1e-5 (not 0): its verts in that world fall under float precision next to the translation
      if opts.zeroScale16 and not dat:ptr(j + 0x38) and (z16(s[1]) or z16(s[2]) or z16(s[3])) then -- xd39o16: Michael's AURA READER lens j62 rests at scale ~0 with no IB (any invertible bind space skins the same: world(t) * B^-1 * B * v)
        local lm16 = mat(r, { z16(s[1]) and 1 or s[1], z16(s[2]) and 1 or s[2], z16(s[3]) and 1 or s[3] }, t)
        if ps and not Scene.classicalOnly then Scl.compensate(lm16, ps) end
        fix16[j] = mul(parent, lm16)
      end
      local Eff, ikLen = require("src.colosseum.models.HsdEffector"), nil -- models: the IK effector's place (0x8019DA78)
      if parentJ and Eff.kind(dat:u32(j + 4)) == Eff.KIND_EFFECTOR and not Scene.classicalOnly then
        ikLen = Eff.hintLength(dat, parentJ)
        if ikLen then Eff.place(w, worlds[parentJ], ikLen, scls[parentJ] and scls[parentJ][1] or nil) end
      end
      worlds[j] = w
      local flags = dat:u32(j + 4)
      local ix
      if skel then
        ix = #skel.joints + 1
        skel.joints[ix] = { parent = parentIx or 0, flags = flags, r = r, s = s, t = t, world = w }
        skel.joints[ix].ikLen = ikLen -- models: the parent's IK hint length (HsdEffector; cmdl joint +44)
        skel.index[j] = ix
      end
      -- 0x1000 INSTANCE: the child slot points at a joint used elsewhere
      local child = dat:ptr(j + 8)
      if child and math.floor(flags / 0x1000) % 2 == 0 then computeWorlds(child, w, depth + 1, ix, j) end
      j = dat:ptr(j + 0x0C)
    end
  end
  computeWorlds(rootJObj, opts.root or IDENTITY, 0, nil)
  local function worldOf(j) return worlds[j] or IDENTITY end
  local binds = {}
  local function bindOf(j)
    local b = binds[j]
    if b then return b end
    local w = worldOf(j)
    local ib = dat:ptr(j + 0x38)
    if ib then
      local m = {}
      for q = 0, 11 do m[q + 1] = dat:f32(ib + q * 4) end
      b = mul(w, m)
    else
      b = w
    end
    binds[j] = b
    return b
  end
  -- SKIN MODE (round 3): vertices go out in the BIND space the game skins
  -- from -- the pose the inverse bind matrices invert, which is not always
  -- the JObj rest pose (Torchic's is not). A joint's bind matrix is
  -- inverse(IB) where it has one, else its rest world; single-weight and
  -- rigid vertices (joint-local) are placed with it, multi-weight ones are
  -- already in model space (bind * IB = I). The palette then is
  -- animatedWorld * inverseBind (Skeleton), the game's own formula.
  local bindSpaceOf, invBindOf
  if skel then
    local inverse34 = require("src.colosseum.Skeleton").inverse34
    local bs, ibs = {}, {}
    invBindOf = function(j)
      local v = ibs[j]
      if v then return v end
      local ib = dat:ptr(j + 0x38)
      if ib then
        v = {}
        for q = 0, 11 do v[q + 1] = dat:f32(ib + q * 4) end
      else
        v = inverse34(fix16[j] or worldOf(j)) -- xd39o16: fix16 (zeroScale16 only)
      end
      ibs[j] = v
      return v
    end
    bindSpaceOf = function(j)
      local v = bs[j]
      if v then return v end
      v = dat:ptr(j + 0x38) and inverse34(invBindOf(j)) or fix16[j] or worldOf(j) -- xd39o16: fix16
      bs[j] = v
      return v
    end
    for j, ix in pairs(skel.index) do
      if worlds[j] then skel.joints[ix].invBind = invBindOf(j) end
    end
  end
  local drawn = {}
  local curTag -- models: opts.jointTag(j) splits a joint's materials apart (models/BigSetImport)
  -- round 4: cull = the PObj's GX cull bits (flags >> 14: 1 front, 2 back;
  -- 25,596 of the disc's PObjs cull back, 2,763 none, 15 front) -- part of
  -- the mesh key, so a material splits by it
  local function meshFor(mobj, cull)
    local tex, env, diffuse, key = nil, nil, { 255, 255, 255, 255 }, "none"
    local gxl -- gfx: the extra TObj layers (render/gfx/GfxLayersImport)
    if mobj then
      -- TEXTURES (round 3): the base map is the first TObj with UV
      -- coordinates (TObj flags & 0xF == 0); the first REFLECTION (1) or
      -- HIGHLIGHT (2) map is the environment layer, combined by its colour
      -- op (flags >> 16 & 0xF: 3 blend, 4 modulate, 7 add). A material
      -- with only an environment map draws it as its base, sphere-mapped
      -- (the tower statues: no TEX0 attribute at all).
      local tobj = dat:ptr(mobj + 8)
      local baseT, envT, first = nil, nil, tobj
      local tg = 0
      while tobj and tg < 8 do
        tg = tg + 1
        local coord = dat:u32(tobj + 0x40) % 16
        if require("src.colosseum.models.BumpTObj10").skip(dat, tobj, mobj) then coord = -1 end -- models r10: a TEX_BUMP TObj is a colour layer unless its op adds nothing (Sharpedo: BLEND at 0) or it is not the last bump (0x801A7128 / 0x801BC33C); r5 skipped every bump TObj and Onix lost its texture
        if coord == 0 and not baseT then baseT = tobj
        elseif (coord == 1 or coord == 2) and not envT then envT = tobj end
        tobj = dat:ptr(tobj + 4)
      end
      if not baseT and not envT and not (first and require("src.colosseum.models.BumpTObj10").skip(dat, first, mobj)) then baseT = first end -- models r10: a skipped bump map alone draws no colour map
      if baseT then tex = readTexture(dat, baseT, texCache, stats, opts) end
      if envT then
        env = readTexture(dat, envT, texCache, stats, opts)
        if env then env.colorOp = math.floor(dat:u32(envT + 0x40) / 65536) % 16 end
      end
      if not tex and env then tex, env = env, nil; tex.sphere = true end
      gxl = require("src.colosseum.render.gfx.GfxLayersImport").layers(dat, mobj, baseT, envT, function(t) return readTexture(dat, t, texCache, stats, opts) end) -- gfx: third+ TObjs (Spinda's eyes)
      local matp = dat:ptr(mobj + 0x0C)
      if matp then
        diffuse = { dat:u8(matp + 4), dat:u8(matp + 5), dat:u8(matp + 6), math.floor((dat:f32(matp + 0x0C) or 1) * 255 + 0.5) }
      end
      if tex and baseT and math.floor(dat:u32(baseT + 0x40) / 16) % 2 == 1 and (math.floor(dat:u32(baseT + 0x40) / 65536) % 16 == 5 or (math.floor(dat:u32(baseT + 0x40) / 65536) % 16 == 3 and (dat:f32(baseT + 0x44) or 0) >= 0.999)) then diffuse = { 255, 255, 255, diffuse[4] } end -- models r5: a DIFFUSE-lightmap TObj with COLORMAP REPLACE, or BLEND at blending 1 (TObjDesc +0x44), REPLACES the material diffuse (lerp(diffuse, texel, blending)); the shader's texel x diffuse darkened 1,641 model MObjs (Cradily 0.7)
      key = (tex and tex.image.key or "none") .. "|" .. table.concat(diffuse, ",") .. "|" .. (tex and (tex.wrapS .. tex.wrapT .. tex.repeatS .. tex.repeatT
        .. "|" .. tex.scaleS .. "," .. tex.scaleT .. "," .. tex.transS .. "," .. tex.transT .. (tex.sphere and "S" or "")) or "")
        .. "|" .. (env and (env.image.key .. ":" .. env.colorOp) or "")
    end
    -- round 18 (cacheVersion 17): how the base map meets the material colour - the TObj's
    -- COLORMAP (flags >> 16 & 0xF: 2 RGB_MASK, 3 BLEND, 4 MODULATE, 5 REPLACE, 7 ADD ...) - and the
    -- MObj's PEDesc blend when it has one (+0x10: +4 u8 GX blend type, +5 / +6 the factors).
    -- The PC model's light strips are RGB_MASK on a black constant colour: the texture's colour is
    -- the mask, black = see-through (they showed as black streaks when modulated).
    -- pe = 0x100000 | colormap << 16 | dst << 8 | src << 4 | type
    local pe = 0
    if tex and tex.flags then pe = 0x100000 + (math.floor(tex.flags / 65536) % 16) * 65536 end
    if tex and tex.flags then pe = pe + ((math.floor(tex.flags / 0x100000) % 16) + 1) * 0x1000000 end -- models r5: the base map's ALPHAMAP + 1 (bits 24-27; 1 = NONE: its texel alpha never reaches the TEV output)
    local pep = mobj and dat:ptr(mobj + 0x14) -- models r3: the MObjDesc's PEDesc is +0x14 (+0x10 = render desc, NULL on all 30,697 MObjs; 2,746 PEDescs, 1,631 additive)
    if pep then pe = math.max(pe, 0x100000) + (dat:u8(pep + 4) % 16) + (dat:u8(pep + 5) % 16) * 16 + (dat:u8(pep + 6) % 16) * 256 end
    key = key .. "|c" .. tostring(cull or 0) .. "|p" .. pe
    if mobj then key = key .. "|x" .. tostring(math.floor(dat:u32(mobj + 4) / 2 ^ 29) % 4) end -- models r3: XLU / no-z-update parts never share an opaque material (S1_out's train window)
    if mobj then key = key .. require("src.colosseum.models.TevImport").key(dat, mobj) end -- models r4: MObjs whose active TObj TEV differs never share a material (.ctev)
    if mobj then key = key .. require("src.colosseum.models.ZMode14").key(dat, mobj) end -- models r14: MObjs whose z mode / alpha test differ never share a material
    if curTag then key = key .. "|g" .. tostring(curTag) end -- models
    if gxl then key = key .. gxl.key end -- gfx: MObjs whose extra layers differ never share a material
    local late1
    if matSig1 then key, late1 = MA1.key(matSig1, meshByKey[key], mobj, key) end -- matanim1: an MObj whose material animation differs from the merged part's opens its own part (models/MatAnimSplit1)
    local m = meshByKey[key]
    if not m then
      m = { texture = tex, env = env, diffuse = diffuse, verts = {}, count = 0, renderMode = mobj and dat:u32(mobj + 4) or 0,
        skin = skel and {} or nil, cull = cull or 0, pe = pe }
      m.tag = curTag -- models
      m.zFlags = mobj and require("src.colosseum.models.ZMode14").encode(dat, mobj) or nil -- models r14: the game's z mode + alpha test (material flags addend, bits 14+)
      if gxl then m.layers, m.uvx = gxl.list, {} end -- gfx: extra layers + their per-vertex UVs (GfxLayersImport)
      m.translucent = diffuse[4] < 250 or (mobj and (dat:u32(mobj + 4) / 2 ^ 30) % 2 >= 1) or false
      meshByKey[key] = m
      if matSig1 then m.asig1 = mobj and matSig1[mobj] or 0; if late1 then m.late1 = true; MA1.stats.splits = MA1.stats.splits + 1; if m.asig1 == 0 then MA1.stats.staticSplits = MA1.stats.staticSplits + 1 end end end -- matanim1
      result.meshes[#result.meshes + 1] = m
    end
    if mobj then m.mobjs = m.mobjs or {}; m.mobjs[mobj] = true end -- models: which MObjs a material holds (models/MatAnimImport)
    return m
  end
  local visited = 0
  local envModels = {} -- r39: per owner JObj (Skin39)
  local instQ, instOuter, instTag = (require("src.colosseum.models.Instance12").ENABLED and not opts.noInstances and (not skel or require("src.colosseum.models.Instance12").SKINNED)) and {} or nil, nil, nil -- models r12: JOBJ_INSTANCE copies (models/Instance12); r13: skinned decodes too
  local instOwner, instDraw -- models r13: the outermost instance of a copy (skinned: its vertices follow it); a copy draws whatever its instance joint draws
  local function walk(j, parent, single) -- models r12: single = this joint + its subtree only (an instance's child)
    while j do
      visited = visited + 1
      if visited > 20000 then stats.jointGuard = true; return end
      -- a joint drawn twice is a cycle (or a misread pointer): stop there
      if drawn[j] then stats.jointCycles = (stats.jointCycles or 0) + 1; return end
      drawn[j] = true
      stats.joints = stats.joints + 1
      local w = worldOf(j)
      local flags = dat:u32(j + 4)
      -- 0x4000 SPLINE / 0x20 PTCL: the DObj slot is not a DObj; 0x10 HIDDEN:
      -- helper geometry (bounding boxes) the game never draws
      local hasDObj = (math.floor(flags / 0x4000) % 2 == 0) and (math.floor(flags / 0x20) % 2 == 0)
        and (opts.showHidden == true or (type(opts.showHidden) == "table" and opts.showHidden[j]) or math.floor(flags / 0x10) % 2 == 0) -- xd32c: a table = only those JObjs (models/BranchVis32)
      local d = hasDObj and dat:ptr(j + 0x10) or nil
      if opts.jointDraw and d and not instDraw and not opts.jointDraw(j) then d = nil end -- models: only some joints' DObjs (models/BigSetImport); r13: not inside an instance copy (its instance joint decided)
      curTag = opts.jointTag and opts.jointTag(j) or nil -- models
      if instTag ~= nil then curTag = instTag or nil end -- models r12: an instance copy keeps the instance joint's tag
      local dguard = 0
      while d and dguard < 256 do
        dguard = dguard + 1
        stats.dobjs = stats.dobjs + 1
        local mobjP = dat:ptr(d + 8)
        local p = dat:ptr(d + 0x0C)
        local pguard = 0
        while p and pguard < 1024 do
          pguard = pguard + 1
          local mesh = meshFor(mobjP, math.floor(dat:u16(p + 0x0C) / 0x4000) % 4)
          if envModels[j] == nil and not opts.noEnvModel then -- r39: 0x80197A64's matrix for this owner (Skin39)
            local okM, em = pcall(require("src.colosseum.Skin39").matrix, dat, j, worldOf, function(q) return jparent[q] end, mul, require("src.colosseum.Skeleton").inverse34)
            envModels[j] = okM and em or false
            if okM and em then stats.envModels = (stats.envModels or 0) + 1 end
          end
          stats.pobjs = stats.pobjs + 1
          local ok, err
          if skel then
            ok, err = pcall(decodePObj, dat, p, bindSpaceOf, function(jj) return mul(bindSpaceOf(jj), invBindOf(jj)) end,
              bindSpaceOf(j), mesh, stats, j, true, envModels[j] or nil)
          else
            ok, err = pcall(decodePObj, dat, p, worldOf, bindOf, w, mesh, stats, j, false, envModels[j] or nil)
          end
          if not ok then stats.pobjErrors = (stats.pobjErrors or 0) + 1; stats.lastError = err end
          p = dat:ptr(p + 4)
        end
        d = dat:ptr(d + 4)
      end
      local child = dat:ptr(j + 8)
      -- 0x10 HIDDEN joints still pass their children on; 0x1000 INSTANCE
      -- children are drawn where they really live, not here
      if child and math.floor(flags / 0x1000) % 2 == 0 then walk(child, w) end
      if child and instQ and math.floor(flags / 0x1000) % 2 == 1 and (math.floor(flags / 0x10) % 2 == 0 or (type(opts.showHidden) == "table" and opts.showHidden[j])) --[[ xd32c: a BRANCH-shown hidden instance (models/BranchVis32) ]] and (instDraw or not opts.jointDraw or opts.jointDraw(j)) then instQ[#instQ + 1] = { j, child, instOuter, instOwner } end -- models r12: 0x800E9E90 draws the child again here; r13: owner + jointDraw
      j = (not single) and dat:ptr(j + 0x0C) or nil -- models r12
    end
  end
  walk(rootJObj, opts.root or IDENTITY)
  if instQ and #instQ > 0 then require("src.colosseum.models.Instance12").run(instQ, { worldOf = skel and bindSpaceOf or worldOf, skin = skel and true or nil, skel = skel or nil --[[ xd31c: copy joints (Instance12) ]], mul = mul, inverse = require("src.colosseum.Skeleton").inverse34, xform = xform, xformN = xformN, meshes = result.meshes, walkOne = function(c, m, inst, owner) local saved, so, st, sw, sd = drawn, instOuter, instTag, instOwner, instDraw; drawn, instOuter, instOwner, instDraw = {}, m, owner, true; instTag = opts.jointTag and (opts.jointTag(inst) or false) or nil; walk(c, nil, true); drawn, instOuter, instTag, instOwner, instDraw = saved, so, st, sw, sd end }) end -- models r12; r13: skinned (bind space, owner, instDraw)
  for k, v in pairs(texCache) do if v then result.textures[k] = v end end
  -- drop empty meshes
  local kept = {}
  for _, m in ipairs(result.meshes) do if m.count > 0 then kept[#kept + 1] = m end end
  result.meshes = kept
  if matSig1 then result.meshes = MA1.order(result.meshes) end -- matanim1: split-off parts after the old ones (material numbers kept)
  return result
end

-- The scene_data light set (round 3): LObjDesc 0x08 u16 flags (bits 0-1
-- type: 0 ambient, 1 infinite, 2 point, 3 spot), 0x0C RGBA, 0x10 position
-- WObj* (position @+4). Returns { ambient = {r,g,b} 0..1, infinite = {
-- {dx,dy,dz, r,g,b} -- direction TO the light, normalised }, points = n }.
function Scene.lights(dat)
  local sd = dat:root("scene_data")
  local out = { ambient = { 0, 0, 0 }, infinite = {}, points = 0 }
  local list = sd and dat:ptr(sd + 8)
  for i = 0, 15 do
    local ls = list and dat:ptr(list + i * 4)
    if not ls then break end
    local l = dat:ptr(ls)
    if l then
      local kind = dat:u16(l + 8) % 4
      local r, g, b = dat:u8(l + 12) / 255, dat:u8(l + 13) / 255, dat:u8(l + 14) / 255
      if kind == 0 then out.ambient = { r, g, b }
      elseif kind == 1 then
        local w = dat:ptr(l + 0x10)
        if w then
          local x, y, z = dat:f32(w + 4), dat:f32(w + 8), dat:f32(w + 12)
          local len = math.sqrt(x * x + y * y + z * z)
          if len > 1e-6 then out.infinite[#out.infinite + 1] = { x / len, y / len, z / len, r, g, b } end
        end
      else out.points = out.points + 1 end
    end
  end
  return out
end

-- The JObj roots of a scene_data root: one per model set.
function Scene.modelRoots(dat)
  local sd = dat:root("scene_data")
  if not sd then return {} end
  local list = dat:ptr(sd)
  local out = {}
  for i = 0, 255 do
    local set = list and dat:ptr(list + i * 4)
    if not set then break end
    local j = dat:ptr(set)
    if j then out[#out + 1] = j end
  end
  return out
end

-- Decode every model set of a scene_data DAT into one result.
function Scene.decode(dat, opts)
  local roots = Scene.modelRoots(dat)
  local merged = { meshes = {}, textures = {}, stats = { joints = 0, pobjs = 0, textures = 0, models = #roots } }
  -- opts.skin: one skeleton over every model set; skel.sets[k] = the joint
  -- number before set k's first joint (its AnimJoints count from there)
  if opts and opts.skin then
    local skel = { joints = {}, index = {}, sets = {} }
    merged.skel = skel
    local o2 = {}
    for k, v in pairs(opts) do o2[k] = v end
    o2.skel = skel
    opts = o2
  end
  for si, j in ipairs(roots) do
    if merged.skel then merged.skel.sets[si] = #merged.skel.joints end
    -- round 8: opts.skipRoots leaves a room's prop sets out (RoomProps)
    local r = (opts and opts.skipRoots and opts.skipRoots[j]) and { meshes = {}, textures = {}, stats = { joints = 0, pobjs = 0, textures = 0, formats = {} } }
      or Scene.fromJObj(dat, j, opts)
    for _, m in ipairs(r.meshes) do if m.late1 then merged.late1 = merged.late1 or {}; merged.late1[#merged.late1 + 1] = m else merged.meshes[#merged.meshes + 1] = m end end -- matanim1: split-off parts wait until every set's old parts are in
    for k, t in pairs(r.textures) do merged.textures[k] = t end
    merged.stats.joints = merged.stats.joints + r.stats.joints
    merged.stats.pobjs = merged.stats.pobjs + r.stats.pobjs
    merged.stats.textures = merged.stats.textures + r.stats.textures
    merged.stats.pobjErrors = (merged.stats.pobjErrors or 0) + (r.stats.pobjErrors or 0)
    merged.stats.lastError = merged.stats.lastError or r.stats.lastError
    merged.stats.formats = merged.stats.formats or {}
    for f, c in pairs(r.stats.formats) do merged.stats.formats[f] = (merged.stats.formats[f] or 0) + c end
  end
  for _, m in ipairs(merged.late1 or {}) do merged.meshes[#merged.meshes + 1] = m end -- matanim1
  merged.late1 = nil -- matanim1
  return merged
end

-- Axis-aligned bounds of a decoded result.
function Scene.bounds(res)
  local inf = math.huge
  local mn, mx = { inf, inf, inf }, { -inf, -inf, -inf }
  for _, m in ipairs(res.meshes) do
    local v = m.verts
    for i = 1, #v, 12 do
      for k = 0, 2 do
        local c = v[i + k]
        if c == c and c < mn[k + 1] then mn[k + 1] = c end
        if c == c and c > mx[k + 1] then mx[k + 1] = c end
      end
    end
  end
  return mn, mx
end

return Scene
