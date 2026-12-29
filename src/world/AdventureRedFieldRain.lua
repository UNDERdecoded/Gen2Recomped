-- Adventure Red's field rain, as the patched cartridge draws it.
--
-- Behaviour follows FireRed's weather code (field_weather_effects.c, the
-- pret reference for the engine this hack is built on): 24 raindrop sprites,
-- 10 of them revealed for WEATHER_RAIN; each falls 18 frames at
-- (-0x68, +0xD0)/16 px per frame from a cell picked by ISO_RANDOMIZE2 over the
-- 30x20 screen grid, then plays its splash where it lands, pinned to the map.
-- The art and palette are the patched ROM's own (imported as
-- adventureRedFieldRain).  A native forest capture (OAM every frame,
-- the original's sprite memory) shows the same step (-7/-6, +13), the same
-- 16x32 frames and the same splash timing (3, 2, 3 frames).
--
-- Rain also darkens the map: FireRed applies gamma level 3 to the field
-- palettes (see AdventureRedDayNight.weatherGamma).

local FieldRain = {}

local MAX_SPRITES = 24
-- Per weather byte (pokefirered Rain/Thunderstorm/Downpour_InitVars and the
-- isDownpour rows of sRainSpriteMovement / sRainSpriteFallingDurations):
-- drops shown, fall frames, longest wait, step in 1/16 px, and the splash as
-- { frame index in the sheet, frames shown }.
local LIGHT = { { 1, 3 }, { 4, 2 }, { 5, 3 } }
local KINDS = {
  [3]  = { visible = 10, fall = 18, wait = 7,  dx = -0x68, dy = 0xD0,  splash = LIGHT },
  [5]  = { visible = 16, fall = 18, wait = 7,  dx = -0x68, dy = 0xD0,  splash = LIGHT },
  [13] = { visible = 24, fall = 12, wait = 10, dx = -0xA0, dy = 0x140,
           splash = { { 1, 3 }, { 2, 3 }, { 3, 4 } } },   -- Cerulean City
}
FieldRain.KINDS = KINDS

local function isoRandom(v)
  -- (RAND_MULT * v + 12345) as a u32, then bits 16..30
  local r = (1103515245 * v + 12345) % 4294967296
  return math.floor(r / 65536) % 32768
end

local function startFall(s)
  if s.random == 0 then s.random = 361 end
  s.random = isoRandom(s.random) % 600
  local tileX, tileY = s.random % 30, math.floor(s.random / 30)
  local k = s.kind
  s.posX = tileX * 128 - k.dx * k.fall
  s.posY = tileY * 128 - k.dy * k.fall
  s.state, s.counter, s.world = 0, k.fall, nil
  s.frame = 0
end

local function update(s, camX, camY)
  local k = s.kind
  if s.state == 0 then
    s.posX, s.posY = s.posX + k.dx, s.posY + k.dy
    s.x, s.y = math.floor(s.posX / 16), math.floor(s.posY / 16)
    s.invisible = not (s.active and s.x >= -8 and s.x <= 248
                       and s.y >= -16 and s.y <= 176)
    s.counter = s.counter - 1
    if s.counter == 0 then
      -- the splash is pinned to the map where the drop landed
      s.state, s.splash, s.splashTimer = 1, 1, k.splash[1][2]
      s.frame = k.splash[1][1]
      s.world = { s.x + camX, s.y + camY }
    end
  else
    s.splashTimer = s.splashTimer - 1
    if s.splashTimer <= 0 then
      s.splash = s.splash + 1
      local step = k.splash[s.splash]
      if step then
        s.frame, s.splashTimer = step[1], step[2]
      else
        s.invisible = true
        startFall(s)
      end
    end
  end
end

function FieldRain.new(weather)
  local kind = KINDS[weather] or KINDS[3]
  local self = setmetatable({ weather = weather, sprites = {}, revealed = 0, revealCounter = 0 },
                            { __index = FieldRain })
  for i = 0, MAX_SPRITES - 1 do
    local s = { kind = kind, random = (i * 145) % 600, active = false, invisible = true }
    startFall(s)
    -- InitRainSpriteMovement(sprite, index * 9)
    local val = i * 9
    local period = kind.wait + kind.fall
    for _ = 1, math.floor(val / period) do startFall(s) end
    local frameVal = val % period
    if frameVal < kind.fall then
      for _ = 1, frameVal do update(s, 0, 0) end
      s.waiting = false
    else
      s.counter, s.waiting, s.invisible = frameVal - kind.fall, true, true
    end
    s.invisible = true
    self.sprites[#self.sprites + 1] = s
  end
  -- Rain_InitAll on entering a rainy map reveals them all at once
  for i = 1, kind.visible do self.sprites[i].active = true end
  self.revealed = kind.visible
  return self
end

function FieldRain:step(camX, camY)
  for _, s in ipairs(self.sprites) do
    if s.waiting then
      if s.counter == 0 then
        s.waiting = false
        startFall(s)
      else
        s.counter = s.counter - 1
      end
    else
      update(s, camX, camY)
    end
  end
end

local sheet, quads
local function art(data)
  local rec = data and data.constants and data.constants.adventureRedFieldRain
  if not rec then return nil end
  if sheet == nil then
    local ok, img = pcall(require("src.render.Assets").image, rec.image)
    -- the 96x32 sheet, not the 16x16 missing-image placeholder
    if ok and img and img:getWidth() < 16 * (rec.frames or 6) then ok = false end
    sheet = ok and img or false
    if sheet then
      sheet:setFilter("nearest", "nearest")
      quads = {}
      for f = 0, (rec.frames or 6) - 1 do
        quads[f] = love.graphics.newQuad(f * 16, 0, 16, 32, sheet:getDimensions())
      end
    end
  end
  return sheet or nil, quads
end

-- Screen-space draw; the caller has the world transform's origin at the
-- top-left of the 240x160 field.
function FieldRain:draw(data, camX, camY)
  local img, q = art(data)
  if not img then return end
  for _, s in ipairs(self.sprites) do
    if s.active and not s.invisible and s.x then
      local x, y = s.x, s.y
      if s.state == 1 and s.world then
        x, y = s.world[1] - camX, s.world[2] - camY
      end
      love.graphics.draw(img, q[s.frame], x - 8, y - 16)
    end
  end
end

-- The same drops over a free-camera view that is wider or taller than the
-- GBA's 240x160 field: the field is centred in the view and repeated to
-- every edge, so the density per screen area is the cartridge's own.  Drawn
-- in the caller's world-pixel units (`areaW` x `areaH` of them).
function FieldRain:drawOver(data, camX, camY, areaW, areaH)
  local fw, fh = 240, 160
  local ox, oy = (areaW - fw) / 2, (areaH - fh) / 2
  local nx, ny = math.max(0, math.ceil(ox / fw)), math.max(0, math.ceil(oy / fh))
  local kx0, kx1, ky0, ky1 = -nx, nx, -ny, ny
  for ky = math.max(ky0, -3), math.min(ky1, 3) do
    for kx = math.max(kx0, -3), math.min(kx1, 3) do
      love.graphics.push()
      love.graphics.translate(ox + kx * fw, oy + ky * fh)
      self:draw(data, camX, camY)
      love.graphics.pop()
    end
  end
end

-- the weather byte FireRed draws as rain (WEATHER_RAIN); others unverified
FieldRain.WEATHER_RAIN = 3

return FieldRain
