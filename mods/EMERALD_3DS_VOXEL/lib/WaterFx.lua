-- e3ds19: the water's two lights in the 3D world (Emerald 3DS 3410f93):  -- e3ds19
--
--  * REFLECTIONS (voxel_entities.c IsReflectiveFootprint / ReflectionGround-
--    Compute / EmitReflection, voxel_world.c VoxelWorld_IsVisibleReflective-
--    Surface, ctr_voxel.c CtrVoxel_Draw's reflection pass): a walker the game
--    gives a reflection (ObjectEventCheckForReflectiveSurface: the engine's
--    OverworldState:reflectionSearch) has its own picture laid mirrored on
--    the water south of it, cut across the card in 4 strips, each grown in
--    quarter tiles (to 1.75) only over cells that are visibly water or ice,
--    so a reflection comes in with the walker over a puddle and never spills
--    onto a bank.  Drawn at 0x60 alpha in the day's light, depth tested,
--    writing none.  No option (upstream has none).
--
--  * GLITTER (ctr_voxel.c UpdateGlitter / GlitterEmit / GlitterShapeFor /
--    GlitterHour / DrawGlitter, MakeGlitterTextures): the sparkling path of
--    reflected sunlight on open water, running towards the sun (a faint cool
--    one under the moon with DAY/NIGHT on CLOCK), additive, noise through a
--    path mask.  The cells and their quads are rebuilt only when the camera's
--    cell, the sun's key or the maps change; the mask is worked out in the
--    shader from the same formulas the upstream texture is made from.
--    Option WATER GLITTER (settings.txt voxel_glitter, on by default).

local V = ...

local Data = V.require("Data")
local Night = V.require("Night")
local Weather3D = V.require("Weather3D")

local WaterFx = {}
local floor, max, min, abs, sqrt, sin, cos, pi = math.floor, math.max, math.min, math.abs, math.sqrt,
  math.sin, math.cos, math.pi

WaterFx.KEY = "glitter"               -- the mod option: "on" | "off"

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end

function WaterFx.glitterOn()
  local env = os.getenv("E3DS_GLITTER19")
  if env == "0" then return false elseif env == "1" then return true end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(WaterFx.KEY)
  return value ~= "off"
end

function WaterFx.reflectOn() return os.getenv("E3DS_REFLECT19") ~= "0" end

-- ── which cells reflect (VoxelWorld_IsVisibleReflectiveSurface) ───────────
local MB_PUDDLE, MB_ICE, MB_UNDER_BRIDGE = 0x16, 0x20, 0x2B
WaterFx.MB = { PUDDLE = MB_PUDDLE, ICE = MB_ICE, UNDER_BRIDGE = MB_UNDER_BRIDGE }

-- set: the game's MetatileBehavior_IsReflective set (behaviour -> true)
function WaterFx.visibleReflective(set, behaviour, secondary, metatile)
  if not behaviour then return false end
  if not ((set and set[behaviour]) or behaviour == MB_ICE) then return false end
  -- a bridge's deck over a pond (Route 104's pier): the planks are no water
  if behaviour == MB_UNDER_BRIDGE then return false end
  -- Fortree's 0x288-0x29A puddles are grass art
  if behaviour == MB_PUDDLE and secondary == "gTileset_Fortree" and metatile
     and metatile >= 0x288 and metatile <= 0x29A then return false end
  return true
end

-- r: { list, instanceAt, reliefAt, state }; a cache of the cells' answers
-- kept per instance (cleared when its live patch changes the cells)
local cellCache = setmetatable({}, { __mode = "k" })
local function reflectiveAt(r, x, z)
  local e, lx, lz = r.instanceAt(r.list, x, z)
  if not e then return false end
  local inst = e.inst
  local c = cellCache[inst]
  if not c or c.patch ~= inst.patchGround then c = { patch = inst.patchGround }; cellCache[inst] = c end
  local k = lz * 4096 + lx
  local hit = c[k]
  if hit ~= nil then return hit end
  local map = inst.map
  local okB, b = pcall(map.cellBehaviour, map, lx, lz)
  local metatile
  if okB and b == MB_PUDDLE then
    local okM, id = pcall(map.blockAt, map, lx, lz)
    metatile = okM and id and id % 1024 or nil
  end
  hit = okB and WaterFx.visibleReflective(r.set, b, inst.sec, metatile) or false
  c[k] = hit
  return hit
