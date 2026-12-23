-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SMALL CRYPTO HELPERS for Discord sign-in (client) and the Link Hub's
-- Discord service (server). Pure LuaJIT (the `bit` library), so the hub runs
-- them under plain LuaJIT and the tests under run_lua_check.py.
--
--   Crypto.sha256(bytes)          -> 32 raw bytes
--   Crypto.sha256hex(bytes)       -> 64 hex digits
--   Crypto.b64(bytes) / Crypto.unb64(text)
--   Crypto.b64url(bytes)          -> base64url, no padding (RFC 7636)
--   Crypto.unb64url(text)
--   Crypto.hex(bytes) / Crypto.unhex(text)
--   Crypto.randomBytes(n)         -> n bytes from the OS generator
--                                    (/dev/urandom, Windows RtlGenRandom);
--                                    second result "weak" only when neither
--                                    exists (never in a normal build)
--   Crypto.token(nBytes)          -> base64url of fresh random bytes
--   Crypto.equal(a, b)            -> constant-time string compare
--
-- Crypto.randomSource may be replaced (tests): function(n) -> bytes.

local bit = require("bit")
local band, bor, bxor, bnot = bit.band, bit.bor, bit.bxor, bit.bnot
local rshift, lshift, ror, tobit = bit.rshift, bit.lshift, bit.ror, bit.tobit

local Crypto = {}

---------------------------------------------------------------- SHA-256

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

local function be32(n)
  n = n % 4294967296
  return string.char(math.floor(n / 16777216) % 256, math.floor(n / 65536) % 256,
                     math.floor(n / 256) % 256, n % 256)
end

function Crypto.sha256(msg)
  msg = tostring(msg or "")
  local ml = #msg
  local bits = ml * 8
  msg = msg .. "\128" .. string.rep("\0", (55 - ml) % 64)
        .. be32(math.floor(bits / 4294967296)) .. be32(bits)
  local H = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
              0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
  for i = 1, 8 do H[i] = tobit(H[i]) end
  local w = {}
  for chunk = 1, #msg, 64 do
    for i = 0, 15 do
      local p = chunk + i * 4
      local b1, b2, b3, b4 = msg:byte(p, p + 3)
      w[i + 1] = bor(lshift(b1, 24), lshift(b2, 16), lshift(b3, 8), b4)
    end
    for i = 17, 64 do
      local x, y = w[i - 15], w[i - 2]
      local s0 = bxor(ror(x, 7), ror(x, 18), rshift(x, 3))
      local s1 = bxor(ror(y, 17), ror(y, 19), rshift(y, 10))
      w[i] = tobit(w[i - 16] + s0 + w[i - 7] + s1)
    end
    local a, b, c, d, e, f, g, h = H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8]
    for i = 1, 64 do
      local S1 = bxor(ror(e, 6), ror(e, 11), ror(e, 25))
      local ch = bxor(band(e, f), band(bnot(e), g))
      local t1 = tobit(h + S1 + ch + K[i] + w[i])
      local S0 = bxor(ror(a, 2), ror(a, 13), ror(a, 22))
      local maj = bxor(band(a, b), band(a, c), band(b, c))
      local t2 = tobit(S0 + maj)
      h, g, f, e, d, c, b, a = g, f, e, tobit(d + t1), c, b, a, tobit(t1 + t2)
    end
    H[1] = tobit(H[1] + a); H[2] = tobit(H[2] + b); H[3] = tobit(H[3] + c); H[4] = tobit(H[4] + d)
    H[5] = tobit(H[5] + e); H[6] = tobit(H[6] + f); H[7] = tobit(H[7] + g); H[8] = tobit(H[8] + h)
  end
  local out = {}
  for i = 1, 8 do out[i] = be32(H[i]) end
  return table.concat(out)
end

function Crypto.hex(bytes)
  return (tostring(bytes):gsub(".", function(c) return ("%02x"):format(c:byte()) end))
end

function Crypto.unhex(text)
  if type(text) ~= "string" or #text % 2 ~= 0 or text:find("[^%x]") then return nil end
  return (text:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))
end

