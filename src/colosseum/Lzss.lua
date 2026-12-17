-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM / XD LZSS.
--
-- The classic Okumura LZSS the .fsys archives use: a 4096-byte ring buffer
-- starting at 0xFEE (N - F), zero-filled; a flag byte per 8 items, LSB first,
-- 1 = literal byte, 0 = a 2-byte reference: position = b1 | (b2 & 0xF0) << 4,
-- length = (b2 & 0x0F) + 3. An "LZSS" stream starts with a 16-byte header:
-- "LZSS", u32 BE decompressed size, u32 BE compressed size (header included),
-- u32 0.
--
-- Two paths, same output: FFI (LuaJIT desktop / Android) writes into a C
-- buffer; the pure-Lua path (no FFI: consoles, tests) builds a table of
-- bytes. Lzss.compress exists for the editor/mod pipeline later and for tests.

local Lzss = {}

local N, F, THRESHOLD = 4096, 18, 2
local START = N - F

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end
Lzss.hasFfi = hasFfi

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- Parse an "LZSS" header at offset o (0-based). Returns usize, csize or nil.
function Lzss.header(s, o)
  o = o or 0
  if s:sub(o + 1, o + 4) ~= "LZSS" then return nil end
  return u32(s, o + 4), u32(s, o + 8)
end

local function decodeFfi(src, o, srcEnd, usize)
  local out = ffi.new("uint8_t[?]", usize + 1)
  local ring = ffi.new("uint8_t[?]", N)
  local p = ffi.cast("const uint8_t*", src)
  local r, w, i = START, 0, o
  local flags, nbits = 0, 0
  while w < usize and i < srcEnd do
    if nbits == 0 then flags = p[i]; i = i + 1; nbits = 8 end
    if flags % 2 == 1 then
      if i >= srcEnd then break end
      local c = p[i]; i = i + 1
      out[w] = c; w = w + 1
      ring[r] = c; r = (r + 1) % N
    else
      if i + 1 >= srcEnd then break end
      local b1, b2 = p[i], p[i + 1]; i = i + 2
      local pos = b1 + math.floor(b2 / 16) * 256
      local len = b2 % 16 + THRESHOLD + 1
      for k = 0, len - 1 do
        local c = ring[(pos + k) % N]
        if w < usize then out[w] = c; w = w + 1 end
        ring[r] = c; r = (r + 1) % N
      end
    end
    flags = math.floor(flags / 2); nbits = nbits - 1
  end
  return ffi.string(out, w), w
end