end

local EPS = 0.0001
local function footprint(r, ax, az, bx, bz, length)
  local x0, x1 = floor(min(ax, bx) + EPS), floor(max(ax, bx) - EPS)
  local z0, z1 = floor(min(az, bz) + EPS), floor(max(az, bz) + length - EPS)
  for z = z0, z1 do
    for x = x0, x1 do
      if not reflectiveAt(r, x, z) then return false end
    end
  end
  return true
end

WaterFx.STRIPS = 4
-- ReflectionGroundCompute: the near edge's lift and shift and how far the
-- water runs under each strip (cx, nearZ: world cells; right = +x, no yaw)
function WaterFx.ground(r, cx, nearZ, halfW, fullLength)
  local lift, shift = r.reliefAt(r.list, cx, nearZ + 0.5)
  local lengths = {}
  local strips = WaterFx.STRIPS
  for s = 0, strips - 1 do
    local a, b = halfW * (2 * s / strips - 1), halfW * (2 * (s + 1) / strips - 1)
    lengths[s] = 0
    local nextL = 0.25
    while nextL <= fullLength + 0.0001 do
      if not footprint(r, cx + a, nearZ, cx + b, nearZ, nextL) then break end
      lengths[s] = nextL
      nextL = nextL + 0.25
    end
  end
  return shift, lift + 0.035, lengths
end

-- EmitReflection for one card: its quads, each { 4 x {x, y, z, u, v} }
local memo = setmetatable({}, { __mode = "k" })
function WaterFx.reflectionQuads(r, c)
  local halfW = c.reflW or c.halfW
  local cardLength = c.height
  local full = min(1.75, cardLength)
  local cx, nearZ = c.x, c.wz + 0.5
  local key = cx * 1e6 + nearZ * 97 + halfW * 13 + full
  local m = c.ent and memo[c.ent]
  local shift, y, lengths
  if m and m.key == key and m.patch == r.patch then
    shift, y, lengths = m.shift, m.y, m.lengths
  else
    shift, y, lengths = WaterFx.ground(r, cx, nearZ, halfW, full)
    if c.ent then memo[c.ent] = { key = key, patch = r.patch, shift = shift, y = y, lengths = lengths } end
  end
  local quads = {}
  local strips = WaterFx.STRIPS
  local s = 0
  while s < strips do
    local length = lengths[s]
    local e = s + 1
    while e < strips and lengths[e] == length do e = e + 1 end
    if length >= 0.25 then
      local t0, t1 = s / strips, e / strips
      local a, b = halfW * (2 * t0 - 1), halfW * (2 * t1 - 1)
      local ax, bx, z = cx + a, cx + b, nearZ + shift
      local ua, ub = c.u0 + (c.u1 - c.u0) * t0, c.u0 + (c.u1 - c.u0) * t1
      local vFar = c.v1 + (c.v0 - c.v1) * (length / cardLength)
      quads[#quads + 1] = { { ax, y, z, ua, c.v1 }, { bx, y, z, ub, c.v1 },
                            { bx, y, z + length, ub, vFar }, { ax, y, z + length, ua, vFar } }
    end
    s = e
  end
  return quads
end

WaterFx.ALPHA = 0x60 / 255

