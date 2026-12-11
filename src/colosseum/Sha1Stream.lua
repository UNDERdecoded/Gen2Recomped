-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- STREAMING SHA-1.
--
-- love.data.hash wants the whole input in memory; a GameCube disc is 1.4 GB,
-- so the disc identity is hashed in pieces through this instead. Plain Lua
-- with the `bit` library (LuaJIT, and LÖVE's bundled LuaBitOp elsewhere);
-- string.byte is JIT-compiled, so this runs at a usable speed on desktop and
-- Android without FFI.
--
--   local h = Sha1Stream.new(); h:update(s1); h:update(s2); h:hex()

local bit = require("bit")
local band, bor, bxor, bnot = bit.band, bit.bor, bit.bxor, bit.bnot
local lshift, rshift, rol, tobit = bit.lshift, bit.rshift, bit.rol, bit.tobit
local byte = string.byte

local Sha1 = {}
Sha1.__index = Sha1

function Sha1.new()
  return setmetatable({
    h0 = tobit(0x67452301), h1 = tobit(0xEFCDAB89), h2 = tobit(0x98BADCFE),
    h3 = tobit(0x10325476), h4 = tobit(0xC3D2E1F0),
    tail = "", length = 0, w = {},
  }, Sha1)
end

local K1, K2, K3, K4 = tobit(0x5A827999), tobit(0x6ED9EBA1), tobit(0x8F1BBCDC), tobit(0xCA62C1D6)

local function block(self, s, o)
  local w = self.w
  for j = 0, 15 do
    local a, b, c, d = byte(s, o + j * 4 + 1, o + j * 4 + 4)
    w[j] = bor(lshift(a, 24), lshift(b, 16), lshift(c, 8), d)
  end
  for j = 16, 79 do
    w[j] = rol(bxor(w[j - 3], w[j - 8], w[j - 14], w[j - 16]), 1)
  end
  local a, b, c, d, e = self.h0, self.h1, self.h2, self.h3, self.h4
  for j = 0, 19 do
    local t = tobit(rol(a, 5) + bor(band(b, c), band(bnot(b), d)) + e + K1 + w[j])
    e, d, c, b, a = d, c, rol(b, 30), a, t
  end
  for j = 20, 39 do
    local t = tobit(rol(a, 5) + bxor(b, c, d) + e + K2 + w[j])
    e, d, c, b, a = d, c, rol(b, 30), a, t
  end
  for j = 40, 59 do
    local t = tobit(rol(a, 5) + bor(band(b, c), band(b, d), band(c, d)) + e + K3 + w[j])
    e, d, c, b, a = d, c, rol(b, 30), a, t
  end
  for j = 60, 79 do
    local t = tobit(rol(a, 5) + bxor(b, c, d) + e + K4 + w[j])
    e, d, c, b, a = d, c, rol(b, 30), a, t
  end
  self.h0 = tobit(self.h0 + a); self.h1 = tobit(self.h1 + b); self.h2 = tobit(self.h2 + c)
  self.h3 = tobit(self.h3 + d); self.h4 = tobit(self.h4 + e)
end

function Sha1:update(s)
  self.length = self.length + #s
  if #self.tail > 0 then
    local need = 64 - #self.tail
    if #s < need then self.tail = self.tail .. s; return self end
    block(self, self.tail .. s:sub(1, need), 0)
    s = s:sub(need + 1)
    self.tail = ""
  end
  local n = #s - #s % 64
  for o = 0, n - 1, 64 do block(self, s, o) end
  if n < #s then self.tail = s:sub(n + 1) end
  return self
end

local function be32(x)
  x = x % 4294967296
  return string.char(math.floor(x / 16777216) % 256, math.floor(x / 65536) % 256,
                     math.floor(x / 256) % 256, x % 256)
end

function Sha1:digest()
  local bits = self.length * 8
  local pad = "\128" .. string.rep("\0", (55 - self.length) % 64)
  local hi = math.floor(bits / 4294967296)
  self:update(pad .. be32(hi) .. be32(bits % 4294967296))
  return be32(self.h0) .. be32(self.h1) .. be32(self.h2) .. be32(self.h3) .. be32(self.h4)
end

function Sha1:hex()
  return (self:digest():gsub(".", function(c) return string.format("%02x", c:byte()) end))
end

function Sha1.hash(s)
  return Sha1.new():update(s):hex()
end

return Sha1
