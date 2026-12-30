-- e3ds19: the look under the ground (Emerald 3DS 3410f93 ctr_voxel.c        -- e3ds19
-- CaveLight / CaveVeil / MakeCaveVeil / PlaceCaveVeil, CtrVoxel_Draw's veil
-- amount and warm light's breathing, video/voxel.inc VoxelCaveVeil;
-- voxel_world.c VoxelWorld_Underground / VoxelWorld_FlashDark).
--
--  * a map the game types as a cave (MAP_TYPE_UNDERGROUND) is lit by the
--    cave's own light - a cool, nearly unsplit light and a short slate haze -
--    instead of the sun's, and the hour is nothing to it (no DAY/NIGHT tint);
--    but a cave under the open sky (relief_fixes.json "open_air": Navel
--    Rock's top) is lit as any map outdoors.
--  * round the player a veil dims the picture gently to slate towards the
--    edges and adds a faint warm light that breathes like a flame.
--  * a dark cave that needs Flash (flashLevel > 0) has the game's circle and
--    its own warm pool (lib/FlashLight.lua): there only 0.35 of the cave's
--    dimming and haze is kept (VOXEL_CAVE_FLASH_SHARE) and no veil is laid.
--
-- Option CAVE VEIL (settings.txt voxel_cave_veil, on by default): OFF leaves
-- the veil out (the cave light stays).

local V = ...

local Data = V.require("Data")

local Cave = {}
local floor, sqrt, sin = math.floor, math.sqrt, math.sin

Cave.KEY = "caveveil"                 -- the mod option: "on" | "off"

function Cave.veilOn()
  local env = os.getenv("E3DS_CAVEVEIL19")
  if env == "0" then return false elseif env == "1" then return true end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(Cave.KEY)
  return value ~= "off"
end

-- E3DS_CAVE19=0: the cave look off entirely (A/B)
function Cave.enabled() return os.getenv("E3DS_CAVE19") ~= "0" end

local function isCaveType(def)
  local t = def and def.mapType
  return t == "UNDERGROUND" or t == "MAP_TYPE_UNDERGROUND"
end
Cave.isCaveType = isCaveType

-- VoxelWorld_Underground for an instance (def + layout)
function Cave.underground(def, layout)
  return isCaveType(def) and not (layout ~= nil and Data.openAir(layout))
end

-- VoxelWorld_FlashDark: the map is one of the game's dark caves
function Cave.flashDark()
  local okG, Game = pcall(require, "src.core.Game")
  local okF, Gen3Flash = pcall(require, "src.world.Gen3Flash")
  if not (okG and okF and Game and Game.save and Gen3Flash.level) then return false end
  local ok, level = pcall(Gen3Flash.level, Game)
  return ok and (tonumber(level) or 0) > 0
end

Cave.SUN = { 0.78, 0.80, 0.86 }       -- VOXEL_CAVE_SUN
Cave.SHADE = { 0.69, 0.73, 0.83 }     -- VOXEL_CAVE_SHADE
Cave.HAZE = 0.42                      -- VOXEL_CAVE_HAZE
Cave.HAZE_RGB = { 0.11, 0.12, 0.16 }  -- VOXEL_CAVE_HAZE_RGB
Cave.HAZE_START, Cave.HAZE_RAMP = 0.95, 0.80
Cave.FLASH_SHARE = 0.35               -- VOXEL_CAVE_FLASH_SHARE

-- the clear day's light (BaseLightFor's start)
local function clear()
  return { sun = { 1.00, 0.99, 0.95 }, shade = { 0.93, 0.97, 1.05 }, haze = 0.14,
           hazeRgb = { 210 / 255, 230 / 255, 250 / 255 }, start = 1.05, ramp = 0.60 }
end

-- CaveLight (then FogLight's cave light by the fog's density, as upstream
-- mixes a fog cave): the light in Weather3D.light's shape
function Cave.light(flashDark, fog)
  local c = clear()
  local share = flashDark and Cave.FLASH_SHARE or 1
  local o = { sun = {}, shade = {}, hazeRgb = {} }
  for i = 1, 3 do
    o.sun[i] = c.sun[i] + (Cave.SUN[i] - c.sun[i]) * share
    o.shade[i] = c.shade[i] + (Cave.SHADE[i] - c.shade[i]) * share
    o.hazeRgb[i] = c.hazeRgb[i] + (Cave.HAZE_RGB[i] - c.hazeRgb[i]) * share
  end
  o.haze = c.haze + (Cave.HAZE - c.haze) * share
  o.start, o.ramp = Cave.HAZE_START, Cave.HAZE_RAMP
  fog = fog or 0
  if fog > 0 then
    local f = { sun = { 0.76, 0.80, 0.88 }, shade = { 0.58, 0.64, 0.78 }, haze = 0.86,
                hazeRgb = { 0.10, 0.12, 0.17 }, start = 0.86, ramp = 0.55 }
    for i = 1, 3 do
      o.sun[i] = o.sun[i] + (f.sun[i] - o.sun[i]) * fog
      o.shade[i] = o.shade[i] + (f.shade[i] - o.shade[i]) * fog
      o.hazeRgb[i] = o.hazeRgb[i] + (f.hazeRgb[i] - o.hazeRgb[i]) * fog
    end
    o.haze = o.haze + (f.haze - o.haze) * fog
    o.start = o.start + (f.start - o.start) * fog
    o.ramp = o.ramp + (f.ramp - o.ramp) * fog
  end
  return o