local reflMesh
-- the reflection pass: sh = the world shader (its fadeOut uniform), r as
-- above plus format; cards = Render's.  Returns the quads drawn.
function WaterFx.drawReflections(sh, r, cards)
  if not WaterFx.reflectOn() then return 0 end
  local state = r.state
  if not (state and state.reflectionSearch) then return 0 end
  local okSet, set = pcall(state.reflectiveBehaviours, state)
  r.set = okSet and set or nil
  if not r.set then return 0 end
  local n = 0
  for _, c in ipairs(cards) do
    if c.ent then
      local okS, cells = pcall(state.reflectionSearch, state, c.ent)
      if okS and cells then
        local quads = WaterFx.reflectionQuads(r, c)
        if #quads > 0 then
          if n == 0 then
            love.graphics.setDepthMode("lequal", false)
            love.graphics.setBlendMode("alpha")
            sh:send("fadeOut", 1 - WaterFx.ALPHA)
            sh:send("shadowOn", 0)
          end
          if not reflMesh then
            reflMesh = love.graphics.newMesh(r.format, {
              { 0, 0, 0, 0, 0, 1, 1, 1, 1 }, { 0, 0, 0, 0, 0, 1, 1, 1, 1 },
              { 0, 0, 0, 0, 0, 1, 1, 1, 1 }, { 0, 0, 0, 0, 0, 1, 1, 1, 1 } }, "fan", "stream")
          end
          for _, q in ipairs(quads) do
            reflMesh:setVertices({
              { q[1][1], q[1][2], q[1][3], q[1][4], q[1][5], 1, 1, 1, 1 },
              { q[2][1], q[2][2], q[2][3], q[2][4], q[2][5], 1, 1, 1, 1 },
              { q[3][1], q[3][2], q[3][3], q[3][4], q[3][5], 1, 1, 1, 1 },
              { q[4][1], q[4][2], q[4][3], q[4][4], q[4][5], 1, 1, 1, 1 } })
            reflMesh:setTexture(c.img)
            love.graphics.draw(reflMesh)
            n = n + 1
          end
        end
      end
    end
  end
  if n > 0 then
    sh:send("fadeOut", 0)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setBlendMode("replace")
  end
  return n
end

-- ── the glitter ───────────────────────────────────────────────────────────
local RESERVE = 600                   -- VOXEL_GLITTER_RESERVE vertices (100 quads)
local DIM = 64                        -- VOXEL_GLITTER_DIM
WaterFx.MIN = 0.03                    -- VOXEL_GLITTER_MIN
local PEAK_V, HW0, HW1, MASK = 0.42, 0.09, 0.36, 0.30
local MARGIN, SHIFT_MARGIN = 1.8, 3.0
local PERIOD_X, PERIOD_Z, DRIFT_X, DRIFT_Z = 9.0, 6.0, 0.55, 0.30
local SHORE_INSET = 6 / 16
-- open water's behaviours (VOXEL_MB_*): pond, deep, Sootopolis's, ocean, the
-- shallows, no-surfacing, seaweed and the four currents
local OPEN = { [16] = true, [18] = true, [20] = true, [21] = true, [23] = true, [25] = true, [34] = true,
               [80] = true, [81] = true, [82] = true, [83] = true }
WaterFx.OPEN = OPEN

local function smooth(e0, e1, x)
  local t = clamp((x - e0) / (e1 - e0), 0, 1)
  return t * t * (3 - 2 * t)
end
function WaterFx.halfWidth(v) return HW0 + HW1 * clamp(v, 0, 1) end
function WaterFx.along(v)
  return v < PEAK_V and smooth(0, PEAK_V, v) or 1 - smooth(PEAK_V, 1, v)
end
-- the mask texture's value at (u, v) (MakeGlitterTextures)
function WaterFx.mask(u, v)
  if v <= 0 or v >= 1 then return 0 end
  local q = abs(u - 0.5) / WaterFx.halfWidth(v)
  if q >= 1 then return 0 end
  return (1 - q * q) * (1 - q * q) * WaterFx.along(v) * MASK
end

