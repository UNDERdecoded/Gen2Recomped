-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HAL "SYSDOLPHIN" .DAT FILES (the model / scene container Colosseum uses).
--
-- Header (0x20, big-endian):
--   0x00 file size   0x04 data size   0x08 relocation count
--   0x0C root count  0x10 reference (extern) count   0x14..0x1F unused here
-- Data block at 0x20 (all pointers in it are offsets relative to 0x20);
-- then `relocation count` u32 offsets (each marks a pointer slot);
-- then roots: (u32 data offset, u32 name offset) pairs, then references the
-- same way; then the NUL-terminated name strings.
--
-- This module is only the container and typed readers. Scene/model decoding
-- (joints, display lists, textures) is in HsdScene.lua.

local HalDat = {}
HalDat.__index = HalDat

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then error(("read past end at 0x%X"):format(o), 2) end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function cstr(s, o)
  local e = s:find("\0", o + 1, true) or (#s + 1)
  return s:sub(o + 1, e - 1)
end

-- Parse a DAT held in a string. Returns dat or nil, reason.
function HalDat.parse(raw, label)
  if #raw < 0x20 then return nil, "too short for a DAT" end
  local fileSize, dataSize, relocs, roots, refs = u32(raw, 0), u32(raw, 4), u32(raw, 8), u32(raw, 12), u32(raw, 16)
  if fileSize > #raw or 0x20 + dataSize + relocs * 4 + (roots + refs) * 8 > #raw or roots > 4096 then
    return nil, "not a DAT (header does not fit)"
  end
  local self = setmetatable({ raw = raw, label = label, dataSize = dataSize, roots = {}, refs = {}, relocSet = {} }, HalDat)
  local relocOff = 0x20 + dataSize
  for i = 0, relocs - 1 do self.relocSet[u32(raw, relocOff + i * 4)] = true end
  local rootOff = relocOff + relocs * 4
  local strBase = rootOff + (roots + refs) * 8
  for i = 0, roots - 1 do
    local o = rootOff + i * 8
    self.roots[#self.roots + 1] = { offset = u32(raw, o), name = cstr(raw, strBase + u32(raw, o + 4)) }
  end
  for i = 0, refs - 1 do
    local o = rootOff + (roots + i) * 8
    self.refs[#self.refs + 1] = { offset = u32(raw, o), name = cstr(raw, strBase + u32(raw, o + 4)) }
  end
  if hasFfi then self.cdata = ffi.cast("const uint8_t*", raw) + 0x20 end
  return self
end

function HalDat:root(name)
  for _, r in ipairs(self.roots) do if r.name == name then return r.offset end end
  return nil
end

-- typed reads at a DATA offset (relative to 0x20)
function HalDat:u8(o) return self.raw:byte(0x20 + o + 1) end
function HalDat:u16(o) local a, b = self.raw:byte(0x20 + o + 1, 0x20 + o + 2); return a * 256 + b end
function HalDat:s16(o) local v = self:u16(o); return v >= 32768 and v - 65536 or v end
function HalDat:u32(o) return u32(self.raw, 0x20 + o) end
function HalDat:s32(o) local v = u32(self.raw, 0x20 + o); return v >= 2147483648 and v - 4294967296 or v end

-- A pointer slot: nil when it is null (offset 0 with no relocation).
function HalDat:ptr(o)
  local v = u32(self.raw, 0x20 + o)
  if v == 0 and not self.relocSet[o] then return nil end
  return v
end

local f32buf = hasFfi and ffi.new("union { uint32_t u; float f; }") or nil
function HalDat:f32(o)
  local v = u32(self.raw, 0x20 + o)
  if f32buf then f32buf.u = v; return f32buf.f end
  -- pure decode
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return m == 0 and sign * math.huge or 0 / 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

function HalDat:cstrAt(o) return cstr(self.raw, 0x20 + o) end
function HalDat:bytes(o, n) return self.raw:sub(0x20 + o + 1, 0x20 + o + n) end

return HalDat