end

-- ── the veil (MakeCaveVeil) ───────────────────────────────────────────────
local DIM = 64
Cave.RX, Cave.RY = 215.0, 140.0       -- pixels of the 400x240 picture (16 a tile) to d = 1
local OUTER, CURVE, MOST = 1.15, 1.6, 0.78
local SLATE = { 14, 16, 26 }
local WARM = { 0.120, 0.080, 0.030 }
local WARM_REACH, FLICKER = 0.55, 0.07
Cave.MOST, Cave.SLATE = MOST, SLATE

-- one texel, premultiplied: r, g, b, a in 0..1 (as the RGBA8 texture holds)
function Cave.veilTexel(x, y)
  local dx = (x + 0.5) / (DIM * 0.5) - 1
  local dy = (y + 0.5) / (DIM * 0.5) - 1
  local d = sqrt(dx * dx + dy * dy)
  local t = d / OUTER
  local dark = MOST * (t > 1 and 1 or t) ^ CURVE
  local pool = 1 - d / WARM_REACH
  pool = pool <= 0 and 0 or pool * pool * (3 - 2 * pool)
  local rgb = {}
  for c = 1, 3 do
    local v = SLATE[c] * dark + WARM[c] * pool * 255 + 0.5
    rgb[c] = floor(v > 255 and 255 or v) / 255
  end
  return rgb[1], rgb[2], rgb[3], floor(dark * 255 + 0.5) / 255
end

local veilImage
local function image()
  if veilImage == nil then
    local ok, made = pcall(function()
      local d = love.image.newImageData(DIM, DIM)
      d:mapPixel(function(x, y) return Cave.veilTexel(x, y) end)
      local img = love.graphics.newImage(d)
      img:setFilter("linear", "linear")
      img:setWrap("clamp", "clamp")
      return img
    end)
    veilImage = ok and made or false
    if not ok then V.log("cave veil texture not made: %s", tostring(made)) end
  end
  return veilImage or nil
end

-- CaveVeil x (1 - fog): the veil's amount this frame
function Cave.veilAmount(flashDark, fog)
  if flashDark or not Cave.veilOn() then return 0 end
  return 1 - (fog or 0)
end

-- the warm light's breathing: two slow waves that never line up
function Cave.breath(seconds)
  local s = (seconds or 0) % 3600
  local wave = 0.6 * sin(s * 1.31) + 0.4 * sin(s * 2.17 + 1.3)
  return 1 - FLICKER * (0.5 + 0.5 * wave)
end

-- VoxelCaveVeil: (x, y) the player's spot on the picture (the body's middle),
-- px = picture pixels to a GBA pixel; w, h the picture.  True when drawn.
function Cave.drawVeil(w, h, x, y, px, amount, light)
  if amount <= 0.004 then return false end
  local img = image()
  if not img then return false end
  local hw, hh = Cave.RX * px, Cave.RY * px
  local x0, x1, y0, y1 = x - hw, x + hw, y - hh, y + hh
  local k = amount * (light or 1)
  love.graphics.push("all")
  love.graphics.setShader()
  love.graphics.setDepthMode()
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.setColor(k, k, k, amount)
  love.graphics.draw(img, x0, y0, 0, 2 * hw / DIM, 2 * hh / DIM)
  -- past the quad: its rim, the darkest
  local ra = MOST * amount
  love.graphics.setColor(SLATE[1] / 255 * ra, SLATE[2] / 255 * ra, SLATE[3] / 255 * ra, ra)
  if y0 > 0 then love.graphics.rectangle("fill", 0, 0, w, y0) end
  if y1 < h then love.graphics.rectangle("fill", 0, y1, w, h - y1) end
  if x0 > 0 then love.graphics.rectangle("fill", 0, math.max(0, y0), x0, math.min(h, y1) - math.max(0, y0)) end
  if x1 < w then love.graphics.rectangle("fill", x1, math.max(0, y0), w - x1, math.min(h, y1) - math.max(0, y0)) end
  love.graphics.pop()
  return true
end

return Cave