-- the noise: white noise (the same LCG) averaged over 4 x 2 texels, evened
-- to a flat histogram; a DIM x DIM table of 0-255, row-major
function WaterFx.noise()
  local N, KX, KY = DIM * DIM, 4, 2
  local white, seed = {}, 0x2545F491
  for i = 0, N - 1 do
    seed = (seed * 1664525 + 1013904223) % 4294967296
    white[i] = floor(seed / 16777216)
  end
  local sums, rank = {}, {}
  for y = 0, DIM - 1 do
    for x = 0, DIM - 1 do
      local sum = 0
      for dy = 0, KY - 1 do
        for dx = 0, KX - 1 do sum = sum + white[((y + dy) % DIM) * DIM + ((x + dx) % DIM)] end
      end
      sums[y * DIM + x] = sum
      rank[sum] = (rank[sum] or 0) + 1
    end
  end
  local before, place = 0, {}
  for s = 0, 255 * KX * KY do
    local count = rank[s] or 0
    place[s] = before + floor(count / 2)
    before = before + count
  end
  local out = {}
  for i = 0, N - 1 do out[i] = floor((place[sums[i]] * 255 + floor((N - 1) / 2)) / (N - 1)) end
  return out
end

-- 3ds_daynight.c sKeys' rays column and the rays' colour (minute, rays, r, g, b)
local RAYS = {
  { 0, 0.00, 1.00, 1.00, 1.00 }, { 150, 0.00, 1.00, 1.00, 1.00 }, { 255, 0.00, 1.00, 1.00, 1.00 },
  { 315, 1.10, 1.00, 0.80, 0.66 }, { 390, 1.50, 1.00, 0.88, 0.72 }, { 480, 1.10, 0.96, 0.98, 1.00 },
  { 600, 0.90, 1.00, 1.00, 1.00 }, { 900, 0.90, 1.00, 1.00, 1.00 }, { 990, 1.15, 1.00, 0.93, 0.78 },
  { 1050, 1.70, 1.00, 0.82, 0.55 }, { 1110, 1.60, 1.00, 0.66, 0.48 }, { 1155, 0.50, 1.00, 0.58, 0.52 },
  { 1200, 0.00, 1.00, 1.00, 1.00 }, { 1290, 0.00, 1.00, 1.00, 1.00 },
}
local function tangent(i, c)
  local N = #RAYS
  local p, n = (i - 2) % N + 1, i % N + 1
  local h0, h1 = RAYS[i][1] - RAYS[p][1], RAYS[n][1] - RAYS[i][1]
  if h0 <= 0 then h0 = h0 + 1440 end
  if h1 <= 0 then h1 = h1 + 1440 end
  local d0 = (RAYS[i][c] - RAYS[p][c]) / h0
  local d1 = (RAYS[n][c] - RAYS[i][c]) / h1
  if d0 * d1 <= 0 then return 0 end
  local w0, w1 = 2 * h1 + h0, h1 + 2 * h0
  return (w0 + w1) / (w0 / d0 + w1 / d1)
