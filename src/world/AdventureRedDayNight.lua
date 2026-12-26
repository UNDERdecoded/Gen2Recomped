-- Adventure Red's day/night palette, as the patched cartridge implements it.
--
-- The patch adds a cartridge RTC (GPIO driver at 0x08800024; BCD struct
-- filled by 0x088001B0 at 0x0300553D, hour at 0x03005542) and hooks
-- FireRed's palette transfer (pointer 0x080704C8 -> 0x088003D1).  That hook
-- picks a KEEP mask by hour and writes `kept channels + (other channels >> 1)`
-- for each tinted palette row:
--
--     hour  0-3   keep B      night
--     hour  4-8   keep G,B    dawn
--     hour  9-15  keep all    day (no tint)
--     hour 16     keep R      sunset
--     hour 17     keep R,B    dusk
--     hour 18-23  keep B      night
--
-- It is skipped when gMapHeader.mapType is NONE, UNDERGROUND, INDOOR or
-- SECRET_BASE.  BG rows 0-12 and every OBJ row are tinted (mask 0xFFFF1FFF),
-- so map art and overworld sprites darken while text windows do not.  No
-- script or other code forces a stage: there is no story override in this
-- path.  Native confirmation and limits: docs/ADVENTURE_RED_CHAPTER1_STATUS_
-- AND_WORKFLOW_20261011.md section 0.
--
-- The cartridge reads a real-time clock; this port reads the PC's local time
-- (the user's decision, 11 October 2026).  POKEPORT_ARC_HOUR pins the hour
-- for verification runs only.

local DayNight = {}

local KEEP = {
  night  = { r = false, g = false, b = true },
  dawn   = { r = false, g = true,  b = true },
  sunset = { r = true,  g = false, b = false },
  dusk   = { r = true,  g = false, b = true },
}
DayNight.KEEP = KEEP

local UNTINTED_MAP_TYPES = {
  NONE = true, UNDERGROUND = true, INDOOR = true, SECRET_BASE = true,
  [0] = true, [4] = true, [8] = true, [9] = true,
}

function DayNight.stageForHour(hour)
  hour = math.floor(tonumber(hour) or 12) % 24
  if hour < 4 then return "night" end
  if hour < 9 then return "dawn" end
  if hour < 16 then return "day" end
  if hour < 17 then return "sunset" end
  if hour < 18 then return "dusk" end
  return "night"
end

function DayNight.currentHour()
  local pinned = tonumber(os.getenv("POKEPORT_ARC_HOUR"))
  if pinned then return math.floor(pinned) % 24 end
  return os.date("*t").hour
end

-- 0 = Sunday, as the cartridge's clock chip counts.  POKEPORT_ARC_WEEKDAY pins
-- it for verification runs.
function DayNight.currentWeekday()
  local pinned = tonumber(os.getenv("POKEPORT_ARC_WEEKDAY"))
  if pinned then return math.floor(pinned) % 7 end
  return os.date("*t").wday - 1
end

function DayNight.currentStage()
  return DayNight.stageForHour(DayNight.currentHour())
end

-- A map's tint stage, or nil when the cartridge leaves it untinted.  A
-- render-only connection strip is drawn in its parent's grid, so it takes
-- the parent's map type.
-- RAIN DARKENS THE FIELD.  FireRed's WEATHER_RAIN sets gamma level 3:
-- BuildGammaShiftTables' normal table at that level is floor(13v/16) per 5-bit
-- channel, applied to the field palettes before the patch's day/night hook
-- tints them.  Native forest PALRAM (rain, RTC 22) equals night(gamma(c)).
-- The weather is the screen's, not one map's: on the GBA the connected strips
-- share the same palettes.
local WEATHER_RAIN = 3
-- Every weather whose cartridge init sets gamma target 3 (pokefirered weather.c: Rain_InitVars, Thunderstorm via Rain, Shade_InitVars):
-- the field palettes are darkened by the same floor(13v/16) table, rain or not.  SHADE (11) has no particles at all, only this light, and
-- it applies in a map of any type: MAP_G04_N04, the ten-years-ago meadow, is an INDOOR map with header weather 11.
local GAMMA3_WEATHER = { [3] = true, [5] = true, [11] = true, [13] = true }   -- 13 DOWNPOUR (Cerulean)
local function screenWeather()
  local G = package.loaded["src.core.Game"]
  return type(G) == "table" and G.save and tonumber(G.save.gen3WeatherActive) or nil
end
DayNight.screenWeather = screenWeather

function DayNight.stageForMap(data, mapId)
  local maps = data and data.maps
  local def = maps and maps[mapId]
  if def and def.renderOnly and def.stripOf and maps[def.stripOf] then
    def = maps[def.stripOf]
  end
  if not def or UNTINTED_MAP_TYPES[def.mapType] then return nil end
  local stage = DayNight.currentStage()
  if stage == "day" then return nil end
  return stage
end

-- The renderer's lighting key: the day/night stage (nil = untinted), plus
-- "+rain" while the screen's weather darkens the field (rain, thunderstorm, shade).
function DayNight.lightingKey(data, mapId)
  local stage = DayNight.stageForMap(data, mapId)
  if GAMMA3_WEATHER[screenWeather()] then
    return (stage or "day") .. "+rain"
  end
  return stage
end

local function splitKey(key)
  if not key then return nil, false end
  local stage, rain = key:match("^([%a]+)(%+rain)$")
  if stage then return stage, true end
  return key, false
end
DayNight.splitKey = splitKey

-- 8-bit colour through the hardware's 5-bit channel, halved unless kept.
-- A kept channel is left exactly as imported.
local function channel(value, keep)
  if keep then return tonumber(value) or 0 end
  local n = math.floor((tonumber(value or 0) * 31) / 255 + 0.5)
  return math.floor((math.floor(n / 2) * 255) / 31 + 0.5)
end

-- A palette transform for Gen3Tiles, or nil for an untinted stage.
local function gamma3(value)
  local n = math.floor((tonumber(value or 0) * 31) / 255 + 0.5)
  return math.floor((math.floor(n * 13 / 16) * 255) / 31 + 0.5)
end

function DayNight.paletteTransform(key)
  local stage, rain = splitKey(key)
  local keep = KEEP[stage]
  if not keep and not rain then return nil end
  return function(color)
    local r, g, b = color[1], color[2], color[3]
    if rain then r, g, b = gamma3(r), gamma3(g), gamma3(b) end
    if keep then
      r, g, b = channel(r, keep.r), channel(g, keep.g), channel(b, keep.b)
    end
    return { r, g, b }
  end
end

-- The same rule as a pixel shader for overworld sprites (OBJ rows).  Only the
-- clock's kept-channel halving: weather gamma darkens the map's BG rows and
-- NOT the sprites (measured against the original in rain and in shade, where
-- NPCs and the player keep their clock-only colours; Phase 10).
local shaders = {}
function DayNight.spriteShader(key)
  local stage = splitKey(key)
  local keep = KEEP[stage]
  if not keep then return nil end
  if shaders[stage] ~= nil then return shaders[stage] or nil end
  local ok, shader = pcall(function()
    local sh = love.graphics.newShader([[
      extern vec3 keepMask;
      vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
        vec4 p = Texel(tex, tc) * color;
        vec3 n = floor(p.rgb * 31.0 + 0.5);
        n = mix(floor(n * 0.5), n, keepMask);
        // n / 31.0 lands on x.5 in 8-bit for some n (20 -> 164.516), and the
        // framebuffer conversion came out one level low (164, not the
        // hardware's 165).  Emit the lattice value itself, nudged a quarter
        // level up so rounding and truncation both give it.
        vec3 k = floor(n * 255.0 / 31.0 + 0.5);
        return vec4((k + 0.25) / 255.0, p.a);
      }
    ]])
    sh:send("keepMask", { keep.r and 1 or 0, keep.g and 1 or 0,
                          keep.b and 1 or 0 })
    return sh
  end)
  shaders[stage] = ok and shader or false
  return shaders[stage] or nil
end

return DayNight
