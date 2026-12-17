-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DXT1 BLOCKS WITH SEE-THROUGH TEXELS (round 18), for render/TexCache.
--
-- The disc's CMPR textures are kept as DXT1 (TexCodec.cmprToDxt1: the same
-- blocks). A block whose first colour is not above its second is in the
-- three-colour mode, and its index 3 is a TRANSPARENT texel (GX CMPR, like
-- DXT1 with 1-bit alpha). LÖVE uploads "DXT1" as the RGB format, where that
-- texel is opaque BLACK: the PC model's body (pcbox_menu's savor) showed its
-- see-through cut-outs as black vertical streaks (round 17's
-- shots_app/r17_31_pc_main.png). A texture with any such texel is decoded to
-- RGBA on the CPU instead (TexCodec.decodeDxt1 gives those texels alpha 0;
-- the materials' alpha test then cuts them like the GameCube's).

local A = {}
A.stats = { scanned = 0, withAlpha = 0 }

local byte = string.byte

-- dds: the .dds string (128-byte header, then level 0); w, h: level 0's size
function A.punchThrough(dds, w, h, off)
  off = off or 128
  local bw, bh = math.max(1, math.floor((w + 3) / 4)), math.max(1, math.floor((h + 3) / 4))
  A.stats.scanned = A.stats.scanned + 1
  for k = 0, bw * bh - 1 do
    local s = off + k * 8
    local a, b, c, d = byte(dds, s + 1, s + 4)
    if not d then break end
    local c0, c1 = a + b * 256, c + d * 256
    if c0 <= c1 then
      -- any index 3 in the block's 16 two-bit indices
      for y = 5, 8 do
        local bits = byte(dds, s + y) or 0
        for _ = 0, 3 do
          if bits % 4 == 3 then A.stats.withAlpha = A.stats.withAlpha + 1; return true end
          bits = math.floor(bits / 4)
        end
      end
    end
  end
  return false
end

return A
