-- e3ds18: Emerald 3DS's weather in the 3D world (3410f93 ctr_voxel.c
-- DrawWeather / DrawBanks / BaseLightFor, voxel_weather.v.pica, voxel_world.c
-- VoxelWorld_Weather*).                                             -- e3ds18
--
--   * the rain, the sandstorm and the volcanic ash are particles in the air
--     round the camera, at their own depth (a roof hides the rain behind it,
--     the haze swallows the far drops): each particle has a fixed place in a
--     box that follows the camera, and one offset a draw moves them all, so
--     the meshes are built once and a frame sets a few uniforms;
--   * the fog (FOG_HORIZONTAL / FOG_DIAGONAL) is two drifting banks of mist on
--     the ground (the Fly wisps' sheets), the sandstorm's dust the same sheets
--     swept along by the wind;
--   * every weather lights the world its own way (overcast rain, a bolt's cold
--     white flash, an ochre sandstorm, the ash's dim grey, fog's glow);
--   * while the 3D world draws a weather itself the game's flat picture of it
--     is left out (obj.inc: the fog, rain, sand and ash sprites); snow keeps
--     its flat flakes, as upstream keeps the game's snow sprites.
--
-- No option: upstream has none (it is part of the voxel world).  E3DS_WEATHER18=0
-- turns it off for an A/B.

local V = ...
local NightFx = V.require("NightFx")
local Fly = V.require("Fly")

local Weather3D = {}
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

function Weather3D.enabled()
  return os.getenv("E3DS_WEATHER18") ~= "0"
end

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end

-- VoxelWorld_Weather: the game's weather -> the voxel world's class
local CLASS = {
  SUNNY = "sun", DROUGHT = "sun",
  RAIN = "rain", RAIN_THUNDERSTORM = "rain", DOWNPOUR = "rain",
  FOG_HORIZONTAL = "fog", FOG_DIAGONAL = "fog", UNDERWATER = "fog", UNDERWATER_BUBBLES = "fog",
  SNOW = "particles", VOLCANIC_ASH = "ash", SANDSTORM = "sand",
  SHADE = "shade", SUNNY_CLOUDS = "shade",
}
function Weather3D.classOf(name) return CLASS[name] or "clear" end

-- VoxelWorld_WeatherAmount's ends: the rain's drops up to 10, 16 or 24 of
-- MAX_RAIN_SPRITES (Rain/Thunderstorm/Downpour_InitVars); ash and sand in to
-- EVA 16; the fog's sprites (only FOG_*: under water has none) to EVA 12
local TARGET = { RAIN = 10 / 24, RAIN_THUNDERSTORM = 16 / 24, DOWNPOUR = 1, VOLCANIC_ASH = 1, SANDSTORM = 1 }
local FOGS = { FOG_HORIZONTAL = true, FOG_DIAGONAL = true }
-- how fast they come and go when the weather changes in place (a drop every
-- 8 frames of 24; EVA a step a frame or so); a map entered starts at its end
local RATE = { rain = 60 / (8 * 24), ash = 1.0, sand = 1.0, fog = 1.0 }

local st = { name = nil, map = nil, amount = 0, fog = 0, bolt = 0 }
Weather3D.state = st

-- the weather now, from the overworld: resolved name, class, amount, fog, bolt
function Weather3D.update(ow, dt, cave)
  local okG, G3 = pcall(require, "src.world.Gen3Weather")
  local raw = ow and ow.fieldWeather and select(2, pcall(ow.fieldWeather, ow)) or nil
  if type(raw) ~= "string" then raw = nil end
  local frame = ow and ow.weatherFrame or 0
  local stage = 0
  if raw and ow.gen3WeatherStage then
    local okS, s = pcall(ow.gen3WeatherStage, ow)
    stage = okS and s or 0
  end
  local name = raw and okG and G3.resolve(raw, frame, stage) or raw
  local class = Weather3D.classOf(name)
  local want = TARGET[name] or 0
  local wantFog = FOGS[name] and 1 or 0
  local mapId = ow and ow.map and ow.map.id
  if mapId ~= st.map then
    st.amount, st.fog = want, wantFog                                -- InitAll: a map starts full
  else
    local k = (RATE[class] or 1) * (dt or 0)
    st.amount = st.amount < want and min(want, st.amount + k) or max(want, st.amount - k)
    st.fog = st.fog < wantFog and min(wantFog, st.fog + (dt or 0)) or max(wantFog, st.fog - (dt or 0))
  end
  st.map, st.name, st.raw, st.class, st.stage, st.frame, st.cave = mapId, name, raw, class, stage, frame, cave
  -- the bolt (VoxelWorld_Lightning): the port's own flash, 0.55 at its peak
  local bolt = 0
  if name == "RAIN_THUNDERSTORM" and okG then bolt = clamp((G3.flash(raw, frame, stage) or 0) / 0.55, 0, 1) end
  st.bolt = bolt
  return st
end

-- BaseLightFor's outdoor weathers (and FogLight), absolute: sun, shade,
-- hazeRgb, haze (the most), hazeStart / hazeRamp (x the eye-to-player distance)
local function base()
  return { sun = { 1.00, 0.99, 0.95 }, shade = { 0.93, 0.97, 1.05 }, haze = 0.14,
           hazeRgb = { 210 / 255, 230 / 255, 250 / 255 }, start = 1.05, ramp = 0.60 }
end
local function mix(a, b, t)
  local o = base()
  for i = 1, 3 do
    o.sun[i] = a.sun[i] + (b.sun[i] - a.sun[i]) * t
    o.shade[i] = a.shade[i] + (b.shade[i] - a.shade[i]) * t
    o.hazeRgb[i] = a.hazeRgb[i] + (b.hazeRgb[i] - a.hazeRgb[i]) * t
  end
  o.haze = a.haze + (b.haze - a.haze) * t
  o.start = a.start + (b.start - a.start) * t
  o.ramp = a.ramp + (b.ramp - a.ramp) * t
  return o
end
local function fogLight(clear, cave, density)
  local f = base()
  if cave then
    f.sun, f.shade, f.haze = { 0.76, 0.80, 0.88 }, { 0.58, 0.64, 0.78 }, 0.86
    f.hazeRgb, f.start, f.ramp = { 0.10, 0.12, 0.17 }, 0.86, 0.55
  else
    f.sun, f.shade, f.haze = { 0.95, 0.98, 1.00 }, { clear.shade[1], clear.shade[2], clear.shade[3] }, 0.70
    f.hazeRgb, f.start, f.ramp = { 0.80, 0.83, 0.87 }, 0.80, 0.65
  end
  return mix(clear, f, density)
end

-- the light for this frame, or nil (= the clear day's, nothing to change)
function Weather3D.light(s)
  s = s or st
  if not Weather3D.enabled() then return nil end
  local c, amount = s.class, s.amount or 0
  local light = base()
  if s.cave then                                                     -- under the ground only the fog is kept
    if c == "fog" and (s.fog or 0) > 0 then return fogLight(light, true, s.fog) end
    return nil
  end
  if c == "sun" then
    light.sun = { 1.04, 1.01, 0.93 }; light.haze = 0.12
  elseif c == "rain" then
    light.sun = { 0.81, 0.88, 0.98 }; light.shade = { 0.82, 0.89, 1.00 }
    light.hazeRgb = { 0.62, 0.68, 0.76 }; light.haze = 0.30 + 0.18 * amount; light.start = 0.85
    local bolt = s.bolt or 0                                         -- the world lit cold white for a moment
    for i = 1, 3 do
      light.sun[i] = light.sun[i] + (1.55 - light.sun[i]) * bolt
      light.shade[i] = light.shade[i] + (1.45 - light.shade[i]) * bolt
      light.hazeRgb[i] = light.hazeRgb[i] + (0.92 - light.hazeRgb[i]) * bolt
    end
  elseif c == "sand" then
    local sand = base()
    sand.sun, sand.shade, sand.haze = { 1.04, 0.93, 0.76 }, { 0.96, 0.86, 0.72 }, 0.72
    sand.hazeRgb, sand.start, sand.ramp = { 0.86, 0.70, 0.48 }, 0.55, 0.95
    light = mix(light, sand, amount)
  elseif c == "ash" then
    local ash = base()
    ash.sun, ash.shade, ash.haze = { 0.90, 0.87, 0.84 }, { 0.80, 0.80, 0.83 }, 0.50
    ash.hazeRgb, ash.start, ash.ramp = { 0.66, 0.63, 0.61 }, 0.75, 0.90
    light = mix(light, ash, amount)
  elseif c == "fog" then
    if (s.fog or 0) <= 0 then return nil end
    light = fogLight(light, false, s.fog)
  elseif c == "particles" then
    light.sun = { 0.93, 0.92, 0.88 }; light.haze = 0.36
  elseif c == "shade" then
    light.sun = { 0.92, 0.95, 0.98 }; light.haze = 0.25
  else
    return nil
  end
  return light
end

-- What the 3D world draws itself, so the flat picture leaves it out:
-- "all" = the game's whole flat weather (rain, sand, ash, fog: their
-- particles, veil and flash are the world's now), "flakes" = the flat
-- particles only (snow: the veil is the world's light), "none" (shade: the
-- light is the world's), nil = the flat weather as it is.
local OWNS = {
  RAIN = "all", RAIN_THUNDERSTORM = "all", DOWNPOUR = "all", SANDSTORM = "all", VOLCANIC_ASH = "all",
  FOG_HORIZONTAL = "all", FOG_DIAGONAL = "all", SNOW = "flakes", SHADE = "none",
}
function Weather3D.owns(name, cave)
  if not Weather3D.enabled() or cave then return nil end
  -- e3ds23: SUNNY_CLOUDS's real clouds lie on the water (lib/Clouds.lua) once its picture loaded
  if name == "SUNNY_CLOUDS" and Weather3D.cloudArt and os.getenv("E3DS_CLOUDS23") ~= "0" then return "none" end
  return OWNS[name]
end

-- ── the particles (MakeWeather) ────────────────────────────────────────────
local STREAKS, FLAKES, GROUPS = 768, 512, 3
local FLAKE_RIM = 0.35
local SOUTH, EDGE, EDGE_ALONG, TOP, LENS, LENS_RAMP = 1.0, 8.0, 24.0, 6.0, 1.5, 1.6

-- box: across, up, north to south (tiles); low: its bottom over the ground
Weather3D.KINDS = {
  rain = { box = { 24.0, 8.5, 28.0 }, low = -3.0, rgb = { 0xDE / 255, 0xE8 / 255, 0xF4 / 255 }, alpha = 0.62,
           groups = { { v = { -1.6, -13.0, 0.5 }, width = 0.034, length = 0.95, alpha = 1.00 },
                      { v = { -1.3, -11.0, 0.4 }, width = 0.028, length = 0.75, alpha = 0.85 },
                      { v = { -0.9, -8.5, 0.3 }, width = 0.020, length = 0.45, alpha = 0.60 } } },
  sand = { box = { 24.0, 5.0, 28.0 }, low = -1.5, rgb = { 0xE6 / 255, 0xB8 / 255, 0x7E / 255 }, alpha = 0.55,
           groups = { { v = { -13.0, -0.6, 1.0 }, width = 0.030, length = 1.10, alpha = 1.00 },
                      { v = { -17.0, -0.3, 0.6 }, width = 0.024, length = 1.60, alpha = 0.75 },
                      { v = { -9.5, 0.4, 1.6 }, width = 0.040, length = 0.60, alpha = 0.85 } } },
  ash = { box = { 24.0, 8.0, 28.0 }, low = -2.0, rgb = { 0xEA / 255, 0xE6 / 255, 0xE2 / 255 }, alpha = 1.00,
          groups = { { v = { -0.50, -0.75, 0.15 }, width = 0.120, length = 0, alpha = 1.00 },
                     { v = { -0.25, -1.00, -0.12 }, width = 0.100, length = 0, alpha = 0.95 },
                     { v = { -0.80, -0.55, 0.30 }, width = 0.145, length = 0, alpha = 0.85 } } },
}

local function frac16(f) return floor(f * 32767) / 32767 end
local R = function(i, salt) return NightFx.random(i, salt) end
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 3 } }

-- streak: head (along 0) bright, tail (along 38..64) gone; place in [0, 1)
function Weather3D.streakVertices()
  local out = {}
  for i = 0, STREAKS - 1 do
    local px, py, pz = frac16(R(i, 21)), frac16(R(i, 22)), frac16(R(i, 23))
    local half = 44 + floor(R(i, 24) * 20)
    local tail = 38 + floor(R(i, 25) * 26)
    local a = 0.55 + 0.45 * R(i, 26)
    local v0 = { px, py, pz, -half, 0, a }
    local v1 = { px, py, pz, half, 0, a }
    local v2 = { px, py, pz, half, tail, 0 }
    local v5 = { px, py, pz, -half, tail, 0 }
    out[#out + 1] = v0; out[#out + 1] = v1; out[#out + 1] = v2
    out[#out + 1] = v0; out[#out + 1] = v2; out[#out + 1] = v5
  end
  return out
end

-- flake: a fan of four triangles, bright in the middle, the rim fainter
function Weather3D.flakeVertices()
  local fan = { { { 0, 1 }, { 1, 0 } }, { { 1, 0 }, { 0, -1 } }, { { 0, -1 }, { -1, 0 } }, { { -1, 0 }, { 0, 1 } } }
  local out = {}
  for i = 0, FLAKES - 1 do
    local px, py, pz = frac16(R(i, 31)), frac16(R(i, 32)), frac16(R(i, 33))
    local size = 40 + floor(R(i, 34) * 24)
    local a = 0.70 + 0.30 * R(i, 35)
    local rim = a * FLAKE_RIM
    for k = 1, 4 do
      out[#out + 1] = { px, py, pz, 0, 0, a }
      out[#out + 1] = { px, py, pz, fan[k][1][1] * size, fan[k][1][2] * size, rim }
      out[#out + 1] = { px, py, pz, fan[k][2][1] * size, fan[k][2][2] * size, rim }
    end
  end
  return out
end

local meshes = {}
local function meshOf(flakes)
  local key = flakes and "flakes" or "streaks"
  if meshes[key] == nil then
    local ok, made = pcall(love.graphics.newMesh, FMT, flakes and Weather3D.flakeVertices() or Weather3D.streakVertices(),
                           "triangles", "static")
    meshes[key] = ok and made or false
    if not ok then V.log("weather mesh failed: %s", tostring(made)) end
  end
  return meshes[key] or nil
end

-- voxel_weather.v.pica: p = frac(place + boxOffset); fades towards the box's
-- sides, its top and bottom, at the lens and into the haze
local SHADER = [[
varying float vA;
#ifdef VERTEX
uniform mat4 vp;
uniform mat4 view;
uniform vec4 boxOffset;   // xyz: the drift as fractions of the box; w: the fade along (north-south)
uniform vec4 boxSize;     // xyz: tiles; w: the fade across
uniform vec4 boxBase;     // xyz: the box's corner; w: the fade up and down
uniform vec4 across;      // xyz: a corner's across (x 1/64); w: the lens's near end
uniform vec4 along;       // xyz: a corner's along (x 1/64); w: 1 / the lens's ramp
uniform vec3 haze;        // start, scale, max (the world's)
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec3 p = fract(vertex_position.xyz + boxOffset.xyz);
  vec3 r2 = vec3(0.5) - abs(p - vec3(0.5));
  float f = min(min(boxSize.w * r2.x, boxOffset.w * r2.z), boxBase.w * r2.y);
  f = min(1.0, f);
  vec3 w = boxBase.xyz + p * boxSize.xyz + across.xyz * (VertexTexCoord.x / 64.0) + along.xyz * (VertexTexCoord.y / 64.0);
  vec4 e = view * vec4(w, 1.0);
  float depth = -e.z;
  float h = clamp((depth - haze.x) * haze.y, 0.0, haze.z);
  float lens = clamp((depth - across.w) * along.w, 0.0, 1.0);
  vA = VertexTexCoord.z * f * lens * (1.0 - h);
  return vp * vec4(w, 1.0);
}
#endif
#ifdef PIXEL
uniform vec4 tint;        // rgb, the group's strength
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  return vec4(tint.rgb, clamp(vA * tint.a, 0.0, 1.0));
}
#endif
]]

local BANKS = {
  fog = { { period = 12.0, height = 0.30, dx = -0.55, dz = 0.00, strength = 0.58 },
          { period = 7.0, height = 1.10, dx = -0.85, dz = -0.25, strength = 0.34 } },
  sand = { { period = 12.0, height = 0.35, dx = -5.20, dz = 0.55, strength = 0.50 },
           { period = 7.0, height = 1.30, dx = -7.80, dz = 0.25, strength = 0.30 } },
}
Weather3D.BANKS = BANKS
local BANK_RGB = { fog = { 0xE6 / 255, 0xEB / 255, 0xF2 / 255 }, cave = { 0x9E / 255, 0xAB / 255, 0xBF / 255 },
                   sand = { 0xE0 / 255, 0xBE / 255, 0x88 / 255 } }

local BANK_SHADER = [[
varying float vDist;
#ifdef VERTEX
uniform mat4 vp;
uniform mat4 model;
uniform mat4 view;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 w = model * vertex_position;
  vDist = -(view * w).z;
  return vp * w;
}
#endif
#ifdef PIXEL
uniform vec4 bank;        // rgb, strength
uniform vec3 hazeRgb;
uniform vec3 haze;        // start, scale, max
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  float a = Texel(tex, uv).a * color.a * bank.a;
  float h = clamp((vDist - haze.x) * haze.y, 0.0, haze.z);
  return vec4(mix(bank.rgb, hazeRgb, h), a);
}
#endif
]]

local shaders = {}
local function shaderOf(key, src, compat)
  if shaders[key] == nil then
    local ok, made = pcall(love.graphics.newShader, compat(src))
    shaders[key] = ok and made or false
    if not ok then V.log("weather shader %s failed: %s", key, tostring(made)) end
  end
  return shaders[key] or nil
end

local function normalise(v)
  local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
  if l > 0.0001 then v[1], v[2], v[3] = v[1] / l, v[2] / l, v[3] / l end
  return l
end

local function seconds() return (love.timer and love.timer.getTime() or os.clock()) % 86400 end

-- DrawBanks: two sheets centred on the camera in whole repeats plus the drift
-- r = { compat, translate, vp, view, tx, tz, ground, haze, hazeRgb }
local function drawBanks(r, banks, rgb, density)
  if density <= 0.005 then return 0 end
  local img = Fly.fogImage()
  local sh = shaderOf("bank", BANK_SHADER, r.compat)
  if not (img and sh and Fly.sheet) then return 0 end
  sh:send("vp", "row", r.vp)
  sh:send("view", "row", r.view)
  sh:send("hazeRgb", r.hazeRgb)
  sh:send("haze", r.haze)
  love.graphics.setShader(sh)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("alpha")
  local s = seconds()
  for b = 1, 2 do
    local k = banks[b]
    local dx, dz = math.fmod(s * k.dx, k.period), math.fmod(s * k.dz, k.period)
    sh:send("model", "row", r.translate(floor(r.tx / k.period) * k.period + dx, r.ground + k.height,
      floor(r.tz / k.period) * k.period + dz))
    sh:send("bank", { rgb[1], rgb[2], rgb[3], min(1, k.strength * density) })
    local m = Fly.sheet(b)
    m:setTexture(img)
    love.graphics.draw(m)
  end
  return 2
end

-- DrawWeather: the class's groups, as many of each as the amount
-- r = { compat, vp, view, cam = { tx, tz, ground, ex, ey, ez }, haze }
local function drawParticles(r, class, amount, bolt)
  local kind = Weather3D.KINDS[class]
  if not kind or amount <= 0 then return 0 end
  local flakes = class == "ash"
  local mesh = meshOf(flakes)
  local sh = shaderOf("particles", SHADER, r.compat)
  if not (mesh and sh) then return 0 end
  local per = flakes and 12 or 6
  local group = floor((flakes and FLAKES or STREAKS) / GROUPS)
  local c = r.cam
  local corner = { c.tx - kind.box[1] * 0.5, c.ground + kind.low, c.ez - SOUTH - kind.box[3] }
  local forward = { c.tx - c.ex, c.ground - c.ey, c.tz - c.ez }
  normalise(forward)
  local flash = class == "rain" and bolt or 0
  local alpha = kind.alpha * (1 + 0.5 * flash)
  local rgb = flash > 0 and { 1, 1, 1 } or kind.rgb
  sh:send("vp", "row", r.vp)
  sh:send("view", "row", r.view)
  sh:send("haze", r.haze)
  sh:send("boxSize", { kind.box[1], kind.box[2], kind.box[3], EDGE })
  sh:send("boxBase", { corner[1], corner[2], corner[3], TOP })
  love.graphics.setShader(sh)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("alpha")
  local s = seconds()
  local view = r.view
  local drawn = 0
  for g = 1, GROUPS do
    local w = kind.groups[g]
    local shown = min(group, floor(group * amount + 0.5))
    local strength = alpha * w.alpha
    if shown > 0 and strength > 0 then
      local ac, al
      if w.length > 0 then
        local back = { -w.v[1], -w.v[2], -w.v[3] }
        normalise(back)
        ac = { back[2] * forward[3] - back[3] * forward[2], back[3] * forward[1] - back[1] * forward[3],
               back[1] * forward[2] - back[2] * forward[1] }
        normalise(ac)
        ac = { ac[1] * w.width, ac[2] * w.width, ac[3] * w.width }
        al = { back[1] * w.length, back[2] * w.length, back[3] * w.length }
      else
        ac = { view[1] * w.width, view[2] * w.width, view[3] * w.width }   -- the view's right and up rows
        al = { view[5] * w.width, view[6] * w.width, view[7] * w.width }
      end
      local function off(i)
        local f = (s * w.v[i] - corner[i]) / kind.box[i]
        return f - floor(f)
      end
      sh:send("across", { ac[1], ac[2], ac[3], LENS })
      sh:send("along", { al[1], al[2], al[3], 1 / LENS_RAMP })
      sh:send("boxOffset", { off(1), off(2), off(3), EDGE_ALONG })
      sh:send("tint", { rgb[1], rgb[2], rgb[3], min(1, strength) })
      mesh:setDrawRange((g - 1) * group * per + 1, shown * per)
      love.graphics.draw(mesh)
      drawn = drawn + shown
    end
  end
  mesh:setDrawRange()
  return drawn
end

-- after the sprites: the fog's banks, the sand's dust, then the particles.
-- Returns how many particles were drawn (for the timing log).
function Weather3D.draw(r, s)
  s = s or st
  if not Weather3D.enabled() then return 0 end
  local n = 0
  if s.class == "fog" and (s.fog or 0) > 0 then
    drawBanks(r, BANKS.fog, s.cave and BANK_RGB.cave or BANK_RGB.fog, s.fog)
  end
  if s.cave then return 0 end
  if s.class == "sand" and (s.amount or 0) > 0 then drawBanks(r, BANKS.sand, BANK_RGB.sand, s.amount) end
  if s.class == "rain" or s.class == "sand" or s.class == "ash" then
    n = drawParticles(r, s.class, s.amount or 0, s.bolt or 0)
  end
  return n
end

-- ── the flat weather left out ──────────────────────────────────────────────
-- The overworld lays its weather over the frame from drawUI
-- (drawFieldWeather -> Renderer.screenWeather), after the world pass: each
-- overworld this mod draws gets its own drawFieldWeather in front of the
-- engine's, which leaves out what this frame's 3D world drew itself.
Weather3D.owned = nil   -- { state, mode, name, frame, stage } set by Render.drawWorld, read once

local function flakesOnly(info)
  return function(w, h)
    local okG, G3 = pcall(require, "src.world.Gen3Weather")
    if not okG then return false end
    local look = G3.look(info.raw, info.frame, info.stage)
    if not (look and look.colour) then return false end
    local c = look.colour
    love.graphics.setColor(c[1], c[2], c[3], c[4])
    for _, p in ipairs(G3.particles(info.raw, info.frame, w, h, info.stage)) do
      love.graphics.rectangle("fill", floor(p.x), floor(p.y), p.w, p.h)
    end
    love.graphics.setColor(1, 1, 1, 1)
    return true
  end
end

function Weather3D.install(state)
  if type(state) ~= "table" or state.__e3ds18weather then return end
  local engine = state.drawFieldWeather
  if type(engine) ~= "function" then return end
  state.__e3ds18weather = true
  state.drawFieldWeather = function(self, ...)
    local own = Weather3D.owned
    Weather3D.owned = nil
    if own and own.state == self and own.mode then
      local okG, Game = pcall(require, "src.core.Game")
      local r = okG and Game and Game.renderer
      if own.mode == "flakes" and r then
        r.screenWeather = flakesOnly(own)
        return true
      elseif own.mode == "all" or own.mode == "none" then
        return false
      end
    end
    return engine(self, ...)
  end
end

return Weather3D
