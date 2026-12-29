-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM TEXTURES FROM THE CACHE, loaded lazily (runtime, love.graphics).
--
-- The importer wrote (ColosseumImport):
--   t/<hash>.dds   CMPR textures as DXT1 with a full mip chain
--   t/<hash>.rgba  everything else as RGBA8 (CRGB, lz4)
--   t/<hash>.lo    a half-size RGBA8 variant of an .rgba (>= 64 px)
--
-- quality "full": the DDS straight to the GPU where it takes DXT1 (desktop;
--   no decode, mips included); where it does not (most Android GPUs) the
--   DXT1 level 0 is decoded to RGBA8 here and the GPU builds mips.
-- quality "half": the DDS without its level 0 (a new header over mip 1..n;
--   no decode on DXT GPUs) / mip 1 decoded elsewhere; .lo for RGBA ones.
--   A quarter of the texture memory -- the Android default.

local Tex = require("src.colosseum.TexCodec")

local TC = {}
TC.__index = TC

TC.DIR = "assets/generated/t/"

function TC.dxtSupported()
  local ok, f = pcall(love.graphics.getImageFormats)
  return ok and type(f) == "table" and f.DXT1 == true
end

-- cache: ColosseumCache; index: the import index; opts.quality "full"|"half"
function TC.new(cache, index, opts)
  opts = opts or {}
  return setmetatable({
    cache = cache, index = index, images = {}, quality = opts.quality or "full",
    dxt = opts.dxt == nil and TC.dxtSupported() or opts.dxt,
    bytes = 0, loads = 0, loadSeconds = 0, failures = 0,
  }, TC)
end

-- DDS this module's TexCodec wrote: the level list (strings) and size.
local function ddsLevels(s)
  local info = Tex.ddsInfo(s)
  if not info then return nil end
  local levels, o, w, h = {}, 128, info.w, info.h
  for _ = 1, math.max(1, info.mips) do
    local n = Tex.dxt1Size(w, h)
    if o + n > #s then break end
    levels[#levels + 1] = { s:sub(o + 1, o + n), w, h }
    o = o + n
    w, h = math.max(1, math.floor(w / 2)), math.max(1, math.floor(h / 2))
  end
  return levels, info
end

local function imageFromRgba(rgbaData, w, h)
  local id = love.image.newImageData(w, h, "rgba8", rgbaData)
  return love.graphics.newImage(id, { mipmaps = true }), w * h * 4 * 4 / 3
end

function TC:_load(hash)
  local rec = self.index.textures[hash]
  if not rec then return nil end
  local c = self.cache
  if rec.k == "dxt" then
    if not self.dxt then local img, bytes = require("src.colosseum.tex.TexAhead63").take(self, hash, "a"); if img then return img, bytes end end -- droid603: decoded ahead by a thread
    local s = c:read(TC.DIR .. hash .. ".dds")
    if not s then return nil end
    local skip = (self.quality == "half" and (rec.mips or 1) > 1) and 1 or 0
    -- round 18: see-through texels (three-colour blocks' index 3) would be opaque black in
    -- LÖVE's RGB DXT1: such textures go through the CPU decode below (render/TexAlpha18)
    local info = self.dxt and Tex.ddsInfo(s)
    local punch = info and require("src.colosseum.render.TexAlpha18").punchThrough(s, info.w, info.h)
    if self.dxt and not punch then
      local file = s
      if skip > 0 then
        local levels = ddsLevels(s)
        local rest = {}
        for i = 2, #levels do rest[#rest + 1] = levels[i][1] end
        file = Tex.dds(rest, levels[2][2], levels[2][3])
      end
      local cd = love.image.newCompressedData(love.filesystem.newFileData(file, "t.dds"))
      local img = love.graphics.newImage(cd)
      require("src.colosseum.render.gfx.GfxDroid60").solid[img] = true -- droid602: no see-through texel (the shadow pass needs no texture for it)
      return img, #file - 128
    end
    local levels = ddsLevels(s)
    local lv = levels[1 + skip] or levels[1]
    local rgba = Tex.decodeDxt1(lv[1], lv[2], lv[3])
    local w, h = lv[2], lv[3]
    -- half quality from a DDS without mips (a phone import): halve here
    if self.quality == "half" and skip == 0 and math.max(w, h) >= 64 then rgba, w, h = Tex.halve(rgba, w, h) end
    return imageFromRgba(rgba, w, h)
  end
  local file = TC.DIR .. hash .. ((self.quality == "half" and rec.lo) and ".lo" or ".rgba")
  local s = c:read(file)
  if not s then return nil end
  local data, w, h = Tex.unpackRgba(s, true)
  if not data then return nil end
  if type(data) == "string" then data = love.data.newByteData(data) end
  return imageFromRgba(data, w, h)
end

-- The love Image for a texture hash (nil when it cannot be loaded).
function TC:get(hash)
  local hit = self.images[hash]
  if hit ~= nil then return hit or nil end
  local t0 = love.timer.getTime()
  local ok, img, bytes = pcall(self._load, self, hash)
  if ok and img then
    img:setFilter("linear", "linear")
    pcall(img.setMipmapFilter, img, "linear")
    self.images[hash] = img
    self.bytes = self.bytes + (bytes or 0)
    self.loads = self.loads + 1
  else
    self.images[hash] = false
    self.failures = self.failures + 1
    if not ok then self.lastError = tostring(img) end
  end
  self.loadSeconds = self.loadSeconds + love.timer.getTime() - t0
  return self.images[hash] or nil
end

function TC:release()
  for _, img in pairs(self.images) do if img then pcall(img.release, img) end end
  self.images, self.bytes = {}, 0
end

return TC
