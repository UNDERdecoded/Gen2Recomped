-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE MATERIAL-ID ACCESSOR (texture round 3): the one interface the graphics
-- code (src/colosseum/render/gfx) needs to read the per-texel material ids the
-- texture bake stores (TexMatId; enhanced/t/<hash>.k.png). Read it guarded:
--
--   local okM, TM = pcall(require, "src.colosseum.tex.TexMaterial")
--   local mat = okM and TM.forImage(img)          -- nil: no id map for this image
--   if mat then shader:send("matIdTex", mat.image) end  -- nearest filter, the albedo's wrap
--
-- In GLSL: float id = floor(Texel(matIdTex, uv).r * 255.0 + 0.5);
--          float conf = Texel(matIdTex, uv).g;   (TM.GLSL_DECODE has this as a function)
-- Ids: TM.IDS (none 0, brick 1, mortar 2, sand 3, stone 4, metal 5, paint 6,
-- wood 7, fabric 8, skin 9, water 10, glass 11). They are stable.
--
-- Everything here is read lazily from the player's own store; nothing is made
-- when there is no store. Images are kept per albedo image (weak) and freed
-- with TexCache.release (TexEnhance's wrapper) or TM.release(img).

local TM = {}

TM.VERSION = 2 -- texture round 5: TM.uiImage / TM.uiScaleFor (crisp UI art for the remaster)
local MatId = require("src.colosseum.tex.TexMatId")
TM.IDS = MatId.IDS
TM.NAMES = MatId.NAMES
TM.COLOURS = MatId.COLOURS

TM.GLSL_DECODE = [[
float texMatId(Image m, vec2 uv) { return floor(Texel(m, uv).r * 255.0 + 0.5); }
float texMatConf(Image m, vec2 uv) { return Texel(m, uv).g; }
]]

local loaded = setmetatable({}, { __mode = "k" }) -- albedo image -> { image, hash, entry } | false
TM.stats = { loaded = 0, missing = 0 }

local function TE() return package.loaded["src.colosseum.tex.TexEnhance"] end

-- is an id map available for this (enhanced) albedo image?
function TM.has(img)
  local te = TE()
  local m = te and img and te.maps and te.maps[img]
  return (m and m.entry and m.entry.mat) and true or false
end

-- the id map of an albedo image: { image = Image (rgba8, nearest), hash, w, h, class } or nil
function TM.forImage(img)
  if not img then return nil end
  local hit = loaded[img]
  if hit ~= nil then return hit or nil end
  local te = TE()
  local m = te and te.maps and te.maps[img]
  if not (m and m.entry and m.entry.mat and m.backend) then return nil end
  local Store = require("src.colosseum.tex.TexEnhanceStore")
  local s = m.backend:read(Store.files(m.hash).k)
  local rec = false
  if s then
    local ok, im = pcall(function()
      return love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(s, "k.png")), { linear = true })
    end)
    if ok and im then
      im:setFilter("nearest", "nearest")
      local okW, ws, wt = pcall(img.getWrap, img)
      if okW and ws then pcall(im.setWrap, im, ws, wt) end
      local iw, ih = im:getDimensions()
      rec = { image = im, hash = m.hash, w = iw, h = ih, class = m.entry.class, mix = m.entry.mix }
      TM.stats.loaded = TM.stats.loaded + 1
    end
  end
  if not rec then TM.stats.missing = TM.stats.missing + 1 end
  loaded[img] = rec
  return rec or nil
end

-- the stored per-texture share of each id (from the index; no file read): { [name] = fraction } or nil
function TM.mixOf(img)
  local te = TE()
  local m = te and img and te.maps and te.maps[img]
  return m and m.entry and m.entry.mix or nil
end

function TM.release(img)
  local rec = img and loaded[img]
  if rec then pcall(rec.image.release, rec.image) end
  if img then loaded[img] = nil end
end

-- texture round 5 (remaster): a CRISP copy of a UI / window / font image (Image or ImageData) at
-- `scale` (2 / 3 / 4) by the texture-aware edge scaler (TexUi5; no network). The copy has
-- dpiscale = scale (same getDimensions as the source: quads and nine-slices keep working).
-- nil when it cannot (no GPU support, too large). Cached per source and scale.
function TM.uiImage(src, scale, opts)
  local okU, U = pcall(require, "src.colosseum.tex.TexUi5")
  if not okU then return nil end
  local ok, img = pcall(U.image, src, scale, opts)
  return ok and img or nil
end
-- the remaster's suggested UI scale for a screen height (640 x 480 game space): 1 / 2 / 4
function TM.uiScaleFor(screenH)
  local okU, U = pcall(require, "src.colosseum.tex.TexUi5")
  return okU and U.scaleFor(screenH, 480) or 1
end

function TM.releaseAll()
  local imgs = {}
  for img in pairs(loaded) do imgs[#imgs + 1] = img end
  for _, img in ipairs(imgs) do TM.release(img) end
end

return TM
