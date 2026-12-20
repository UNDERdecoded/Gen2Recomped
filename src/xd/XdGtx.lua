-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MENUS' 2D TEXTURES (file type 0x12, round 4). No love.* here.
--
-- Colosseum's GS texture header (UiAssets.header: u16 w, u16 h, the format
-- byte at +0x0B, the data offset at +0x28) reads XD's direct-colour textures
-- unchanged. XD adds PALETTED ones (docs/xd/FORMATS.md "GTX"):
--   +0x00 u16 w, u16 h; +0x04 u8 bits per pixel (8 = C8, 4 = C4) when the
--   format byte +0x0B is not one of UiAssets' direct formats; +0x0F u8 the palette's format
--   (3 on every paletted file seen; its colours read as RGB5A3, GX TLUT 2);
--   +0x48 u32 the palette's offset (256 / 16 colours, u16 each); the pixels at
--   +0x80 in GX C8 (8 x 4) / C4 (8 x 8) tiles.
-- decode(s) -> rgba string, w, h  (or nil, why)

local G = {}

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return 0 end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return 0 end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

G.PALETTE_FORMAT = { [3] = 2, [2] = 2, [1] = 1, [0] = 0 } -- the file's byte -> GX TLUT format

function G.header(s)
  if type(s) ~= "string" or #s < 0x80 then return nil, "too short" end
  local w, h, bpp = u16(s, 0), u16(s, 2), byte(s, 5)
  if w == 0 or h == 0 or w > 2048 or h > 2048 then return nil, "bad size" end
  local direct = require("src.colosseum.UiAssets").FORMATS[byte(s, 0x0C)]
  if not direct and (bpp == 8 or bpp == 4) then
    local po = u32(s, 0x48)
    local n = bpp == 8 and 256 or 16
    local pf = G.PALETTE_FORMAT[byte(s, 0x10)] or 2
    if po < 0x80 or po + n * 2 > #s then return nil, "palette outside the file" end
    return { w = w, h = h, gx = bpp == 8 and 9 or 8, offset = 0x80, tlut = { data = s, offset = po, format = pf, count = n } }
  end
  local U = require("src.colosseum.UiAssets")
  local hd, why = U.header(s)
  if not hd then return nil, why end
  return { w = hd.w, h = hd.h, gx = hd.gx, offset = hd.offset }
end

function G.decode(s)
  local hd, why = G.header(s)
  if not hd then return nil, why end
  local Gx = require("src.colosseum.GxTexture")
  local rgba, err = Gx.decode(s, hd.offset, hd.w, hd.h, hd.gx, hd.tlut)
  if not rgba then return nil, err end
  return rgba, hd.w, hd.h
end

return G
