-- lib/Fly.lua -- e3ds13: Emerald 3DS's Fly cinematic (dev 3410f93), as its   -- e3ds13
-- own renderer plays it over the voxel world:
--   voxel_fly.c        the phases and what each frame draws (VoxelFly_Frame,
--                      VoxelFly_Step), ported value for value;
--   ctr_voxel.c        FlyCamera (the high pose: pitch to 62 degrees, out to
--                      24 tiles, 14 tiles along the way, 22 up into the deck),
--                      MakeFog / DrawBanks / DrawCloudWisps (the two wisp
--                      sheets high over the world);
--   video/overlays.inc DrawWind (the rush at the picture's edges) and
--                      DrawCloudCover (the white the flight goes through);
--   3ds_game_full.c    FlyDirection (region-map place to place), Port_FlyHover
--                      (the bird hangs on while the camera climbs) and
--                      Port_FlyBusy (the landing waits inside the cloud).
-- e3ds15: the sky scene inside the cloud (ENHANCED FLYING = FULL) is
-- lib/FlySky.lua: its actors are HeartGold / SoulSilver follower sprites,
-- taken only from the player's own HGSS import; without one the flight
-- stays inside the cloud (upstream's CLOUDS).
-- The engine's Fly (OverworldState:flyTo) is a 48-frame bird lead-in, then
-- the warp's fade; this file only holds that bird at the player while the
-- camera climbs and keeps the player still under the cover and the descent.
local V = ...
local Night = V.require("Night")
local FlySky = V.require("FlySky")                                   -- e3ds15

local Fly = {}

-- ── voxel_fly.c tunables, frames at 60 Hz ──────────────────────────────────
Fly.DIVE_FRAMES = 18
Fly.DIP = 0.0
Fly.CLIMB_FRAMES = 72
Fly.WISPS_FROM, Fly.WISPS_OVER = 0.10, 0.30
Fly.RISE_FROM = 0.50
Fly.COVER_FROM = 0.70
Fly.RELEASE_FROM = 0.70
Fly.CLOUD_MIN = 12
Fly.CLOUD_MAX = 600
Fly.UNSEEN_MAX = 240
Fly.DESCEND_FRAMES = 84
Fly.UNCOVER_OVER = 0.28
Fly.SINK_OVER = 0.45
Fly.WISPS_GONE_FROM, Fly.WISPS_GONE_OVER = 0.45, 0.35
-- ctr_voxel.c FlyCamera
Fly.PITCH = 62.0
Fly.DISTANCE = 24.0
Fly.RISE = 22.0
Fly.TRAVEL = 14.0
-- the engine's bird (OverworldController fxBird): it meets the player 16
-- frames into its 48 -- held there (flyAnim.frames >= 32) while hovering
Fly.BIRD_TOTAL, Fly.BIRD_REACH = 48, 16

-- ENHANCED FLYING (settings.txt fly_enhanced; upstream 0 off, 1 clouds, 2 full)
Fly.KEY = "flyenhanced"
Fly.DEFAULT = "full"                                                 -- e3ds15: upstream's default (FULL = CLOUDS without an HGSS import)
-- e3ds15: "off" / "clouds" / "full"; E3DS_FLY=0/1/2 overrides (any other value: clouds)
function Fly.level()
  local env = os.getenv("E3DS_FLY")
  if env then return env == "0" and "off" or (env == "2" and "full" or "clouds") end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(Fly.KEY)
  value = value or Fly.DEFAULT
  if value ~= "off" and value ~= "full" then value = "clouds" end
  return value
end
function Fly.enabled() return Fly.level() ~= "off" end               -- e3ds15

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end
local function smoother(t)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  return t * t * t * (t * (t * 6 - 15) + 10)
end
local function smooth(t)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  return t * t * (3 - 2 * t)
end
local function over(u, from, len) return smooth((u - from) / len) end
local function ramp(frame, frames) return frames == 0 and 1 or frame / frames end
Fly.smoother, Fly.smooth = smoother, smooth

-- ── the state (VoxelFly) ───────────────────────────────────────────────────
local f = { phase = "idle", frame = 0, dirX = 0, dirZ = -1, gone = false, unseen = 0 }
Fly.state = f

local function go(phase) f.phase, f.frame = phase, 0 end

function Fly.begin(dirX, dirZ, sky)                                  -- e3ds15: sky = the sky scene plays
  local len = math.sqrt(dirX * dirX + dirZ * dirZ)
  if len < 0.001 then dirX, dirZ = 0, -1 else dirX, dirZ = dirX / len, dirZ / len end
  f.dirX, f.dirZ, f.gone, f.unseen = dirX, dirZ, false, 0
  f.sky = sky and true or false                                      -- e3ds15
  go("dive")
end
function Fly.cancel() go("idle"); f.sky = false; pcall(FlySky.free) end   -- e3ds15: CtrVideo_FlyCancel
function Fly.active() return f.phase ~= "idle" end
function Fly.hovers()
  return f.phase == "dive" or (f.phase == "climb" and f.frame < Fly.RELEASE_FROM * Fly.CLIMB_FRAMES)
end
function Fly.busy() return f.phase == "cloud" or f.phase == "sky" end   -- e3ds15
-- e3ds15: VoxelFly_Sky: the sky scene's frame, held at its last
function Fly.skyFrame()
  if f.phase ~= "sky" then return nil end
  return math.min(f.frame, FlySky.FRAMES - 1)
end

-- VoxelFly_Frame: what this frame draws
function Fly.frame()
  local n = f.frame
  local out = { active = f.phase ~= "idle", phase = f.phase, lift = 0, rise = 0, whiteout = 0, wisps = 0,
                travel = 0, dirX = f.dirX, dirZ = f.dirZ, oldMap = true, noFade = false }
  if f.phase == "dive" then
    out.lift = -Fly.DIP * smooth(ramp(n + 1, Fly.DIVE_FRAMES))
  elseif f.phase == "climb" then
    local u = ramp(n + 1, Fly.CLIMB_FRAMES)
    out.lift = -Fly.DIP + (1 + Fly.DIP) * smoother(u)
    out.travel = u * u
    out.wisps = over(u, Fly.WISPS_FROM, Fly.WISPS_OVER)
    out.rise = over(u, Fly.RISE_FROM, 1 - Fly.RISE_FROM)
    out.whiteout = over(u, Fly.COVER_FROM, 1 - Fly.COVER_FROM)
  elseif f.phase == "cloud" then
    out.lift = f.gone and 0 or 1
    out.rise, out.travel = out.lift, out.lift
    out.wisps = f.gone and 0 or 1
    out.whiteout = 1
    out.oldMap = not f.gone
    out.noFade = true
  elseif f.phase == "sky" then                                       -- e3ds15: drawn over the closed cover
    out.whiteout = 1
    out.oldMap = not f.gone
    out.noFade = true
  elseif f.phase == "descend" then
    local u = ramp(n, Fly.DESCEND_FRAMES)
    out.lift = 1 - smoother(u)
    out.travel = -(1 - u) * (1 - u)
    out.rise = 1 - over(u, 0, Fly.SINK_OVER)
    out.whiteout = 1 - over(u, 0, Fly.UNCOVER_OVER)
    out.wisps = 1 - over(u, Fly.WISPS_GONE_FROM, Fly.WISPS_GONE_OVER)
    out.oldMap = false
    out.noFade = true
  end
  return out
end

-- VoxelFly_Step (e3ds15: with the sky scene the climb goes to "sky")
function Fly.step(fieldShown, fieldGone)
  f.frame = f.frame + 1
  local p = f.phase
  if p == "idle" then
    f.frame = 0
  elseif p == "dive" then
    if f.frame >= Fly.DIVE_FRAMES then go("climb") end
  elseif p == "climb" then
    if fieldGone then f.gone = true end
    if f.frame >= Fly.CLIMB_FRAMES then go(f.sky and "sky" or "cloud") end   -- e3ds15
  elseif p == "sky" then                                             -- e3ds15
    if fieldGone then f.gone = true end
    local over = f.frame >= FlySky.FRAMES                            -- counted once the scene is over
    f.unseen = (f.gone and not fieldShown and over) and f.unseen + 1 or 0
    if over and f.gone and fieldShown then
      go("descend")
    elseif f.frame >= FlySky.FRAMES + Fly.CLOUD_MAX or (over and f.unseen >= Fly.UNSEEN_MAX) then
      go("idle")
    end
  elseif p == "cloud" then
    if fieldGone then f.gone = true end
    f.unseen = (f.gone and not fieldShown) and f.unseen + 1 or 0
    if f.gone and fieldShown and f.frame >= Fly.CLOUD_MIN then
      go("descend")
    elseif f.frame >= Fly.CLOUD_MAX or (f.frame >= Fly.CLOUD_MIN and f.unseen >= Fly.UNSEEN_MAX) then
      go("idle")
    end
  elseif p == "descend" then
    if f.frame >= Fly.DESCEND_FRAMES then go("idle") end
  end
end

-- ── the game's side (3ds_game_full.c) ──────────────────────────────────────
-- FlyDirection: from this map's region-map place to the destination's,
-- region-map x east and y south = the world's +X and +Z.
function Fly.direction(data, fromDef, destId)
  local c = data and data.constants or {}
  local rects = c.gen3MapSectionRects
  local maps = data and data.maps or {}
  local from = fromDef and tonumber(fromDef.regionMapSection)
  local destDef = maps[destId]
  local dest = destDef and tonumber(destDef.regionMapSection)
  local a, b = rects and from and rects[from], rects and dest and rects[dest]
  if not (a and b) then return 0, -1 end
  return (b.x + (b.w or 0) * 0.5) - (a.x + (a.w or 0) * 0.5),
         (b.y + (b.h or 0) * 0.5) - (a.y + (a.h or 0) * 0.5)
end

Fly.clock = 0          -- game frames (the input.step seam)
Fly.drewClock = -100   -- the last frame the voxel world was drawn (Render.drawWorld)
local cached, cachedAt = nil, -1
function Fly.frameNow()
  if cachedAt ~= Fly.clock or not cached then cached, cachedAt = Fly.frame(), Fly.clock end
  return cached
end

local function release(ow)
  if f.locked then
    if f.locked.inputLocked then f.locked.inputLocked = false end
    f.locked = nil
  end
end

-- Once a game frame, before the game's own update (main.lua's input.step
-- hook): start a flight when the engine's Fly begins over the voxel world,
-- step it for the frame just drawn (FrameFly), hold the bird while the
-- camera climbs (Port_FlyHover), and keep the player still under the cloud
-- and the descent (Port_FlyBusy; the GBA's landing locks them as long).
function Fly.tick(game)
  Fly.clock = Fly.clock + 1
  pcall(FlySky.arriveTick, game)                                     -- e3ds17: CtrFlySky_ArriveTick
  local ow = game and game.overworld
  -- e3ds17: the Fly start's one-time stall (~200 ms desktop: reading the HGSS
  -- follower index) moved to the first moment the field is not on top (a
  -- menu, the party, a warp's fade), once a session, with FULL only; upstream
  -- reads its scene files under the field move's banner (CtrFlySky_Prefetch)
  if not Fly.warmed and ow and game.stack and game.stack.top then
    local top = game.stack:top()
    if top ~= nil and top ~= ow and Fly.level() == "full" then
      Fly.warmed = true
      local t0 = love.timer and love.timer.getTime() or os.clock()
      pcall(FlySky.warm)
      if os.getenv("E3DS_TIMING") then
        V.log("FLY sky: follower index read ahead in %.1f ms", ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000)
      end
    end
  end
  local drawn = Fly.clock - Fly.drewClock <= 2
  if ow and ow.flyAnim and ow.flyAnim ~= f.anim then
    f.anim = ow.flyAnim
    if f.phase == "idle" and drawn and ow.flyDest and ow.map and Fly.enabled() then
      local dx, dz = Fly.direction(game.data, ow.map.def, ow.flyDest.map)
      -- e3ds15: CtrVideo_FlyBegin: the sky scene when FULL and it loads
      local sky, why = false, nil
      if Fly.level() == "full" then
        local maps = game.data and game.data.maps or {}
        local t0 = love.timer and love.timer.getTime() or os.clock()    -- e3ds17: the Fly start stall
        local okS, okL, whyL = pcall(FlySky.load, dx, dz, { game = game, ow = ow, fromDef = ow.map.def,
          destDef = maps[ow.flyDest.map], destId = ow.flyDest.map, seed = Fly.clock })
        if os.getenv("E3DS_TIMING") then                             -- e3ds17
          V.log("FLY sky: load %.1f ms", ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000)
        end
        sky, why = okS and okL == true, okS and whyL or okL
        if not sky then pcall(FlySky.free) end
      end
      Fly.begin(dx, dz, sky)
      f.map, f.ow = ow.map, ow
      V.log("FLY cinematic begins towards (%.2f, %.2f)%s", f.dirX, f.dirZ,
        sky and " with the sky scene" or (why and (" (no sky scene: " .. tostring(why) .. ")") or ""))   -- e3ds15
    end
  end
  if f.phase == "idle" then
    release(ow)
    if FlySky.loaded() then pcall(FlySky.free) end                   -- e3ds15: the scene's sprites once over
    return
  end
  local was = f.phase
  if Fly.hovers() and not drawn then
    V.log("FLY cinematic dropped: no voxel field in phase %s", f.phase)
    Fly.cancel()
  else
    local gone = (ow == nil) or ow.map ~= f.map
    local top = game.stack and game.stack.top and game.stack:top()
    local shown = drawn and ow ~= nil and top == ow
    Fly.step(shown, gone)
  end
  if f.phase ~= was then V.log("FLY cinematic phase %s -> %s", was, f.phase) end
  -- e3ds17: the landing's first frame after a sky that showed: the region's
  -- weather over the new map (CtrFlySky_Arrive)
  if was == "sky" and f.phase == "descend" and ow then pcall(FlySky.arrive, game, ow) end
  -- the bird hangs on at the player while the camera climbs
  if Fly.hovers() and ow and ow.flyAnim and ow.flyAnim == f.anim then
    local hold = Fly.BIRD_TOTAL - Fly.BIRD_REACH + 1
    if ow.flyAnim.frames < hold then ow.flyAnim.frames = hold end
  end
  -- the new map: the player kept still inside the cloud and the descent
  local p = ow and ow.player
  if (f.phase == "cloud" or f.phase == "sky" or f.phase == "descend") and ow and ow.map ~= f.map and p then   -- e3ds15: sky
    if not f.locked and not p.inputLocked then p.inputLocked = true; f.locked = p end
  elseif f.phase == "idle" then
    release(ow)
  end
end

-- ── the wisps (MakeFog, DrawBanks, DrawCloudWisps) ─────────────────────────
-- 32-bit unsigned arithmetic for DappleLattice's hash
local bit = require("bit")
local TWO32 = 4294967296
local function u32(x) x = x % TWO32 if x < 0 then x = x + TWO32 end return x end
local function mul32(a, b)
  local lo = b % 65536
  local hi = (b - lo) / 65536
  return u32(a * lo + ((a * hi) % 65536) * 65536)
end
local function xr(a, s)                              -- a ^ (a >> s), unsigned
  return u32(bit.bxor(bit.tobit(a), bit.rshift(bit.tobit(a), s)))
end
local function lattice(x, y, period, seed)
  local h = u32(mul32(x % period, 374761393) + mul32(y % period, 668265263) + mul32(seed, 2246822519))
  h = mul32(xr(h, 13), 1274126177)
  h = xr(h, 16)
  return (h % 65536) / 65535
end
local function quintic(t) return t * t * t * (t * (t * 6 - 15) + 10) end
local function dapple(u, v, period, seed)
  local x, y = math.floor(u), math.floor(v)
  local fx, fy = quintic(u - x), quintic(v - y)
  local a, b = lattice(x, y, period, seed), lattice(x + 1, y, period, seed)
  local c, d = lattice(x, y + 1, period, seed), lattice(x + 1, y + 1, period, seed)
  local top, bottom = a + (b - a) * fx, c + (d - c) * fx
  return top + (bottom - top) * fy
end
Fly.dapple = dapple
Fly.FOG_DIM = 128

-- the fog's coverage at one texel (MakeFog), 0..1
function Fly.fogTexel(x, y)
  local octaves = { { 4, 1.0 }, { 8, 0.55 }, { 16, 0.30 }, { 32, 0.12 } }
  local n, total = 0, 0
  for o = 1, 4 do
    local scale = octaves[o][1] / Fly.FOG_DIM
    n = n + octaves[o][2] * dapple(x * scale, y * scale, octaves[o][1], o - 1 + 11)
    total = total + octaves[o][2]
  end
  local t = clamp((n / total - 0.32) / 0.40, 0, 1)
  return math.floor(t * t * (3 - 2 * t) * 255 + 0.5) / 255
end

local fogImage
function Fly.fogImage()
  if fogImage == nil then
    local ok, made = pcall(function()
      local d = love.image.newImageData(Fly.FOG_DIM, Fly.FOG_DIM)
      d:mapPixel(function(x, y) return 1, 1, 1, Fly.fogTexel(x, y) end)
      local img = love.graphics.newImage(d)
      img:setFilter("linear", "linear")
      img:setWrap("repeat", "repeat")
      return img
    end)
    fogImage = ok and made or false
    if not ok then V.log("fly: no cloud texture: %s", tostring(made)) end
  end
  return fogImage or nil
end

-- sCloudBanks: period, height over the player's ground, strength
Fly.BANKS = { { period = 12.0, height = 24.0, strength = 0.55 }, { period = 7.0, height = 33.0, strength = 0.75 } }
Fly.WISP_SPEED = 9.0
Fly.WISP_RGB = { 0xF4 / 255, 0xF8 / 255, 0xFB / 255 }
Fly.FOG_GRID, Fly.FOG_REACH, Fly.FOG_FADE = 8, 32.0, 0.55

local sheets = {}
local function sheet(bank)
  if sheets[bank] then return sheets[bank] end
  local period = Fly.BANKS[bank].period
  local cell = 2 * Fly.FOG_REACH / Fly.FOG_GRID
  local corners = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 0 }, { 1, 1 }, { 0, 1 } }
  local verts = {}
  for gz = 0, Fly.FOG_GRID - 1 do
    for gx = 0, Fly.FOG_GRID - 1 do
      for k = 1, 6 do
        local x = -Fly.FOG_REACH + (gx + corners[k][1]) * cell
        local z = -Fly.FOG_REACH + (gz + corners[k][2]) * cell
        local r = math.sqrt(x * x + z * z) / Fly.FOG_REACH
        local edge = clamp((1 - r) / (1 - Fly.FOG_FADE), 0, 1)
        verts[#verts + 1] = { x, 0, z, x / period, z / period, 1, 1, 1, edge * edge * (3 - 2 * edge) }
      end
    end
  end
  local fmt = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
  sheets[bank] = love.graphics.newMesh(fmt, verts, "triangles", "static")
  return sheets[bank]
end
Fly.sheet = sheet   -- e3ds18: the fog's and the sand's banks are the same two sheets (lib/Weather3D.lua)

local WISP_SHADER = [[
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
local wispShader
-- The two sheets after the sprites, centred on the camera in whole repeats
-- plus the drift back along the way (9 tiles a second, the thin one 0.7 of
-- it), coverage = texture x the rim's fade x the bank's strength x wisps.
-- r = { compat, translate, vp, view, tx, tz, ground, haze = {start, scale, max}, hazeRgb }
function Fly.drawWisps(r, strength)
  if strength <= 0.005 then return end
  local img = Fly.fogImage()
  if not img then return end
  if wispShader == nil then
    local ok, made = pcall(love.graphics.newShader, r.compat(WISP_SHADER))
    wispShader = ok and made or false
    if not ok then V.log("fly: wisp shader failed: %s", tostring(made)) end
  end
  if not wispShader then return end
  local sh = wispShader
  sh:send("vp", "row", r.vp)
  sh:send("view", "row", r.view)
  sh:send("hazeRgb", r.hazeRgb)
  sh:send("haze", r.haze)
  love.graphics.setShader(sh)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("alpha")
  local seconds = love.timer.getTime()
  for bank = 1, 2 do
    local b = Fly.BANKS[bank]
    local speed = Fly.WISP_SPEED * (bank == 1 and 0.7 or 1.0)
    local dx = math.fmod(seconds * -f.dirX * speed, b.period)
    local dz = math.fmod(seconds * -f.dirZ * speed, b.period)
    sh:send("model", "row", r.translate(math.floor(r.tx / b.period) * b.period + dx, r.ground + b.height,
      math.floor(r.tz / b.period) * b.period + dz))
    local rgb = Fly.WISP_RGB
    sh:send("bank", { rgb[1], rgb[2], rgb[3], b.strength * strength })
    local m = sheet(bank)
    m:setTexture(img)
    love.graphics.draw(m)
  end
end

-- ── over the finished picture (DrawWind, DrawCloudCover) ───────────────────
-- the cover's / wind's colours with DAY / NIGHT: the hour's haze over them
-- (upstream turns them to the hour's cloud deck, SkyCoverColours)
local function hourly(r, g, b)
  local light = Night.enabled() and Night.light() or nil
  if light and light.haze then return r * light.haze[1], g * light.haze[2], b * light.haze[3] end
  return r, g, b
end

local function seconds() return love.timer.getTime() end

local quad
local function subQuad(img, u0, v0, ru, rv)
  local w, h = img:getDimensions()
  quad = quad or love.graphics.newQuad(0, 0, 1, 1, w, h)
  quad:setViewport(u0 * w, v0 * h, ru * w, rv * h, w, h)
  return quad
end

-- 240x160 picture space, scaled into the game's rectangle
local W, H = 240, 160
local gradMesh
local function grad(x, y, w, h, c0, c1, c2, c3)       -- TL, TR, BL, BR colours (rgba)
  gradMesh = gradMesh or love.graphics.newMesh(4, "fan", "stream")
  gradMesh:setVertices({
    { x, y, 0, 0, c0[1], c0[2], c0[3], c0[4] }, { x + w, y, 1, 0, c1[1], c1[2], c1[3], c1[4] },
    { x + w, y + h, 1, 1, c3[1], c3[2], c3[3], c3[4] }, { x, y + h, 0, 1, c2[1], c2[2], c2[3], c2[4] } })
  love.graphics.draw(gradMesh)
end

local function windRandom(s)
  s = u32(mul32(s, 1664525) + 1013904223)
  return s, math.floor(s / 256)
end
local function windUnit(s)
  local r
  s, r = windRandom(s)
  return s, (r % 65536) / 65535
end

function Fly.drawWind(strength)
  local k = math.min(strength, 1)
  if k <= 0.005 then return end
  local hr, hg, hb = hourly(240 / 255, 244 / 255, 250 / 255)
  local wr, wg, wb = hourly(1, 1, 1)
  local edge, none = { hr, hg, hb, k * 0.6 }, { hr, hg, hb, 0 }
  local band = H * 0.45
  grad(0, 0, W, band, edge, edge, none, none)
  grad(0, H - band, W, band, none, none, edge, edge)
  grad(0, 0, band, H, edge, none, edge, none)
  grad(W - band, 0, band, H, none, edge, none, edge)
  local img = Fly.fogImage()
  if not img then return end
  local s, cx, cy, t = 0x9E3779B9, W * 0.5, H * 0.5, seconds()
  local u
  local verts = {}                                   -- one mesh for all 30 (cheap on phones)
  local function corner(mx, my, ca, sa, lx, ly, uu, vv, a)
    verts[#verts + 1] = { mx + lx * ca - ly * sa, my + lx * sa + ly * ca, uu, vv, wr, wg, wb, a }
  end
  for i = 0, 29 do
    s, u = windUnit(s); local angle = (i + u * 0.8) * (6.2831853 / 30)
    local dx, dy = math.cos(angle), math.sin(angle)
    s, u = windUnit(s); local inner = 50 + u * 80
    local length = 280 - inner
    s, u = windUnit(s); local thick = 8 + u * 16
    s, u = windUnit(s); local alpha = k * (0.3 + u * 0.45)
    s, u = windUnit(s); local speed = 0.9 * (0.7 + u * 0.6)
    s, u = windUnit(s); local v0 = u
    s, u = windUnit(s); local ru, rv = 0.45 + u * 0.35, thick / 128 * 0.5
    local u0 = math.fmod(-t * speed, 1)
    if u0 < 0 then u0 = u0 + 1 end
    local mx, my = cx + dx * (inner + length * 0.5), cy + dy * (inner + length * 0.5)
    -- the noise drawn out along the wisp (repeating texture), clear at its
    -- inner end (tip) and at `alpha` at its outer end (base)
    local ca, sa, hl, ht = math.cos(angle), math.sin(angle), length / 2, thick / 2
    corner(mx, my, ca, sa, -hl, -ht, u0, v0, 0)
    corner(mx, my, ca, sa, hl, -ht, u0 + ru, v0, alpha)
    corner(mx, my, ca, sa, hl, ht, u0 + ru, v0 + rv, alpha)
    corner(mx, my, ca, sa, -hl, -ht, u0, v0, 0)
    corner(mx, my, ca, sa, hl, ht, u0 + ru, v0 + rv, alpha)
    corner(mx, my, ca, sa, -hl, ht, u0, v0 + rv, 0)
  end
  Fly.windMesh = Fly.windMesh or love.graphics.newMesh(#verts, "triangles", "stream")
  Fly.windMesh:setVertices(verts)
  Fly.windMesh:setTexture(img)
  love.graphics.draw(Fly.windMesh)
end

function Fly.drawCover(amount)
  local k = math.min(amount, 1)
  if k <= 0.005 then return end
  local cr, cg, cb = hourly(238 / 255, 242 / 255, 248 / 255)
  local sr, sg, sb = hourly(1, 1, 1)
  love.graphics.setColor(cr, cg, cb, k * k)
  love.graphics.rectangle("fill", 0, 0, W, H)
  local img = Fly.fogImage()
  if img then
    local t = seconds()
    local list = { { 1.6, 0.030, 0.012, 225 }, { 3.1, -0.055, 0.028, 150 } }
    for _, sh in ipairs(list) do
      local u, v = math.fmod(t * sh[2], 1), math.fmod(t * sh[3], 1)
      local ru, rv = sh[1], sh[1] * H / W
      love.graphics.setColor(sr, sg, sb, k * sh[4] / 255)
      love.graphics.draw(img, subQuad(img, u, v, ru, rv), 0, 0, 0, W / (ru * 128), H / (rv * 128))
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- main.lua's render.hud: the wind while the camera is up and uncovered, then
-- the cover, over the game's rectangle (FrameFly)
function Fly.drawOverlay(viewport)
  if f.phase == "idle" then return end
  local fr = Fly.frameNow()
  local drawn = Fly.clock - Fly.drewClock <= 2
  if not ((drawn and fr.lift > 0.005 and fr.whiteout < 0.995) or fr.whiteout > 0.005) then return end
  -- the 3D world fills the window (Render's target is the window's size),
  -- so the cover does too: the 240x160 picture scaled to cover it, centred
  -- (the engine's render.hud seam often hands no viewport over)
  local ww, wh = love.graphics.getDimensions()
  local s = math.max(ww / W, wh / H)
  love.graphics.push("all")
  love.graphics.setShader()
  love.graphics.setCanvas()
  love.graphics.origin()
  love.graphics.setScissor(0, 0, ww, wh)
  love.graphics.translate((ww - W * s) * 0.5, (wh - H * s) * 0.5)
  love.graphics.scale(s, s)
  love.graphics.setBlendMode("alpha")
  if drawn and fr.lift > 0.005 and fr.whiteout < 0.995 then
    Fly.drawWind(clamp(fr.lift, 0, 1) * (1 - fr.whiteout))
  end
  if fr.whiteout > 0.005 then Fly.drawCover(fr.whiteout) end
  -- e3ds15: the sky scene over the closed cover (present.inc FrameFly)
  local n = Fly.skyFrame()
  if n and FlySky.loaded() then
    FlySky.sounds(n)
    local cr, cg, cb = hourly(238 / 255, 242 / 255, 248 / 255)
    FlySky.draw(n, Fly.fogImage(), { cr, cg, cb })
  end
  love.graphics.pop()
end

return Fly
