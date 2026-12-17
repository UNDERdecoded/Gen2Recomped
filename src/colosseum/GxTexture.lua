-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GAMECUBE GX TEXTURE DECODING -> RGBA8.
--
-- Formats (GXTexFmt): 0 I4, 1 I8, 2 IA4, 3 IA8, 4 RGB565, 5 RGB5A3, 6 RGBA8,
-- 8 C4, 9 C8, 10 C14X2, 14 CMPR. Palette (GXTlutFmt): 0 IA8, 1 RGB565,
-- 2 RGB5A3. Every format is stored in tiles (blocks) row-major, each block
-- row-major inside; RGBA8 blocks are two 32-byte halves (AR then GB); CMPR is
-- 8x8 tiles of four 4x4 DXT1-style sub-blocks with big-endian colours and
-- MSB-first 2-bit indices.
--
-- decode(src, offset, w, h, fmt, tlut) -> RGBA string (w*h*4, rows top-down)
-- tlut = { data = string, offset = n, format = 0|1|2, count = n } for C4/C8/C14X2.

local Gx = {}

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

Gx.FORMAT_NAMES = { [0] = "I4", "I8", "IA4", "IA8", "RGB565", "RGB5A3", "RGBA8",
  [8] = "C4", [9] = "C8", [10] = "C14X2", [14] = "CMPR" }

-- block width, height, bits per pixel
local BLOCK = {
  [0] = { 8, 8, 4 }, [1] = { 8, 4, 8 }, [2] = { 8, 4, 8 }, [3] = { 4, 4, 16 },
  [4] = { 4, 4, 16 }, [5] = { 4, 4, 16 }, [6] = { 4, 4, 32 },
  [8] = { 8, 8, 4 }, [9] = { 8, 4, 8 }, [10] = { 4, 4, 16 }, [14] = { 8, 8, 4 },
}

-- Bytes a w x h image of fmt occupies (padded to whole blocks).
function Gx.size(w, h, fmt)
  local b = BLOCK[fmt]; if not b then return nil end
  local bw, bh = math.ceil(w / b[1]) * b[1], math.ceil(h / b[2]) * b[2]
  return bw * bh * b[3] / 8
end

local floor = math.floor

local function rgb565(v)
  local r, g, b = floor(v / 2048) % 32, floor(v / 32) % 64, v % 32
  return floor(r * 255 / 31 + 0.5), floor(g * 255 / 63 + 0.5), floor(b * 255 / 31 + 0.5), 255
end

local function rgb5a3(v)
  if v >= 32768 then
    local r, g, b = floor(v / 1024) % 32, floor(v / 32) % 32, v % 32
    return floor(r * 255 / 31 + 0.5), floor(g * 255 / 31 + 0.5), floor(b * 255 / 31 + 0.5), 255
  end
  local a, r, g, b = floor(v / 4096) % 8, floor(v / 256) % 16, floor(v / 16) % 16, v % 16
  return r * 17, g * 17, b * 17, floor(a * 255 / 7 + 0.5)
end

local function ia8(v)
  local a, i = floor(v / 256), v % 256
  return i, i, i, a
end

local function paletteColour(tlut, idx)
  if not tlut then return idx, idx, idx, 255 end
  local o = (tlut.offset or 0) + idx * 2
  local a, b = tlut.data:byte(o + 1, o + 2)
  if not b then return 0, 0, 0, 0 end
  local v = a * 256 + b
  local f = tlut.format or 2
  if f == 0 then return ia8(v) elseif f == 1 then return rgb565(v) end
  return rgb5a3(v)
end

