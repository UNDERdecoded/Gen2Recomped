-- e3ds22: the sun's light on the field and in the air (Emerald 3DS 3410f93   -- e3ds22
-- ctr_voxel.c: MakeDapple / DappleFrame / DappleUniforms / DapplesOn, the sun
-- rays MakeRays / MakeRayFan / DrawRays, the dust MakeMotes / DrawMotes with
-- the cave's still air (sCaveAir, VOXEL_CAVE_DUST_*), BaseLightFor / FogLight /
-- CaveLight / LightFor's dapple, ray and mote terms; 3ds_daynight.c sKeys'
-- ray columns, RayGeometry / MoonRays).
--
--  * dapples: soft patches of light and shade, as under broken cloud or a
--    canopy, laid over the whole world from above along the sun and drifting
--    slowly the way the shadows fall (one small tileable texture made once;
--    the world's shader multiplies the light by it).  None under the ground,
--    indoors, in rain or sand; weaker in shade, snow, ash and fog; they fade
--    with the hour's daylight.
--  * sun rays: faint warm shafts falling from the sun's corner of the picture
--    (the top left), the dapple pattern stretched into lines; with DAY/NIGHT on
--    CLOCK the fan follows the sun along the top edge and at night becomes the
--    moon's faint blue glow from the top right.
--  * dust: a few specks of light drifting in the sunlit air round the player;
--    under the ground the cave's still air - fewer, paler, hardly moving, gone
--    into the dark a few tiles from the player (only with CAVE VEIL on).
--
-- Upstream has no option for any of these (always on with the voxel world);
-- env A/B switches: E3DS_DAPPLE22=0, E3DS_RAYS22=0, E3DS_MOTES22=0.

local V = ...

local LightFx = {}
local floor, sqrt, sin, cos, atan2 = math.floor, math.sqrt, math.sin, math.cos, math.atan2 or math.atan
local max, min, abs = math.max, math.min, math.abs

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end
local function on(name) return os.getenv(name) ~= "0" end

-- ------------------------------------------------------------ the light --

-- BaseLightFor / FogLight / CaveLight: { dLow, dHigh, rays, motes } for the
-- weather class (lib/Weather3D.lua's), its amount and fog density
LightFx.CLEAR = { dLow = 0.96, dHigh = 1.04, rays = 0.11, motes = 0.85 }
LightFx.WEATHER = {
  sun = { dLow = 0.94, dHigh = 1.07, rays = 0.14, motes = 1.00 },
  rain = { dLow = 1, dHigh = 1, rays = 0, motes = 0 },
  sand = { dLow = 1, dHigh = 1, rays = 0, motes = 0 },          -- mixed in by the amount
  ash = { dLow = 0.96, dHigh = 1.01, rays = 0, motes = 0 },     -- mixed in by the amount
  fog = { dLow = 0.95, dHigh = 1.02, rays = 0, motes = 0 },     -- mixed in by the density
  particles = { dLow = 0.92, dHigh = 1.03, rays = 0, motes = 0 },
  shade = { dLow = 0.92, dHigh = 1.03, rays = 0, motes = 0.40 },
}
LightFx.CAVE_DUST = 0.80                                          -- VOXEL_CAVE_DUST

local function mixL(a, b, t)
  return { dLow = a.dLow + (b.dLow - a.dLow) * t, dHigh = a.dHigh + (b.dHigh - a.dHigh) * t,
           rays = a.rays + (b.rays - a.rays) * t, motes = a.motes + (b.motes - a.motes) * t }
end

-- the outdoor light's terms for the weather `w` ({ class, amount, fog } or nil)
function LightFx.base(w)
  local c = w and w.class or "clear"
  local clear = LightFx.CLEAR
  local p = LightFx.WEATHER[c]
  if not p then return mixL(clear, clear, 0) end
  if c == "sand" or c == "ash" then return mixL(clear, p, clamp(w.amount or 0, 0, 1)) end
  if c == "fog" then return mixL(clear, p, clamp(w.fog or 0, 0, 1)) end
  return mixL(p, p, 0)
end

-- the cave's: no sun, the still air's dust (CaveLight), less as a fog cave's
-- fog comes in (FogLight(cave) mixed by the density)
function LightFx.caveBase(veilOn, caveFog)
  local dust = veilOn and LightFx.CAVE_DUST or 0
  return { dLow = 1, dHigh = 1, rays = 0, motes = dust * (1 - clamp(caveFog or 0, 0, 1)) }
end

-- ------------------------------------------------- the hour's ray columns --

-- 3ds_daynight.c sKeys' last four columns: rays | ray rgb (minutes as
-- lib/Night.lua's KEYS)
local RAYKEYS = {
  { 0,    0.00, 1.00, 1.00, 1.00 }, { 150,  0.00, 1.00, 1.00, 1.00 }, { 255,  0.00, 1.00, 1.00, 1.00 },
  { 315,  1.10, 1.00, 0.80, 0.66 }, { 390,  1.50, 1.00, 0.88, 0.72 }, { 480,  1.10, 0.96, 0.98, 1.00 },
  { 600,  0.90, 1.00, 1.00, 1.00 }, { 900,  0.90, 1.00, 1.00, 1.00 }, { 990,  1.15, 1.00, 0.93, 0.78 },
  { 1050, 1.70, 1.00, 0.82, 0.55 }, { 1110, 1.60, 1.00, 0.66, 0.48 }, { 1155, 0.50, 1.00, 0.58, 0.52 },
  { 1200, 0.00, 1.00, 1.00, 1.00 }, { 1290, 0.00, 1.00, 1.00, 1.00 },
}
LightFx.RAYKEYS = RAYKEYS
local NK = #RAYKEYS

local function tangent(i, c)
  local p, n = (i - 2) % NK + 1, i % NK + 1
  local h0, h1 = RAYKEYS[i][1] - RAYKEYS[p][1], RAYKEYS[n][1] - RAYKEYS[i][1]
  if h0 <= 0 then h0 = h0 + 1440 end
  if h1 <= 0 then h1 = h1 + 1440 end
  local d0 = (RAYKEYS[i][c + 1] - RAYKEYS[p][c + 1]) / h0
  local d1 = (RAYKEYS[n][c + 1] - RAYKEYS[i][c + 1]) / h1
  if d0 * d1 <= 0 then return 0 end
  local w0, w1 = 2 * h1 + h0, h1 + 2 * h0
  return (w0 + w1) / (w0 / d0 + w1 / d1)
end

local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end

local RAY_PITCH = 40 * math.pi / 180                              -- CTR_DAYNIGHT_RAY_PITCH
local MOON_DX, MOON_DZ = -0.85, 0.55                              -- CTR_DAYNIGHT_MOON_DX / DZ

-- MoonAmount: 0 from 04:00 to 20:15
function LightFx.moonAmount(minute)
  if minute < 240 then return 1 - smooth((minute - 150) / 90) end
  if minute >= 1200 then return smooth((minute - 1215) / 90) end
  return 0
end

-- CtrDayNight_At's ray terms for a minute: { rays, rgb, rayX, rayAngle (deg),
-- rayWidth, rayLength, moonRays }
function LightFx.rayCycle(minute)
  minute = minute % 1440
  local i = 1
  while i < NK and RAYKEYS[i + 1][1] <= minute do i = i + 1 end
  local n = i % NK + 1
  local h = RAYKEYS[n][1] - RAYKEYS[i][1]
  if h <= 0 then h = h + 1440 end
  local t = (minute - RAYKEYS[i][1]) / h
  local t2, t3 = t * t, t * t * t
  local v = {}
  for c = 1, 4 do
    local y0, y1 = RAYKEYS[i][c + 1], RAYKEYS[n][c + 1]
    if y0 == y1 then v[c] = y0 else
      v[c] = (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * h * tangent(i, c)
           + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * h * tangent(n, c)
    end
  end
  local out = { rays = v[1], rgb = { v[2], v[3], v[4] }, moonRays = 0 }
  -- RayGeometry: the sun's bounded path (SunPath), east at 04:00, west at 20:00
  local progress = clamp((minute - 240) / 960, 0, 1)
  local alt = sin(progress * math.pi)
  local dx = -1.35 * cos(progress * math.pi)
  local dz = 0.35 + 0.20 * alt
  local down = cos(RAY_PITCH) + dz * sin(RAY_PITCH)
  out.rayX = 0.5 - dx * 0.38
  out.rayAngle = atan2(dx, down) * 180 / math.pi
  out.rayWidth = 1 + 0.40 * alt * alt * alt
  out.rayLength = 1.20 - 0.45 * alt
  -- MoonRays: inside the sun's dark stretch only
  if not (minute >= 240 and minute < 1200) then
    out.moonRays = LightFx.moonAmount(minute) * 2.60
    out.rayX = 1.0
    out.rayAngle = atan2(MOON_DX, MOON_DZ * sin(RAY_PITCH)) * 180 / math.pi
    out.rayWidth, out.rayLength = 0.90, 1.60
    out.rgb = { 0.30, 0.52, 1.00 }
  end
  return out
end

-- LightFor's hour: dapples and the sun's dust by the daylight, the rays by the
-- keys' curve plus the moon's (none of the hour under the ground). `night` is
-- lib/Night.lua's light (nil = no cycle: every multiple 1, the corner fan).
function LightFx.lightFor(base, night, under, neutral)
  local l = { dLow = base.dLow, dHigh = base.dHigh, rays = base.rays, motes = base.motes }
  local cyc = nil
  if night and not under then
    local day = night.daylight or 1
    cyc = LightFx.rayCycle(night.minute or 600)
    l.rays = clamp(l.rays * (cyc.rays + cyc.moonRays), 0, 1)
    l.motes = l.motes * day
    l.dLow = 1 + (l.dLow - 1) * day
    l.dHigh = 1 + (l.dHigh - 1) * day
  end
  -- the swoop's neutral light: no dapples, rays or dust (LightMix to plain)
  local k = clamp(neutral or 0, 0, 1)
  if k > 0 then
    l.dLow, l.dHigh = l.dLow + (1 - l.dLow) * k, l.dHigh + (1 - l.dHigh) * k
    l.rays, l.motes = l.rays * (1 - k), l.motes * (1 - k)
  end
  l.cycle = cyc
  return l
end

-- ------------------------------------------------------------- dapples --

LightFx.DIM, LightFx.PERIOD, LightFx.STRETCH, LightFx.DRIFT = 128, 24.0, 0.70, 0.25   -- VOXEL_DAPPLE_*
LightFx.SUN_DX, LightFx.SUN_DZ = 0.85, 0.55                                         -- VOXEL_SUN_DX / DZ

local function u32(v) return v % 4294967296 end
local function mul32(a, b)                                        -- (a * b) mod 2^32, exact in doubles
  local ah, al = floor(a / 65536), a % 65536
  return u32((u32(ah * b) * 65536) % 4294967296 + al * b)
end
local okBit, bitlib = pcall(require, "bit")                       -- LuaJIT's (the phone's too)
local function xor32(a, b)
  if okBit and bitlib then
    local r = bitlib.bxor(a, b)
    return r < 0 and r + 4294967296 or r
  end
  local r, bit = 0, 1
  for _ = 1, 32 do
    local x, y = a % 2, b % 2
    if x ~= y then r = r + bit end
    a, b, bit = (a - x) / 2, (b - y) / 2, bit * 2
  end
  return r
end

-- DappleLattice / Quintic / DappleNoise
function LightFx.lattice(x, y, period, seed)
  local h = u32(mul32(x % period, 374761393) + mul32(y % period, 668265263) + mul32(seed, 2246822519))
  h = mul32(xor32(h, floor(h / 8192)), 1274126177)
  h = xor32(h, floor(h / 65536))
  return (h % 65536) / 65535
end
local function quintic(t) return t * t * t * (t * (t * 6 - 15) + 10) end
function LightFx.noise(u, v, period, seed)
  local x, y = floor(u), floor(v)
  local fx, fy = quintic(u - x), quintic(v - y)
  local L = LightFx.lattice
  local a, b = L(x, y, period, seed), L(x + 1, y, period, seed)
  local c, d = L(x, y + 1, period, seed), L(x + 1, y + 1, period, seed)
  local top, bottom = a + (b - a) * fx, c + (d - c) * fx
  return top + (bottom - top) * fy
end

-- MakeDapple's texel (x, y): three octaves, a soft threshold, 0..255
local OCT = { { 3, 1.0 }, { 6, 0.5 }, { 12, 0.2 } }
function LightFx.texel(x, y)
  local n, total = 0, 0
  for o = 1, 3 do
    local scale = OCT[o][1] / LightFx.DIM
    n = n + OCT[o][2] * LightFx.noise(x * scale, y * scale, OCT[o][1], o)
    total = total + OCT[o][2]
  end
  local t = clamp((n / total - 0.40) / 0.20, 0, 1)
  return floor(t * t * (3 - 2 * t) * 255 + 0.5)
end

local dappleImage = nil
function LightFx.image()
  if dappleImage == nil then
    local ok, made = pcall(function()
      local D = LightFx.DIM
      local d = love.image.newImageData(D, D)
      for y = 0, D - 1 do
        for x = 0, D - 1 do
          local g = LightFx.texel(x, y) / 255
          d:setPixel(x, y, g, g, g, 1)
        end
      end
      local img = love.graphics.newImage(d)
      img:setFilter("linear", "linear")
      img:setWrap("repeat", "repeat")
      return img
    end)
    dappleImage = ok and made or false
    if not ok then V.log("dapples failed: %s", tostring(made)) end
  end
  return dappleImage or nil
end

-- the pattern anchored in the world: a map crossing moves the current map's
-- origin, the pattern must not move with it (sDappleAnchorX/Z)
local anchor = { x = 0, z = 0, cur = nil, offsets = {} }
LightFx.anchorState = anchor
local function idOf(inst)
  local m = inst and inst.map
  return m and ((m.def and m.def.id) or m.id) or inst
end
function LightFx.anchor(list)
  local cur = list and list[1] and idOf(list[1].inst)
  if cur ~= nil and anchor.cur ~= nil and cur ~= anchor.cur then
    local o = anchor.offsets[cur]
    if o then anchor.x, anchor.z = anchor.x + o[1], anchor.z + o[2] end
  end
  anchor.cur = cur
  anchor.offsets = {}
  for k = 2, #(list or {}) do
    local e = list[k]
    anchor.offsets[idOf(e.inst)] = { e.ox or 0, e.oy or 0 }
  end
  return anchor.x, anchor.z
end

-- DappleFrame + DappleUniforms for world coordinates: u = U.xyz . world + U.w
function LightFx.dappleUV(seconds, ax, az)
  local dx, dz = LightFx.SUN_DX, LightFx.SUN_DZ
  local len = sqrt(dx * dx + dz * dz)
  local c, s = dx / len, dz / len
  local su, sv = 1 / LightFx.PERIOD, 1 / (LightFx.PERIOD * LightFx.STRETCH)
  local drift = (seconds * LightFx.DRIFT) % LightFx.PERIOD
  local u0 = (c * ax + s * az - drift) * su
  local v0 = (c * az - s * ax) * sv
  return { c * su, (c * dx + s * dz) * su, s * su, u0 - floor(u0) },
         { -s * sv, (c * dz - s * dx) * sv, c * sv, v0 - floor(v0) }
end

-- the current frame's terms (LightFx.begin), read by drawAir and the harness
LightFx.now = { dapples = false, rays = 0, motes = 0, cave = false, drawnMotes = 0, drawnRays = 0, ms = 0 }

-- after sceneBegin: the dapples on (or not) for this frame's world.
-- f = { outdoor, under, weather (Weather3D state or nil), night (Night.light()),
--       neutral, caveVeil (bool), caveFog, list }
function LightFx.begin(sh, f)
  local now = LightFx.now
  now.dapples, now.rays, now.motes, now.cave, now.drawnMotes, now.drawnRays = false, 0, 0, false, 0, 0
  if not f.battle26 then LightFx.fieldWeather26 = f.weather end      -- e3ds26: the battle's scene takes the field's weather
  local ax, az = LightFx.anchor(f.list)
  local l
  if f.under then l = LightFx.caveBase(f.caveVeil, f.caveFog)
  elseif f.outdoor then l = LightFx.base(f.weather)
  else return now end
  l = LightFx.lightFor(l, f.night, f.under, f.neutral)
  now.light, now.cave = l, f.under and true or false
  now.rays = on("E3DS_RAYS22") and l.rays or 0
  now.motes = on("E3DS_MOTES22") and l.motes or 0
  now.seconds = love.timer and love.timer.getTime() or 0
  now.ax, now.az = ax, az
  if on("E3DS_DAPPLE22") and l.dHigh - l.dLow > 0.01 then         -- DapplesOn
    local img = LightFx.image()
    if img then
      local U, Vv = LightFx.dappleUV(now.seconds, ax, az)
      sh:send("dappleTex", img)
      sh:send("dappleU", U)
      sh:send("dappleV", Vv)
      sh:send("dappleK", { l.dLow, l.dHigh })
      sh:send("dappleOn", 1)
      now.dapples = true
    end
  end
  return now
end

-- e3ds26: the battle's scene (lib/Battle.lua) is drawn as upstream draws it,
-- through CtrVoxel_Draw, whose DapplesOn has no battle test: the field's
-- dapples on the battle's ground, in the field's light (its cave, weather,
-- hour).  Rays and dust are not drawn there (no drawAir).  E3DS_BDAPPLE26=0.
function LightFx.battle(sh, cur, list)                               -- e3ds26
  if not on("E3DS_BDAPPLE26") then return end
  local Cave = V.require("Cave")
  local R = V.require("Render")
  local def = cur.map and cur.map.def
  local caveType = Cave.enabled() and Cave.isCaveType(def)
  local under = caveType and Cave.underground(def, cur.layout) or false
  local outdoor = cur.outdoor or (caveType and not under) or false
  LightFx.begin(sh, { outdoor = outdoor, under = under, weather = LightFx.fieldWeather26, night = R.light,
    neutral = 0, caveVeil = Cave.veilOn(), caveFog = R.caveFogNow, list = list, battle26 = true })
end

-- --------------------------------------------------------------- motes --

LightFx.MOTES, LightFx.MOTE_HALF_X, LightFx.MOTE_HALF_Z = 32, 11.0, 9.0
LightFx.MOTE_LOW, LightFx.MOTE_HIGH, LightFx.MOTE_SIZE, LightFx.MOTE_WIND = 0.3, 2.6, 0.10, 0.35
LightFx.MOTE_RGB = { 1.0, 0xF4 / 255, 0xD8 / 255 }               -- VOXEL_MOTE_COLOUR (warm white)
LightFx.DUST = { count = 20, halfX = 8.0, halfZ = 7.0, reach = 7.0, drift = 0.05, wander = 0.40, size = 0.12,
                 rgb = { 0xF2 / 255, 0xE8 / 255, 0xD8 / 255 } }  -- VOXEL_CAVE_DUST_*

-- MoteRandom
function LightFx.moteRandom(i, salt)
  local h = xor32(mul32(i, 2654435761), mul32(salt, 2246822519))
  h = mul32(xor32(h, floor(h / 32768)), 2246822519)
  h = xor32(h, floor(h / 8192))
  return (h % 65536) / 65535
end
local function wrap(v, size) return v - floor(v / size) * size end

-- the specks at `seconds` round the target (tx, ty, tz): { x, y, z, glint }
local PERIOD = { 40, 45, 48, 60, 72, 75, 80, 90 }
local rnd = {}
function LightFx.motes(seconds, tx, ty, tz, air, ax, az, out)   -- out: a table to reuse (the phone's GC)
  seconds = seconds % 3600
  ax, az = ax or 0, az or 0
  local D = LightFx.DUST
  local R = LightFx.moteRandom
  local ox, oz = floor(tx), floor(tz)
  local dx, dz = LightFx.SUN_DX, LightFx.SUN_DZ
  local len = sqrt(dx * dx + dz * dz)
  local wind = air and D.drift or LightFx.MOTE_WIND
  local windX, windZ = dx / len * wind, dz / len * wind
  local halfX = air and D.halfX or LightFx.MOTE_HALF_X
  local halfZ = air and D.halfZ or LightFx.MOTE_HALF_Z
  local count = air and D.count or LightFx.MOTES
  local fracX, fracZ = tx - ox, tz - oz
  out = out or {}
  for k = #out, count + 1, -1 do out[k] = nil end
  for i = 0, count - 1 do
    local r = rnd[i]
    if not r then r = { R(i, 1), R(i, 2), R(i, 3), R(i, 4), R(i, 5), R(i, 6) }; rnd[i] = r end
    local phase = r[1] * 6.2832
    local wx = r[2] * 64 + seconds * windX * (0.6 + 0.8 * r[3])
    local wz = r[4] * 64 + seconds * windZ * (0.6 + 0.8 * r[3])
    if air then
      local wanderX, wanderZ = 6.2832 / PERIOD[i % 8 + 1], 6.2832 / PERIOD[(i * 3 + 5) % 8 + 1]
      wx = wx + D.wander * sin(seconds * wanderX + phase)
      wz = wz + D.wander * sin(seconds * wanderZ + phase * 1.7)
    end
    local x = wrap(wx - (ox + ax) + halfX, 2 * halfX) - halfX
    local z = wrap(wz - (oz + az) + halfZ, 2 * halfZ) - halfZ
    local y = ty + LightFx.MOTE_LOW + (LightFx.MOTE_HIGH - LightFx.MOTE_LOW) * r[5]
            + (air and 0.10 * sin(seconds * 0.2618 + phase) or 0.15 * sin(seconds * 0.7 + phase))
    local glint
    if air then
      local reach = 1 - sqrt((x - fracX) * (x - fracX) + (z - fracZ) * (z - fracZ)) / D.reach
      reach = reach <= 0 and 0 or reach * reach * (3 - 2 * reach)
      glint = (0.60 + 0.40 * sin(seconds * (0.5 + 0.4 * r[6]) + phase * 2)) * reach
    else
      glint = 0.55 + 0.45 * sin(seconds * (1.1 + r[6]) + phase * 2)
    end
    local o = out[i + 1]
    if o then o[1], o[2], o[3], o[4] = ox + x, y, oz + z, glint else out[i + 1] = { ox + x, y, oz + z, glint } end
  end
  return out
end

local moteMesh, white
local moteList, moteVerts = nil, {}                               -- reused each frame
local function whiteImage()
  if not white then
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 1, 1, 1, 1)
    white = love.graphics.newImage(d)
  end
  return white
end

-- DrawMotes with the world's shader (silhouette mode, the vertex alpha):
-- small soft diamonds facing the camera, added, depth tested, never written
function LightFx.drawMotes(sh, view, tx, ty, tz)
  local now = LightFx.now
  if (now.motes or 0) <= 0.005 then return 0 end
  local air = now.cave
  local list = LightFx.motes(now.seconds or 0, tx, ty, tz, air, now.ax, now.az, moteList)
  moteList = list
  local size = air and LightFx.DUST.size or LightFx.MOTE_SIZE
  local rx, ry, rz = view[1] * size, view[2] * size, view[3] * size
  local ux, uy, uz = view[5] * size, view[6] * size, view[7] * size
  local verts, n = moteVerts, 0
  local function put(k, x, y, z, a)
    local v = verts[k]
    if not v then v = { 0, 0, 0, 0.5, 0.5, 1, 1, 1, 0 }; verts[k] = v end
    v[1], v[2], v[3], v[9] = x, y, z, a
  end
  local function tri(x, y, z, g, ax, ay, az, bx, by, bz)
    put(n + 1, x, y, z, g)
    put(n + 2, x + ax, y + ay, z + az, 0)
    put(n + 3, x + bx, y + by, z + bz, 0)
    n = n + 3
  end
  local drawn = 0
  for _, m in ipairs(list) do
    local g = clamp(m[4], 0, 1)
    if g > 0.004 then
      local x, y, z = m[1], m[2], m[3]
      tri(x, y, z, g, ux, uy, uz, rx, ry, rz)
      tri(x, y, z, g, rx, ry, rz, -ux, -uy, -uz)
      tri(x, y, z, g, -ux, -uy, -uz, -rx, -ry, -rz)
      tri(x, y, z, g, -rx, -ry, -rz, ux, uy, uz)
      drawn = drawn + 1
    end
  end
  if n == 0 then return 0 end
  if not moteMesh then
    local okM, made = pcall(love.graphics.newMesh, {
      { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } },
      LightFx.MOTES * 12, "triangles", "stream")
    if not okM then return 0 end
    moteMesh = made
    moteMesh:setTexture(whiteImage())
  end
  moteMesh:setVertices(verts)
  moteMesh:setDrawRange(1, n)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("add")
  sh:send("model", "row", { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 })
  sh:send("silhouette", 1)
  sh:send("vertexAlpha", 1)
  local c = air and LightFx.DUST.rgb or LightFx.MOTE_RGB
  sh:send("flatColor", { c[1], c[2], c[3], clamp(now.motes, 0, 1) })
  love.graphics.draw(moteMesh)
  sh:send("vertexAlpha", 0)
  sh:send("silhouette", 0)
  love.graphics.setDepthMode("lequal", true)
  love.graphics.setBlendMode("replace")
  return drawn
end

-- ---------------------------------------------------------------- rays --

LightFx.RAY = { cols = 8, rows = 5, reach = 0.65, angle = 35, across = 260, along = 4000, drift = 0.012,
                moonDrift = 0.5, rgb = { 1.0, 0xF0 / 255, 0xD0 / 255 } }   -- VOXEL_RAY_* (colour 0xFFD0F0FF)
LightFx.FAN = { spokes = 10, rings = 5, unit = 100, reach = 0.58, half = 60, rise = 0.03 }   -- VOXEL_RAYFAN_*

-- the picture in the 3DS's pixels: 240 high, as wide as the canvas' aspect
local function gameSize(w, h) return 240 * w / h, 240 end

-- RayStrength: from the top-left corner, gone at 0.65 of the diagonal
function LightFx.rayStrength(x, y, W, H)
  local dx, dy = x * W, (1 - y) * H
  local s = 1 - sqrt(dx * dx + dy * dy) / (sqrt(W * W + H * H) * LightFx.RAY.reach)
  return s <= 0 and 0 or s * s
end

-- RayFanVertex's strength
function LightFx.fanStrength(radius, phase, reach, half)
  local along, t = 1 - radius / reach, 1 - abs(phase) / half
  if along <= 0 or t <= 0 then return 0 end
  return along * along * (t * t * (3 - 2 * t))
end

-- the corner fan (MakeRays): { x, y, strength } in screen units (y up), the
-- cells with no light left out
function LightFx.cornerMesh(W, H)
  local R, out = LightFx.RAY, {}
  local corner = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 0 }, { 1, 1 }, { 0, 1 } }
  for row = 0, R.rows - 1 do
    for col = 0, R.cols - 1 do
      local x0, x1, y0, y1 = col / R.cols, (col + 1) / R.cols, row / R.rows, (row + 1) / R.rows
      local S = LightFx.rayStrength
      if S(x0, y0, W, H) > 0 or S(x1, y0, W, H) > 0 or S(x0, y1, W, H) > 0 or S(x1, y1, W, H) > 0 then
        for k = 1, 6 do
          local x, y = corner[k][1] == 1 and x1 or x0, corner[k][2] == 1 and y1 or y0
          out[#out + 1] = { x, y, S(x, y, W, H) }
        end
      end
    end
  end
  return out
end

-- the timed fan (MakeRayFan): { lx, ly, strength } in mesh units, axis down
function LightFx.fanMesh(W, H)
  local F, out = LightFx.FAN, {}
  local reach = sqrt(W * W + H * H) * F.reach / F.unit
  local half = F.half * math.pi / 180
  local function v(r, p) out[#out + 1] = { r * sin(p), -r * cos(p), LightFx.fanStrength(r, p, reach, half) } end
  for ring = 0, F.rings - 1 do
    local r0, r1 = reach * ring / F.rings, reach * (ring + 1) / F.rings
    for spoke = 0, F.spokes - 1 do
      local p0 = -half + 2 * half * spoke / F.spokes
      local p1 = -half + 2 * half * (spoke + 1) / F.spokes
      if ring == 0 then
        v(0, 0); v(r1, p0); v(r1, p1)
      else
        v(r0, p0); v(r1, p0); v(r1, p1); v(r0, p0); v(r1, p1); v(r0, p1)
      end
    end
  end
  return out
end

local RAY_SHADER = [[
varying vec2 vPat;
varying float vS;
#ifdef VERTEX
uniform vec4 patU;
uniform vec4 patV;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vPat = vec2(dot(patU.xy, VertexTexCoord.xy) + patU.w, dot(patV.xy, VertexTexCoord.xy) + patV.w);
  vS = VertexColor.r;
  return transform_projection * vertex_position;
}
#endif
#ifdef PIXEL
uniform vec4 rayRgb;      // colour, the light's strength
uniform float moonOn;     // 1 = the moon's: no pattern, the fan's fall-off squared
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  float L = Texel(tex, vPat).r;
  float a = moonOn > 0.5 ? vS * vS : (1.0 - L) * vS;
  return vec4(rayRgb.rgb, a * rayRgb.a);
}
#endif
]]

