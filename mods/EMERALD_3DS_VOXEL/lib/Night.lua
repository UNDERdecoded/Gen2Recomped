-- e3ds10: Emerald 3DS's day and night (3ds_daynight.c CtrDayNight_At) and
-- what the voxel frame does with it (ctr_voxel.c): the hour's sun and shade
-- tints and haze over the outdoor world, and from the golden hour to the
-- morning sun the "glow" that lights the buildings' window glass
-- (BuildingGlowEnv, buildings.bin's L8 glass masks), the lamps' lanterns and
-- the pools of light lamps and lit windows throw on the ground in front of
-- them (VoxelSign_EmitNight, windowlights.bin).
--
-- As upstream it is a setting, off by default (settings.txt day_night=0):
-- off, the frame is exactly the daytime one.  On, the clock is the game's
-- own -- the time set on the wall clock (save.gen3Clock), else this device's
-- local time -- and only the outdoors changes.  Nothing here costs the GPU:
-- the tints are the shader's existing uniforms, worked out once a second.

local V = ...

local Night = {}

Night.KEY = "daynight"            -- the mod option: "off" | "clock"

-- minute | sun rgb | shade rgb | haze rgb | haze x | bloom x | daylight | glow
-- (3ds_daynight.c sKeys; the rays' columns are not used here)
local KEYS = {
  { 0,    0.48, 0.60, 0.92,  0.48, 0.60, 0.92,  0.05, 0.08, 0.17,  1.60, 2.00, 0.00, 1.00 },
  { 150,  0.44, 0.56, 0.90,  0.44, 0.56, 0.90,  0.04, 0.07, 0.15,  1.70, 2.10, 0.00, 1.00 },
  { 255,  0.50, 0.61, 0.94,  0.50, 0.61, 0.94,  0.10, 0.12, 0.26,  1.50, 1.80, 0.00, 1.00 },
  { 315,  1.00, 0.78, 0.66,  0.58, 0.62, 0.88,  0.95, 0.60, 0.58,  1.40, 1.50, 0.45, 0.80 },
  { 390,  1.02, 0.88, 0.74,  0.80, 0.84, 0.98,  0.98, 0.80, 0.72,  1.20, 1.25, 0.85, 0.15 },
  { 480,  0.96, 0.985, 1.00, 0.90, 0.95, 1.00,  0.80, 0.90, 1.00,  1.05, 1.05, 0.97, 0.00 },
  { 600,  1.00, 1.00, 1.00,  1.00, 1.00, 1.00,  210 / 255, 230 / 255, 250 / 255,  1.00, 1.00, 1.00, 0.00 },
  { 900,  1.00, 1.00, 1.00,  1.00, 1.00, 1.00,  210 / 255, 230 / 255, 250 / 255,  1.00, 1.00, 1.00, 0.00 },
  { 990,  1.02, 0.94, 0.82,  0.88, 0.92, 1.00,  0.95, 0.86, 0.76,  1.10, 1.15, 0.95, 0.00 },
  { 1050, 1.04, 0.86, 0.62,  0.70, 0.74, 0.98,  1.00, 0.70, 0.48,  1.25, 1.45, 0.75, 0.15 },
  { 1110, 1.00, 0.64, 0.46,  0.66, 0.58, 0.90,  0.95, 0.46, 0.42,  1.45, 1.60, 0.35, 0.55 },
  { 1155, 0.82, 0.52, 0.56,  0.54, 0.55, 0.88,  0.52, 0.32, 0.52,  1.50, 1.70, 0.10, 0.88 },
  { 1200, 0.55, 0.65, 0.96,  0.55, 0.65, 0.96,  0.18, 0.20, 0.40,  1.50, 1.80, 0.00, 0.97 },
  { 1290, 0.48, 0.60, 0.92,  0.48, 0.60, 0.92,  0.05, 0.08, 0.17,  1.60, 2.00, 0.00, 1.00 },
}
Night.KEYS = KEYS
local N = #KEYS
local CH = 13                         -- channels after the minute
local HAZE_CLEAR = { 210 / 255, 230 / 255, 250 / 255 }

-- Fritsch-Carlson tangent of one channel at key i (1-based), the day periodic
local function tangent(i, c)
  local p, n = (i - 2) % N + 1, i % N + 1
  local h0 = KEYS[i][1] - KEYS[p][1]
  local h1 = KEYS[n][1] - KEYS[i][1]
  if h0 <= 0 then h0 = h0 + 1440 end
  if h1 <= 0 then h1 = h1 + 1440 end
  local d0 = (KEYS[i][c + 1] - KEYS[p][c + 1]) / h0
  local d1 = (KEYS[n][c + 1] - KEYS[i][c + 1]) / h1
  if d0 * d1 <= 0 then return 0 end
  local w0, w1 = 2 * h1 + h0, h1 + 2 * h0
  return (w0 + w1) / (w0 / d0 + w1 / d1)
end

-- CtrDayNight_At for a minute of the day (0..1440, fractions allowed):
-- { sun = {r,g,b}, shade = {r,g,b}, haze = {r,g,b} (a multiple of the clear
-- haze), hazeAmount, bloom, daylight, glow }
function Night.at(minute)
  minute = minute % 1440
  local i = 1
  while i < N and KEYS[i + 1][1] <= minute do i = i + 1 end
  local n = i % N + 1
  local h = KEYS[n][1] - KEYS[i][1]
  if h <= 0 then h = h + 1440 end
  local t = (minute - KEYS[i][1]) / h
  local t2, t3 = t * t, t * t * t
  local v = {}
  for c = 1, CH do
    local y0, y1 = KEYS[i][c + 1], KEYS[n][c + 1]
    if y0 == y1 then
      v[c] = y0
    else
      v[c] = (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * h * tangent(i, c)
           + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * h * tangent(n, c)
    end
  end
  return {
    sun = { v[1], v[2], v[3] }, shade = { v[4], v[5], v[6] },
    haze = { v[7] / HAZE_CLEAR[1], v[8] / HAZE_CLEAR[2], v[9] / HAZE_CLEAR[3] },
    hazeAmount = v[10], bloom = v[11], daylight = v[12], glow = v[13], minute = minute,
  }
end

-- ------------------------------------------------------------ the clock --

function Night.enabled()
  local env = os.getenv("E3DS_DAYNIGHT")
  if env == "1" then return true elseif env == "0" then return false end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(Night.KEY)
  return value == "clock"
end

-- The game's time of day in minutes: the wall clock the player set (Emerald's
-- RTC, save.gen3Clock), else this device's local time.  E3DS_MINUTE pins it
-- (tests, screenshots).
function Night.minute()
  local pin = Night.pinned or tonumber(os.getenv("E3DS_MINUTE") or "")
  if pin then return pin % 1440 end
  local okG, Game = pcall(require, "src.core.Game")
  local save = okG and Game and Game.save
  if save and type(save.gen3Clock) == "table" then
    local okC, Clock = pcall(require, "src.ui.Gen3WallClock")
    if okC and Clock and Clock.read then
      local hour, minute = Clock.read(save)
      if hour then return hour * 60 + minute + (tonumber(os.date("%S")) or 0) / 60 end
    end
  end
  local t = os.date("*t")
  return (t.hour or 12) * 60 + (t.min or 0) + (t.sec or 0) / 60
end

-- The light of this moment, or nil when the setting is off.  Worked out at
-- most once a second (the clock moves once a second, as upstream's at 1X).
local cache = { at = -1, light = nil, on = nil }
function Night.light()
  if not Night.enabled() then cache.on = false return nil end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  if cache.on and now - cache.at < 1 and cache.light then return cache.light end
  cache.at, cache.on = now, true
  cache.light = Night.at(Night.minute())
  return cache.light
end

function Night.reset() cache = { at = -1, light = nil, on = nil } end

-- the lamps' and windows' colours (ctr_voxel.c)
Night.WINDOW_GLOW = { 1.0, 196 / 255, 84 / 255 }          -- VOXEL_WINDOW_GLOW_COLOUR
Night.LAMP_GLASS = { 1.0, 191 / 255, 107 / 255 }          -- LampTexEnv glass, alpha strength x 220/255
Night.POOL_GAIN = 0.5                                     -- VOXEL_LAMP_POOL_GAIN
Night.POOL_RGB = { 1.0, 150 / 255, 60 / 255 }             -- the pools' warm light, x strength x gain
Night.GLOW_MIN = 1 / 255                                  -- VOXEL_GLOW_MIN

return Night
