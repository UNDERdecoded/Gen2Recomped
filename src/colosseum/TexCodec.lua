-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE TRANSCODING FOR THE COLOSSEUM CACHE (import side + runtime helpers).
--
-- No love.graphics here: runs in the import worker and in plain-Lua tests.
--
--   * cmprToDxt1(src, off, w, h) -- GX CMPR is DXT1 in another order: 8x8
--     tiles of four 4x4 sub-blocks, big-endian colours, indices MSB-first.
--     DXT1 wants 4x4 blocks row-major, little-endian colours, indices
--     LSB-first. A lossless byte shuffle, no decode.
--   * encodeDxt1(rgba, w, h) -- a small bounding-box DXT1 encoder for the
--     mip levels below the disc's own level 0 (and nothing else).
--   * halve(rgba, w, h)      -- 2x2 box filter (premultiplied by nothing:
--     the game's alpha is cut-out alpha, an average keeps the edge).
--   * dds(levels, w, h)      -- a DDS file (DXT1, mip chain) LÖVE's
--     love.image.newCompressedData reads.
--   * packRgba / unpackRgba  -- the cache's raw RGBA8 container: "CRGB",
--     u16 LE w, u16 LE h, then the pixels (optionally lz4 via love.data).
--   * decodeDxt1(data, w, h) -- DXT1 -> RGBA8, for GPUs without S3TC
--     (most Android GPUs); FFI when available.

local T = {}

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end
T.hasFfi = hasFfi

local floor, char, byte = math.floor, string.char, string.byte

local function alloc(n)
  if hasFfi then return ffi.new("uint8_t[?]", math.max(1, n)) end
  local t = {}
  for i = 0, n - 1 do t[i] = 0 end
  return t
end
local function toString(buf, n)
  if hasFfi then return ffi.string(buf, n) end
  local parts = {}
  for i = 0, n - 1, 4096 do
    local row = {}
    for k = i, math.min(n, i + 4096) - 1 do row[#row + 1] = buf[k] end
    parts[#parts + 1] = char(unpack(row))
  end
  return table.concat(parts)
end
-- random access to a string's bytes (0-based)
local function reader(s)
  if hasFfi then return ffi.cast("const uint8_t*", s) end
  return setmetatable({}, { __index = function(_, i) return byte(s, i + 1) or 0 end })
end
T.alloc, T.toString, T.reader = alloc, toString, reader

local function u16le(v) return char(v % 256, floor(v / 256) % 256) end
local function u32le(v) return char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256) end
T.u16le, T.u32le = u16le, u32le

-- bytes a DXT1 image of w x h takes
function T.dxt1Size(w, h)
  return math.max(1, floor((w + 3) / 4)) * math.max(1, floor((h + 3) / 4)) * 8
end

-- reversed 2-bit groups of a byte: MSB-first <-> LSB-first
local REV = {}
for v = 0, 255 do
  local a, b, c, d = floor(v / 64) % 4, floor(v / 16) % 4, floor(v / 4) % 4, v % 4
  REV[v] = d * 64 + c * 16 + b * 4 + a
end

-- GX CMPR (at 0-based `off` in string src) -> DXT1 level 0 string.
function T.cmprToDxt1(src, off, w, h)
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local out = alloc(bw * bh * 8)
  local p = reader(src)
  local o = off
  local tw, th = floor((w + 7) / 8), floor((h + 7) / 8)
  for ty = 0, th - 1 do
    for tx = 0, tw - 1 do
      for sub = 0, 3 do
        local bx, by = tx * 2 + sub % 2, ty * 2 + floor(sub / 2)
        if bx < bw and by < bh then
          local d = (by * bw + bx) * 8
          out[d], out[d + 1] = p[o + 1], p[o]          -- c0 BE -> LE
          out[d + 2], out[d + 3] = p[o + 3], p[o + 2]  -- c1
          for r = 0, 3 do out[d + 4 + r] = REV[p[o + 4 + r]] end
        end
        o = o + 8
      end
    end
  end
  return toString(out, bw * bh * 8)
end

-- ---- DXT1 encode (bounding box) -------------------------------------------
local POW4 = { [0] = 1, 4, 16, 64 }
local function to565(r, g, b)
  return floor(r * 31 / 255 + 0.5) * 2048 + floor(g * 63 / 255 + 0.5) * 32 + floor(b * 31 / 255 + 0.5)
end
local function from565(v)
  local r, g, b = floor(v / 2048) % 32, floor(v / 32) % 64, v % 32
  return floor(r * 255 / 31 + 0.5), floor(g * 255 / 63 + 0.5), floor(b * 255 / 31 + 0.5)
end

-- rgba: string or byte buffer (0-based), w x h, rows top-down
function T.encodeDxt1(rgba, w, h)
  local px = type(rgba) == "string" and reader(rgba) or rgba
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local out = alloc(bw * bh * 8)
  local pr, pg, pb = {}, {}, {}
  local br, bg, bb, ba = {}, {}, {}, {}
  for by = 0, bh - 1 do
    for bx = 0, bw - 1 do
      local n = 0
      local minR, minG, minB, maxR, maxG, maxB = 255, 255, 255, 0, 0, 0
      local anyClear = false
      for y = 0, 3 do
        local sy = math.min(h - 1, by * 4 + y)
        for x = 0, 3 do
          local sx = math.min(w - 1, bx * 4 + x)
          local i = (sy * w + sx) * 4
          local r, g, b, a = px[i], px[i + 1], px[i + 2], px[i + 3]
          n = n + 1
          br[n], bg[n], bb[n], ba[n] = r, g, b, a
          if a < 128 then anyClear = true
          else
            if r < minR then minR = r end; if r > maxR then maxR = r end
            if g < minG then minG = g end; if g > maxG then maxG = g end
            if b < minB then minB = b end; if b > maxB then maxB = b end
          end
        end
      end
      local c0, c1 = to565(maxR, maxG, maxB), to565(minR, minG, minB)
      if maxR < minR then c0, c1 = 0, 0 end -- every pixel clear
      local np
      if anyClear then
        if c0 > c1 then c0, c1 = c1, c0 end -- 3-colour mode: c0 <= c1
        np = 3
      else
        if c0 < c1 then c0, c1 = c1, c0 end
        np = c0 == c1 and 1 or 4
      end
      local r0, g0, b0 = from565(c0)
      local r1, g1, b1 = from565(c1)
      pr[1], pg[1], pb[1] = r0, g0, b0
      pr[2], pg[2], pb[2] = r1, g1, b1
      if np == 4 then
        pr[3], pg[3], pb[3] = floor((2 * r0 + r1) / 3), floor((2 * g0 + g1) / 3), floor((2 * b0 + b1) / 3)
        pr[4], pg[4], pb[4] = floor((r0 + 2 * r1) / 3), floor((g0 + 2 * g1) / 3), floor((b0 + 2 * b1) / 3)
      else
        pr[3], pg[3], pb[3] = floor((r0 + r1) / 2), floor((g0 + g1) / 2), floor((b0 + b1) / 2)
      end
      local d = (by * bw + bx) * 8
      out[d], out[d + 1] = c0 % 256, floor(c0 / 256)
      out[d + 2], out[d + 3] = c1 % 256, floor(c1 / 256)
      for y = 0, 3 do
        local bits = 0
        for x = 0, 3 do
          local k = y * 4 + x + 1
          local idx
          if anyClear and ba[k] < 128 then idx = 3
          elseif np == 1 then idx = 0
          else
            local best, bd = 0, math.huge
            for q = 1, np do
              local dr, dg, db = br[k] - pr[q], bg[k] - pg[q], bb[k] - pb[q]
              local dd = dr * dr + dg * dg + db * db
              if dd < bd then bd, best = dd, q - 1 end
            end
            idx = best
          end
          bits = bits + idx * POW4[x]
        end
        out[d + 4 + y] = bits
      end
    end
  end
  return toString(out, bw * bh * 8)
end

-- ---- DXT1 decode -------------------------------------------------------------
-- data: string of DXT1 blocks (level 0). Returns an RGBA8 string.
function T.decodeDxt1(data, w, h, off)
  off = off or 0
  local p = reader(data)
  local out = alloc(w * h * 4)
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local pal = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
  for by = 0, bh - 1 do
    for bx = 0, bw - 1 do
      local s = off + (by * bw + bx) * 8
      local c0 = p[s] + p[s + 1] * 256
      local c1 = p[s + 2] + p[s + 3] * 256
      local r0, g0, b0 = from565(c0)
      local r1, g1, b1 = from565(c1)
      pal[1], pal[2], pal[3], pal[4] = r0, g0, b0, 255
      pal[5], pal[6], pal[7], pal[8] = r1, g1, b1, 255
      if c0 > c1 then
        pal[9], pal[10], pal[11], pal[12] = floor((2 * r0 + r1) / 3), floor((2 * g0 + g1) / 3), floor((2 * b0 + b1) / 3), 255
        pal[13], pal[14], pal[15], pal[16] = floor((r0 + 2 * r1) / 3), floor((g0 + 2 * g1) / 3), floor((b0 + 2 * b1) / 3), 255
      else
        pal[9], pal[10], pal[11], pal[12] = floor((r0 + r1) / 2), floor((g0 + g1) / 2), floor((b0 + b1) / 2), 255
        if T.CMPR_CLEAR_BLACK then pal[13], pal[14], pal[15] = 0, 0, 0 else pal[13], pal[14], pal[15] = pal[9], pal[10], pal[11] end; pal[16] = 0 -- models r14: GX CMPR's transparent texel keeps the two colours' average with alpha 0 (as Dolphin decodes it, unlike DXT1's transparent black): black gave dark fringes on cut-out edges (palm fronds). T.CMPR_CLEAR_BLACK = true: the old black
      end
      for y = 0, 3 do
        local py = by * 4 + y
        if py < h then
          local bits = p[s + 4 + y]
          for x = 0, 3 do
            local px = bx * 4 + x
            if px < w then
              local q = (floor(bits / POW4[x]) % 4) * 4
              local i = (py * w + px) * 4
              out[i], out[i + 1], out[i + 2], out[i + 3] = pal[q + 1], pal[q + 2], pal[q + 3], pal[q + 4]
            end
          end
        end
      end
    end
  end
  return toString(out, w * h * 4)
end

-- ---- resampling -----------------------------------------------------------------
-- 2x2 box filter; returns rgba string, w2, h2
function T.halve(rgba, w, h)
  local p = type(rgba) == "string" and reader(rgba) or rgba
  local w2, h2 = math.max(1, floor(w / 2)), math.max(1, floor(h / 2))
  local out = alloc(w2 * h2 * 4)
  for y = 0, h2 - 1 do
    local y0, y1 = math.min(h - 1, y * 2), math.min(h - 1, y * 2 + 1)
    for x = 0, w2 - 1 do
      local x0, x1 = math.min(w - 1, x * 2), math.min(w - 1, x * 2 + 1)
      local a, b, c, d = (y0 * w + x0) * 4, (y0 * w + x1) * 4, (y1 * w + x0) * 4, (y1 * w + x1) * 4
      local o = (y * w2 + x) * 4
      for k = 0, 3 do
        out[o + k] = floor((p[a + k] + p[b + k] + p[c + k] + p[d + k] + 2) / 4)
      end
    end
  end
  return toString(out, w2 * h2 * 4), w2, h2
end

-- ---- containers ------------------------------------------------------------------
-- levels: list of DXT1 strings, level 0 first. Returns the DDS file bytes.
function T.dds(levels, w, h)
  local DDSD = 0x1 + 0x2 + 0x4 + 0x1000 + 0x80000 + (#levels > 1 and 0x20000 or 0)
  local caps = 0x1000 + (#levels > 1 and (0x400000 + 0x8) or 0)
  local hdr = {
    "DDS ", u32le(124), u32le(DDSD), u32le(h), u32le(w), u32le(#levels[1]), u32le(0), u32le(#levels),
    string.rep("\0", 44),
    u32le(32), u32le(0x4), "DXT1", u32le(0), u32le(0), u32le(0), u32le(0), u32le(0),
    u32le(caps), u32le(0), u32le(0), u32le(0), u32le(0),
  }
  return table.concat(hdr) .. table.concat(levels)
end

-- Header fields of a DDS this module wrote (tests / sanity).
function T.ddsInfo(s)
  if type(s) ~= "string" or #s < 128 or s:sub(1, 4) ~= "DDS " then return nil end
  local function u32(o) local a, b, c, d = byte(s, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216 end
  return { h = u32(12), w = u32(16), linear = u32(20), mips = u32(28), fourcc = s:sub(85, 88) }
end

-- Full DXT1 mip chain from a level-0 DXT1 string and its RGBA decode.
-- Returns the list of levels.
function T.mipChain(level0, rgba, w, h, maxLevels)
  local levels = { level0 }
  local cur, cw, ch = rgba, w, h
  local guard = 0
  while (cw > 1 or ch > 1) and guard < (maxLevels or 16) do
    guard = guard + 1
    cur, cw, ch = T.halve(cur, cw, ch)
    levels[#levels + 1] = T.encodeDxt1(cur, cw, ch)
  end
  return levels
end

-- "CRGB" container: optional lz4 (love.data) after an 8-byte header with a
-- flags byte. Returns the bytes.
function T.packRgba(rgba, w, h, compress)
  local body, flag = rgba, 0
  if compress and love and love.data and love.data.compress then
    local ok, c = pcall(love.data.compress, "string", "lz4", rgba)
    if ok and type(c) == "string" and #c < #rgba then body, flag = c, 1 end
  end
  return "CRGB" .. u16le(w) .. u16le(h) .. body, flag
end
-- Returns rgba string (or Data when keepData), w, h
function T.unpackRgba(s, keepData)
  if type(s) ~= "string" or s:sub(1, 4) ~= "CRGB" then return nil, "not a CRGB texture" end
  local w = byte(s, 5) + byte(s, 6) * 256
  local h = byte(s, 7) + byte(s, 8) * 256
  local body = s:sub(9)
  if #body ~= w * h * 4 then
    if not (love and love.data and love.data.decompress) then return nil, "lz4 texture needs love.data" end
    local ok, d = pcall(love.data.decompress, keepData and "data" or "string", "lz4", body)
    if not ok then return nil, d end
    return d, w, h
  end
  return body, w, h
end

do local okF, F = pcall(require, "src.colosseum.import.TexFast"); if okF and type(F) == "table" then F.install(T) end end -- speed: plain-table mip chain when the JIT is off (import/TexFast), same bytes

return T
