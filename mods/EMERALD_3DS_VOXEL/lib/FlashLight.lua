-- e3ds18: the circle of light of a dark cave in the 3D world (3410f93
-- video/voxel.inc VoxelFlashLight + MakeFlashLight, compose.inc
-- CtrVideo_SetFieldLight, ctr_voxel.c CtrVoxel_PlayerLightSpot).  -- e3ds18
--
-- The same ground lit as on the GBA - the game's radius (src/world/Gen3Flash
-- .lua), measured on the floor round the player, so the camera's
-- foreshortening makes it an ellipse - with a soft edge that warms to amber
-- as it falls into the dark, a faint warm pool round the player, a slow
-- flicker, and a glow when Flash is used while the circle opens.  Two
-- textured quads and the dark round them (four rectangles).
--
-- The flat field draws the GBA's own circle (OverworldState:drawGen3Flash);
-- a world pipeline owns the whole world pass, so without this a dark cave
-- was fully lit in 3D.  No option (upstream has none).

local V = ...

local FlashLight = {}
local floor, sin, sqrt = math.floor, math.sin, math.sqrt

local DIM = 64
local QUAD = 1.25    -- the quad's half size, in radii
local INNER = 0.82   -- where the edge starts to darken, in radii
local OUTER = 1.18   -- where it is dark, in radii
local POOL = 0.85    -- how far the warm pool reaches, in radii
FlashLight.QUAD = QUAD

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end

-- MakeFlashLight's two textures, as texel functions (x, y in 0..DIM-1):
-- dark = amber where the edge is half dark, black beyond (rgb, alpha);
-- pool = the warm pool's coverage
function FlashLight.darkTexel(x, y)
  local inner, outer = INNER / QUAD, OUTER / QUAD
  local dx = (x + 0.5) / (DIM * 0.5) - 1
  local dy = (y + 0.5) / (DIM * 0.5) - 1
  local d = sqrt(dx * dx + dy * dy)
  local t = clamp((d - inner) / (outer - inner), 0, 1)
  t = t * t * (3 - 2 * t)
  local warm = 0.72 * (1 - t)
  return floor(warm * 255) / 255, floor(warm * 150) / 255, floor(warm * 60) / 255, floor(t * 255 + 0.5) / 255
end
function FlashLight.poolTexel(x, y)
  local reach = POOL / QUAD
  local dx = (x + 0.5) / (DIM * 0.5) - 1
  local dy = (y + 0.5) / (DIM * 0.5) - 1
  local p = math.max(0, 1 - sqrt(dx * dx + dy * dy) / reach)
  return floor(p * p * 255 + 0.5) / 255
end

local images
local function imagesOf()
  if images == nil then
    local ok, made = pcall(function()
      local d = love.image.newImageData(DIM, DIM)
      d:mapPixel(function(x, y) return FlashLight.darkTexel(x, y) end)
      local p = love.image.newImageData(DIM, DIM)
      p:mapPixel(function(x, y) return 1, 1, 1, FlashLight.poolTexel(x, y) end)
      local a, b = love.graphics.newImage(d), love.graphics.newImage(p)
      a:setFilter("linear", "linear"); b:setFilter("linear", "linear")
      a:setWrap("clamp", "clamp"); b:setWrap("clamp", "clamp")
      return { dark = a, pool = b }
    end)
    images = ok and made or false
    if not ok then V.log("flash light textures not made: %s", tostring(made)) end
  end
  return images or nil
end

-- CtrVideo_SetFieldLight, a game frame's worth at a time: the radius shown
-- eases a quarter of the way to the game's each frame, the glow of Flash
-- being used (the circle opening by more than 6 pixels) fades by 0.955
local f = { on = false, radius = -1, shown = 0, burst = 0, ticks = 0 }
FlashLight.state = f

function FlashLight.set(on, radius, dt)
  local steps = math.max(0, (dt or 1 / 60) * 60)
  if on and (not f.on or f.radius < 0) then
    f.shown = radius
  elseif on and radius > f.radius and f.shown < radius - 6 then
    f.burst = 1
  end
  f.on = on
  if not on then f.burst = 0; f.radius = -1; return end
  f.radius = radius
  f.ticks = f.ticks + steps
  f.shown = f.shown + (radius - f.shown) * (1 - 0.75 ^ steps)
  if radius > f.shown - 0.5 and radius < f.shown + 0.5 then f.shown = radius end
  f.burst = f.burst * 0.955 ^ steps
end

-- the game's circle now (nil = no dark), its radius in GBA pixels; viewW /
-- viewH = the picture in GBA pixels (a radius past its corner is no dark)
function FlashLight.radius(viewW, viewH)
  local okG, Game = pcall(require, "src.core.Game")
  local okF, Gen3Flash = pcall(require, "src.world.Gen3Flash")
  if not (okG and okF and Game and Game.save) then return nil end
  local okC, circle = pcall(Gen3Flash.circle, Game, viewW, viewH)
  return okC and circle and tonumber(circle.radius) or nil
end

-- VoxelFlashLight: (x, y) the player's light spot on the picture, (sx, sy)
-- picture pixels a GBA pixel covers across and down; w, h the picture.
-- Returns true when it drew.
function FlashLight.draw(w, h, x, y, sx, sy)
  if not f.on then return false end
  local t = f.ticks
  -- a flame's slow breathing: two slow waves, a pixel or two
  local radius = f.shown * (1 + 0.010 * sin(t * 0.071) + 0.006 * sin(t * 0.173 + 1.3))
  local hw, hh = radius * QUAD * sx, radius * QUAD * sy
  local x0, x1, y0, y1 = x - hw, x + hw, y - hh, y + hh
  local img = imagesOf()
  love.graphics.push("all")
  love.graphics.setShader()
  love.graphics.setDepthMode()
  if img and radius > 0.5 then
    local glow = 0.10 + 0.03 * sin(t * 0.21) + 0.55 * f.burst
    if glow > 0.004 then
      love.graphics.setBlendMode("add")
      love.graphics.setColor(1, 196 / 255, 128 / 255, math.min(1, glow))
      love.graphics.draw(img.pool, x0, y0, 0, 2 * hw / DIM, 2 * hh / DIM)
    end
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img.dark, x0, y0, 0, 2 * hw / DIM, 2 * hh / DIM)
  else
    x0, x1, y0, y1 = x, x, y, y
  end
  -- the dark round the quad
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(0, 0, 0, 1)
  if y0 > 0 then love.graphics.rectangle("fill", 0, 0, w, y0) end
  if y1 < h then love.graphics.rectangle("fill", 0, y1, w, h - y1) end
  if x0 > 0 then love.graphics.rectangle("fill", 0, y0, x0, y1 - y0) end
  if x1 < w then love.graphics.rectangle("fill", x1, y0, w - x1, y1 - y0) end
  love.graphics.pop()
  return true
end

return FlashLight