function Crypto.sha256hex(msg) return Crypto.hex(Crypto.sha256(msg)) end

---------------------------------------------------------------- base64

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
DEC[("-"):byte()] = 62
DEC[("_"):byte()] = 63

function Crypto.b64(bytes)
  bytes = tostring(bytes or "")
  local out = {}
  for i = 1, #bytes, 3 do
    local a, b, c = bytes:byte(i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    local s1 = math.floor(n / 262144) % 64
    local s2 = math.floor(n / 4096) % 64
    local s3 = math.floor(n / 64) % 64
    local s4 = n % 64
    out[#out + 1] = B64:sub(s1 + 1, s1 + 1) .. B64:sub(s2 + 1, s2 + 1)
      .. (b and B64:sub(s3 + 1, s3 + 1) or "=") .. (c and B64:sub(s4 + 1, s4 + 1) or "=")
  end
  return table.concat(out)
end

-- standard or url alphabet, padding optional; nil on a bad character
function Crypto.unb64(text)
  if type(text) ~= "string" then return nil end
  text = text:gsub("[%s=]", "")
  local out, n, bits = {}, 0, 0
  for i = 1, #text do
    local v = DEC[text:byte(i)]
    if not v then return nil end
    n = n * 64 + v
    bits = bits + 6
    if bits >= 8 then
      bits = bits - 8
      local byte = math.floor(n / 2 ^ bits) % 256
      out[#out + 1] = string.char(byte)
      n = n % 2 ^ bits
    end
  end
  return table.concat(out)
end

function Crypto.b64url(bytes)
  return (Crypto.b64(bytes):gsub("%+", "-"):gsub("/", "_"):gsub("=", ""))
end

Crypto.unb64url = Crypto.unb64

---------------------------------------------------------------- randomness

local function fromDevUrandom(n)
  local f = io.open("/dev/urandom", "rb")
  if not f then return nil end
  local s = f:read(n)
  f:close()
  if s and #s == n then return s end
  return nil
end

local rtl
local function fromWindows(n)
  if rtl == false then return nil end
  local okF, ffi = pcall(require, "ffi")
  if not okF or ffi.os ~= "Windows" then rtl = false return nil end
  if not rtl then
    pcall(ffi.cdef, "unsigned char SystemFunction036(void *buf, unsigned long len);")
    local okL, lib = pcall(ffi.load, "advapi32")
    if not okL then rtl = false return nil end
    rtl = { ffi = ffi, lib = lib }
  end
  local buf = rtl.ffi.new("uint8_t[?]", n)
  local ok, res = pcall(function() return rtl.lib.SystemFunction036(buf, n) end)
  if not ok or res == 0 then return nil end
  return rtl.ffi.string(buf, n)
end

-- last resort (no OS generator): hash every bit of entropy in reach
local weakCounter = 0
local function weak(n)
  local out = {}
  local seed = tostring(os.time()) .. tostring(os.clock()) .. tostring({}) .. tostring(math.random())
  local ok, Util = pcall(require, "src.online.net.Util")
  if ok and Util.rand32 then seed = seed .. Util.rand32() .. Util.rand32() end
  while #table.concat(out) < n do
    weakCounter = weakCounter + 1
    out[#out + 1] = Crypto.sha256(seed .. ":" .. weakCounter .. ":" .. tostring({}))
  end
  return table.concat(out):sub(1, n)
end

Crypto.randomSource = nil

function Crypto.randomBytes(n)
  n = math.max(1, math.floor(n or 32))
  if Crypto.randomSource then return Crypto.randomSource(n) end
  local s = fromWindows(n) or fromDevUrandom(n)
  if s then return s end
  return weak(n), "weak"
end

function Crypto.token(nBytes)
  return Crypto.b64url(Crypto.randomBytes(nBytes or 32))
end

function Crypto.equal(a, b)
  if type(a) ~= "string" or type(b) ~= "string" then return false end
  local diff = (#a == #b) and 0 or 1
  local n = math.max(#a, #b)
  for i = 1, n do
    if (a:byte(i) or 0) ~= (b:byte(i) or 0) then diff = diff + 1 end
  end
  return diff == 0
end

return Crypto
