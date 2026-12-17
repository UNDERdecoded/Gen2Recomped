-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 5: CRISP UI ART AND FONTS FOR THE REMASTER (high resolution).
--
-- The game's menu / window atlases and bitmap fonts (UiAssets at import,
-- field/GameUi at run time) are flat-shaded, hard-edged art: exactly what the
-- texture-aware edge scaler suits (no network: a network invents strokes on
-- glyphs). Here the UI_UP shader (TexEdge5Shaders) runs the two-colour model
-- in PREMULTIPLIED RGBA (a white-on-clear glyph edge is one contour in colour
-- and alpha), the axis test keeps right angles and 1-texel strokes square,
-- staircases (diagonal / round strokes) come out straight / round; elsewhere
-- Catmull-Rom clamped to the inner 2x2. Every output colour is a mix of the 4x4
-- window's colours (nothing invented).
--
-- For the graphics agent's remaster UI (read it guarded):
--
--   local okT, TM = pcall(require, "src.colosseum.tex.TexMaterial")
--   local crisp = okT and TM.uiImage and TM.uiImage(img, 2)   -- or an ImageData; nil when it cannot
--   if crisp then img = crisp end
--
-- The returned Image has dpiscale = scale: getDimensions() reports the ORIGINAL
-- size, so existing Quads / SpriteBatches / nine-slices work unchanged while
-- the GPU samples scale x the texels (draw it with linear filtering at any
-- screen scale). Images are cached per source and scale (weak keys);
-- TexUi5.release(src) / releaseAll() free them. TexUi5.installGameUi(scale)
-- patches field/GameUi.image so every menu atlas and font loads crisp (not
-- called by the game; offered for the remaster switch).
--
-- Everything is made at run time from the player's own cache; nothing is written.
-- APPROXIMATE: one-pixel glyph strokes stay one source texel wide (scaled); the
-- two-colour gate (bimodality 0.5 - 0.8, contrast 0.03 - 0.08) is tuned on the
-- disc's fonts / window frames by eye.

local U = {}

U.VERSION = 1
U.SCALES = { [2] = true, [3] = true, [4] = true }
U.MAX_SIDE = 4096
local cache = setmetatable({}, { __mode = "k" }) -- source -> { [scale] = Image | false }
U.stats = { made = 0, failed = 0, ms = 0 }

local function E5() return require("src.colosseum.tex.TexEdge5") end

-- the scale to use for a screen: 2 up to 1440 px tall, 4 above (pure)
function U.scaleFor(screenH, baseH)
  local k = (screenH or 720) / (baseH or 480)
  if k <= 1.05 then return 1 end
  if k <= 3 then return 2 end
  return 4
end

-- ImageData (rgba8) -> ImageData (rgba8) at `scale` (nil, err when it cannot)
function U.upscaleData(id, scale)
  scale = math.floor(scale or 2)
  if not U.SCALES[scale] then return nil, "scale" end
  local w, h = id:getDimensions()
  if w * scale > U.MAX_SIDE or h * scale > U.MAX_SIDE then return nil, "too large" end
  local t0 = love.timer.getTime()
  local ok, res = pcall(function()
    local s5 = E5()
    local up, un = s5.shader("UI_UP"), s5.shader("UNPREMUL")
    if not up or not un then error("UI shaders: " .. tostring(s5.lastError)) end
    local src = love.graphics.newImage(id)
    src:setFilter("nearest", "nearest")
    src:setWrap("clamp", "clamp")
    local W, H = w * scale, h * scale
    local a = love.graphics.newCanvas(W, H, { format = "rgba16f", dpiscale = 1 })
    a:setFilter("nearest", "nearest")
    local b = love.graphics.newCanvas(W, H, { format = "rgba8", dpiscale = 1 })
    local E = require("src.colosseum.tex.TexEdge")
    local g = love.graphics
    local function draw(dst, sh, from, sends)
      g.push("all"); g.reset(); g.setCanvas(dst); g.clear(0, 0, 0, 0); g.setBlendMode("replace", "premultiplied")
      for k, v in pairs(sends) do if sh:hasUniform(k) then sh:send(k, v) end end
      g.setShader(sh)
      local sw, sh2 = from:getDimensions()
      g.draw(from, 0, 0, 0, W / sw, H / sh2)
      g.pop()
    end
    draw(a, up, src, { srcSize = { w, h }, scale = scale, smoothSigma = E.SMOOTH_SIGMA, smoothMix = E.SMOOTH_MIX, aa = 0.75 })
    draw(b, un, a, {})
    local out = b:newImageData()
    a:release(); b:release(); src:release()
    return out
  end)
  U.stats.ms = U.stats.ms + (love.timer.getTime() - t0) * 1000
  if not ok then U.stats.failed = U.stats.failed + 1; U.lastError = tostring(res); return nil, tostring(res) end
  U.stats.made = U.stats.made + 1
  return res
