-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAMECUBE DISC HEADER AND FILE SYSTEM TABLE.
--
-- On top of a DiscImage (any container). Layout, all big-endian:
--
--   0x000  game code (4) + maker (2), disc number u8 @0x06, version u8 @0x07
--   0x01C  GameCube magic 0xC2339F3D
--   0x020  game name, NUL-terminated (0x3E0 bytes)
--   0x420  DOL (main executable) offset
--   0x424  FST offset, 0x428 FST size, 0x42C max FST size
--   0x2440 apploader (header: date string, entry, size, trailer size)
--
-- The FST is an array of 12-byte entries followed by a NUL-terminated name
-- table. Entry 0 is the root directory; its third word is the entry count.
-- Each entry: byte 0 = 1 for a directory, bytes 1-3 = name offset; then for
-- a file (disc offset, size), for a directory (parent index, index of the
-- first entry past this directory).

local GcDisc = {}
GcDisc.__index = GcDisc

GcDisc.MAGIC = 0xC2339F3D

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  return ((a * 256 + b) * 256 + c) * 256 + d
end
GcDisc.u32 = u32

local function cstr(s, o, max)
  local e = s:find("\0", o + 1, true)
  if not e or (max and e > o + max + 1) then e = o + (max or (#s - o)) + 1 end
  return s:sub(o + 1, e - 1)
end

-- Parse a disc header (>= 0x440 bytes). Returns a table or nil, reason.
function GcDisc.parseHeader(b)
  if #b < 0x440 then return nil, "short header" end
  if u32(b, 0x1C) ~= GcDisc.MAGIC then return nil, "no GameCube magic" end
  return {
    gameId = b:sub(1, 6),
    gameCode = b:sub(1, 4),
    maker = b:sub(5, 6),
    discNumber = b:byte(7),
    version = b:byte(8),
    name = cstr(b, 0x20, 0x3E0),
    dolOffset = u32(b, 0x420),
    fstOffset = u32(b, 0x424),
    fstSize = u32(b, 0x428),
    fstMax = u32(b, 0x42C),
  }
end

-- Parse an FST blob. Returns a list of { path, offset, size } (files only,
-- in FST order) and a path -> entry index.
function GcDisc.parseFst(raw)
  if #raw < 12 then return nil, "empty FST" end
  local n = u32(raw, 8)
  if n < 1 or n * 12 > #raw then return nil, "bad FST entry count " .. n end
  local strBase = n * 12
  local files, byPath = {}, {}
  local dirStack = { { prefix = "", stop = n } }
  for i = 1, n - 1 do
    while i >= dirStack[#dirStack].stop and #dirStack > 1 do dirStack[#dirStack] = nil end
    local o = i * 12
    local w0 = u32(raw, o)
    local isDir = math.floor(w0 / 16777216) ~= 0
    local name = cstr(raw, strBase + (w0 % 16777216))
    local a, b = u32(raw, o + 4), u32(raw, o + 8)
    local prefix = dirStack[#dirStack].prefix
    if isDir then
      if b <= i or b > n then return nil, "bad directory end at entry " .. i end
      dirStack[#dirStack + 1] = { prefix = prefix .. name .. "/", stop = b }
    else
      local e = { path = prefix .. name, offset = a, size = b, index = i }
      files[#files + 1] = e
      byPath[e.path:lower()] = e
    end
  end
  return files, byPath
end

-- Open a disc on a DiscImage. Returns disc or nil, reason.
function GcDisc.open(img)
  local hb = img:read(0, 0x440)
  local hdr, err = GcDisc.parseHeader(hb)
  if not hdr then return nil, err end
  if hdr.fstSize == 0 or hdr.fstOffset + hdr.fstSize > img.size then
    return nil, "FST outside the disc"
  end
  local raw = img:read(hdr.fstOffset, hdr.fstSize)
  local files, byPath = GcDisc.parseFst(raw)
  if not files then return nil, byPath end
  return setmetatable({ img = img, header = hdr, files = files, byPath = byPath, fstRaw = raw }, GcDisc)
end

function GcDisc:find(path)
  return self.byPath[path:lower()]
end

function GcDisc:readFile(path)
  local e = type(path) == "table" and path or self:find(path)
  if not e then return nil, "no such file: " .. tostring(path) end
  return self.img:read(e.offset, e.size)
end

-- The main executable (DOL): its size is the end of the furthest section.
function GcDisc:readDol()
  local o = self.header.dolOffset
  local h = self.img:read(o, 0x100)
  local size = 0x100
  for i = 0, 17 do
    local off, sz = u32(h, i * 4), u32(h, 0x90 + i * 4)
    if off + sz > size then size = off + sz end
  end
  return self.img:read(o, size)
end

-- Where the files end and where junk padding (if any) begins: the GameCube
-- mastering tool pads after the FST with pseudo-random junk from
-- align4(fstEnd + 28) up to the first file, and between files where the gap
-- is wider than that padding. Returns a sorted list of { start, stop } junk
-- ranges (see GcJunk). Used only for exact-identity hashing.
function GcDisc:junkRanges()
  local sorted = {}
  for i, f in ipairs(self.files) do sorted[i] = f end
  table.sort(sorted, function(a, b) return a.offset < b.offset end)
  local fstEnd = self.header.fstOffset + self.header.fstSize
  local ranges = {}
  local lastEnd = fstEnd
  local function gap(stop)
    local start = lastEnd + 31 - (lastEnd + 31) % 4
    if stop > start and lastEnd >= fstEnd then ranges[#ranges + 1] = { start, stop } end
  end
  for _, f in ipairs(sorted) do
    if f.offset >= fstEnd then
      gap(f.offset)
      if f.offset + f.size > lastEnd then lastEnd = f.offset + f.size end
    end
  end
  gap(self.img.size)
  return ranges
end

return GcDisc
