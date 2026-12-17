-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- .CMAN: A MODEL'S MATERIAL ANIMATIONS, CACHED (models round 2, cacheVersion 43).
-- No love.* here (compress / decompress go through CanmFormat's helpers).
--
-- One file per model with MatAnimJoints (next to its .canm, same id). Like
-- .canm the key streams stay in HSD's compact encoding (HsdAnim.decodeKeys at
-- load time). Each clip is one MatAnimJoint tree of a model set (set +0x08,
-- clip k pairs with the set's AnimJoint k); its TARGETS are the animated MObjs
-- (colour / alpha tracks) and TObjs (texture image, uv translate / scale ...)
-- reduced to the .cmdl materials that draw them.
--
-- Layout, little-endian:
--   0x00 "CMAN"  0x04 u32 version (1)  0x08 u32 clip count  0x0C u32 image count
--   0x10 i32 x3 the eye clips: blink, close, open (1-based clip numbers of set 1, 0 none:
--     the .pkx header's, MatAnimImport.pkxEyes / peopleEyes), 0x1C u32 flags (bit 0: a field
--     character's clip-1 blink, driven by the reconstructed rule)
--   images: 32 ASCII bytes each (the texture's cache hash; the TObj image
--     tables' pictures, TIMG picks one)
--   per clip: u32 set (1-based model set), u32 k (1-based clip of that set),
--     f32 frames (the longest AObj end), u32 target count; per target:
--     u8 kind (1 MObj, 2 TObj), u8 layer (TObj: 0 base map, 1 environment map,
--     2 not drawn), u16 material count, f32 end frame, u32 AObj flags (bit 29
--     loop), u16 x n materials (1-based .cmdl material numbers) padded to 4,
--     rest: MObj f32 x4 diffuse r, g, b, alpha (0..1); TObj f32 x6 repeat s/t,
--     scale s/t, translate s/t; u16 image count, u16 0, u32 x n image numbers
--     (1-based into the image list); u32 track count; per track u8 type (HSD
--     A_M / A_T track type), u8 value format, u8 slope format, u8 0, f32 start
--     frame, u32 byte length, the key bytes padded to 4.

local Cmdl = require("src.colosseum.CmdlFormat")

local F = {}
F.MAGIC, F.VERSION = "CMAN", 1
F.KIND_MOBJ, F.KIND_TOBJ = 1, 2
F.LAYER_BASE, F.LAYER_ENV, F.LAYER_NONE = 0, 1, 2
-- HSD track types (sysdolphin mobj.c / tobj.c; checked on the disc: FORMATS "Material animation")
F.M = { AMB_R = 1, AMB_G = 2, AMB_B = 3, DIF_R = 4, DIF_G = 5, DIF_B = 6, SPC_R = 7, SPC_G = 8, SPC_B = 9, ALPHA = 10 }
F.T = { TIMG = 1, TRAU = 2, TRAV = 3, SCAU = 4, SCAV = 5, ROTX = 6, ROTY = 7, ROTZ = 8, BLEND = 9, TCLT = 10 }

local u32le, f32le, u32at, f32at = Cmdl.u32le, Cmdl.f32le, Cmdl.u32at, Cmdl.f32at
local char, byte = string.char, string.byte
local function u16le(v) return char(v % 256, math.floor(v / 256) % 256) end
local function u16at(s, o) local a, b = byte(s, o + 1, o + 2); return a + b * 256 end
local function pad4(n) return string.rep("\0", (4 - n % 4) % 4) end

-- doc: { images = { hash... }, clips = { { set, k, frames, targets = { { kind, layer,
--   mats = {...}, ending, flags, rest = {...}, images = {...}, tracks = { {type, vfmt, sfmt,
--   start, bytes} } } } } } }
function F.build(doc)
  local e = doc.eyes or {}
  local out = { F.MAGIC, u32le(F.VERSION), u32le(#doc.clips), u32le(#doc.images),
    u32le(e.blink or 0), u32le(e.close or 0), u32le(e.open or 0), u32le(e.people and 1 or 0) }
  for _, h in ipairs(doc.images) do out[#out + 1] = (h .. string.rep("\0", 32)):sub(1, 32) end
  for _, c in ipairs(doc.clips) do
    out[#out + 1] = u32le(c.set) .. u32le(c.k) .. f32le(c.frames or 0) .. u32le(#c.targets)
    for _, t in ipairs(c.targets) do
      out[#out + 1] = char(t.kind, t.layer or 0) .. u16le(#t.mats) .. f32le(t.ending or 0) .. u32le(t.flags or 0)
      local m = {}
      for i, v in ipairs(t.mats) do m[i] = u16le(v) end
      out[#out + 1] = table.concat(m) .. pad4(#t.mats * 2)
      local nr = t.kind == F.KIND_MOBJ and 4 or 6
      for i = 1, nr do local v = t.rest[i] or 0; out[#out + 1] = f32le(v == v and v or 0) end
      local imgs = t.images or {}
      out[#out + 1] = u16le(#imgs) .. u16le(0)
      for _, ix in ipairs(imgs) do out[#out + 1] = u32le(ix) end
      out[#out + 1] = u32le(#t.tracks)
      for _, tr in ipairs(t.tracks) do
        out[#out + 1] = char(tr.type, tr.vfmt, tr.sfmt, 0) .. f32le(tr.start or 0) .. u32le(#tr.bytes) .. tr.bytes .. pad4(#tr.bytes)
      end
    end
  end
  return table.concat(out)
end

-- Parse -> { images = {...}, clips = { ... same fields, tracks keep offset/length into bytes },
-- bySet = { [set] = { [k] = clipIndex } }, bytes }
function F.parse(bytes)
  if type(bytes) ~= "string" or #bytes < 32 or bytes:sub(1, 4) ~= F.MAGIC then return nil, "not a CMAN file" end
  if u32at(bytes, 4) ~= F.VERSION then return nil, "CMAN version " .. u32at(bytes, 4) end
  local nc, ni = u32at(bytes, 8), u32at(bytes, 12)
  local r = { images = {}, clips = {}, bySet = {}, bytes = bytes }
  local b, c, o2 = u32at(bytes, 16), u32at(bytes, 20), u32at(bytes, 24)
  if b > 0 or c > 0 or o2 > 0 then
    r.eyes = { blink = b > 0 and b or nil, close = c > 0 and c or nil, open = o2 > 0 and o2 or nil, people = u32at(bytes, 28) % 2 == 1 }
  end
  local o = 32
  for i = 1, ni do
    if o + 32 > #bytes then return nil, "truncated CMAN images" end
    r.images[i] = bytes:sub(o + 1, o + 32):gsub("%z+$", "")
    o = o + 32
  end
  for ci = 1, nc do
    if o + 16 > #bytes then return nil, "truncated CMAN clip" end
    local c = { set = u32at(bytes, o), k = u32at(bytes, o + 4), frames = f32at(bytes, o + 8), targets = {} }
    local nt = u32at(bytes, o + 12)
    o = o + 16
    for ti = 1, nt do
      if o + 12 > #bytes then return nil, "truncated CMAN target" end
      local kind, layer = byte(bytes, o + 1, o + 2)
      local nm = u16at(bytes, o + 2)
      local t = { kind = kind, layer = layer, ending = f32at(bytes, o + 4), flags = u32at(bytes, o + 8), mats = {}, rest = {}, images = {}, tracks = {} }
      o = o + 12
      for m = 1, nm do t.mats[m] = u16at(bytes, o + (m - 1) * 2) end
      o = o + nm * 2 + (4 - (nm * 2) % 4) % 4
      local nr = kind == F.KIND_MOBJ and 4 or 6
      for k = 1, nr do t.rest[k] = f32at(bytes, o + (k - 1) * 4) end
      o = o + nr * 4
      local nimg = u16at(bytes, o)
      o = o + 4
      for k = 1, nimg do t.images[k] = u32at(bytes, o + (k - 1) * 4) end
      o = o + nimg * 4
      local ntr = u32at(bytes, o)
      o = o + 4
      for k = 1, ntr do
        if o + 12 > #bytes then return nil, "truncated CMAN track" end
        local ty, vf, sf = byte(bytes, o + 1, o + 3)
        local len = u32at(bytes, o + 8)
        t.tracks[k] = { type = ty, vfmt = vf, sfmt = sf, start = f32at(bytes, o + 4), offset = o + 12, length = len }
        o = o + 12 + len + (4 - len % 4) % 4
        if o > #bytes then return nil, "truncated CMAN keys" end
      end
      c.targets[ti] = t
    end
    r.clips[ci] = c
    r.bySet[c.set] = r.bySet[c.set] or {}
    r.bySet[c.set][c.k] = ci
  end
  return r
end

-- the key streams of one track, decoded once (HsdAnim)
function F.keys(parsed, track)
  if track.keys == nil then
    local A = require("src.colosseum.HsdAnim")
    local ok, keys = pcall(A.decodeKeys, parsed.bytes, track.offset, track.length, track.vfmt, track.sfmt)
    track.keys = (ok and #keys > 0) and keys or false
  end
  return track.keys or nil
end

function F.compress(bytes) return require("src.colosseum.CanmFormat").compress(bytes) end
function F.decompress(stored) return require("src.colosseum.CanmFormat").decompress(stored) end

return F
