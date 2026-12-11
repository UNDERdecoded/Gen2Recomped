-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A GAMECUBE DISC IMAGE, AS A RANDOM-ACCESS BYTE SOURCE.
--
-- Every container is turned into the same object: `img:read(offset, length)`
-- returns the bytes of the PLAIN disc (the 1,459,978,240-byte GameCube image)
-- at that offset, whatever the file on disk looks like. Nothing is ever
-- unpacked to disk: reads go straight to the container.
--
-- Containers:
--   * plain .iso / .gcm         -- the disc, byte for byte
--   * CISO (.ciso, "CISO" magic) -- a 0x8000-byte header: "CISO", u32 LE
--     block size, then one byte per block (1 = stored, 0 = absent). Stored
--     blocks follow the header in order; an absent block reads as zeros.
--     (Scrubbers drop the junk-padding blocks this way; GcJunk regenerates
--     them when an exact Redump hash is wanted.)
--   * .gcz / .rvz / .wia / .nkit -- NOT read (scope only, docs/colosseum/PLAN.md);
--     open() names the container so the launcher can say why.
--
-- The file handle is anything with :seek(pos) and :read(n): a Lua io file
-- (desktop) or a love.filesystem File (Android inbox / save dir). Both are
-- wrapped by DiscImage.openPath / DiscImage.openHandle.

local DiscImage = {}
DiscImage.__index = DiscImage

DiscImage.GC_DISC_SIZE = 1459978240   -- a full single-layer GameCube disc
DiscImage.CISO_HEADER = 0x8000

local function u32le(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  return a + b * 256 + c * 65536 + d * 16777216
end

-- Normalise a handle: io files seek with ("set", pos); love Files with (pos).
local function wrapHandle(h)
  if io.type and io.type(h) == "file" then
    return {
      seek = function(_, pos) return h:seek("set", pos) end,
      read = function(_, n) return h:read(n) end,
      size = function() local cur = h:seek("cur"); local sz = h:seek("end"); h:seek("set", cur); return sz end,
      close = function() h:close() end,
    }
  end
  -- love.filesystem File (or a test double with the same shape)
  return {
    seek = function(_, pos) return h:seek(pos) end,
    read = function(_, n) local d = h:read(n); return d end,
    size = function() return h:getSize() end,
    close = function() if h.close then h:close() end end,
  }
end

-- What kind of container a file starts with. Returns "ciso", "iso", or the
-- name of a container this module recognises but does not read.
function DiscImage.sniff(head)
  if type(head) ~= "string" or #head < 4 then return nil end
  local m4 = head:sub(1, 4)
  if m4 == "CISO" then return "ciso" end
  if m4 == "WIA\1" then return "wia" end
  if m4 == "RVZ\1" then return "rvz" end
  if u32le(head, 0) == 0xB10BC001 then return "gcz" end
  -- GameCube magic at 0x1C (0xC2339F3D) -> a plain disc
  if #head >= 0x20 and head:sub(0x1D, 0x20) == "\194\51\159\61" then return "iso" end
  return nil
end

-- open a handle (see wrapHandle). Returns img or nil, reason.
function DiscImage.openHandle(handle, label)
  local h = wrapHandle(handle)
  h:seek(0)
  local head = h:read(DiscImage.CISO_HEADER) or ""
  local kind = DiscImage.sniff(head)
  local self = setmetatable({ h = h, label = label, kind = kind }, DiscImage)
  if kind == "ciso" then
    local bs = u32le(head, 4)
    if bs <= 0 or bs % 0x8000 ~= 0 then return nil, "CISO block size " .. bs .. " is not usable" end
    self.blockSize = bs
    -- block index -> slot in the file (or false); and how many blocks there are
    local map, slot, last = {}, 0, -1
    for i = 0, DiscImage.CISO_HEADER - 9 do
      if head:byte(9 + i) ~= 0 then map[i] = slot; slot = slot + 1; last = i else map[i] = false end
    end
    self.map, self.stored = map, slot
    self.size = math.max(DiscImage.GC_DISC_SIZE, (last + 1) * bs)
    -- a GameCube disc is never longer than 1.4 GB: trim to the header's claim
    if self.size > DiscImage.GC_DISC_SIZE and last * bs < DiscImage.GC_DISC_SIZE then
      self.size = DiscImage.GC_DISC_SIZE
    end
  elseif kind == "iso" then
    self.size = h:size()
  elseif kind then
    h:close()
    return nil, kind:upper() .. " images are not supported yet: convert to ISO or CISO", kind
  else
    h:close()
    return nil, "not a GameCube disc image"
  end
  return self
end

function DiscImage.openPath(path)
  local f, err = io.open(path, "rb")
  if not f then return nil, err end
  return DiscImage.openHandle(f, path)
end

-- Is the CISO block holding `offset` stored? (true for plain images)
function DiscImage:isStored(offset)
  if self.kind ~= "ciso" then return true end
  return self.map[math.floor(offset / self.blockSize)] and true or false
end

-- Read `len` bytes of the plain disc at `off`. Past the end reads as zeros
-- (the scrubbed tail of a CISO is exactly that).
function DiscImage:read(off, len)
  if len <= 0 then return "" end
  if self.kind == "iso" then
    self.h:seek(off)
    local d = self.h:read(len) or ""
    if #d < len then d = d .. string.rep("\0", len - #d) end
    return d
  end
  local bs, parts = self.blockSize, {}
  while len > 0 do
    local blk = math.floor(off / bs)
    local o = off - blk * bs
    local take = math.min(len, bs - o)
    local slot = self.map[blk]
    if slot then
      self.h:seek(DiscImage.CISO_HEADER + slot * bs + o)
      local d = self.h:read(take) or ""
      if #d < take then d = d .. string.rep("\0", take - #d) end
      parts[#parts + 1] = d
    else
      parts[#parts + 1] = string.rep("\0", take)
    end
    off, len = off + take, len - take
  end
  return #parts == 1 and parts[1] or table.concat(parts)
end

function DiscImage:close()
  if self.h then self.h:close(); self.h = nil end
end

return DiscImage
