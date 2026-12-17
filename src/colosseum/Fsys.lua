-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- .FSYS ARCHIVES (Colosseum / XD), read in place.
--
-- Structure (big-endian), as verified on the disc (docs/colosseum/FORMATS.md):
--   0x00 "FSYS"   0x04 u32 version     0x08 u32 archive id
--   0x0C u32 entry count               0x10 u32 flags (0x80000000)
--   0x20 u32 archive size
--   0x40 u32 offset of the entry-pointer table (one u32 per entry)
--   0x44 u32 offset of the name table  0x48 u32 offset of the first data
--   end: "FSYS" trailer
-- Entry (0x50 bytes at each pointer):
--   +0x00 u16 file id   +0x02 u8 file type   +0x03 u8 ?
--   +0x04 u32 data offset          +0x08 u32 decompressed size
--   +0x0C u32 flags (0x80000000 = LZSS)
--   +0x14 u32 stored size (the LZSS stream incl. its 16-byte header)
--   +0x24 u32 name offset (NUL-terminated, no extension)
--   +0x28 u32 offset of a "full name" with extension (0 when absent)

local Lzss = require("src.colosseum.Lzss")

local Fsys = {}
Fsys.__index = Fsys

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return 0 end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function cstr(s, o)
  if o <= 0 or o >= #s then return nil end
  local e = s:find("\0", o + 1, true) or (#s + 1)
  return s:sub(o + 1, e - 1)
end

-- Parse an archive held in memory. Returns fsys or nil, reason.
function Fsys.parse(raw, label)
  if #raw < 0x60 or raw:sub(1, 4) ~= "FSYS" then return nil, "not an FSYS archive" end
  local count = u32(raw, 0x0C)
  local ptrs = u32(raw, 0x40)
  if count > 4096 or ptrs + count * 4 > #raw then return nil, "bad FSYS entry table" end
  local self = setmetatable({
    raw = raw, label = label, version = u32(raw, 0x04), archiveId = u32(raw, 0x08),
    size = u32(raw, 0x20), entries = {},
  }, Fsys)
  for i = 0, count - 1 do
    local e = u32(raw, ptrs + i * 4)
    if e + 0x50 > #raw then return nil, "FSYS entry " .. i .. " outside the archive" end
    local entry = {
      index = i,
      id = u16(raw, e),
      fileType = raw:byte(e + 3),     -- byte +0x02 (1-based string index)
      typeHi = raw:byte(e + 4),       -- byte +0x03
      offset = u32(raw, e + 0x04),
      size = u32(raw, e + 0x08),
      flags = u32(raw, e + 0x0C),
      storedSize = u32(raw, e + 0x14),
      name = cstr(raw, u32(raw, e + 0x24)) or ("file" .. i),
      fullName = cstr(raw, u32(raw, e + 0x28)),
    }
    entry.compressed = entry.flags >= 0x80000000
    if not entry.compressed then entry.storedSize = entry.size end
    self.entries[#self.entries + 1] = entry
  end
  return self
end

-- Read and parse an archive straight off a GcDisc.
function Fsys.fromDisc(disc, path)
  local raw, err = disc:readFile(path)
  if not raw then return nil, err end
  return Fsys.parse(raw, path)
end

-- An entry by name, optionally of one file type (names repeat across types:
-- a room's model, script, collision and text all share the room's name).
function Fsys:find(name, fileType)
  for _, e in ipairs(self.entries) do
    if (e.name == name or e.fullName == name) and (not fileType or e.fileType == fileType) then return e end
  end
  return nil
end

-- The decompressed bytes of an entry (by entry table, index or name).
function Fsys:read(which, opts)
  local e = which
  if type(which) == "number" then e = self.entries[which + 1]
  elseif type(which) == "string" then e = self:find(which) end
  if not e then return nil, "no such entry " .. tostring(which) end
  if e.compressed then
    return Lzss.decode(self.raw, e.offset, opts)
  end
  return self.raw:sub(e.offset + 1, e.offset + e.size)
end

return Fsys
