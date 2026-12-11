-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GAMECUBE DISC JUNK PADDING (the mastering tool's lagged Fibonacci stream).
--
-- Retail GameCube discs fill unused space with pseudo-random bytes generated
-- from the game code, the disc number and the offset. Scrubbed images (CISO,
-- NKit) replace that junk with zeros, so their hash is not the Redump hash.
-- Regenerating the junk restores the exact retail image, which is how
-- DiscIdentity proves a scrubbed CISO is the Redump dump.
--
-- The algorithm is the public one documented by Dolphin (docs/WiaAndRvz.md,
-- LaggedFibonacciGenerator.cpp) and reimplemented in the `nod` crate: K=521,
-- J=32, 17 seed words, reseeded every 0x8000 bytes from
--   seed   = be32(id[2], id[1], id[3]+id[2], id[0]+id[1]) xor discNumber
--   n      = seed * 0x260BCD5 xor sector * 0x1EF29123
--   word i = 32 rounds of n = n * 0x5D588B65 + 1, shifting n's top bit in.

local bit = require("bit")
local band, bor, bxor, lshift, rshift, tobit = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift, bit.tobit

local Junk = {}

local K, J, SEED = 521, 32, 17
local SECTOR = 0x8000
Junk.SECTOR = SECTOR

-- 32-bit multiply (mod 2^32) on doubles, exact.
local function mul32(a, b)
  a, b = a % 4294967296, b % 4294967296
  local lo, hi = a % 65536, math.floor(a / 65536)
  return (lo * b + ((hi * (b % 65536)) % 65536) * 65536) % 4294967296
end
Junk.mul32 = mul32

local buf = {}
local function forward()
  for i = 0, J - 1 do buf[i] = bxor(buf[i], buf[i + K - J]) end
  for i = J, K - 1 do buf[i] = bxor(buf[i], buf[i - J]) end
end

local function seedSector(id4, discNum, sector)
  local i0, i1, i2, i3 = id4:byte(1, 4)
  local seed = ((i2 * 256 + i1) * 256 + (i3 + i2) % 256) * 256 + (i0 + i1) % 256
  seed = bxor(seed, discNum) % 4294967296
  local n = bxor(mul32(seed, 0x260BCD5), mul32(sector, 0x1EF29123)) % 4294967296
  for i = 0, SEED - 1 do
    local v = 0
    for _ = 1, 32 do
      n = (mul32(n, 0x5D588B65) + 1) % 4294967296
      v = bor(rshift(v, 1), band(n, 0x80000000))
    end
    buf[i] = tobit(v)
  end
  buf[16] = bxor(buf[16], rshift(buf[0], 9), lshift(buf[16], 23))
  for i = SEED, K - 1 do
    buf[i] = bxor(lshift(buf[i - 17], 23), rshift(buf[i - 16], 9), buf[i - 1])
  end
  -- the output takes bits 18-25 for its second byte ("shift by 18 not 16")
  for i = 0, K - 1 do
    local x = buf[i]
    buf[i] = bor(band(x, tobit(0xFF00FFFF)), band(rshift(x, 2), 0x00FF0000))
  end
  for _ = 1, 4 do forward() end
end

local char = string.char
local function emit(parts, count)
  -- one K-word step as big-endian bytes, first `count` bytes
  local t = {}
  for i = 0, K - 1 do
    local x = buf[i]
    t[i + 1] = char(band(rshift(x, 24), 255), band(rshift(x, 16), 255), band(rshift(x, 8), 255), band(x, 255))
  end
  local s = table.concat(t)
  parts[#parts + 1] = count < #s and s:sub(1, count) or s
end

-- The junk bytes at disc offset [offset, offset+len), for disc `id4` (the
-- 4-letter game code) and disc number `discNum`.
function Junk.bytes(id4, discNum, offset, len)
  local out = {}
  while len > 0 do
    local sector = math.floor(offset / SECTOR)
    local within = offset - sector * SECTOR
    local take = math.min(len, SECTOR - within)
    seedSector(id4, discNum or 0, sector)
    -- skip whole steps, then emit
    local skip = within
    while skip >= K * 4 do forward(); skip = skip - K * 4 end
    local parts, want = {}, take + skip
    while want > 0 do
      emit(parts, math.min(want, K * 4))
      want = want - K * 4
      if want > 0 then forward() end
    end
    local s = table.concat(parts)
    out[#out + 1] = s:sub(skip + 1, skip + take)
    offset, len = offset + take, len - take
  end
  return table.concat(out)
end

return Junk
