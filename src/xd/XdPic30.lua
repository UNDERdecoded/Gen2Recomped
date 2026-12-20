-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE 0x30 PICTURE SETS (round 3; title_start_00 = the title logo). No love.* here.
--
-- File type 0x30 (docs/xd/FORMATS.md "0x30 picture sets"): a 2D animated
-- scene, read from the disc's own files:
--   header  +0x00 u32 7, +0x04 u16 frame rate (60), +0x06 u16 frames,
--           +0x0C / +0x10 u32 the screen's width / height x 20 (640 x 480),
--           +0x18 u16 node count, +0x1A u16 a second count
--   then node / key blocks and the pictures. A picture is a record on a
--   0x20 boundary:
--     +0x00 u8 3, u8 0, u16 its index in the set
--     +0x04 u16 width, +0x06 u16 height
--     +0x08 u32 palette colours (256 or 16)
--     +0x0C u32 width (rounded up to 4) x height
--     +0x10 u32 0x20 (the image header's offset)
--     +0x20 u16 width, u16 height (the image header)
--     +0x68 u32 the palette's offset from +0x20 (= 0x80 + the tiled pixels)
--     +0xA0 the pixels: one byte per pixel (a palette index, 16-colour
--           sets too) in 8 x 4 tiles (GX C8 tiling, padded to whole tiles)
--     then the palette: RGB5A3 colours (GX).
-- The node blocks (keyframed positions / scales / alpha per picture: values
-- in 1/20 pixel, key kinds 2 / 4) are NOT read yet: the title lays the
-- pictures out by a RECONSTRUCTED arrangement (XdTitle.LAYOUT).

local P = {}

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
P.u16, P.u32 = u16, u32

function P.header(s)
  if type(s) ~= "string" or #s < 0x40 or u32(s, 0) ~= 7 then return nil, "not a 0x30 picture set" end
  return { fps = u16(s, 4), frames = u16(s, 6), screenW = u32(s, 0x0C) / 20, screenH = u32(s, 0x10) / 20,
    nodes = u16(s, 0x18), count2 = u16(s, 0x1A) }
end

-- the picture record at o, or nil
local function record(s, o)
  if s:byte(o + 1) ~= 3 or s:byte(o + 2) ~= 0 then return nil end
  local w, h, pc, px, hdr = u16(s, o + 4), u16(s, o + 6), u32(s, o + 8), u32(s, o + 12), u32(s, o + 16)
  if not (w and h and pc and px and hdr) or hdr ~= 0x20 or w == 0 or h == 0 or w > 1024 or h > 1024 then return nil end
  if pc ~= 256 and pc ~= 16 then return nil end
  if px ~= math.ceil(w / 4) * 4 * h or u16(s, o + 0x20) ~= w or u16(s, o + 0x22) ~= h then return nil end
  local po = u32(s, o + 0x68)
  local tw, th = math.ceil(w / 8) * 8, math.ceil(h / 4) * 4
  if not po or po ~= 0x80 + tw * th or o + 0x20 + po + pc * 2 > #s then return nil end
  return { at = o, index = u16(s, o + 2), w = w, h = h, colours = pc, pixels = o + 0xA0, palette = o + 0x20 + po, tw = tw, th = th }
end
P.record = record

-- every picture of a set: { {at, index, w, h, ...} } in file order
function P.pictures(s)
  local out = {}
  local o = 0x40
  while o + 0xA0 <= #s do
    local r = record(s, o)
    if r then
      out[#out + 1] = r
      o = r.palette + r.colours * 2
      o = math.ceil(o / 0x20) * 0x20
    else
      o = o + 0x20
    end
  end
  return out
end

-- RGB5A3 -> r, g, b, a (0..255)
function P.rgb5a3(v)
  if v >= 0x8000 then
    local r, g, b = math.floor(v / 1024) % 32, math.floor(v / 32) % 32, v % 32
    return math.floor(r * 255 / 31), math.floor(g * 255 / 31), math.floor(b * 255 / 31), 255
  end
  local a, r, g, b = math.floor(v / 4096) % 8, math.floor(v / 256) % 16, math.floor(v / 16) % 16, v % 16
  return r * 17, g * 17, b * 17, math.floor(a * 255 / 7)
end

-- a picture -> w, h, RGBA bytes (string, rows top to bottom)
function P.decode(s, r)
  local pal = {}
  for i = 0, r.colours - 1 do
    local cr, cg, cb, ca = P.rgb5a3(u16(s, r.palette + i * 2) or 0)
    pal[i] = string.char(cr, cg, cb, ca)
  end
  local bad = string.char(0, 0, 0, 0)
  local rows = {}
  for y = 0, r.h - 1 do rows[y] = {} end
  local i = r.pixels
  for ty = 0, r.th - 1, 4 do
    for tx = 0, r.tw - 1, 8 do
      local block = { s:byte(i + 1, i + 32) }
      i = i + 32
      for y = 0, 3 do
        local row = rows[ty + y]
        if row then
          for x = 0, 7 do
            local X = tx + x
            if X < r.w then row[X + 1] = pal[block[y * 8 + x + 1] or 0] or bad end
          end
        end
      end
    end
  end
  local out = {}
  for y = 0, r.h - 1 do out[#out + 1] = table.concat(rows[y]) end
  return r.w, r.h, table.concat(out)
end

return P