local function decodeLua(src, o, srcEnd, usize)
  local out, ring = {}, {}
  for k = 0, N - 1 do ring[k] = 0 end
  local byte = string.byte
  local r, w, i = START, 0, o
  local flags, nbits = 0, 0
  while w < usize and i < srcEnd do
    if nbits == 0 then flags = byte(src, i + 1); i = i + 1; nbits = 8 end
    if flags % 2 == 1 then
      if i >= srcEnd then break end
      local c = byte(src, i + 1); i = i + 1
      w = w + 1; out[w] = c
      ring[r] = c; r = (r + 1) % N
    else
      if i + 1 >= srcEnd then break end
      local b1, b2 = byte(src, i + 1, i + 2); i = i + 2
      local pos = b1 + math.floor(b2 / 16) * 256
      local len = b2 % 16 + THRESHOLD + 1
      for k = 0, len - 1 do
        local c = ring[(pos + k) % N]
        if w < usize then w = w + 1; out[w] = c end
        ring[r] = c; r = (r + 1) % N
      end
    end
    flags = math.floor(flags / 2); nbits = nbits - 1
  end
  local parts, char = {}, string.char
  for k = 1, w, 4096 do
    parts[#parts + 1] = char(unpack(out, k, math.min(w, k + 4095)))
  end
  return table.concat(parts), w
end
do local okF, F = pcall(require, "src.colosseum.import.LzssFast"); if okF and type(F) == "table" then decodeLua = F.decodeLua or decodeLua end end -- speed: ring-free pure-Lua decoder for the JIT-off road, same bytes (import/LzssFast)

-- Is the JIT compiling? (LuaJIT on Android often runs with it off; FFI
-- cdata access is then interpreted and much slower than plain tables.)
local function jitOn()
  local j = rawget(_G, "jit")
  if type(j) ~= "table" or type(j.status) ~= "function" then return false end
  local ok, on = pcall(j.status)
  return ok and on == true
end
Lzss.jitOn = jitOn

-- Decode raw LZSS (no header) from src[o..srcEnd) to `usize` bytes.
-- opts.pure = true forces the pure-Lua path, opts.ffi = true the FFI one.
-- Default (round 3): FFI with the JIT on (~170 MB/s), pure Lua with it off
-- -- measured 24 MB/s pure vs 9 MB/s FFI on the disc's streams, JIT off.
function Lzss.decodeRaw(src, o, srcEnd, usize, opts)
  local pure = opts and opts.pure
  if not pure and not (opts and opts.ffi) then pure = not jitOn() end
  if hasFfi and not pure then return decodeFfi(src, o, srcEnd, usize) end
  return decodeLua(src, o, srcEnd, usize)
end

-- Decode an "LZSS"-headed stream at offset o. Returns data or nil, reason.
function Lzss.decode(src, o, opts)
  o = o or 0
  local usize, csize = Lzss.header(src, o)
  if not usize then return nil, "no LZSS header" end
  local srcEnd = math.min(#src, o + csize)
  local data, got = Lzss.decodeRaw(src, o + 16, srcEnd, usize, opts)
  if got ~= usize then return nil, ("LZSS short: %d of %d bytes"):format(got, usize) end
  return data
end

-- A simple greedy compressor (hash of 3-byte prefixes, window 4096). Output
-- decodes with Lzss.decode. Not tuned; for tests and the future editor.
function Lzss.compress(data)
  local n = #data
  local byte, char = string.byte, string.char
  local out, items, flags, nflags = {}, {}, 0, 0
  local function flush()
    if nflags == 0 then return end
    out[#out + 1] = char(flags)
    for _, it in ipairs(items) do out[#out + 1] = it end
    items, flags, nflags = {}, 0, 0
  end
  local heads = {}
  local i = 1
  while i <= n do
    local bestLen, bestPos = 0, 0
    if i + 2 <= n then
      local key = data:sub(i, i + 2)
      local list = heads[key]
      if list then
        for li = #list, math.max(1, #list - 31), -1 do
          local cand = list[li]
          if i - cand > N - F then break end
          local l = 0
          while l < F and i + l <= n and byte(data, cand + l) == byte(data, i + l) do l = l + 1 end
          if l > bestLen then bestLen, bestPos = l, cand; if l == F then break end end
        end
      end
    end
    local take
    if bestLen > THRESHOLD then
      -- ring position of output index (bestPos-1): (START + bestPos - 1) % N
      local rp = (START + bestPos - 1) % N
      items[#items + 1] = char(rp % 256, math.floor(rp / 256) * 16 + (bestLen - THRESHOLD - 1))
      take = bestLen
    else
      flags = flags + 2 ^ nflags
      items[#items + 1] = data:sub(i, i)
      take = 1
    end
    nflags = nflags + 1
    if nflags == 8 then flush() end
    for k = i, i + take - 1 do
      if k + 2 <= n then
        local key = data:sub(k, k + 2)
        local l = heads[key]; if not l then l = {}; heads[key] = l end
        l[#l + 1] = k
      end
    end
    i = i + take
  end
  flush()
  local body = table.concat(out)
  local function be(x) return char(math.floor(x / 16777216) % 256, math.floor(x / 65536) % 256, math.floor(x / 256) % 256, x % 256) end
  return "LZSS" .. be(n) .. be(#body + 16) .. be(0) .. body
end

return Lzss
