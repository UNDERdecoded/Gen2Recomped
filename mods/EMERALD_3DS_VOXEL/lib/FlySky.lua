-- lib/FlySky.lua -- e3ds15: Emerald 3DS's Fly sky scene (dev 3410f93), as   -- e3ds15
-- ENHANCED FLYING = FULL plays it between the climb into the cloud and the
-- descent out of it: the player on their Pokemon soaring across the open sky
-- above the deck, the region's wild flyers passing, rarely a legendary.
--   video/overlays.inc  SkySceneLoad / DrawSkyScene and their helpers
--                       (SkyFlyerPath, SkyDrawDeck, SkyPuffTexture, SkyDrawFlocks,
--                       SkySounds, SkyDrawNight, the hour keys), value for value;
--   3ds_fly_sky.c       the game's supply: the natives (Flying type in the wild
--                       tables of the maps flown from and to, no Gyarados), the
--                       weather at both ends (SkyWeatherClass / SkyVicinityClass),
--                       the cries;
--   0089-fly-sky-supply FollowerMon_SkySeat (the rider's seat on the flyer).
-- THE SPRITES.  Upstream's actors are HeartGold / SoulSilver overworld
-- follower sprites from its builder's data pack.  Here they come ONLY from
-- the player's own HeartGold / SoulSilver import (the launcher's
-- gen4_follow_mon cache, read through src/pokewalker/WalkerArt's cache roots
-- at run time); nothing is shipped.  No such import, no scene: the flight
-- stays inside the cloud (CLOUDS).  The rider is the player's own surfing
-- sheet facing west (the import keeps the three seated surf poses; upstream
-- takes the get-on/off pose, which the Gen 3 import drops).
-- e3ds17: CtrFlySky_Arrive (landing in the region's weather) is ported below.
-- Not ported: the 3D slider's parallax (the picture is flat here).
local V = ...
local Night = V.require("Night")
local bit = require("bit")

local FlySky = {}

-- voxel_fly.h
FlySky.ENTER, FlySky.SOAR, FlySky.EXIT = 32, 150, 34
FlySky.FRAMES = FlySky.ENTER + FlySky.SOAR + FlySky.EXIT
-- overlays.inc
local W, H = 240, 160
local FLASH_GAP, NATIVES, FLOCKS, FLOCK_MAX, LEGEND_ODDS = 120, 4, 8, 6, 30
local RAIN_DROPS, PUFFS, BIG_PUFFS, PUFF_DENSE, ASH_FLAKES, MARKS = 90, 9, 3, 3, 48, 26
local FLYER_SCALE, FADE_IN, FADE_OUT, STARS = 2.0, 14, 16, 72
local PUFF_W, PUFF_H, PUFF_SLOTS = 128, 64, 4
FlySky.W, FlySky.H = W, H

-- ── 32-bit unsigned arithmetic ─────────────────────────────────────────────
local TWO32 = 4294967296
local function u32(x) x = x % TWO32 if x < 0 then x = x + TWO32 end return x end
local function mul32(a, b)
  local lo = b % 65536
  local hi = (b - lo) / 65536
  return u32(a * lo + ((a * hi) % 65536) * 65536)
end
local function xs(a, s) return u32(bit.bxor(bit.tobit(a), bit.rshift(bit.tobit(a), s))) end
local function bxor(a, b) return u32(bit.bxor(bit.tobit(a), bit.tobit(b))) end
-- SkyHash
local function hash(a)
  a = xs(u32(a), 16); a = mul32(a, 0x7feb352d); a = xs(a, 15); a = mul32(a, 0x846ca68b)
  return xs(a, 16)
end
FlySky.hash = hash
local function fmod(a, b) return math.fmod(a, b) end
local function smooth(t)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  return t * t * (3 - 2 * t)
end

-- ── the state (sSky) ───────────────────────────────────────────────────────
local s = { loaded = false }
FlySky.state = s

local function random()                                    -- SkyRandom
  s.seed = u32(mul32(s.seed, 1664525) + 1013904223)
  return math.floor(s.seed / 256)
end
local function unit() return (random() % 65536) / 65535 end   -- SkyUnit
FlySky._random, FlySky._unit = random, unit

-- ── the hour's sky (DAY / NIGHT = CLOCK) ───────────────────────────────────
FlySky.HOURS = {
  { 0,    { 8, 12, 34 },    { 18, 26, 60 },    { 40, 52, 94 },    { 72, 82, 112 },   1.0 },
  { 255,  { 14, 18, 50 },   { 40, 42, 94 },    { 96, 80, 132 },   { 112, 106, 142 }, 0.65 },
  { 315,  { 70, 96, 170 },  { 196, 150, 172 }, { 252, 190, 160 }, { 250, 212, 204 }, 0.1 },
  { 390,  { 64, 116, 206 }, { 170, 192, 228 }, { 240, 216, 194 }, { 250, 238, 228 }, 0.0 },
  { 480,  { 58, 118, 212 }, { 132, 182, 236 }, { 196, 222, 246 }, { 240, 246, 254 }, 0.0 },
  { 900,  { 58, 118, 212 }, { 132, 182, 236 }, { 196, 222, 246 }, { 240, 246, 254 }, 0.0 },
  { 990,  { 60, 110, 198 }, { 150, 180, 222 }, { 236, 218, 192 }, { 250, 238, 222 }, 0.0 },
  { 1050, { 60, 92, 172 },  { 200, 172, 162 }, { 252, 198, 132 }, { 252, 216, 172 }, 0.0 },
  { 1110, { 48, 60, 132 },  { 190, 112, 132 }, { 252, 142, 92 },  { 240, 162, 142 }, 0.0 },
  { 1155, { 30, 36, 92 },   { 92, 66, 122 },   { 200, 102, 102 }, { 152, 112, 142 }, 0.3 },
  { 1200, { 16, 22, 62 },   { 36, 44, 98 },    { 72, 76, 132 },   { 92, 98, 132 },   0.7 },
  { 1290, { 8, 12, 34 },    { 18, 26, 60 },    { 40, 52, 94 },    { 72, 82, 112 },   1.0 },
}
local NOON = 5                                             -- SKY_NOON_KEY (4, from 0)

-- SkyHourNow: the hour as multiples of the clear noon's, nil with DAY / NIGHT off
function FlySky.hourAt(minute)
  local keys, noon = FlySky.HOURS, FlySky.HOURS[NOON]
  minute = minute % 1440
  local i = 1
  while i < #keys and minute >= keys[i + 1][1] do i = i + 1 end
  local a, b = keys[i], keys[i + 1] or keys[1]
  local span = (keys[i + 1] and b[1] or 1440) - a[1]
  local t = span > 0 and (minute - a[1]) / span or 0
  local out = { zenith = {}, mid = {}, horizon = {}, deck = {} }
  for c = 1, 3 do
    out.zenith[c] = (a[2][c] + (b[2][c] - a[2][c]) * t) / noon[2][c]
    out.mid[c] = (a[3][c] + (b[3][c] - a[3][c]) * t) / noon[3][c]
    out.horizon[c] = (a[4][c] + (b[4][c] - a[4][c]) * t) / noon[4][c]
    out.deck[c] = (a[5][c] + (b[5][c] - a[5][c]) * t) / noon[5][c]
  end
  out.stars = a[6] + (b[6] - a[6]) * t
  return out
end
local function hourNow()
  if not Night.enabled() then return nil end
  return FlySky.hourAt(Night.minute())
end

-- ── the weather (3ds_fly_sky.c, overlays.inc SkyWeatherPreset) ─────────────
FlySky.CLEAR, FlySky.CLOUDY, FlySky.RAIN, FlySky.STORM, FlySky.SAND, FlySky.ASH, FlySky.DROUGHT = 0, 1, 2, 3, 4, 5, 6
-- pokeemerald's WEATHER_* by number
local WEATHER_CLASS = { [1] = 1, [6] = 1, [9] = 1, [21] = 1, [3] = 2, [5] = 3, [13] = 3, [15] = 3, [20] = 3,
                        [8] = 4, [7] = 5, [12] = 6 }
-- MAPSEC_* by number: Fortree, Route 119; Route 120; Fallarbor, Lavaridge,
-- Route 113, Mt. Chimney; Route 111; Mossdeep, Ever Grande, Sootopolis,
-- Mt. Pyre, Routes 121 and 122
local VICINITY = { [11] = 3, [34] = 3, [35] = 2, [4] = 5, [3] = 5, [28] = 5, [56] = 5, [26] = 4,
                   [13] = 1, [15] = 1, [14] = 1, [65] = 1, [36] = 1, [37] = 1 }
local RANK = { [0] = 0, [1] = 1, [6] = 2, [5] = 3, [4] = 4, [2] = 5, [3] = 6 }
function FlySky.weatherClass(weather) return WEATHER_CLASS[tonumber(weather) or 0] or 0 end
function FlySky.vicinityClass(mapsec) return VICINITY[tonumber(mapsec) or -1] or 0 end
local function stronger(a, b) return (RANK[b] or 0) > (RANK[a] or 0) and b or a end
FlySky.stronger = stronger

-- CtrFlySky_Weather: from = the weather as it is or the region's, to = the
-- destination header's or its region's, the stronger of each
function FlySky.weather(game, fromDef, destDef)
  local save = game and game.save or {}
  local now = tonumber(save.gen3WeatherActive) or tonumber(save.gen3Weather) or tonumber(fromDef and fromDef.weather) or 0
  local from = stronger(FlySky.weatherClass(now), FlySky.vicinityClass(fromDef and fromDef.regionMapSection))
  local to = from
  if destDef then
    to = stronger(FlySky.weatherClass(destDef.weather), FlySky.vicinityClass(destDef.regionMapSection))
  end
  return from, to
end

-- e3ds17: CtrFlySky_Arrive / CtrFlySky_ArriveTick (3ds_fly_sky.c 380-447):
-- after a flight whose sky scene played, the landing shows the region's
-- weather (Fortree's storm, Lavaridge's ash) for 8 seconds on the ground,
-- then the map's own again -- unless the map has weather of its own already.
-- The picture's only: the save's weather (what a battle, a save and the
-- rain counter read) is never touched; this answers the field's weather look
-- (OverworldState:fieldWeather, shadowed on that one state) and is taken off
-- at once when the field is left for anything or the map changes.
FlySky.ARRIVAL_FRAMES = 8 * 60
local WEATHER_OF = { [0] = 0, [1] = 1, [2] = 3, [3] = 5, [4] = 8, [5] = 7, [6] = 12 }   -- sWeatherOf: CLOUDY SUNNY_CLOUDS, RAIN, THUNDERSTORM, SANDSTORM, VOLCANIC_ASH, DROUGHT
local CALM = { [0] = true, [1] = true, [2] = true, [11] = true }   -- NONE, SUNNY_CLOUDS, SUNNY, SHADE
local arrival = nil
FlySky.arrival = function() return arrival end
local function arrivalOff(why)
  if not arrival then return end
  local ow = arrival.ow
  if ow and rawget(ow, "fieldWeather") == arrival.look then ow.fieldWeather = nil end
  V.log("FLY sky: the region's weather (%s) eases back to the map's (%s)", tostring(arrival.name), why)
  arrival = nil
end
FlySky.arriveOff = arrivalOff
function FlySky.arrive(game, ow)
  arrivalOff("a new landing")
  local def = ow and ow.map and ow.map.def
  local save = game and game.save
  if not (def and save and ow.weatherName) then return false end
  local class = FlySky.vicinityClass(def.regionMapSection)
  local weather = WEATHER_OF[class] or 0
  if class == FlySky.CLEAR or weather == 0 then return false end
  local now = tonumber(save.gen3WeatherActive) or tonumber(def.weather) or 0
  if not CALM[now] then return false end                   -- the map has weather of its own already
  local okN, name = pcall(ow.weatherName, ow, weather)
  if not (okN and name) then return false end
  local look = function() return name end
  ow.fieldWeather = look
  arrival = { ow = ow, map = ow.map, left = FlySky.ARRIVAL_FRAMES, name = name, look = look }
  V.log("FLY sky: landed in the region's weather %s (mapsec %s)", tostring(name), tostring(def.regionMapSection))
  return true
end
function FlySky.arriveTick(game)
  if not arrival then return end
  local ow = arrival.ow
  if not game or game.overworld ~= ow or ow.map ~= arrival.map then return arrivalOff("gone elsewhere") end
  local top = game.stack and game.stack.top and game.stack:top()
  if top ~= ow then return arrivalOff("the field left") end
  arrival.left = arrival.left - 1
  if arrival.left <= 0 then arrivalOff("after 8 seconds") end
end

local function rgb(c, r, g, b) c[1], c[2], c[3] = r / 255, g / 255, b / 255 end
function FlySky.preset(class, thickness)
  local w = { zenith = {}, mid = {}, horizon = {}, deckTint = {}, haze = {}, deck = thickness,
              hazeAmount = 0, rain = 0, storm = 0, ash = 0, sand = 0, stars = 0 }
  rgb(w.deckTint, 240, 246, 254); rgb(w.haze, 220, 230, 240)
  if class == 1 then
    rgb(w.zenith, 96, 132, 186); rgb(w.mid, 160, 184, 214); rgb(w.horizon, 206, 214, 226)
    rgb(w.deckTint, 228, 232, 240); w.deck = math.max(thickness, 0.85); w.hazeAmount = 0.3
  elseif class == 2 then
    rgb(w.zenith, 66, 80, 108); rgb(w.mid, 108, 122, 148); rgb(w.horizon, 148, 158, 174)
    rgb(w.deckTint, 186, 192, 204); rgb(w.haze, 150, 158, 172); w.deck = 0.95; w.hazeAmount = 0.45; w.rain = 0.7
  elseif class == 3 then
    rgb(w.zenith, 24, 26, 42); rgb(w.mid, 44, 48, 68); rgb(w.horizon, 70, 74, 92)
    rgb(w.deckTint, 76, 80, 96); rgb(w.haze, 64, 68, 84); w.deck = 1.0; w.hazeAmount = 0.6; w.rain = 1.0; w.storm = 1.0
  elseif class == 4 then
    rgb(w.zenith, 188, 150, 92); rgb(w.mid, 218, 186, 126); rgb(w.horizon, 236, 214, 168)
    rgb(w.deckTint, 226, 196, 136); rgb(w.haze, 218, 184, 120); w.deck = 0.95; w.hazeAmount = 0.85; w.sand = 1.0
  elseif class == 5 then
    rgb(w.zenith, 104, 104, 114); rgb(w.mid, 146, 146, 154); rgb(w.horizon, 178, 178, 184)
    rgb(w.deckTint, 196, 196, 200); rgb(w.haze, 170, 170, 176); w.deck = 0.7; w.hazeAmount = 0.5; w.ash = 1.0
  elseif class == 6 then
    rgb(w.zenith, 236, 166, 104); rgb(w.mid, 248, 206, 146); rgb(w.horizon, 252, 232, 198)
    rgb(w.deckTint, 252, 236, 210); rgb(w.haze, 250, 220, 170); w.deck = 0.4; w.hazeAmount = 0.25
  else
    rgb(w.zenith, 58, 118, 212); rgb(w.mid, 132, 182, 236); rgb(w.horizon, 196, 222, 246)
  end
  return w
end

-- SkyWeatherHour: a weather's sky turned to the hour
local CLARITY = { [0] = 1.0, 0.55, 0.12, 0.0, 0.1, 0.2, 1.0 }
local function turn(c, by) for i = 1, 3 do c[i] = math.min(c[i] * by[i], 1) end end
function FlySky.toHour(w, hour, class)
  turn(w.zenith, hour.zenith); turn(w.mid, hour.mid); turn(w.horizon, hour.horizon)
  turn(w.deckTint, hour.deck); turn(w.haze, hour.mid)
  w.stars = hour.stars * (CLARITY[class] or 1)
end

-- SkyWeatherAt: the blend between the two ends
local blend = { zenith = {}, mid = {}, horizon = {}, deckTint = {}, haze = {} }
local function weatherAt(t)
  local a, b = s.from, s.to
  for _, k in ipairs({ "zenith", "mid", "horizon", "deckTint", "haze" }) do
    for i = 1, 3 do blend[k][i] = a[k][i] + (b[k][i] - a[k][i]) * t end
  end
  for _, k in ipairs({ "deck", "hazeAmount", "rain", "storm", "ash", "sand", "stars" }) do
    blend[k] = a[k] + (b[k] - a[k]) * t
  end
  return blend
end

-- ── the sprites: the player's own HeartGold / SoulSilver import ────────────
FlySky.VERSIONS = { "heartgold", "soulsilver" }
local art                                                  -- { version, prefix, rec, read } / false
function FlySky.forget() art = nil end
-- the follower tables of the first HGSS import found in the launcher's
-- cache roots (WalkerArt's: the portable folder, the chosen game-data
-- folder, LOVE's save directory), or nil
function FlySky.art()
  if art then return art end
  local okA, A = pcall(require, "src.pokewalker.WalkerArt")
  if not (okA and type(A) == "table" and A._read) then return nil end
  local okG, GV = pcall(require, "src.core.GameVersion")
  for _, version in ipairs(FlySky.VERSIONS) do
    local okP, prefix = pcall(function() return okG and GV.cachePrefix(version) end)
    if not (okP and type(prefix) == "string") then prefix = version .. "/" end
    local bytes = A._read(prefix, "data/generated/gen4_follow_mon.lua") -- lint: player cache: sprites from the player's own import, nothing shipped
    if bytes then
      local chunk = (loadstring or load)(bytes, "=" .. version .. "/gen4_follow_mon")
      local ok, rec = pcall(chunk or error)
      if ok and type(rec) == "table" and type(rec.lut) == "table" and type(rec.sheets) == "table" then
        art = { version = version, prefix = prefix, rec = rec, read = A._read }
        return art
      end
    end
  end
  return nil
end

local sheets = {}                                          -- path -> sprite / false, for one scene
-- CtrFlySky_MonSprite: a national-dex species' follower sheet (8 frames: up
-- 0/1, down 2/3, left 4/5, right 6/7), or nil
function FlySky.monSprite(dex, shiny)
  dex = tonumber(dex)
  local a = FlySky.art()
  if not (a and dex and dex >= 1 and dex <= 493) then return nil end
  local okF, F = pcall(require, "src.import.Gen4HgssFollowMon")
  local okI, idx = false, nil
  if okF and F.index then okI, idx = pcall(F.index, a.rec, dex, 0, false) end
  if not okI then idx = a.rec.lut[dex] end
  local sheet = idx and (a.rec.sheets[idx] or a.rec.sheets[tostring(idx)])
  if not sheet then return nil end
  local path = (shiny and sheet.shiny) or sheet.normal
  if not path then return nil end
  if sheets[path] ~= nil then return sheets[path] or nil end
  sheets[path] = false
  local bytes = a.read(a.prefix, path)
  if not bytes then return nil end
  local ok, data = pcall(function() return love.image.newImageData(love.filesystem.newFileData(bytes, path:match("[^/]+$"))) end)
  if not ok or not data then return nil end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  local fw, fh = tonumber(sheet.frameWidth) or 32, tonumber(sheet.frameHeight) or 32
  local spr = { img = img, data = data, fw = fw, fh = fh, horizontal = data:getWidth() >= fw * 8, dex = dex }
  sheets[path] = spr
  return spr
end

local function frameXY(spr, f)
  if spr.horizontal then return f * spr.fw, 0 end
  return 0, f * spr.fh
end

-- FollowerMon_SkySeat: from the frame's opaque box, where the rider sits,
-- from the sprite's centre; 0, -8 when the frame is blank
function FlySky.seat(spr, f)
  local x0, y0 = frameXY(spr, f)
  local bx0, by0, bx1 = spr.fw, spr.fh, -1
  for y = 0, spr.fh - 1 do
    for x = 0, spr.fw - 1 do
      local _, _, _, a = spr.data:getPixel(x0 + x, y0 + y)
      if a > 0 then
        if x < bx0 then bx0 = x end
        if x > bx1 then bx1 = x end
        if y < by0 then by0 = y end
      end
    end
  end
  if bx1 < 0 then return 0, -8 end
  local width = spr.fw
  return math.floor((bx0 + bx1 + 1) / 2) - math.floor(width / 2), by0 + 4 - math.floor(width / 2)
end

-- an actor: two wingbeat frames facing the way of travel
local function actor(spr, first)
  if not spr then return { ok = false } end
  local w, h = spr.img:getDimensions()
  local a = { ok = true, img = spr.img, width = spr.fw, q = {} }
  for k = 0, 1 do
    local x, y = frameXY(spr, first + k)
    a.q[k] = love.graphics.newQuad(x, y, spr.fw, spr.fh, w, h)
  end
  return a
end

-- ── the game's side: species, the natives, the flyer, the rider ────────────
local function monRec(data, species)
  local mons = data and data.pokemon
  if type(mons) ~= "table" or species == nil then return nil end
  local rec = mons[species]
  if type(rec) == "table" then return rec end
  local n = tonumber(species)
  if n then
    for _, r in pairs(mons) do
      if type(r) == "table" and tonumber(r.index) == n then return r end
    end
  end
  return nil
end
FlySky.monRec = monRec

-- Flying in the sky's sense: of the type, not Gyarados
local function isFlying(rec)
  if not rec or rec.id == "GYARADOS" then return false end
  for _, t in ipairs(rec.types or {}) do if t == "FLYING" then return true end end
  return false
end

local function addNatives(data, mapId, out, max)
  local enc = data and data.encounters and data.encounters[mapId]
  if type(enc) ~= "table" then return end
  for _, kind in ipairs({ "grass", "water", "rock", "fish" }) do
    local slots = type(enc[kind]) == "table" and enc[kind].slots
    for _, slot in ipairs(type(slots) == "table" and slots or {}) do
      if #out >= max then return end
      local rec = monRec(data, slot.species)
      if isFlying(rec) then
        local seen = false
        for _, have in ipairs(out) do if have.id == rec.id then seen = true break end end
        if not seen then out[#out + 1] = rec end
      end
    end
  end
end

FlySky.FALLBACK = { "WINGULL", "TAILLOW", "SWABLU", "PELIPPER" }
FlySky.LEGENDS = { "LATIOS", "LATIAS", "RAYQUAZA" }
-- CtrFlySky_Natives: records of the flying natives of the two maps, at most `max`
function FlySky.natives(data, fromId, toId, max)
  local out = {}
  addNatives(data, fromId, out, max)
  if toId then addNatives(data, toId, out, max) end
  if #out == 0 then
    for i = 1, math.min(max, #FlySky.FALLBACK) do
      local rec = monRec(data, FlySky.FALLBACK[i])
      if rec then out[#out + 1] = rec end
    end
  end
  return out
end

-- the Pokemon doing the Fly: the one the engine's Fly carries (flyAnim.mon),
-- else the first in the party that knows FLY
function FlySky.flyMon(game, ow)
  local mon = ow and ow.flyAnim and ow.flyAnim.mon
  if type(mon) == "table" and mon.species then return mon end
  local party = game and game.save and game.save.party
  for _, m in ipairs(type(party) == "table" and party or {}) do
    for _, mv in ipairs(type(m) == "table" and m.moves or {}) do
      local id = type(mv) == "table" and (mv.id or mv.move) or mv
      if id == "FLY" then return m end
    end
  end
  return nil
end

-- e3ds23: the imported GET ON / OFF sheet of a surfing graphics row
-- ("SPRITE_G3_NNN"): { img, fw, fh } or nil (an older cache has none)
local mounts = {}
function FlySky.mountOf(id)                                            -- e3ds23
  if type(id) ~= "string" or os.getenv("E3DS_MOUNT23") == "0" then return nil end
  if mounts[id] ~= nil then return mounts[id] or nil end
  mounts[id] = false
  local okG, Game = pcall(require, "src.core.Game")
  local rec = okG and Game and Game.data and Game.data.gen3_e3ds_art
  local m = type(rec) == "table" and type(rec.mounts) == "table" and rec.mounts[id] or nil
  if not (m and m.image and (tonumber(m.frames) or 0) >= 3) then return nil end
  local okA, Assets = pcall(require, "src.render.Assets")
  local okI, img = false, nil
  if okA then okI, img = pcall(Assets.image, m.image) end
  local fw, fh = tonumber(m.frameWidth) or 32, tonumber(m.frameHeight) or 32
  if not (okI and img and img.getDimensions and img:getWidth() == fw and img:getHeight() >= fh * 3) then return nil end
  img:setFilter("nearest", "nearest")
  mounts[id] = { img = img, fw = fw, fh = fh, path = m.image }          -- e3ds25: path (paintedMount)
  return mounts[id]
end

-- e3ds25: the rider in the player's own colours, as upstream's rider takes
-- the surfing graphics' palette (CtrFlySky_RiderSprite, ObjectEventPaletteByTag):
-- here the surf sheet the player wears may be painted by MY LOOK (offline and
-- online, src/online/world/SelfLook.lua), and the imported GET ON / OFF sheet
-- is painted the same way.  nil = the mount's own colours.
function FlySky.paintedMount(mount, spr)
  if not (mount and mount.path and spr and spr.avatarTint) or os.getenv("E3DS_RIDERLOOK25") == "0" then return nil end
  local okG, Game = pcall(require, "src.core.Game")
  local okS, SelfLook = pcall(require, "src.online.world.SelfLook")
  local okA, Avatar = pcall(require, "src.online.world.Avatar")
  if not (okG and okS and okA and Game) then return nil end
  local okW, want = pcall(SelfLook.desired, Game)
  local paint = okW and want and want.t
  if not paint then return nil end
  local okT, img = pcall(Avatar.tintedImage, { image = mount.path, frameHeight = mount.fh, trueColor = true }, paint)
  if not (okT and img) then return nil end
  local w, h = img:getDimensions()
  local mw, mh = mount.img:getDimensions()
  if w ~= mw or h ~= mh then return nil end
  img:setFilter("nearest", "nearest")
  return img
end

-- the player seated: the surfing sheet's west frame (the import orders
-- south, north, west first), as an actor of one frame
local function riderActor(ow)
  local p = ow and ow.player
  local spr = p and p.surfSprite
  if not spr then return { ok = false } end
  local okI, img = pcall(function() return spr.resolveImage and spr:resolveImage() or spr.image end)
  local def = spr.def or {}
  if not (okI and img and img.getDimensions) then return { ok = false } end
  local fw, fh = tonumber(def.frameWidth) or 32, tonumber(def.frameHeight) or 32
  -- e3ds23: CtrFlySky_RiderSprite's own pose, the last frame of
  -- ANIM_GET_ON_OFF_POKEMON_WEST (frame 11; east = it mirrored), imported from
  -- the player's ROM (gen3_e3ds_art.mounts, south / north / west); else as before
  local mount = FlySky.mountOf(def.id)                                 -- e3ds23
  if mount then                                                        -- e3ds23
    local mw, mh = mount.img:getDimensions()
    local q = love.graphics.newQuad(0, 2 * mount.fh, mount.fw, mount.fh, mw, mh)
    local painted = FlySky.paintedMount(mount, spr)                    -- e3ds25: MY LOOK's colours
    return { ok = true, img = painted or mount.img, width = mount.fw, q = { [0] = q, [1] = q }, mirror = true, seat = "mount",
             painted = painted and true or nil }                       -- e3ds25
  end
  local iw, ih = img:getDimensions()
  local x, y = 0, 2 * fh
  if iw >= fw * 3 and ih < fh * 3 then x, y = 2 * fw, 0 end
  if x + fw > iw or y + fh > ih then return { ok = false } end
  local q = love.graphics.newQuad(x, y, fw, fh, iw, ih)
  return { ok = true, img = img, width = fw, q = { [0] = q, [1] = q }, mirror = true }
end

-- ── the puffs' texture (SkyPuffTexture) ────────────────────────────────────
local function lattice(seed, cells)
  local rows = math.max(1, math.floor(cells / 2))
  local t = {}
  for cy = 0, rows - 1 do
    for cx = 0, cells - 1 do
      t[cy * cells + cx] = (hash(bxor(bxor(seed, mul32(cx, 73856093)), mul32(cy, 19349663))) % 65536) / 65535
    end
  end
  return t
end
local function latticeNoise(t, cells, x, y)
  local rows = math.max(1, math.floor(cells / 2))
  local fx, fy = x * cells, y * rows
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = fx - ix, fy - iy
  local sx, sy = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
  local ix1, iy1 = (ix + 1) % cells, (iy + 1) % rows
  local top = t[iy * cells + ix] + (t[iy * cells + ix1] - t[iy * cells + ix]) * sx
  local bottom = t[iy1 * cells + ix] + (t[iy1 * cells + ix1] - t[iy1 * cells + ix]) * sx
  return top + (bottom - top) * sy
end
function FlySky.puffAlpha(slot)                            -- the slot's alpha, row by row (tests)
  local seed = u32(0x51ED270B + mul32(slot, 0x9E3779B9))
  local dense = slot == PUFF_DENSE
  local coarse, medium, fine = lattice(seed, 8), lattice(u32(seed + 1), 16), lattice(u32(seed + 2), 32)
  local out = {}
  for y = 0, PUFF_H - 1 do
    local v = (y + 0.5) / PUFF_H
    local ey = (v - 0.5) * 2
    for x = 0, PUFF_W - 1 do
      local u = (x + 0.5) / PUFF_W
      local ex = (u - 0.5) * 2
      local n = 0.5 * latticeNoise(coarse, 8, u, v) + 0.3 * latticeNoise(medium, 16, u, v) + 0.2 * latticeNoise(fine, 32, u, v)
      local d = ex * ex + ey * ey
      local rim = 1 - d / (dense and (0.55 + 0.55 * n) or (0.40 + 0.65 * n))
      local body = (n - (dense and 0.12 or 0.38)) / 0.32
      rim = rim < 0 and 0 or (rim > 1 and 1 or rim * rim * (3 - 2 * rim))
      body = body < 0 and 0 or (body > 1 and 1 or body * body * (3 - 2 * body))
      out[y * PUFF_W + x] = math.floor(body * rim * 255 + 0.5)
    end
  end
  return out
end
local puffImage
local function puffTexture()
  if puffImage ~= nil then return puffImage or nil end
  local ok, made = pcall(function()
    local d = love.image.newImageData(PUFF_W, PUFF_H * PUFF_SLOTS)
    for slot = 0, PUFF_SLOTS - 1 do
      local a = FlySky.puffAlpha(slot)
      for y = 0, PUFF_H - 1 do
        for x = 0, PUFF_W - 1 do d:setPixel(x, slot * PUFF_H + y, 1, 1, 1, a[y * PUFF_W + x] / 255) end
      end
    end
    local img = love.graphics.newImage(d)
    img:setFilter("linear", "linear")
    return img
  end)
  puffImage = ok and made or false
  if not ok then V.log("fly sky: no puff texture: %s", tostring(made)) end
  return puffImage or nil
end

-- e3ds17: read ahead of the first Fly (lib/Fly.lua): the follower index and,
-- when there is one, the puffs' texture -- the first SkySceneLoad's stall
function FlySky.warm()
  local a = FlySky.art()
  if a then puffTexture() end
  pcall(require, "src.import.Gen4HgssFollowMon")
  pcall(require, "src.pokemon.Pokemon")
  return a ~= nil
end

-- ── SkySceneLoad ───────────────────────────────────────────────────────────
function FlySky.loaded() return s.loaded end

function FlySky.free()
  s = { loaded = false }
  FlySky.state = s
  sheets = {}
end

-- Readies the scene for a flight that way; false (and the flight stays
-- inside the cloud) without an HGSS import or a sprite for the flyer.
-- opts: game, ow, fromDef, destDef, destId, seed
function FlySky.load(dirX, dirZ, opts)
  FlySky.free()
  opts = opts or {}
  local game, ow = opts.game, opts.ow
  local data = game and game.data
  if not FlySky.art() then return false, "no HeartGold / SoulSilver import" end
  local mon = FlySky.flyMon(game, ow)
  local rec = mon and monRec(data, mon.species)
  local shiny = false
  if mon then
    local okP, P = pcall(require, "src.pokemon.Pokemon")
    shiny = okP and P.isShiny and P.isShiny(mon) or false
  end
  local flyerSpr = rec and FlySky.monSprite(rec.dex, shiny)
  if not flyerSpr then return false, "no follower sprite for the flyer" end
  s.seatX, s.seatY = FlySky.seat(flyerSpr, 4)                -- its LEFT frame
  s.seed = u32(mul32(u32(opts.seed or 0), 2654435761) + 12345)
  s.sx = dirX >= 0 and 1 or -1
  s.flashFrame, s.flashAsked = nil, nil
  s.puffs = puffTexture()
  do
    local from, to = FlySky.weather(game, opts.fromDef, opts.destDef)
    s.fromClass, s.toClass = from, to
    s.thickness = 0.35 + 0.65 * unit()
    s.from, s.to = FlySky.preset(from, s.thickness), FlySky.preset(to, s.thickness)
    local hour = hourNow()
    s.timed = hour ~= nil
    if hour then FlySky.toHour(s.from, hour, from); FlySky.toHour(s.to, hour, to) end
  end
  s.slope = math.max(-1, math.min(1, dirZ))
  local facing = s.sx > 0 and 6 or 4
  s.flyer = actor(flyerSpr, facing)
  s.rider = riderActor(ow)
  local natives = FlySky.natives(data, ow and ow.map and ow.map.id, opts.destId, NATIVES)
  s.natives, s.native, s.nativeSpecies = #natives, {}, {}
  for i = 1, #natives do
    s.nativeSpecies[i] = natives[i].id
    s.native[i] = actor(FlySky.monSprite(natives[i].dex, false), facing)
  end
  s.cried, s.lastCry, s.soundFrame = {}, 0, nil
  s.legend = { ok = false }
  if random() % LEGEND_ODDS == 0 then
    local legend = FlySky.LEGENDS[random() % 3 + 1]
    local lr = monRec(data, legend)
    s.legendSpecies = legend
    s.legend = actor(lr and FlySky.monSprite(lr.dex, false), facing)
  end
  -- the flocks
  s.flock = {}
  do
    local count = (random() % 4) == 0 and 1 + random() % 2 or 2 + random() % 4
    local usable = 0
    local stormy = s.from.storm > 0.5 or s.to.storm > 0.5
    if stormy and count > 2 then count = 1 + random() % 2 end
    for i = 1, s.natives do if s.native[i].ok then usable = usable + 1 end end
    if usable ~= 0 then
      local i = 0
      while i < count and #s.flock < FLOCKS - 1 do
        local f = {}
        local pick, which = random() % usable, 1
        for j = 1, s.natives do
          if s.native[j].ok then
            if pick == 0 then which = j break end
            pick = pick - 1
          end
        end
        f.actor = which
        local roll = random() % 10
        f.count = roll < 4 and 1 or (roll < 7 and 2 + random() % 2 or 3 + random() % (FLOCK_MAX - 2))
        if s.native[which].width == 64 then f.count = 1 + ((random() % 3 == 0) and 1 or 0) end
        f.crossing = (random() % 4) == 0
        f.depth = unit()
        f.start = math.floor(FlySky.ENTER / 2) + math.floor(i / count * (FlySky.SOAR - 30)) + random() % 20
        f.y = H * (0.12 + 0.55 * unit())
        f.speed = -(1.4 + 2.5 * f.depth + 1.1 * unit()) * (f.crossing and 2.2 or 1.0)
        f.phase = unit() * 100
        s.flock[#s.flock + 1] = f
        i = i + 1
      end
    end
    if s.legend.ok then
      s.flock[#s.flock + 1] = { actor = "legend", count = 1, crossing = false, depth = 0.85,
        start = FlySky.ENTER + math.floor(FlySky.SOAR / 3), y = H * 0.26, speed = 8.5, phase = 0 }
    end
  end
  s.puff = {}
  for i = 1, PUFFS do
    local p = {}
    local big = i > PUFFS - BIG_PUFFS
    if big then
      p.w = 360 + unit() * 280
      p.h = p.w * (0.40 + unit() * 0.12)
      p.y = H * (0.25 + 0.5 * unit())
      p.speed = 11 + unit() * 6
      p.phase = (i - 1 - (PUFFS - BIG_PUFFS)) * 1400 / BIG_PUFFS + unit() * 300
      p.slot = PUFF_DENSE
      p.alpha = 232 + random() % 20
    else
      p.w = 110 + unit() * 120
      p.h = p.w * (0.42 + unit() * 0.2)
      p.y = H * (0.08 + 0.78 * unit())
      p.speed = 7 + unit() * 8
      p.phase = unit() * (W + 600)
      p.slot = random() % PUFF_DENSE
      p.alpha = 190 + random() % 66
    end
    p.mirrored = (random() % 2) ~= 0
    s.puff[i] = p
  end
  s.mark = {}
  for i = 1, MARKS do
    local m = {}
    m.y = unit() * H
    m.len = 30 + unit() * 90
    m.speed = 12 + unit() * 12
    m.phase = unit() * (W + 120)
    m.alpha = 70 + random() % 110
    m.thick = (random() % 4) == 0 and 2 or 1
    s.mark[i] = m
  end
  -- the per-drop hashes, made once (they depend on the seed and the index only)
  s.drops, s.flecks, s.grains, s.flakes = {}, {}, {}, {}
  for i = 0, math.floor(RAIN_DROPS * 1.4) do
    local h = hash(u32(mul32(i, 2654435761) + s.seed))
    s.drops[i] = { h, 0.7 + (hash(h) % 256) / 255 * 0.6 }
    s.flecks[i] = hash(u32(mul32(i, 2246822519) + mul32(s.seed, 3)))
    s.grains[i] = hash(u32(mul32(i, 3266489917) + s.seed))
    s.flakes[i] = hash(u32(mul32(i, 2246822519) + s.seed))
  end
  s.loaded = true
  V.log("FLY sky: scene ready, %s, %d natives, %d flocks%s, rider %s, deck %.2f, weather %d -> %d (%s)",
    s.sx > 0 and "left to right" or "right to left", s.natives, #s.flock, s.legend.ok and " and a legendary" or "",
    s.rider.ok and "on" or "missing", s.thickness, s.fromClass, s.toClass, FlySky.art().version)
  return true
end

-- ── drawing helpers (C2D's) ────────────────────────────────────────────────
-- coloured quads batched into one stream mesh, flushed before each image
local CAP = 6 * 900
local verts, nv, solidMesh = {}, 0, nil
local function vtx(x, y, r, g, b, a)
  if nv >= CAP then return end
  nv = nv + 1
  local v = verts[nv]
  if not v then v = { 0, 0, 0, 0, 1, 1, 1, 1 }; verts[nv] = v end
  v[1], v[2], v[5], v[6], v[7], v[8] = x, y, r, g, b, a
end
-- corners TL, TR, BR, BL each (x, y) with colours c (r, g, b, a tables)
local function quad(x0, y0, x1, y1, x2, y2, x3, y3, c0, c1, c2, c3)
  vtx(x0, y0, c0[1], c0[2], c0[3], c0[4]); vtx(x1, y1, c1[1], c1[2], c1[3], c1[4]); vtx(x2, y2, c2[1], c2[2], c2[3], c2[4])
  vtx(x0, y0, c0[1], c0[2], c0[3], c0[4]); vtx(x2, y2, c2[1], c2[2], c2[3], c2[4]); vtx(x3, y3, c3[1], c3[2], c3[3], c3[4])
end
local cA, cB, cC, cD = { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
local function set(c, r, g, b, a) c[1], c[2], c[3], c[4] = r, g, b, a return c end
-- C2D_DrawRectangle: TL, TR, BL, BR colours
local function rect(x, y, w, h, tl, tr, bl, br) quad(x, y, x + w, y, x + w, y + h, x, y + h, tl, tr, br, bl) end
local function solid(x, y, w, h, r, g, b, a)
  set(cA, r, g, b, a)
  rect(x, y, w, h, cA, cA, cA, cA)
end
-- C2D_DrawLine: from (x0, y0) in alpha a0 to (x1, y1) in a1
local function line(x0, y0, x1, y1, r, g, b, a0, a1, thick)
  local dx, dy = x1 - x0, y1 - y0
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1e-4 then return end
  local nx, ny = -dy / len * thick * 0.5, dx / len * thick * 0.5
  set(cA, r, g, b, a0); set(cB, r, g, b, a1)
  quad(x0 + nx, y0 + ny, x1 + nx, y1 + ny, x1 - nx, y1 - ny, x0 - nx, y0 - ny, cA, cB, cB, cA)
end
local function flush()
  if nv == 0 then return end
  if not solidMesh then solidMesh = love.graphics.newMesh(CAP, "triangles", "stream") end
  solidMesh:setVertices(verts)
  solidMesh:setDrawRange(1, nv)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(solidMesh)
  nv = 0
end
FlySky._flush = flush

local deckMesh
-- SkyDrawDeck: a band of the cloud texture, scrolled back along the way,
-- its top / bottom alpha the colour's times fadeTop / fadeBottom
local function deck(tex, n, top, bottom, repeats, speed, r, g, b, alpha, fadeTop, fadeBottom)
  flush()
  local h = bottom - top
  local ru, rv = repeats, repeats * h / W
  local u0 = fmod(speed * n * s.sx * repeats / W, 1)
  local v0 = 1 - 0.73
  deckMesh = deckMesh or love.graphics.newMesh(4, "fan", "stream")
  local aT, aB = alpha * fadeTop, alpha * fadeBottom
  deckMesh:setVertices({
    { 0, top, u0, v0, r, g, b, aT }, { W, top, u0 + ru, v0, r, g, b, aT },
    { W, bottom, u0 + ru, v0 + rv, r, g, b, aB }, { 0, bottom, u0, v0 + rv, r, g, b, aB } })
  deckMesh:setTexture(tex)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(deckMesh)
end

-- SkyDrawActor: centred, turned, scaled, perhaps flipped
local function drawActor(a, frame, cx, cy, angle, scale, flipped, alpha)
  flush()
  love.graphics.setColor(1, 1, 1, alpha / 255)
  local w = a.width
  local sx = (flipped and -scale or scale)
  love.graphics.draw(a.img, a.q[frame % 2], cx, cy, angle, sx, scale, w / 2, w / 2)
end

local puffQuad
local function drawPuff(cx, cy, w, h, slot, mirrored, r, g, b, a)
  flush()
  puffQuad = puffQuad or love.graphics.newQuad(0, 0, PUFF_W, PUFF_H, PUFF_W, PUFF_H * PUFF_SLOTS)
  puffQuad:setViewport(0, slot * PUFF_H, PUFF_W, PUFF_H, PUFF_W, PUFF_H * PUFF_SLOTS)
  love.graphics.setColor(r, g, b, a)
  love.graphics.draw(s.puffs, puffQuad, cx, cy, 0, (mirrored and -1 or 1) * w / PUFF_W, h / PUFF_H, PUFF_W / 2, PUFF_H / 2)
end

local function screenX(x) return s.sx > 0 and x or W - x end

-- SkyFlyerPath: in fast, easing to a soar past the middle, then away fast
function FlySky.flyerPath(n)
  local E, S, X = FlySky.ENTER, FlySky.SOAR, FlySky.EXIT
  local p = n / FlySky.FRAMES
  local bob = math.sin(n * (6.2831853 / 70))
  local tx, ty, dive, lift, speed = 0, H * 0.46 + s.slope * H * 0.14 * (2 * p - 1), 0, 0, 0
  if n < E then
    local u = n / E
    local ease = 1 - (1 - u) * (1 - u) * (1 - u)
    tx = -0.3 * W + (0.44 * W + 0.3 * W) * ease
    ty = ty - (1 - u) * (1 - u) * 24
    lift = 1 - u
    speed = 1 - 0.65 * ease
  elseif n < E + S then
    local t = (n - E) / S
    tx = 0.44 * W + 0.10 * W * t
    speed = 0.35
  else
    local u = (n - E - S) / X
    local ease = u * u * u
    tx = 0.54 * W + (1.45 * W - 0.54 * W) * ease
    ty = ty + u * u * 30
    dive = u
    speed = 0.35 + 0.65 * smooth(u * 1.5)
  end
  local tilt = s.sx * (0.09 * math.cos(n * (6.2831853 / 70)) + 0.28 * dive - 0.12 * lift)
  return screenX(tx), ty + 8 * bob, tilt, speed
end

local function tierOf(f) return f.depth < 0.5 and 0 or (f.depth < 0.8 and 1 or 2) end
local function actorOf(f) return f.actor == "legend" and s.legend or s.native[f.actor] end

-- SkyDrawFlocks: one tier of depth (0 far, 1 before us, 2 nearer than us)
local function drawFlocks(n, tier)
  for _, f in ipairs(s.flock) do
    local a = actorOf(f)
    if tierOf(f) == tier and a.ok and n >= f.start then
      local scale = 1 + 0.9 * f.depth + (tier == 2 and 0.5 or 0)
      local dir = f.speed < 0 and -1 or 1
      local x0 = f.speed < 0 and 1.15 * W or -0.3 * W
      local headX = x0 + f.speed * (n - f.start)
      for m = 0, f.count - 1 do
        local mx = headX - dir * m * (14 + 10 * f.depth) * (a.width / 32)
        local my = f.y + math.floor((m + 1) / 2) * 11 * ((m % 2 == 1) and -1 or 1) * scale
                 + 5 * math.sin((n + f.phase) * 0.09 + m)
        local sxp = screenX(mx)
        if sxp >= -80 and sxp <= W + 80 then
          local wing = math.floor((n + m * 3) / (f.actor ~= "legend" and 7 or 4)) % 2
          drawActor(a, wing, sxp, my, 0, scale, f.crossing, 255)
        end
      end
      if f.actor == "legend" then                            -- the legendary's wake
        for k = 0, 4 do
          local lx = screenX(headX - dir * (30 + 22 * k))
          local head, tail = set(cC, 1, 1, 1, (150 - 25 * k) / 255), set(cD, 1, 1, 1, 0)
          local L, R = s.sx > 0 and tail or head, s.sx > 0 and head or tail
          rect(s.sx > 0 and lx - 40 or lx, f.y - 6 + 3 * k, 40, 1, L, R, L, R)
        end
      end
    end
  end
end

-- SkySounds: each flock calls once as its head comes into the picture
FlySky.cry = function(species, pan, volume)                 -- CtrFlySky_Cry (tests replace it)
  local okG, Game = pcall(require, "src.core.Game")
  local data = okG and Game and Game.data
  if not data then return end
  local okS, Sound = pcall(require, "src.core.Sound")
  local okM, Music = pcall(require, "src.core.Music")
  if not (okS and Sound.playCry) then return end
  local duck = okM and Music.duckForCry
  if duck then Music.duckForCry = function() end end          -- without ducking the music
  local ok, src = pcall(Sound.playCry, data, species, { isolated = true })
  if duck then Music.duckForCry = duck end
  if ok and src then
    pcall(function() src:setVolume(src:getVolume() * math.min(volume, 127) / 120) end)
    pcall(function() src:setPosition(pan / 64, 0, 0) end)
  end
end
function FlySky.sounds(n)
  if not s.loaded or n == s.soundFrame then return end
  s.soundFrame = n
  for i, f in ipairs(s.flock) do
    local a = actorOf(f)
    local legend = f.actor == "legend"
    local species = legend and s.legendSpecies or s.nativeSpecies[f.actor]
    if not s.cried[i] and a.ok and species and n >= f.start then
      local x0 = f.speed < 0 and 1.15 * W or -0.3 * W
      local sxp = screenX(x0 + f.speed * (n - f.start))
      if sxp >= -8 and sxp <= W + 8 and (legend or s.lastCry == 0 or n + 1 - s.lastCry >= 30) then
        s.cried[i] = true
        s.lastCry = n + 1
        local pan = math.max(-64, math.min(64, (sxp / W - 0.5) * 112))
        local tier = tierOf(f)
        pcall(FlySky.cry, species, pan, legend and 84 or (tier == 0 and 30 or (tier == 1 and 42 or 56)))
      end
    end
  end
end

-- SkyDrawNight: stars drifting back, the moon ahead in its halo
local function drawNight(n, amount)
  for i = 0, STARS - 1 do
    local h = s.starHash and s.starHash[i]
    if not h then
      s.starHash = s.starHash or {}
      h = hash(u32(mul32(i, 2654435761) + 0x5747A125)); s.starHash[i] = h
    end
    local y = (math.floor(h / 65536) % 65536) / 65535 * H * 0.62
    local span = W + 8
    local x = fmod((h % 65536) / 65535 * span - 0.12 * n + 100 * span, span) - 4
    local twinkle = (h % 4) == 0 and 0.6 + 0.4 * math.sin(n * 0.11 + (h % 256)) or 1
    local low = 1 - y / (H * 0.62)
    local a = amount * twinkle * (0.25 + 0.75 * low) * (0.45 + 0.55 * (math.floor(h / 256) % 256) / 255)
    local size = (bit.band(bit.tobit(h), 0x70) == 0) and 2 or 1
    solid(screenX(x), y, size, size, 236 / 255, 240 / 255, 1, math.floor(a * 255) / 255)
  end
  flush()
  local mx, my = screenX(W * 0.80 - 0.05 * n), H * 0.15
  love.graphics.setColor(200 / 255, 212 / 255, 1, math.floor(amount * 18) / 255); love.graphics.circle("fill", mx, my, 26)
  love.graphics.setColor(214 / 255, 224 / 255, 1, math.floor(amount * 34) / 255); love.graphics.circle("fill", mx, my, 16)
  love.graphics.setColor(244 / 255, 242 / 255, 226 / 255, math.floor(amount * 240) / 255); love.graphics.circle("fill", mx, my, 9)
end

-- ── DrawSkyScene: frame n of the scene, in 240x160 picture space ───────────
-- cloud = the world's cloud texture (Fly.fogImage); coverRgb = the cloud
-- cover's colour for the fades in and out of the white
function FlySky.draw(n, cloud, coverRgb)
  if not s.loaded then return end
  n = math.max(0, math.min(FlySky.FRAMES - 1, math.floor(n)))
  local crossing = smooth((n / FlySky.FRAMES - 0.2) / 0.3)
  local w = weatherAt(crossing)
  local deckA = 0.55 + 0.45 * w.deck
  love.graphics.setBlendMode("alpha")
  nv = 0
  -- the sky: deep above, pale at the deck
  do
    local z, m, hz = w.zenith, w.mid, w.horizon
    set(cA, z[1], z[2], z[3], 1); set(cB, m[1], m[2], m[3], 1); set(cC, hz[1], hz[2], hz[3], 1)
    rect(0, 0, W, H * 0.36, cA, cA, cB, cB)
    rect(0, H * 0.36, W, H * 0.64, cB, cB, cC, cC)
  end
  if w.stars > 0.02 then drawNight(n, w.stars) end
  local fx, fy, tilt, speed = FlySky.flyerPath(n)
  local dt = w.deckTint
  if cloud then
    deck(cloud, n, 0, H * 0.34, 2.6, 1.3, dt[1], dt[2], dt[3], math.floor(110 * deckA) / 255, 0.7, 0)
    deck(cloud, n, H * (0.48 + 0.12 * (1 - w.deck)), H, 2.2, 1.0, dt[1], dt[2], dt[3], math.floor(150 * deckA) / 255, 0, 1)
  end
  drawFlocks(n, 0)
  if w.hazeAmount > 0.005 then solid(0, 0, W, H, w.haze[1], w.haze[2], w.haze[3], math.floor(w.hazeAmount * 150) / 255) end
  if cloud then
    deck(cloud, n, H * (0.60 + 0.10 * (1 - w.deck)), H, 1.6, 2.4, dt[1], dt[2], dt[3], math.floor(190 * deckA) / 255, 0, 1)
  end
  drawFlocks(n, 1)
  -- us: the Pokemon, the player on its back
  do
    local seatX = (s.sx > 0 and -s.seatX or s.seatX) * FLYER_SCALE
    local seatY = s.seatY * FLYER_SCALE
    local c, sn = math.cos(tilt), math.sin(tilt)
    local wing = math.floor(n / (speed > 0.6 and 4 or 7)) % 2
    drawActor(s.flyer, wing, fx, fy, tilt, FLYER_SCALE, false, 255)
    if s.rider.ok then
      -- the west pose; a flight to the right takes its mirror (the east one)
      drawActor(s.rider, 0, fx + seatX * c - seatY * sn, fy + seatX * sn + seatY * c, tilt, FLYER_SCALE,
        s.rider.mirror and s.sx > 0, 255)
    end
  end
  drawFlocks(n, 2)
  if cloud then
    deck(cloud, n, H * 0.70, H, 1.1, 4.6, dt[1], dt[2], dt[3], math.floor(120 * deckA) / 255, 0, 0.85)
    if s.puffs then
      for i = 1, PUFFS do
        local p = s.puff[i]
        local big = i > PUFFS - BIG_PUFFS
        local heavy = w.deck > w.rain and w.deck or w.rain
        local grow = big and 1 + 0.35 * w.rain or 1
        local span = big and 1400 + 2 * p.w or W + 2 * p.w
        local x = span - fmod(p.phase + p.speed * n, span) - p.w
        local alpha = p.alpha * (big and 0.45 + 0.55 * heavy or 0.6 + 0.4 * w.deck)
        if not (big and i == PUFFS and heavy < 0.5) then
          drawPuff(screenX(x), p.y, p.w * grow, p.h * grow, p.slot, p.mirrored, dt[1], dt[2], dt[3],
            math.floor(math.min(alpha, 255)) / 255)
        end
      end
    end
  end
  -- the rain and its spray, the sand, the ash
  if w.rain > 0.02 then
    local count = math.floor(RAIN_DROPS * w.rain)
    local fall, drift = 13 + 5 * w.storm, (3.5 + 3 * w.storm) * s.sx
    for i = 0, count - 1 do
      local h, pace = s.drops[i][1], s.drops[i][2]
      local x0, y0 = (h % 65536) / 65535 * (W + 60), (math.floor(h / 65536) % 65536) / 65535 * (H + 40)
      local y = fmod(y0 + fall * pace * n, H + 40) - 20
      local x = fmod(x0 - drift * pace * n + 4000 * (W + 60), W + 60) - 30
      line(x, y, x + drift * 0.9 * pace, y - fall * 0.9 * pace, 206 / 255, 222 / 255, 250 / 255,
        math.floor(150 * w.rain) / 255, 0, 1)
    end
    count = math.floor(RAIN_DROPS * (0.7 + 0.5 * w.storm) * w.rain)
    local rush = (14 + 6 * w.storm) * s.sx
    for i = 0, count - 1 do
      local h = s.flecks[i]
      local sp = rush * (0.8 + (h % 16) / 40)
      local x0, y0 = (h % 65536) / 65535 * (W + 80), (math.floor(h / 65536) % 65536) / 65535 * (H + 20)
      local y = fmod(y0 + (2.5 + (h % 8) * 0.4) * n, H + 20) - 10
      local x = fmod(x0 - sp * n + 4000 * (W + 80), W + 80) - 40
      line(x, y, x + sp * 0.3, y - 1.2, 224 / 255, 236 / 255, 1, math.floor(110 * w.rain) / 255, 0, 1)
    end
  end
  if w.sand > 0.02 then
    local count = math.floor(RAIN_DROPS * 1.4 * w.sand)
    local rush = 18 * s.sx
    for i = 0, count - 1 do
      local h = s.grains[i]
      local sp = rush * (0.8 + (h % 16) / 32)
      local x0, y0 = (h % 65536) / 65535 * (W + 80), (math.floor(h / 65536) % 65536) / 65535 * H
      local y = y0 + 3 * math.sin(n * 0.2 + i)
      local x = fmod(x0 - sp * n + 4000 * (W + 80), W + 80) - 40
      line(x, y, x + sp * 0.5, y + 0.6, w.haze[1], w.haze[2], w.haze[3], math.floor(190 * w.sand) / 255, 0,
        (bit.band(bit.tobit(h), 8) ~= 0) and 1.5 or 1)
    end
  end
  if w.ash > 0.02 then
    local count = math.floor(ASH_FLAKES * w.ash)
    for i = 0, count - 1 do
      local h = s.flakes[i]
      local x0, y0 = (h % 65536) / 65535 * (W + 40), (math.floor(h / 65536) % 65536) / 65535 * H
      local y = fmod(y0 + (1.2 + (h % 8) * 0.2) * n, H + 10) - 5
      local x = fmod(x0 - 2 * s.sx * n + 4000 * (W + 40), W + 40) - 20 + 6 * math.sin(n * 0.05 + i)
      local size = (bit.band(bit.tobit(h), 8) ~= 0) and 2 or 1
      solid(x, y, size, size, 226 / 255, 226 / 255, 230 / 255, math.floor(200 * w.ash) / 255)
    end
  end
  -- the wind: streaks running back past us, bright at the head
  for i = 1, MARKS do
    local m = s.mark[i]
    local span = W + 140
    local x = fmod(m.phase - m.speed * (0.4 + speed) * n, span)
    local len = m.len * (0.5 + speed)
    local a = math.floor(m.alpha * (0.25 + 0.75 * speed) * (1 + 0.5 * w.sand)) % 256 / 255
    local r, g, b = 1, 1, 1
    if w.sand > 0.02 then r, g, b = w.haze[1], w.haze[2], w.haze[3] end
    if x < 0 then x = x + span end
    x = x - 120
    local sx0 = s.sx > 0 and x or W - x - len
    set(cA, r, g, b, a); set(cB, r, g, b, 0)
    if s.sx > 0 then rect(sx0, m.y, len, m.thick, cB, cA, cB, cA) else rect(sx0, m.y, len, m.thick, cA, cB, cA, cB) end
  end
  -- the storm's lightning: gentle, never two within FLASH_GAP frames
  if w.storm > 0.3 then
    if n ~= s.flashAsked and n + FADE_OUT < FlySky.FRAMES then
      s.flashAsked = n
      if (s.flashFrame == nil or n >= s.flashFrame + FLASH_GAP)
         and math.floor(u32(mul32(n, 2654435761) + s.seed) / 256) % 1000 < math.floor(w.storm * 8) then
        s.flashFrame = n
      end
    end
    if s.flashFrame and n >= s.flashFrame and n - s.flashFrame < 8 then
      local stroke = { 1.0, 0.75, 0.52, 0.34, 0.2, 0.11, 0.05, 0.02 }
      local flash = stroke[n - s.flashFrame + 1] * w.storm
      solid(0, 0, W, H, 230 / 255, 234 / 255, 1, math.floor(flash * 36) / 255)
      set(cA, 1, 250 / 255, 236 / 255, math.floor(flash * 90) / 255); set(cB, 1, 250 / 255, 236 / 255, 0)
      rect(0, H * 0.42, W, H * 0.58, cB, cB, cA, cA)
    end
  end
  -- out of the white, and back into it
  local white = 0
  if n < FADE_IN then white = 1 - n / FADE_IN
  elseif n + FADE_OUT >= FlySky.FRAMES then white = (n + FADE_OUT - FlySky.FRAMES + 1) / FADE_OUT end
  if white > 0 then
    local c = coverRgb or { 238 / 255, 242 / 255, 248 / 255 }
    solid(0, 0, W, H, c[1], c[2], c[3], math.floor(math.min(white, 1) * 255 + 0.5) / 255)
  end
  flush()
  love.graphics.setColor(1, 1, 1, 1)
end

return FlySky