function Gx.decode(src, off, w, h, fmt, tlut)
  local blk = BLOCK[fmt]
  if not blk then return nil, "unsupported GX format " .. tostring(fmt) end
  local n = w * h * 4
  local px
  if hasFfi then px = ffi.new("uint8_t[?]", n) else px = {} end
  local function put(x, y, r, g, b, a)
    if x < w and y < h then
      local i = (y * w + x) * 4
      px[i], px[i + 1], px[i + 2], px[i + 3] = r, g, b, a
    end
  end
  local byte = string.byte
  local p = off + 1 -- 1-based cursor into src
  local bw, bh = blk[1], blk[2]
  for by = 0, h - 1, bh do
    for bx = 0, w - 1, bw do
      if fmt == 0 or fmt == 8 then -- I4 / C4
        for y = 0, 7 do for x = 0, 7, 2 do
          local v = byte(src, p) or 0; p = p + 1
          local hi, lo = floor(v / 16), v % 16
          if fmt == 0 then
            put(bx + x, by + y, hi * 17, hi * 17, hi * 17, hi * 17)
            put(bx + x + 1, by + y, lo * 17, lo * 17, lo * 17, lo * 17)
          else
            put(bx + x, by + y, paletteColour(tlut, hi))
            put(bx + x + 1, by + y, paletteColour(tlut, lo))
          end
        end end
      elseif fmt == 1 or fmt == 9 or fmt == 2 then -- I8 / C8 / IA4
        for y = 0, 3 do for x = 0, 7 do
          local v = byte(src, p) or 0; p = p + 1
          if fmt == 1 then put(bx + x, by + y, v, v, v, v)
          elseif fmt == 9 then put(bx + x, by + y, paletteColour(tlut, v))
          else local a, i = floor(v / 16) * 17, (v % 16) * 17; put(bx + x, by + y, i, i, i, a) end
        end end
      elseif fmt == 3 or fmt == 4 or fmt == 5 or fmt == 10 then -- 16-bit
        for y = 0, 3 do for x = 0, 3 do
          local a, b = byte(src, p, p + 1); p = p + 2
          local v = (a or 0) * 256 + (b or 0)
          if fmt == 3 then local al, i = floor(v / 256), v % 256; put(bx + x, by + y, i, i, i, al)
          elseif fmt == 4 then put(bx + x, by + y, rgb565(v))
          elseif fmt == 5 then put(bx + x, by + y, rgb5a3(v))
          else put(bx + x, by + y, paletteColour(tlut, v % 16384)) end
        end end
      elseif fmt == 6 then -- RGBA8: 32 bytes AR, then 32 bytes GB
        for i = 0, 15 do
          local a, r = byte(src, p + i * 2, p + i * 2 + 1)
          local g, b = byte(src, p + 32 + i * 2, p + 32 + i * 2 + 1)
          put(bx + i % 4, by + floor(i / 4), r or 0, g or 0, b or 0, a or 0)
        end
        p = p + 64
      elseif fmt == 14 then -- CMPR
        for sub = 0, 3 do
          local sx, sy = bx + (sub % 2) * 4, by + floor(sub / 2) * 4
          local c0a, c0b, c1a, c1b = byte(src, p, p + 3)
          local c0, c1 = (c0a or 0) * 256 + (c0b or 0), (c1a or 0) * 256 + (c1b or 0)
          local r0, g0, b0 = rgb565(c0)
          local r1, g1, b1 = rgb565(c1)
          local pal
          if c0 > c1 then
            pal = { { r0, g0, b0, 255 }, { r1, g1, b1, 255 },
              { floor((2 * r0 + r1) / 3), floor((2 * g0 + g1) / 3), floor((2 * b0 + b1) / 3), 255 },
              { floor((r0 + 2 * r1) / 3), floor((g0 + 2 * g1) / 3), floor((b0 + 2 * b1) / 3), 255 } }
          else
            pal = { { r0, g0, b0, 255 }, { r1, g1, b1, 255 },
              { floor((r0 + r1) / 2), floor((g0 + g1) / 2), floor((b0 + b1) / 2), 255 }, { 0, 0, 0, 0 } }
          end
          for y = 0, 3 do
            local bits = byte(src, p + 4 + y) or 0
            for x = 0, 3 do
              local c = pal[floor(bits / 2 ^ (6 - x * 2)) % 4 + 1]
              put(sx + x, sy + y, c[1], c[2], c[3], c[4])
            end
          end
          p = p + 8
        end
      end
    end
  end
  if hasFfi then return ffi.string(px, n) end
  local parts, char = {}, string.char
  local row = {}
  for i = 0, n - 1, 4096 do
    local m = math.min(4096, n - i)
    for k = 1, m do row[k] = px[i + k - 1] or 0 end
    for k = m + 1, #row do row[k] = nil end
    parts[#parts + 1] = char(unpack(row, 1, m))
  end
  return table.concat(parts)
end

return Gx