end
-- the rays' strength and colour at a minute (CtrDayNight_At's K_RAYS, K_RAY_RGB)
function WaterFx.raysAt(minute)
  minute = minute % 1440
  local N, i = #RAYS, 1
  while i < N and RAYS[i + 1][1] <= minute do i = i + 1 end
  local n = i % N + 1
  local h = RAYS[n][1] - RAYS[i][1]
  if h <= 0 then h = h + 1440 end
  local t = (minute - RAYS[i][1]) / h
  local t2, t3 = t * t, t * t * t
  local v = {}
  for c = 2, 5 do
    local y0, y1 = RAYS[i][c], RAYS[n][c]
    if y0 == y1 then v[c] = y0
    else
      v[c] = (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * h * tangent(i, c)
           + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * h * tangent(n, c)
    end
  end
  return v[2], { v[3], v[4], v[5] }
end

-- the sun's place (3ds_daynight.c SunPath) at a minute: dx, dz, altitude
function WaterFx.sunPath(minute)
  local p = clamp((minute - 240) / 960, 0, 1)
  local alt = sin(p * pi)
  return -1.35 * cos(p * pi), 0.35 + 0.20 * alt, alt
end
local MOON_DX, MOON_DZ, MOON_ALT = -0.85, 0.55, 0.50

-- the hour (GlitterHour): the cycle's light (Night.at) or nil when untimed;
-- returns the hour's gain, moon?, and the cycle's sun place and ray colour
function WaterFx.hour(light)
  if not light then return 0.45, false, 0.85, 0.55, 0.55, { 1, 1, 1 } end   -- VOXEL_GLITTER_FIXED, the legacy sun
  local minute = light.minute or 720
  local rays, rgb = WaterFx.raysAt(minute)
  local dx, dz, alt = WaterFx.sunPath(minute)
  local sun = min(1, rays)
  local night = 0.35 * (light.glow or 0) * (light.glow or 0)
  if sun >= night then
    return (sun - night) * (0.55 + 0.45 * (1 - alt)), false, dx, dz, alt, rgb
  end
  return (night - sun) * 0.85, true, dx, dz, alt, rgb
end

-- each weather's own gain on a clear day (BaseLightFor's light.glitter)
local WEATHER_GAIN = { clear = 1.00, sun = 1.35, shade = 0.25 }
function WaterFx.weatherGain(class) return WEATHER_GAIN[class or "clear"] or 0 end