end

-- src: Image or ImageData; returns an Image (dpiscale = scale, linear filter) or nil, err
function U.image(src, scale, opts)
  scale = math.floor(scale or 2)
  if not src or scale < 2 then return nil, "no scale" end
  local per = cache[src]
  if per and per[scale] ~= nil then return per[scale] or nil end
  per = per or {}
  cache[src] = per
  local id, own = src, false
  if src.typeOf and src:typeOf("Image") then
    -- an Image's pixels: drawn into an rgba8 canvas and read back once (UI atlases are small)
    local ok, d = pcall(function()
      local w, h = src:getPixelDimensions()
      local c = love.graphics.newCanvas(w, h, { format = "rgba8", dpiscale = 1 })
      love.graphics.push("all"); love.graphics.reset(); love.graphics.setCanvas(c); love.graphics.clear(0, 0, 0, 0)
      love.graphics.setBlendMode("replace", "premultiplied"); love.graphics.draw(src, 0, 0, 0, w / src:getWidth(), h / src:getHeight())
      love.graphics.pop()
      local r = c:newImageData(); c:release(); return r
    end)
    if not ok then per[scale] = false; return nil, tostring(d) end
    id, own = d, true
  end
  local big, why = U.upscaleData(id, scale)
  if own then id:release() end
  if not big then per[scale] = false; return nil, why end
  local img = love.graphics.newImage(big, { dpiscale = scale })
  big:release()
  local f = (opts and opts.filter) or "linear"
  img:setFilter(f, f)
  per[scale] = img
  return img
end

function U.release(src)
  local per = src and cache[src]
  if per then for _, im in pairs(per) do if im then pcall(im.release, im) end end end
  if src then cache[src] = nil end
end
function U.releaseAll()
  local list = {}
  for k in pairs(cache) do list[#list + 1] = k end
  for _, k in ipairs(list) do U.release(k) end
end

-- patch field/GameUi so every menu atlas / font image loads crisp at `scale` (returns true when
-- patched; unpatch with U.uninstallGameUi()). Offered for the remaster switch; the game does not call it.
function U.installGameUi(scale)
  local okG, G = pcall(require, "src.colosseum.field.GameUi")
  if not okG or type(G) ~= "table" or type(G.image) ~= "function" then return false end
  if G._texUiOrig then U.gameUiScale = scale; return true end
  local orig = G.image
  G._texUiOrig = orig
  U.gameUiScale = scale or 2
  G.image = function(self, file)
    local img = orig(self, file)
    if not img or (U.gameUiScale or 1) < 2 then return img end
    self._texUi = self._texUi or {}
    local hit = self._texUi[file]
    if hit ~= nil then return hit or img end
    local crisp = U.image(img, U.gameUiScale)
    self._texUi[file] = crisp or false
    return crisp or img
  end
  return true
end
function U.uninstallGameUi()
  local okG, G = pcall(require, "src.colosseum.field.GameUi")
  if okG and G._texUiOrig then G.image = G._texUiOrig; G._texUiOrig = nil end
end

return U
