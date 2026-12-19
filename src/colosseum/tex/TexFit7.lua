-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 7: ENHANCED TEXTURES ON PHONES ("it builds, but the game looks
-- like nothing changed").
--
-- The cause: TexEnhance.wanted() refused every texture cache on TEXTURE SIZE
-- HALF and every frame on the LOW preset ("LOW keeps the originals"). A phone
-- starts on LOW (GfxSettings.defaultPreset), and LOW is TEXTURE SIZE HALF
-- (Gfx's TexCache.new wrapper; Field / Viewer also pick "half" on a phone), so
-- on Android and iOS the store was built, the screen counted it, and no room,
-- battle or summary ever loaded an enhanced texture -- the in-game PREVIEW's
-- swaps were refused by the same check. Round 6's proof ran the phone emulation
-- on the MEDIUM preset and so never met it.
--
-- Now ENHANCED TEXTURES ON means the enhanced textures show on every preset.
-- TEXTURE SIZE HALF still means a quarter of the memory of the store: the
-- enhanced albedo is drawn once into a canvas of half its size (GPU, 2x2 box,
-- the mip chain made by the GPU) and that canvas is the texture - a 2x store
-- shows at the original's full size (MEDIUM's texture memory, sharper and
-- cleaner than the original), a 4x store at 2x. Where the canvas cannot be
-- made, the full-size image is used.

local F = {}

F.MIN_SIDE = 16 -- smaller enhanced albedos are used as they are

-- the size a store albedo of w x h shows at on a cache of `quality` (pure)
function F.fitSize(w, h, quality)
  if quality ~= "half" or w < F.MIN_SIDE * 2 or h < F.MIN_SIDE * 2 then return w, h, false end
  return math.max(1, math.floor(w / 2)), math.max(1, math.floor(h / 2)), true
end

-- bytes of GPU memory of a w x h RGBA8 texture with mips (pure)
function F.bytes(w, h) return w * h * 4 * 4 / 3 end

F.stats = { full = 0, halved = 0, fallback = 0 }

-- ImageData (the decoded store albedo) -> the texture for a cache of `quality`, its bytes.
-- The ImageData is not released here.
function F.texture(id, quality)
  local g = love.graphics
  local w, h = id:getDimensions()
  local tw, th, halve = F.fitSize(w, h, quality)
  local img = g.newImage(id, { mipmaps = true })
  if not halve then
    F.stats.full = F.stats.full + 1
    return img, F.bytes(w, h)
  end
  local ok, cv = pcall(g.newCanvas, tw, th, { dpiscale = 1, mipmaps = "auto" })
  if not ok or not cv then ok, cv = pcall(g.newCanvas, tw, th, { dpiscale = 1 }) end
  if not ok or not cv then
    F.stats.fallback = F.stats.fallback + 1
    return img, F.bytes(w, h)
  end
  img:setFilter("linear", "linear")
  pcall(img.setMipmapFilter, img, nil) -- level 0 only: exactly the 2x2 box
  local okD = pcall(function()
    g.push("all")
    g.setCanvas(cv)
    g.origin()
    g.setShader()
    pcall(g.setDepthMode)
    pcall(g.setStencilTest)
    g.setScissor()
    pcall(g.setColorMask, true, true, true, true)
    g.setBlendMode("replace", "premultiplied") -- the albedo's own alpha, unblended
    g.setColor(1, 1, 1, 1)
    g.clear(0, 0, 0, 0)
    g.draw(img, 0, 0, 0, tw / w, th / h)
    g.pop()
  end)
  if not okD then
    pcall(g.pop)
    cv:release()
    F.stats.fallback = F.stats.fallback + 1
    return img, F.bytes(w, h)
  end
  img:release()
  F.stats.halved = F.stats.halved + 1
  return cv, F.bytes(tw, th)
end

return F
