-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- IMPORT SPEED: the .fsys LZSS decoder without its ring buffer.
--
-- Same stream, same bytes out as Lzss.lua's two decoders (tests compare them
-- on invented streams; the import's cache is compared per file, SHA-1). The
-- 4096-byte ring of the reference decoder always holds the last 4096 bytes
-- written, laid out from 0xFEE, so a reference to ring position `pos` while
-- the write position is `r` is the output byte `d` back, with
--   d = ((r - pos - 1) & 0xFFF) + 1          (1..4096)
-- and the zero-filled ring's first lap reads as 0 (an index before the first
-- output byte). Copying out[w - d] byte by byte keeps overlapping runs exact.
--
-- Two paths:
--   * pure Lua (no FFI, or the JIT off: iOS, consoles): a byte table and
--     string.char over 4 KiB slices, as before, minus the ring table and the
--     math.floor calls (the interpreter's % and arithmetic are bytecodes):
--     29 MB/s against 21 MB/s, JIT off. This is the one Lzss.lua takes.
--   * FFI: the same idea on uint8_t buffers. Measured NOT faster than
--     Lzss.lua's own FFI decoder with the JIT on (147 vs 171 MB/s), so
--     Lzss keeps its own there; kept for the tests and later tuning.
-- No love.* here.

local M = {}

local N, START = 4096, 4096 - 18

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end
local okBit, bit = pcall(require, "bit")
if not okBit or type(bit) ~= "table" then bit = nil end
M.hasFfi = hasFfi and bit ~= nil

if M.hasFfi then
  local band, rshift = bit.band, bit.rshift
  local new, cast, fstring = ffi.new, ffi.cast, ffi.string
  -- src: string, o: 0-based start, srcEnd: 0-based end (exclusive), usize: bytes out
  function M.decodeFfi(src, o, srcEnd, usize)
    local out = new("uint8_t[?]", usize + 1)
    local p = cast("const uint8_t*", src)
    local w, i = 0, o
    local flags, nbits = 0, 0
    while w < usize and i < srcEnd do
      if nbits == 0 then flags = p[i]; i = i + 1; nbits = 8 end
      if band(flags, 1) == 1 then
        if i >= srcEnd then break end
        out[w] = p[i]; i = i + 1; w = w + 1
      else
        if i + 1 >= srcEnd then break end
        local b1, b2 = p[i], p[i + 1]; i = i + 2
        local pos = b1 + rshift(b2, 4) * 256
        local len = band(b2, 15) + 3
        local d = band(START + w - pos - 1, 4095) + 1
        if w + len > usize then len = usize - w end
        local s = w - d
        for k = 0, len - 1 do
          local sk = s + k
          if sk >= 0 then out[w + k] = out[sk] else out[w + k] = 0 end
        end
        w = w + len
      end
      flags = rshift(flags, 1); nbits = nbits - 1
    end
    return fstring(out, w), w
  end
end

local byte, char, concat = string.byte, string.char, table.concat
local unpack = unpack or table.unpack
function M.decodeLua(src, o, srcEnd, usize)
  local out = {}
  local w, i = 0, o
  local flags, nbits = 0, 0
  while w < usize and i < srcEnd do
    if nbits == 0 then flags = byte(src, i + 1); i = i + 1; nbits = 8 end
    local lit = flags % 2
    if lit == 1 then
      if i >= srcEnd then break end
      w = w + 1; out[w] = byte(src, i + 1); i = i + 1
    else
      if i + 1 >= srcEnd then break end
      local b1, b2 = byte(src, i + 1, i + 2); i = i + 2
      local lo = b2 % 16
      local pos = b1 + (b2 - lo) * 16
      local len = lo + 3
      local d = (START + w - pos - 1) % N + 1
      if w + len > usize then len = usize - w end
      -- out is 1-based: byte w+1+k comes from w+1+k-d
      local s = w - d
      for k = 1, len do
        local sk = s + k
        out[w + k] = sk >= 1 and out[sk] or 0
      end
      w = w + len
    end
    flags = (flags - lit) / 2; nbits = nbits - 1
  end
  local parts = {}
  for k = 1, w, 4096 do
    local e = k + 4095
    if e > w then e = w end
    parts[#parts + 1] = char(unpack(out, k, e))
  end
  return concat(parts), w
end

return M