-- the gain and the path for this frame: { gain, sx, sz, width, length,
-- invLength, back, moon, rgb } (GlitterStrength, GlitterShapeFor, DrawGlitter's colour)
function WaterFx.shape(light, weatherClass, neutral)
  local hour, moon, dx, dz, alt, rays = WaterFx.hour(light)
  local gain = clamp(WaterFx.weatherGain(weatherClass) * hour, 0, 1)
  gain = gain * (1 - clamp(neutral or 0, 0, 1))                      -- e3ds23: the swoop's neutral light (LightFor().glitter x (1 - neutral))
  if moon then dx, dz, alt = MOON_DX, MOON_DZ, MOON_ALT end
  local len = sqrt(dx * dx + dz * dz)
  if len < 0.001 then dx, dz, len = 0, 1, 1 end
  local low = 1 - clamp(alt, 0, 1)
  local s = { gain = gain, moon = moon, sx = -dx / len, sz = -dz / len }
  s.length = moon and 18 or 12 + 20 * low
  s.width = moon and 5 or 7 + 9 * low
  s.invLength = 1 / s.length
  local peak = moon and 4 or 4 + low
  s.back = PEAK_V * s.length - peak
  local base = moon and { 0.62, 0.78, 1.00 } or { 1.00, 0.99, 0.95 }
  s.rgb = {}
  for i = 1, 3 do
    local c = moon and base[i] or base[i] * clamp(rays[i], 0, 1)
    s.rgb[i] = clamp(c * gain, 0, 1)
  end
  return s
end

-- GlitterInPath: the ground point (x, z) (drawn) inside the footprint
function WaterFx.inPath(s, tx, tz, shrink, x, z, slack)
  local rx, rz = x - tx, z - tz
  local v = (rx * s.sx + rz * s.sz + s.back) * s.invLength
  local a = abs(rz * s.sx - rx * s.sz)
  local slackV = slack * s.invLength
  local low = PEAK_V * (1 - shrink)
  local high = PEAK_V + (1 - PEAK_V) * shrink
  if v < low - slackV or v > high + slackV then return false end
  return a <= WaterFx.halfWidth(v) * shrink * s.width + slack
end

-- GlitterBounds: the footprint's rectangle (drawn), slack included
function WaterFx.bounds(s, tx, tz, shrink)
  local low = PEAK_V * (1 - shrink)
  local high = PEAK_V + (1 - PEAK_V) * shrink
  local slack = MARGIN + SHIFT_MARGIN
  local across = WaterFx.halfWidth(high) * shrink * s.width + slack
  local b = { tx, tz, tx, tz }
  for corner = 0, 3 do
    local hi = corner % 2 == 1
    local along = ((hi and high or low) + (hi and 1 or -1) * slack * s.invLength) * s.length - s.back
    local side = corner >= 2 and across or -across
    local x = tx + s.sx * along - s.sz * side
    local z = tz + s.sz * along + s.sx * side
    b[1], b[2], b[3], b[4] = min(b[1], x), min(b[2], z), max(b[3], x), max(b[4], z)
  end
  return b
end

-- the cell's kind: "open" (glitters), "water" (other water: no bank), nil = land
local function kindAt(r, x, z)
  local e, lx, lz = r.instanceAt(r.list, x, z)
  if not (e and e.inst.outdoor) then return nil end
  local inst = e.inst
  local hasRegions = Data.regions and Data.regions.layouts and Data.regions.layouts[inst.layout]
  if hasRegions and Data.roleAt(inst.layout, lx, lz) ~= Data.ROLE.WATER then return nil end
  local okB, b = pcall(inst.map.cellBehaviour, inst.map, lx, lz)
  if not okB then return nil end
  if OPEN[b] then return "open", e end
  if hasRegions then return "water", e end
  return nil
end

-- GlitterEmit: the quads of one build, rows of open water in the footprint,
-- one level and one pair of north/south banks a quad; returns quads, cells,
-- overflow
function WaterFx.emit(r, s, tx, tz, shrink, view)
  local b = WaterFx.bounds(s, tx, tz, shrink)
  local quads, cells = {}, 0
  local limit = RESERVE / 6
  local kinds = r.kinds
  local function kind(x, z)
    local k = z * 8192 + x
    local hit = kinds[k]
    if hit == nil then
      local kk, e = kindAt(r, x, z)
      hit = { kk or false, e }
      kinds[k] = hit
    end
    return hit[1], hit[2]
  end
  local function land(x, z) return kind(x, z) == false end
  for _, e in ipairs(r.list) do
    local inst = e.inst
    if inst.outdoor then
      local drawn = (inst.base or 0) + (e.dz or 0)
      local x0 = max(floor(b[1]), floor(e.ox), view[1])
      local x1 = min(math.ceil(b[3]) + 1, floor(e.ox) + inst.width, view[3])
      local z0 = max(floor(b[2] - drawn - SHIFT_MARGIN), floor(e.oy), view[2])
      local z1 = min(math.ceil(b[4] - drawn + SHIFT_MARGIN) + 1, floor(e.oy) + inst.height, view[4])
      for z = z0, z1 - 1 do
        local open, start, runLift, runShift, runShores, lastShores = false, x0, 0, 0, 0, 0
        for x = x0, x1 do
          local take, lift, shift, shores = false, 0, 0, 0
          if x < x1 and WaterFx.inPath(s, tx, tz, shrink, x + 0.5, z + 0.5 + drawn, MARGIN + SHIFT_MARGIN) then
            local k, owner = kind(x, z)
            if k == "open" and owner and owner.inst == inst then
              lift, shift = r.reliefAt(r.list, x + 0.5, z + 0.5)
              take = WaterFx.inPath(s, tx, tz, shrink, x + 0.5, z + 0.5 + shift, MARGIN)
              if take then
                shores = (land(x - 1, z) and 1 or 0) + (land(x + 1, z) and 2 or 0)
                       + (land(x, z - 1) and 4 or 0) + (land(x, z + 1) and 8 or 0)
              end
            end
          end
          local ns = floor(shores / 4) % 4
          if open and (not take or lift ~= runLift or shift ~= runShift or ns ~= floor(runShores / 4) % 4) then
            local xa = start + (runShores % 2 == 1 and SHORE_INSET or 0)
            local xb = x - (floor(lastShores / 2) % 2 == 1 and SHORE_INSET or 0)
            local za = z + (floor(runShores / 4) % 2 == 1 and SHORE_INSET or 0)
            local zb = z + 1 - (floor(runShores / 8) % 2 == 1 and SHORE_INSET or 0)
            if xb > xa and zb > za then
              if #quads >= limit then return quads, cells, true end
              quads[#quads + 1] = { xa, za + runShift, xb, zb + runShift, runLift }
            end
            cells = cells + (x - start)
            open = false
          end
          if take and not open then
            open, start, runLift, runShift, runShores = true, x, lift, shift, shores
          end
          if take then lastShores = shores end
        end
      end
    end
  end
  return quads, cells, false
end

local SHRINKS = { 1.0, 0.82, 0.66, 0.50, 0.36 }
local first = 1
-- GlitterBuild: a path that fits the reserve
function WaterFx.build(r, s, tx, tz, view)
  local k, quads, cells, shrink = first, nil, 0, 1
  while true do
    local overflow
    shrink = SHRINKS[k]
    quads, cells, overflow = WaterFx.emit(r, s, tx, tz, shrink, view)
    if not overflow or k == #SHRINKS then break end
    k = k + 1
  end
  first = (k > 1 and #quads * 6 * 5 < RESERVE * 3) and k - 1 or k
  return quads, cells, shrink
end

local GLITTER_SHADER = [[
varying vec3 vW;
varying float vDist;
#ifdef VERTEX
uniform mat4 vp;
uniform mat4 view;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vW = vertex_position.xyz;
  vDist = -(view * vertex_position).z;
  return vp * vertex_position;
}
#endif
#ifdef PIXEL
uniform vec4 path;      // sx, sz, 1 / width, 1 / length
uniform vec3 at;        // the camera's target x, z; back
uniform vec2 drift;     // the noise's place under the target, wrapped
uniform Image noiseTex;
uniform vec3 haze;      // start, scale, max
uniform vec3 colour;
float sm(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
  float rx = vW.x - at.x, rz = vW.z - at.y;
  float u = 0.5 + (rz * path.x - rx * path.y) * path.z;
  float v = (rx * path.x + rz * path.y + at.z) * path.w;
  float m = 0.0;
  if (v > 0.0 && v < 1.0) {
    float q = abs(u - 0.5) / (0.09 + 0.36 * v);
    if (q < 1.0) {
      float al = v < 0.42 ? sm(0.0, 0.42, v) : 1.0 - sm(0.42, 1.0, v);
      m = (1.0 - q * q) * (1.0 - q * q) * al * 0.30;
    }
  }
  float n = Texel(noiseTex, vec2(rx / 9.0, rz / 6.0) + drift).r;
  float a = clamp((clamp(n + m - 0.5, 0.0, 1.0) - 0.5) * 4.0, 0.0, 1.0);
  float h = clamp((vDist - haze.x) * haze.y, 0.0, haze.z);
  return vec4(colour, a * (1.0 - h));
}
#endif
]]

local g = { quads = nil, mesh = nil, key = nil, count = 0, cells = 0, builds = 0 }
WaterFx.glitterState = g
local glitShader, noiseImage

local function resources(compat)
  if glitShader == nil then
    local ok, made = pcall(love.graphics.newShader, compat(GLITTER_SHADER))
    glitShader = ok and made or false
    if not ok then V.log("glitter shader failed: %s", tostring(made)) end
  end
  if noiseImage == nil then
    local ok, made = pcall(function()
      local t = WaterFx.noise()
      local d = love.image.newImageData(DIM, DIM)
      d:mapPixel(function(x, y) local v = t[y * DIM + x] / 255 return v, v, v, 1 end)
      local img = love.graphics.newImage(d)
      img:setFilter("linear", "linear")
      img:setWrap("repeat", "repeat")
      return img
    end)
    noiseImage = ok and made or false
    if not ok then V.log("glitter noise failed: %s", tostring(made)) end
  end
  return glitShader or nil, noiseImage or nil
end

function WaterFx.release()
  if g.mesh then pcall(g.mesh.release, g.mesh) end
  g.mesh, g.quads, g.key, g.count = nil, nil, nil, 0
end

-- UpdateGlitter + DrawGlitter: r = { list, instanceAt, reliefAt, compat, vp,
-- view, tx, tz, haze, light (Night.light() or nil), weather (class), listKey,
-- patch, flying }.  Returns the quads drawn.
function WaterFx.drawGlitter(r)
  g.count = 0
  if not WaterFx.glitterOn() or r.flying then WaterFx.release() return 0 end
  local neutral = r.neutral                                          -- e3ds23
  if neutral == nil then local Sw = V.require("Swoop"); neutral = Sw.neutralOf(Sw.frameNow()) end   -- e3ds23
  local s = WaterFx.shape(r.light, r.weather, neutral)               -- e3ds23
  if s.gain < WaterFx.MIN then WaterFx.release() return 0 end
  local cellX, cellZ = floor(r.tx), floor(r.tz)
  local key = table.concat({ floor(s.sx * 48 + 0.5), floor(s.sz * 48 + 0.5), floor(s.length * 2 + 0.5),
    floor(s.width * 4 + 0.5), s.moon and 1 or 0, cellX, cellZ, r.listKey or "", tostring(r.patch) }, ",")
  if g.key ~= key then
    local t0 = love.timer and love.timer.getTime() or os.clock()
    r.kinds = (g.kindKey == (r.listKey or "") .. tostring(r.patch)) and g.kinds or {}
    g.kinds, g.kindKey = r.kinds, (r.listKey or "") .. tostring(r.patch)
    local view = { cellX - 40, cellZ - 40, cellX + 40, cellZ + 40 }
    local quads, cells = WaterFx.build(r, s, r.tx, r.tz, view)
    g.key, g.quads, g.cells, g.builds = key, quads, cells, g.builds + 1
    if g.mesh then pcall(g.mesh.release, g.mesh) end
    g.mesh = nil
    if #quads > 0 then
      local verts = {}
      for _, q in ipairs(quads) do
        local y = q[5] + 0.008
        local a, b, c, d = { q[1], y, q[2] }, { q[3], y, q[2] }, { q[3], y, q[4] }, { q[1], y, q[4] }
        verts[#verts + 1] = a; verts[#verts + 1] = b; verts[#verts + 1] = c
        verts[#verts + 1] = a; verts[#verts + 1] = c; verts[#verts + 1] = d
      end
      local okM, mesh = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 } }, verts, "triangles", "static")
      g.mesh = okM and mesh or nil
    end
    g.buildMs = ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
    if os.getenv("E3DS_TIMING") then
      V.log("glitter: %d quads, %d cells, %.2f ms, sun %.2f,%.2f%s gain %.2f", #quads, cells, g.buildMs,
            s.sx, s.sz, s.moon and " (moon)" or "", s.gain)
    end
  end
  if not g.mesh then return 0 end
  local sh, noise = resources(r.compat)
  if not (sh and noise) then return 0 end
  local seconds = (love.timer and love.timer.getTime() or 0) % 86400
  local du = (r.tx - DRIFT_X * seconds) / PERIOD_X
  local dv = (r.tz - DRIFT_Z * seconds) / PERIOD_Z
  love.graphics.setShader(sh)
  sh:send("vp", "row", r.vp)
  sh:send("view", "row", r.view)
  sh:send("path", { s.sx, s.sz, 1 / s.width, s.invLength })
  sh:send("at", { r.tx, r.tz, s.back })
  sh:send("drift", { du - floor(du), dv - floor(dv) })
  sh:send("noiseTex", noise)
  sh:send("haze", r.haze or { 0, 0, 0 })
  sh:send("colour", s.rgb)
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("add")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(g.mesh)
  g.count = #g.quads
  return g.count
end

return WaterFx
