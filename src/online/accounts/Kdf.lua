-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: SLOW SALTED HASHES for Link Hub accounts (docs/online-accounts.md).
-- PBKDF2-HMAC-SHA256 (RFC 8018), pure LuaJIT `bit`, working on 32-bit words
-- so one iteration is two SHA-256 compressions and no string building.
--
--   Kdf.pbkdf2(password, salt, iterations) -> 32 raw bytes
--   Kdf.hmac(key, msg) -> 32 raw bytes
--   Kdf.sha256(msg) -> 32 raw bytes (cross-checked against Crypto.sha256)
--
-- The hub uses it for the recovery-code hash (Kdf.HUB_ITERS) and the code
-- seal (Kdf.SEAL_ITERS; the same work on the phone that opens a seal).

local bit = require("bit")
local band, bxor, bnot = bit.band, bit.bxor, bit.bnot
local rshift, ror, tobit = bit.rshift, bit.ror, bit.tobit
local byte, char, concat = string.byte, string.char, table.concat

local Kdf = {}

Kdf.HUB_ITERS = 100000 -- the hub's verify hash (~0.12 s on a desktop, LuaJIT; 20000 took 0.024 s)
Kdf.SEAL_ITERS = 20000 -- the seal key (a phone without the JIT opens it in about a second)

local K = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}
for i = 1, 64 do K[i] = tobit(K[i]) end
local IV = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
for i = 1, 8 do IV[i] = tobit(IV[i]) end

local W = {}

-- one 64-byte block (W[1..16] filled) into the state H (changed in place)
local function compress(H)
  local w = W
  for i = 17, 64 do
    local a, b = w[i - 15], w[i - 2]
    local s0 = bxor(ror(a, 7), ror(a, 18), rshift(a, 3))
    local s1 = bxor(ror(b, 17), ror(b, 19), rshift(b, 10))
    w[i] = tobit(w[i - 16] + s0 + w[i - 7] + s1)
  end
  local a, b, c, d, e, f, g, h = H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8]
  for i = 1, 64 do
    local S1 = bxor(ror(e, 6), ror(e, 11), ror(e, 25))
    local ch = bxor(band(e, f), band(bnot(e), g))
    local t1 = tobit(h + S1 + ch + K[i] + w[i])
    local S0 = bxor(ror(a, 2), ror(a, 13), ror(a, 22))
    local maj = bxor(band(a, b), band(a, c), band(b, c))
    h, g, f, e, d, c, b, a = g, f, e, tobit(d + t1), c, b, a, tobit(t1 + tobit(S0 + maj))
  end
  H[1] = tobit(H[1] + a); H[2] = tobit(H[2] + b); H[3] = tobit(H[3] + c); H[4] = tobit(H[4] + d)
  H[5] = tobit(H[5] + e); H[6] = tobit(H[6] + f); H[7] = tobit(H[7] + g); H[8] = tobit(H[8] + h)
end

local function copy8(s) return { s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8] } end

-- hash `msg` on from state H (already `before` bytes in); returns H
local function absorb(H, msg, before)
  local len = #msg
  local total = before + len
  local padded = msg .. "\128" .. string.rep("\0", (55 - len) % 64)
  local bits = total * 8
  padded = padded .. char(0, 0, 0, math.floor(bits / 2 ^ 32) % 256,
                          math.floor(bits / 2 ^ 24) % 256, math.floor(bits / 2 ^ 16) % 256,
                          math.floor(bits / 2 ^ 8) % 256, bits % 256)
  for p = 1, #padded, 64 do
    for i = 0, 15 do
      local b1, b2, b3, b4 = byte(padded, p + i * 4, p + i * 4 + 3)
      W[i + 1] = tobit(b1 * 16777216 + b2 * 65536 + b3 * 256 + b4)
    end
    compress(H)
  end
  return H
end

local function wordsToBytes(H)
  local out = {}
  for i = 1, 8 do
    local v = H[i] % 4294967296
    out[i] = char(math.floor(v / 16777216) % 256, math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256)
  end
  return concat(out)
end

function Kdf.sha256(msg) return wordsToBytes(absorb(copy8(IV), tostring(msg), 0)) end

-- the inner / outer states after the key block
local function keyStates(key)
  if #key > 64 then key = Kdf.sha256(key) end
  key = key .. string.rep("\0", 64 - #key)
  local inner, outer = copy8(IV), copy8(IV)
  for i = 0, 15 do
    local b1, b2, b3, b4 = byte(key, i * 4 + 1, i * 4 + 4)
    W[i + 1] = tobit(bxor(b1 * 16777216 + b2 * 65536 + b3 * 256 + b4, 0x36363636))
  end
  compress(inner)
  for i = 0, 15 do
    local b1, b2, b3, b4 = byte(key, i * 4 + 1, i * 4 + 4)
    W[i + 1] = tobit(bxor(b1 * 16777216 + b2 * 65536 + b3 * 256 + b4, 0x5c5c5c5c))
  end
  compress(outer)
  return inner, outer
end

local function hmacWords(inner, outer, msg)
  local ih = absorb(copy8(inner), msg, 64)
  return absorb(copy8(outer), wordsToBytes(ih), 64)
end

function Kdf.hmac(key, msg)
  local inner, outer = keyStates(tostring(key))
  return wordsToBytes(hmacWords(inner, outer, tostring(msg)))
end

-- U(j) = HMAC(P, U(j-1)) on words: a 32-byte message is always one block
-- (8 words + 0x80 + zeros + the length 96 bytes * 8)
local function iterate(inner, outer, U, H)
  local w = W
  for i = 1, 8 do H[i] = inner[i] end
  for i = 1, 8 do w[i] = U[i] end
  w[9] = tobit(0x80000000)
  for i = 10, 15 do w[i] = 0 end
  w[16] = 768
  compress(H)
  for i = 1, 8 do w[i] = H[i] end
  w[9] = tobit(0x80000000)
  for i = 10, 15 do w[i] = 0 end
  w[16] = 768
  for i = 1, 8 do H[i] = outer[i] end
  compress(H)
end

-- PBKDF2-HMAC-SHA256, one 32-byte block (dkLen = 32)
function Kdf.pbkdf2(password, salt, iterations)
  iterations = math.max(1, math.floor(tonumber(iterations) or 1))
  local inner, outer = keyStates(tostring(password))
  local U = hmacWords(inner, outer, tostring(salt) .. "\0\0\0\1")
  local T = copy8(U)
  local H = {}
  for _ = 2, iterations do
    iterate(inner, outer, U, H)
    for i = 1, 8 do
      local v = H[i]
      U[i] = v
      T[i] = bxor(T[i], v)
    end
  end
  return wordsToBytes(T)
end

return Kdf
