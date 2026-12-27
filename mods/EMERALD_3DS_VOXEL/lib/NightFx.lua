-- e3ds16: the night's veil and the fireflies (ctr_voxel.c MakeNightVeil /
-- DrawNightVeil, MakeFireflies / DrawFireflies), only with DAY/NIGHT on CLOCK
-- and outdoors, as upstream draws them only with its day/night cycle on.
--
--   * the veil: the dark gathers round the screen's edges and over the
--     distance at its top, leaving the ground round the player as the moon
--     lights it; one 16 x 10 mesh over the picture, each vertex's strength
--     1 - (1 - edge)(1 - far), blended towards a deep blue (4, 10, 36),
--     never black; 0.62 at a corner at full night, x (1 - daylight);
--   * the fireflies: 12, each on its own slow curve (two sine waves a way)
--     round a home in a 64-tile square wrapped into the 22 x 18 tiles round
--     the camera's target, 0.25 - 1.20 tiles over its ground, lit for 28-45%
--     of a 5-12 s period (a slow swell and fade): a soft hexagon (0.14) with a
--     brighter diamond core (0.045) in warm yellow-green, added over what is
--     behind, depth tested, never written; as many as the weather's dust
--     (sunny 1, cloudy/shade 0.4, else none) x (1 - daylight) x the glow.
--
-- Cost: nothing by day; at night one 2D mesh of at most 960 vertices and one
-- 3D mesh of at most 360 (only the lit fireflies are laid out).

local V = ...
local Night = V.require("Night")

local NightFx = {}
NightFx.KEY = "nightfx"            -- the mod option: "on" | "off" (settings.txt voxel_night_veil / voxel_fireflies)

local floor, sqrt, sin, cos, min, max = math.floor, math.sqrt, math.sin, math.cos, math.min, math.max

function NightFx.enabled()
  local env = os.getenv("E3DS_NIGHTFX")
  if env == "1" then return true elseif env == "0" then return false end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(NightFx.KEY)
  return value ~= "off"
end

-- ------------------------------------------------------------------ veil --

local COLS, ROWS = 16, 10
NightFx.VEIL_RGB = { 4 / 255, 10 / 255, 36 / 255 }
NightFx.VEIL_MOST = 0.62
local function smooth(t)
  if t <= 0 then return 0 elseif t >= 1 then return 1 end
  return t * t * (3 - 2 * t)
end
-- x, y in 0..1, y up
function NightFx.veilStrength(x, y)
  local dx, dy = (x - 0.5) / 0.60, (y - 0.46) / 0.64
  local edge = smooth((sqrt(dx * dx + dy * dy) - 0.42) / (1 - 0.42))
  local far = smooth((y - 0.62) / 0.38) * 0.45
  return 1 - (1 - edge) * (1 - far)
end