local rayShader, rayMesh, rayKey = nil, nil, nil
local function getRayShader(compat)
  if rayShader == nil then
    local ok, made = pcall(love.graphics.newShader, compat and compat(RAY_SHADER) or RAY_SHADER)
    rayShader = ok and made or false
    if not ok then V.log("rays shader failed: %s", tostring(made)) end
  end
  return rayShader or nil
end

-- the vertices for this frame's rays in canvas pixels: { px, py, u, v, s }
-- (u, v = the pattern's local coordinates), and whether they are the timed fan
function LightFx.rayVertices(w, h, cyc)
  local W, H = gameSize(w, h)
  local out = {}
  if cyc and (cyc.rayWidth or 0) > 0 then
    local F = LightFx.FAN
    local turn = (cyc.rayAngle or 0) * math.pi / 180
    local c, s = cos(turn), sin(turn)
    local unitX, unitY = F.unit / W, F.unit / H
    for _, m in ipairs(LightFx.fanMesh(W, H)) do
      local lx, ly = m[1], m[2]
      local sx = unitX * c * cyc.rayWidth * lx - unitX * s * cyc.rayLength * ly + cyc.rayX
      local sy = unitY * s * cyc.rayWidth * lx + unitY * c * cyc.rayLength * ly + 1 + F.rise
      out[#out + 1] = { sx * w, (1 - sy) * h, lx, ly, m[3] }
    end
    return out, true
  end
  for _, m in ipairs(LightFx.cornerMesh(W, H)) do
    out[#out + 1] = { m[1] * w, (1 - m[2]) * h, m[1] * W, m[2] * H, m[3] }
  end
  return out, false
end

-- DrawRays: over the world and its sprites, added, neither depth tested nor
-- written; the canvas is the world's, in pixels
function LightFx.drawRays(w, h, compat)
  local now = LightFx.now
  local strength = now.rays or 0
  if strength <= 0.005 then return 0 end
  local img = LightFx.image()
  local shader = img and getRayShader(compat)
  if not shader then return 0 end
  local cyc = now.light and now.light.cycle
  local timed = cyc and (cyc.rayWidth or 0) > 0
  local moon = timed and (cyc.moonRays or 0) > 0
  local key = ("%dx%d %s %.1f"):format(w, h, tostring(timed), timed and ((cyc.rayAngle or 0) * 10 + (cyc.rayX or 0) * 1000 + (cyc.rayWidth or 0) * 7 + (cyc.rayLength or 0) * 3) or 0)
  if key ~= rayKey then
    local verts = LightFx.rayVertices(w, h, cyc)
    local mv = {}
    for k, v in ipairs(verts) do mv[k] = { v[1], v[2], v[3], v[4], v[5], v[5], v[5], 1 } end
    local okM, made = pcall(love.graphics.newMesh, {
      { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } },
      mv, "triangles", "static")
    if not okM then return 0 end
    rayMesh, rayKey = made, key
    rayMesh:setTexture(img)
  end
  local R = LightFx.RAY
  local drift = ((now.seconds or 0) * R.drift * ((cyc and (cyc.moonRays or 0) > 0) and R.moonDrift or 1)) % 1
  local rgb = R.rgb
  if timed then
    shader:send("patU", { LightFx.FAN.unit / R.across, 0, 0, drift })
    shader:send("patV", { 0, -LightFx.FAN.unit / R.along, 0, 0 })
    local t = cyc.rgb or { 1, 1, 1 }
    rgb = { rgb[1] * clamp(t[1], 0, 1), rgb[2] * clamp(t[2], 0, 1), rgb[3] * clamp(t[3], 0, 1) }
  else
    local a = R.angle * math.pi / 180
    local along, across = { sin(a), -cos(a) }, { cos(a), sin(a) }
    shader:send("patU", { across[1] / R.across, across[2] / R.across, 0, drift })
    shader:send("patV", { along[1] / R.along, along[2] / R.along, 0, 0 })
  end
  shader:send("rayRgb", { rgb[1], rgb[2], rgb[3], clamp(strength, 0, 1) })
  shader:send("moonOn", moon and 1 or 0)
  love.graphics.push("all")
  love.graphics.setShader(shader)
  love.graphics.setDepthMode("always", false)
  love.graphics.setBlendMode("add")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(rayMesh)
  love.graphics.pop()
  return rayMesh:getVertexCount()
end

-- the air, after the fireflies (one hook in Render.drawWorld): the dust with
-- the world's shader, then the rays over everything; the dapples off again
function LightFx.drawAir(sh, view, cam, w, h, compat)
  local now = LightFx.now
  local t0 = love.timer and love.timer.getTime() or 0
  local okM, nM = pcall(LightFx.drawMotes, sh, view, cam.tx, cam.ground, cam.tz)
  now.drawnMotes = okM and nM or 0
  if not okM then V.log("motes failed: %s", tostring(nM)) end
  local okR, nR = pcall(LightFx.drawRays, w, h, compat)
  now.drawnRays = okR and nR or 0
  if not okR then V.log("rays failed: %s", tostring(nR)) end
  sh:send("dappleOn", 0)
  now.ms = ((love.timer and love.timer.getTime() or 0) - t0) * 1000
end

return LightFx