-- the veil's corners, in 0..1 with y DOWN (the canvas'), and their strength;
-- the squares wholly lit are left out (MakeNightVeil)
local veilVerts
function NightFx.veilVertices()
  if veilVerts then return veilVerts end
  local list = {}
  local corner = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 0 }, { 1, 1 }, { 0, 1 } }
  for row = 0, ROWS - 1 do
    for col = 0, COLS - 1 do
      local x0, x1, y0, y1 = col / COLS, (col + 1) / COLS, row / ROWS, (row + 1) / ROWS
      local S = NightFx.veilStrength
      if not (S(x0, y0) <= 0 and S(x1, y0) <= 0 and S(x0, y1) <= 0 and S(x1, y1) <= 0) then
        for k = 1, 6 do
          local x = corner[k][1] == 1 and x1 or x0
          local y = corner[k][2] == 1 and y1 or y0
          list[#list + 1] = { x, 1 - y, S(x, y) }
        end
      end
    end
  end
  veilVerts = list
  return list
end

-- NightVeilAmount: none by day, with the setting off or the cycle off
function NightFx.veilAmount(light, swoop)
  if not (light and NightFx.enabled()) then return 0 end
  return max(0, min(1, 1 - (light.daylight or 1))) * (1 - (swoop or 0))
end

local veilMesh, veilW, veilH
-- over the world (the current canvas, w x h), neither depth tested nor written
function NightFx.drawVeil(w, h, amount)
  if amount <= 0.05 then return false end
  local verts = NightFx.veilVertices()
  if not veilMesh or veilW ~= w or veilH ~= h then
    local data = {}
    for i, v in ipairs(verts) do data[i] = { v[1] * w, v[2] * h, 0, 0, 1, 1, 1, v[3] } end
    local ok, made = pcall(love.graphics.newMesh, data, "triangles", "static")
    if not ok then return false end
    if veilMesh then pcall(veilMesh.release, veilMesh) end
    veilMesh, veilW, veilH = made, w, h
  end
  local c = NightFx.VEIL_RGB
  love.graphics.setColor(c[1], c[2], c[3], amount * NightFx.VEIL_MOST)
  love.graphics.draw(veilMesh)
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

-- ------------------------------------------------------------- fireflies --

local COUNT = 12
NightFx.RGB = { 0xF0 / 255, 1.0, 0x50 / 255 }
local HALF_X, HALF_Z = 11, 9

-- MoteRandom: 32-bit integer hash, 0..1
local bit = bit or require("bit")
local function u32mul(a, b)
  -- (a * b) mod 2^32 without losing bits to doubles
  local alo, ahi = a % 65536, floor(a / 65536)
  return (alo * b + (ahi * b % 65536) * 65536) % 4294967296
end
function NightFx.random(i, salt)
  local h = bit.bxor(u32mul(i, 2654435761), u32mul(salt, 2246822519)) % 4294967296
  h = u32mul(bit.bxor(h, bit.rshift(h, 15)) % 4294967296, 2246822519)
  h = bit.bxor(h, bit.rshift(h, 13)) % 4294967296
  return (h % 65536) / 65535
end
local R = NightFx.random

local paths
function NightFx.paths()
  if paths then return paths end
  local wander = { 24, 30, 36, 40, 45, 48, 60, 72, 75, 80, 90 }
  local pulse = { 5, 6, 8, 9, 10, 12 }
  local bob = { 6, 8, 9, 10, 12 }
  paths = {}
  for i = 0, COUNT - 1 do
    local p = { homeX = R(i, 21) * 64, homeZ = R(i, 22) * 64,
                height = 0.25 + (1.20 - 0.25) * R(i, 23), reach = 0.8 + (1.6 - 0.8) * R(i, 24),
                wander = {}, phase = {} }
    for k = 0, 3 do
      local pick = floor(R(i, 25 + k) * #wander)
      p.wander[k + 1] = 6.2832 / wander[min(pick, #wander - 1) + 1]
      p.phase[k + 1] = R(i, 30 + k) * 6.2832
    end
    p.bob = 6.2832 / bob[(i * 3) % #bob + 1]
    p.bobPhase = R(i, 35) * 6.2832
    p.pulse = 1 / pulse[floor(R(i, 36) * 5.999) + 1]
    p.pulseOffset = R(i, 37)
    p.duty = 0.28 + (0.45 - 0.28) * R(i, 38)
    paths[i + 1] = p
  end
  return paths
end

-- the weather's dust (LightFor's motes): sunny / drought 1, shade / sunny
-- with clouds 0.4, anything else none
local MOTES = { [2] = 1.0, [12] = 1.0, [1] = 0.4, [11] = 0.4,
                WEATHER_SUNNY = 1.0, WEATHER_DROUGHT = 1.0, WEATHER_SUNNY_CLOUDS = 0.4, WEATHER_SHADE = 0.4 }
function NightFx.motes(weather) return MOTES[tonumber(weather) or weather or -1] or 0 end

-- the weather now: the save's active weather, else the map's own
function NightFx.weatherNow(def)
  local okG, Game = pcall(require, "src.core.Game")
  local save = okG and type(Game) == "table" and Game.save or {}
  return tonumber(save.gen3WeatherActive) or tonumber(save.gen3Weather) or (def and def.weather) or 0
end

function NightFx.gain(light, weather)
  if not (light and NightFx.enabled()) then return 0 end
  return max(0, min(1, NightFx.motes(weather) * (1 - (light.daylight or 1)) * (light.glow or 0)))
end

local function wrap(v, size) return v - floor(v / size) * size end

-- the lit fireflies at `seconds`: { x, y, z, glow } in the world, round the
-- target (tx, ground, tz)
function NightFx.lit(seconds, tx, ty, tz)
  seconds = seconds % 3600
  local ox, oz = floor(tx), floor(tz)
  local out = {}
  for _, p in ipairs(NightFx.paths()) do
    local cycle = seconds * p.pulse + p.pulseOffset
    cycle = cycle - floor(cycle)
    if cycle < p.duty then
      local glow = sin(3.14159 * cycle / p.duty)
      glow = glow * glow
      if glow >= 0.02 then
        local wx = p.homeX + p.reach * (0.65 * sin(seconds * p.wander[1] + p.phase[1]) + 0.35 * sin(seconds * p.wander[2] + p.phase[2]))
        local wz = p.homeZ + p.reach * (0.65 * sin(seconds * p.wander[3] + p.phase[3]) + 0.35 * sin(seconds * p.wander[4] + p.phase[4]))
        local x = wrap(wx - ox + HALF_X, 2 * HALF_X) - HALF_X + ox
        local z = wrap(wz - oz + HALF_Z, 2 * HALF_Z) - HALF_Z + oz
        local y = ty + p.height + 0.12 * sin(seconds * p.bob + p.bobPhase)
        out[#out + 1] = { x, y, z, glow }
      end
    end
  end
  return out
end

local flyMesh, white
-- the fireflies with the world's shader (`sh`, silhouette mode: flat colour,
-- the vertex alpha) in the scene already begun; right/up the view's axes
function NightFx.drawFireflies(sh, view, tx, ty, tz, gain, seconds)
  if gain <= 0 then return 0 end
  local lit = NightFx.lit(seconds, tx, ty, tz)
  if #lit == 0 then return 0 end
  local right = { view[1], view[2], view[3] }
  local up = { view[5], view[6], view[7] }
  local verts = {}
  local function fan(x, y, z, rim, size, centre)
    for k = 1, #rim do
      local a, b = rim[k], rim[k % #rim + 1]
      -- (a byte attribute is given 0..1, as Builder's meshes are)
      verts[#verts + 1] = { x, y, z, 0.5, 0.5, 1, 1, 1, centre }
      verts[#verts + 1] = { x + a[1] * size, y + a[2] * size, z + a[3] * size, 0.5, 0.5, 1, 1, 1, 0 }
      verts[#verts + 1] = { x + b[1] * size, y + b[2] * size, z + b[3] * size, 0.5, 0.5, 1, 1, 1, 0 }
    end
  end
  local hexagon, diamond = {}, {}
  for k = 0, 5 do
    local c, s = cos(1.0472 * k), sin(1.0472 * k)
    hexagon[k + 1] = { right[1] * c + up[1] * s, right[2] * c + up[2] * s, right[3] * c + up[3] * s }
  end
  diamond[1] = { up[1], up[2], up[3] }
  diamond[2] = { right[1], right[2], right[3] }
  diamond[3] = { -up[1], -up[2], -up[3] }
  diamond[4] = { -right[1], -right[2], -right[3] }
  for _, f in ipairs(lit) do
    fan(f[1], f[2], f[3], hexagon, 0.14, f[4] * 0.45)
    fan(f[1], f[2], f[3], diamond, 0.045, f[4])
  end
  if not white then
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 1, 1, 1, 1)
    white = love.graphics.newImage(d)
  end
  if not flyMesh then
    local okM, made = pcall(love.graphics.newMesh, {
      { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } },
      COUNT * 30, "triangles", "stream")
    if not okM then return 0 end
    flyMesh = made
    flyMesh:setTexture(white)
  end
  flyMesh:setVertices(verts)
  flyMesh:setDrawRange(1, #verts)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("add")
  sh:send("silhouette", 1)
  sh:send("vertexAlpha", 1)
  local c = NightFx.RGB
  sh:send("flatColor", { c[1], c[2], c[3], gain })
  love.graphics.draw(flyMesh)
  sh:send("vertexAlpha", 0)
  sh:send("silhouette", 0)
  love.graphics.setDepthMode("lequal", true)
  love.graphics.setBlendMode("replace")
  return #lit
end

return NightFx
