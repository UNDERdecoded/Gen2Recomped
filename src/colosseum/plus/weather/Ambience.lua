-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ WEATHER, round 1: the FIELD AMBIENCE on the open road (plus/weather/Weather drives it):
--   * SAND STREAKS: thin camera-facing ribbons stretched along the wind, a few units over the ground, and
--     SAND SHEETS: wide, faint quads lying on the ground sliding with the wind - both in the disc's own dust
--     sprite (world_map's bike_effect bank, the journey bike's dust: field/Bike35, by reference from the
--     player's cache at run time; an original soft dot when the cache has none);
--   * DUST BUNNIES: rolling tumbleweed-like dust balls (an ORIGINAL twig-ball sprite made at run time, turning
--     as it rolls; a soft shadow; dust puffs where it lands), bouncing with the wind, gone off-screen and back
--     in from upwind;
--   * the SANDSTORM: three times the streaks, longer and higher, the bunnies hurried, and a screen-space haze
--     (a dust-coloured gradient + two wind-scrolled ORIGINAL noise layers) over the 3D view.
-- Drawn inside the road's 3D pass (road/RoadPatch.draw3d's "-- weather" line): depth-tested against the
-- terrain / bike / Wes, no depth write, one draw call per texture. Density by graphics quality: LOW / phones
-- a third of the particles and one bunny (DENSITY), so the JIT-off phone pass keeps its frame.

local M = {}
M.OFF = false
M.DENSITY = { high = 1.0, medium = 0.85, low = 0.32 }
M.STREAKS = 260           -- at sand 1, full wind, desktop
M.STORM_STREAKS = 520     -- added at storm strength 1 (desktop)
M.RADIUS, M.RADIUS_LOW = 330, 260   -- the streaks' circle (centred ahead of the camera: Weather passes cx / cz)
M.NEAR = 34                  -- u: streaks fade out toward the eye (from NEAR x 2.5 to NEAR)
M.SAND = { 1.0, 0.9, 0.7 }   -- lighter than the ground: blown sand catches the light
M.HAZE = { 0.80, 0.66, 0.46 }
M.stats = { live = 0, drawn = 0, bunnies = 0, puffs = 0, ms = 0, drawMs = 0, samples = 0, frames = 0, overlay = 0 }

local sin, cos, sqrt, random, floor = math.sin, math.cos, math.sqrt, math.random, math.floor

-- ---- textures --------------------------------------------------------------------------------------------------
local atlasImg, noiseImg, dotImg

-- an ORIGINAL 128 x 64 atlas: left a twig ball (tangled brown strokes in a circle), right a soft dot
function M.makeAtlas()
  local W, H = 128, 64
  local id = love.image.newImageData(W, H)
  -- soft dot (right half)
  for y = 0, 63 do
    for x = 0, 63 do
      local dx, dy = (x - 31.5) / 31.5, (y - 31.5) / 31.5
      local d = sqrt(dx * dx + dy * dy)
      local a = math.max(0, 1 - d)
      id:setPixel(64 + x, y, 1, 1, 1, a * a * (3 - 2 * a))
    end
  end
  -- twig ball (left half): strokes along random chords and arcs inside r = 28, darker core
  local rng = love.math.newRandomGenerator(4242)
  local function plot(x, y, c, a)
    x, y = floor(x + 0.5), floor(y + 0.5)
    if x < 0 or x > 63 or y < 0 or y > 63 then return end
    local r, g, b, a0 = id:getPixel(x, y)
    local na = a0 + a * (1 - a0)
    if na <= 0 then return end
    local k = a / na
    id:setPixel(x, y, r + (c[1] - r) * k, g + (c[2] - g) * k, b + (c[3] - b) * k, na)
  end
  local cols = { { 0.55, 0.42, 0.26 }, { 0.66, 0.52, 0.33 }, { 0.42, 0.31, 0.19 }, { 0.74, 0.62, 0.42 } }
  for i = 1, 70 do
    local a0 = rng:random() * 2 * math.pi
    local r0 = 8 + rng:random() * 21
    local cx, cy = 32 + cos(a0) * rng:random() * 8, 32 + sin(a0) * rng:random() * 8
    local start, span = rng:random() * 2 * math.pi, 0.8 + rng:random() * 2.2
    local c = cols[1 + (i % #cols)]
    local steps = floor(r0 * span * 1.5)
    for s = 0, steps do
      local t = start + span * s / steps
      local wob = 1 + 0.12 * sin(t * 7 + i)
      plot(cx + cos(t) * r0 * wob, cy + sin(t) * r0 * wob, c, 0.75)
    end
  end
  for i = 1, 26 do -- straight twigs sticking out a little
    local t = rng:random() * 2 * math.pi
    local r1, r2 = 10 + rng:random() * 8, 26 + rng:random() * 5
    local c = cols[1 + (i % #cols)]
    for s = 0, 16 do local r = r1 + (r2 - r1) * s / 16; plot(32 + cos(t) * r, 32 + sin(t) * r, c, 0.8) end
  end
  local img = love.graphics.newImage(id)
  img:setFilter("linear", "linear")
  return img
end

-- an ORIGINAL tileable 128 x 128 noise (4D noise on a torus), luminance in alpha
function M.makeNoise()
  local N = 128
  local id = love.image.newImageData(N, N)
  local R = 1.6
  for y = 0, N - 1 do
    local b = y / N * 2 * math.pi
    for x = 0, N - 1 do
      local a = x / N * 2 * math.pi
      local v = love.math.noise(cos(a) * R, sin(a) * R, cos(b) * R, sin(b) * R) * 0.65
        + love.math.noise(cos(a) * R * 3 + 9, sin(a) * R * 3, cos(b) * R * 3, sin(b) * R * 3 + 5) * 0.35
      v = math.max(0, math.min(1, (v - 0.35) * 1.8))
      id:setPixel(x, y, 1, 1, 1, v)
    end
  end
  local img = love.graphics.newImage(id)
  img:setWrap("repeat", "repeat")
  img:setFilter("linear", "linear")
  return img
end

-- the disc's dust sprite (world_map bike_effect bank, the journey's dust) - by reference
function M.discDust(f)
  if not f then return nil end
  local ok, img = pcall(function()
    local d = require("src.colosseum.battle.Ps35Battle").doc(f)
    local bike = d and d.bike
    local ui = require("src.colosseum.field.GameUi").get(f)
    if not (bike and ui) then return nil end
    for _, grp in ipairs(bike.groups or {}) do
      for _, file in ipairs(grp.frames or {}) do
        local im = ui:image(file)
        if im then return im end
      end
    end
  end)
  return ok and img or nil
end

-- ---- the GPU side ------------------------------------------------------------------------------------------------
local shader
local SHADER = [[
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]

local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }

local function newBatch(maxQuads)
  local verts = {}
  for i = 1, maxQuads * 4 do verts[i] = { 0, 0, 0, 0, 0, 1, 1, 1, 0 } end
  local mesh = love.graphics.newMesh(FORMAT, maxQuads * 4, "triangles", "stream")
  local map = {}
  for q = 0, maxQuads - 1 do
    local o = q * 4
    map[#map + 1] = o + 1; map[#map + 1] = o + 2; map[#map + 1] = o + 3
    map[#map + 1] = o + 1; map[#map + 1] = o + 3; map[#map + 1] = o + 4
  end
  mesh:setVertexMap(map)
  return { mesh = mesh, verts = verts, max = maxQuads, n = 0 }
end

-- one quad: centre c, axes A (half length) and B (half width), uv rect, colour
local function quad(bt, cx, cy, cz, ax, ay, az, bx, by, bz, u0, v0, u1, v1, r, g, b, a)
  if bt.n >= bt.max then return end
  local o = bt.n * 4
  bt.n = bt.n + 1
  local V = bt.verts
  local p = V[o + 1]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx - ax - bx, cy - ay - by, cz - az - bz, u0, v1, r, g, b, a
  p = V[o + 2]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx + ax - bx, cy + ay - by, cz + az - bz, u1, v1, r, g, b, a
  p = V[o + 3]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx + ax + bx, cy + ay + by, cz + az + bz, u1, v0, r, g, b, a
  p = V[o + 4]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx - ax + bx, cy - ay + by, cz - az + bz, u0, v0, r, g, b, a
end
M.quad = quad
-- road6: a quad from four corners (a sand sheet's cell lying on the ground)
local function quad4(bt, x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4, u0, v0, u1, v1, r, g, b, a)
  if bt.n >= bt.max then return end
  local o = bt.n * 4
  bt.n = bt.n + 1
  local V = bt.verts
  local p = V[o + 1]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = x1, y1, z1, u0, v1, r, g, b, a
  p = V[o + 2]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = x2, y2, z2, u1, v1, r, g, b, a
  p = V[o + 3]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = x3, y3, z3, u1, v0, r, g, b, a
  p = V[o + 4]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = x4, y4, z4, u0, v0, r, g, b, a
end
M.quad4 = quad4

-- ---- the simulation (pure-ish: love only for textures / meshes) ---------------------------------------------------
-- A = { parts = {}, bunnies = {}, t, frame }
function M.new()
  return { parts = {}, bunnies = {}, t = 0, frame = 0, cx = nil, cz = nil }
end

local function ground(A, x, z)
  local s = A.sample
  M.stats.samples = M.stats.samples + 1
  if not s then return 0 end
  local ok, y = pcall(s, x, z)
  return ok and tonumber(y) or 0
end

-- road6 (user bug 2026-12-16 "sand planes over the road, the player goes UNDER them"): a SAND SHEET (up to ~420 x 70 u) was
-- one flat quad 1.5-4 u over three ground samples along its length - across a slope or over a dip it stood well above the
-- ground Wes walks on. A sheet is now a grid of SHEET_NA x SHEET_NC cells, every corner on the ground's own height
-- (+ SHEET_LIFT), re-sampled with the particle's ground; a sheet whose ground varies more than SHEET_STEEP is not drawn.
M.SHEET_NA, M.SHEET_NC, M.SHEET_LIFT, M.SHEET_STEEP = 6, 3, 0.6, 10
function M.sheetGround(A, p, wx, wz)
  local hl, hw = p.len * 0.5, p.w * 0.5
  local g = {}
  local lo, hi = math.huge, -math.huge
  for j = 0, M.SHEET_NC do
    g[j] = {}
    for i = 0, M.SHEET_NA do
      local sa, sc = -hl + p.len * i / M.SHEET_NA, -hw + p.w * j / M.SHEET_NC
      local x, z = p.x + wx * sa - wz * sc, p.z + wz * sa + wx * sc
      local y = ground(A, x, z)
      if y < lo then lo = y end
      if y > hi then hi = y end
      g[j][i] = y
    end
  end
  p.gv, p.gwx, p.gwz, p.gsteep = g, wx, wz, (hi - lo) > M.SHEET_STEEP
end

-- a particle placed anywhere in the circle (fresh = mid-life, no fade-in pop at start)
local function spawn(A, p, kind, storm, fresh)
  local R = A.radius
  local a, r = random() * 2 * math.pi, R * sqrt(random())
  p.x, p.z = A.cx + cos(a) * r, A.cz + sin(a) * r
  p.kind = kind
  p.life = 2.5 + random() * 4.5
  p.age = fresh and random() * p.life or 0
  p.spd = 0.75 + random() * 0.5
  if kind == 2 then
    p.len = 110 + random() * 170 + storm * 140
    p.w = 22 + random() * 30 + storm * 20
    p.h = 1.5 + random() * 2.5
    p.alpha = 0.05 + random() * 0.05 + storm * 0.1 -- road3 (user bug "yellow planes over the road"): fainter in calm air
  else
    p.len = 34 + random() * 60 + storm * (30 + random() * 70)
    p.w = 2.2 + random() * 2.8 + storm * 2.5
    p.h = 0.8 + random() * random() * (14 + storm * 30)
    p.alpha = 0.26 + random() * 0.26 + storm * 0.1
  end
  p.gy = ground(A, p.x, p.z)
  p.slot = floor(random() * 8)
end

-- per frame: o = { cx, cz, sample(x, z) -> y, wind = { x, z, strength }, sand 0..1, storm 0..1, quality, bunnies, dt }
function M.update(A, o)
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local dt = math.min(o.dt or 1 / 60, 0.1)
  A.t, A.frame = A.t + dt, A.frame + 1
  A.sample = o.sample
  local q = M.DENSITY[o.quality or "medium"] or 0.85
  A.radius = (o.quality == "low") and M.RADIUS_LOW or M.RADIUS
  local recentre = not A.cx or (A.cx - o.cx) ^ 2 + (A.cz - o.cz) ^ 2 > (A.radius * 1.5) ^ 2
  A.cx, A.cz = o.cx, o.cz
  local storm = o.storm or 0
  local ws = o.wind.strength or 0.5
  local want = floor((M.STREAKS * (o.sand or 0) * (0.35 + 0.65 * math.min(1, ws)) + M.STORM_STREAKS * storm) * q + 0.5)
  if M.OFF then want = 0 end
  A.want = want
  local parts = A.parts
  -- grow / shrink the pool (shrinking lets the extra ones fade out first)
  while #parts < want do
    local p = {}
    spawn(A, p, random() < 0.16 and 2 or 1, storm, true)
    parts[#parts + 1] = p
  end
  local wx, wz = o.wind.x, o.wind.z
  local base = 55 + 150 * ws + 160 * storm
  local R2 = (A.radius * 1.05) ^ 2
  local i = 1
  while i <= #parts do
    local p = parts[i]
    p.age = p.age + dt
    local v = base * p.spd * (p.kind == 2 and 0.8 or 1)
    p.x, p.z = p.x + wx * v * dt, p.z + wz * v * dt
    if recentre or p.age >= p.life or (p.x - A.cx) ^ 2 + (p.z - A.cz) ^ 2 > R2 then
      if i > want then
        parts[i] = parts[#parts]; parts[#parts] = nil
        i = i - 1
      else
        spawn(A, p, random() < 0.16 and 2 or 1, storm, recentre)
      end
    elseif (A.frame + p.slot) % 8 == 0 then
      p.gy = ground(A, p.x, p.z)
      if p.kind == 2 then -- road3 (user bug "floating planes on a mountain"): a sheet follows the ground along its length
        local hl = p.len * 0.5
        p.ga, p.gb = ground(A, p.x - wx * hl, p.z - wz * hl), ground(A, p.x + wx * hl, p.z + wz * hl)
        M.sheetGround(A, p, wx, wz) -- road6
      end
    end
    i = i + 1
  end
  -- puffs (bunnies' dust) age out
  local puffs = A.puffs or {}
  A.puffs = puffs
  i = 1
  while i <= #puffs do
    local p = puffs[i]
    p.age = p.age + dt
    p.x, p.z, p.y = p.x + wx * p.v * dt, p.z + wz * p.v * dt, p.y + 6 * dt
    if p.age >= p.life then puffs[i] = puffs[#puffs]; puffs[#puffs] = nil else i = i + 1 end
  end
  M.updateBunnies(A, o, storm, q)
  M.stats.live = #parts
  M.stats.puffs = #puffs
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  M.stats.frames = M.stats.frames + 1
end

local function puff(A, x, y, z, size, v)
  local puffs = A.puffs
  if #puffs >= 64 then return end
  puffs[#puffs + 1] = { x = x, y = y, z = z, size = size, age = 0, life = 0.6 + random() * 0.5, v = v }
end

-- DUST BUNNIES: roll / bounce with the wind, leave the view, come back from upwind
function M.updateBunnies(A, o, storm, q)
  local dt = math.min(o.dt or 1 / 60, 0.1)
  local max = o.bunnies or 0
  if o.quality == "low" then max = math.min(max, 1) end
  max = floor(max * (0.4 + 0.6 * math.min(1, (o.wind.strength or 0.5) / 0.6)) + storm * 2 + 0.5)
  if (o.sand or 0) <= 0.2 or M.OFF then max = 0 end
  local B = A.bunnies
  local wx, wz = o.wind.x, o.wind.z
  local px, pz = -wz, wx
  local R = A.radius * 0.95
  -- (re)spawn upwind, just outside the view circle, after a pause
  A.bunnyWait = (A.bunnyWait or random() * 2) - dt
  if #B < max and A.bunnyWait <= 0 then
    local side = (random() * 2 - 1) * R * 0.45
    local x, z = A.cx - wx * R * 0.92 + px * side, A.cz - wz * R * 0.92 + pz * side
    local r = 3.6 + random() * 2.6
    B[#B + 1] = { x = x, z = z, y = ground(A, x, z) + r, vy = 0, r = r, roll = random() * 6.28, sp = 0.5 + random() * 0.3,
      wob = random() * 6.28, puffT = 0 }
    A.bunnyWait = 2 + random() * 6 * (1 - 0.7 * storm)
  end
  local base = (60 + 140 * (o.wind.strength or 0.5) + 150 * storm)
  local i = 1
  while i <= #B do
    local b = B[i]
    local v = base * b.sp * (0.85 + 0.25 * sin(A.t * 1.7 + b.wob))
    local lat = 0.18 * sin(A.t * 0.9 + b.wob * 3)
    local dx, dz = (wx + px * lat) * v * dt, (wz + pz * lat) * v * dt
    b.x, b.z = b.x + dx, b.z + dz
    b.roll = b.roll + sqrt(dx * dx + dz * dz) / b.r
    local gy = ground(A, b.x, b.z) + b.r
    b.vy = b.vy - 300 * dt
    b.y = b.y + b.vy * dt
    if b.y <= gy then
      if b.vy < -40 then puff(A, b.x, gy - b.r * 0.7, b.z, b.r * 1.6, v * 0.4) end
      b.y = gy
      b.vy = (b.vy < -40) and -b.vy * 0.42 or 0
      -- a bump in the ground / a gust: a hop
      if random() < dt * (0.9 + 1.5 * storm) then b.vy = 35 + random() * 55 * (1 + storm) end
    end
    b.puffT = b.puffT - dt
    if b.puffT <= 0 and b.y - gy < 1 then puff(A, b.x - wx * b.r, gy - b.r * 0.6, b.z - wz * b.r, b.r * 1.1, v * 0.3); b.puffT = 0.16 + random() * 0.2 end
    if (b.x - A.cx) ^ 2 + (b.z - A.cz) ^ 2 > (R * 1.25) ^ 2 or #B > max + 1 then
      B[i] = B[#B]; B[#B] = nil
    else
      i = i + 1
    end
  end
  M.stats.bunnies = #B
end

-- ---- the draw ---------------------------------------------------------------------------------------------------
-- d = { f, vp, view, flipY, light = st.light, storm, vw, vh, wind = { x, z } }
function M.draw(A, d)
  if M.OFF or not (love and love.graphics) then return 0 end
  local t0 = love.timer.getTime()
  local g = love.graphics
  if shader == nil then
    local ok, sh = pcall(g.newShader, SHADER)
    shader = ok and sh or false
    if not ok then M.lastError = tostring(sh) end
  end
  if not shader then return 0 end
  if not atlasImg then atlasImg = M.makeAtlas() end
  if dotImg == nil then dotImg = M.discDust(d.f) or false; M.discSprite = dotImg ~= false end
  A.sb = A.sb or newBatch(1400)
  A.bb = A.bb or newBatch(1600) -- (road6: 320 -> 1600, a sheet is 18 cells now) sheets (soft dot) + bunnies' shadows and balls
  local view = d.view
  -- camera axes from the view matrix rows (right, up) and the eye's forward
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local fx, fy, fz = view[9], view[10], view[11]
  -- the light on the sand: ambient + the sun (the clock's light set)
  local L = d.light and d.light.lights
  local amb = L and L.amb or { 0.5, 0.5, 0.5 }
  local sun = L and L.inf and L.inf[1] or { 0, 1, 0, 0.6, 0.6, 0.55 }
  local lr, lg, lb = math.min(1.15, amb[1] + sun[4] * 0.9), math.min(1.15, amb[2] + sun[5] * 0.9), math.min(1.15, amb[3] + sun[6] * 0.9)
  local S = M.SAND
  local sr, sg, sbb = math.min(1, S[1] * lr), math.min(1, S[2] * lg), math.min(1, S[3] * lb)
  local wx, wz = d.wind.x, d.wind.z
  -- the streak / sheet / puff batch
  local bt = A.sb
  bt.n = 0
  local bb = A.bb
  bb.n = 0
  local useDot = dotImg and true or false
  local du0, dv0, du1, dv1 = 0, 0, 1, 1
  if not useDot then du0, du1 = 0.5, 1 end
  -- the eye (streaks fade out within NEAR of it: none smears the view or hides the bike)
  local ex, ey, ez = d.eye and d.eye[1], d.eye and d.eye[2], d.eye and d.eye[3]
  local NEAR, NEAR2 = M.NEAR, M.NEAR * 2.5
  for _, p in ipairs(A.parts) do
    local fade = math.min(1, p.age / 0.5, (p.life - p.age) / 0.8)
    if ex and fade > 0 then
      local dd = sqrt((p.x - ex) ^ 2 + (p.gy + p.h - ey) ^ 2 + (p.z - ez) ^ 2)
      if dd < NEAR2 then fade = fade * math.max(0, (dd - NEAR) / (NEAR2 - NEAR)) end
    end
    if fade > 0 then
      local cx, cy, cz = p.x, p.gy + p.h, p.z
      local hl = p.len * 0.5
      local ax, ay, az = wx * hl, 0, wz * hl
      local bx, by, bz
      if p.kind == 2 then
        bx, by, bz = -wz * p.w * 0.5, 0, wx * p.w * 0.5 -- lying on the ground
        if p.ga and p.gb then -- road3: tilted with the slope; none where the ground bulges between its ends (it would float or sink)
          ay = (p.gb - p.ga) * 0.5
          cy = (p.ga + p.gb) * 0.5 + p.h
          if math.abs(p.gy - (p.ga + p.gb) * 0.5) > 5 then fade = 0 end
        end
      else
        -- facing the camera: across the wind and the view
        local cxv, cyv, czv = -wz * fy, wz * fx - wx * fz, wx * fy -- (wx, 0, wz) x (fx, fy, fz)
        local l = sqrt(cxv * cxv + cyv * cyv + czv * czv)
        if l < 1e-4 then cxv, cyv, czv, l = ux, uy, uz, 1 end
        local k = p.w * 0.5 / l
        bx, by, bz = cxv * k, cyv * k, czv * k
      end
      if p.kind == 2 and p.gv then
        -- road6: the sheet's cells on the ground (its own ground grid; none on steep ground)
        if not p.gsteep then
          local g, NA, NC, L = p.gv, M.SHEET_NA, M.SHEET_NC, M.SHEET_LIFT
          local swx, swz, hl2, hw2 = p.gwx, p.gwz, p.len * 0.5, p.w * 0.5
          local function at(i, j)
            local sa, sc = -hl2 + p.len * i / NA, -hw2 + p.w * j / NC
            return p.x + swx * sa - swz * sc, g[j][i] + L, p.z + swz * sa + swx * sc
          end
          for j = 0, NC - 1 do
            for i = 0, NA - 1 do
              local x1, y1, z1 = at(i, j)
              local x2, y2, z2 = at(i + 1, j)
              local x3, y3, z3 = at(i + 1, j + 1)
              local x4, y4, z4 = at(i, j + 1)
              quad4(bb, x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4, 0.5 + 0.5 * i / NA, j / NC, 0.5 + 0.5 * (i + 1) / NA, (j + 1) / NC, sr, sg, sbb, p.alpha * fade)
            end
          end
        end
      elseif p.kind == 2 then
        -- (road6: no ground grid yet - the first frames of a sheet: not drawn)
      else
        quad(bt, cx, cy, cz, ax, ay, az, bx, by, bz, du0, dv0, du1, dv1, sr, sg, sbb, p.alpha * fade)
      end
    end
  end
  for _, p in ipairs(A.puffs or {}) do
    local k = p.age / p.life
    local s = p.size * (0.6 + 1.2 * k)
    quad(bt, p.x, p.y, p.z, rx * s, ry * s, rz * s, ux * s, uy * s, uz * s, du0, dv0, du1, dv1, sr * 0.95, sg * 0.9, sbb * 0.85, 0.42 * (1 - k))
  end
  -- the bunnies (atlas: twig ball left, soft dot right)
  for _, b in ipairs(A.bunnies) do
    local gy = (b.y - b.r)
    local hgt = math.max(0, gy - ground(A, b.x, b.z))
    -- the shadow on the ground
    local sh = b.r * (1.05 - math.min(0.5, hgt / 60))
    quad(bb, b.x, gy + 0.35, b.z, sh, 0, 0, 0, 0, sh, 0.5, 0, 1, 1, 0.12, 0.09, 0.06, 0.32 * (1 - math.min(0.8, hgt / 50)))
    -- the ball turning as it rolls (in the view plane)
    local c, s = cos(b.roll), sin(b.roll)
    local r = b.r * 1.15
    local ax, ay, az = (rx * c + ux * s) * r, (ry * c + uy * s) * r, (rz * c + uz * s) * r
    local bx, by, bz = (-rx * s + ux * c) * r, (-ry * s + uy * c) * r, (-rz * s + uz * c) * r
    quad(bb, b.x, b.y, b.z, ax, ay, az, bx, by, bz, 0, 0, 0.5, 1, math.min(1, lr * 0.95), math.min(1, lg * 0.9), math.min(1, lb * 0.85), 1)
  end
  g.push("all")
  g.setShader(shader)
  local vp = d.vp
  shader:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  shader:send("flipY", d.flipY or -1)
  g.setDepthMode("lequal", false)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local calls = 0
  if bt.n > 0 then
    bt.mesh:setVertices(bt.verts, 1, bt.n * 4)
    bt.mesh:setDrawRange(1, bt.n * 6)
    bt.mesh:setTexture(useDot and dotImg or atlasImg)
    g.draw(bt.mesh)
    calls = calls + 1
  end
  if bb.n > 0 then
    bb.mesh:setVertices(bb.verts, 1, bb.n * 4)
    bb.mesh:setDrawRange(1, bb.n * 6)
    bb.mesh:setTexture(atlasImg)
    g.draw(bb.mesh)
    calls = calls + 1
  end
  g.pop()
  M.stats.drawn = bt.n + bb.n
  -- the storm's haze over the 3D view (screen space, inside the canvas)
  if (d.storm or 0) > 0.01 then calls = calls + M.drawHaze(A, d, rx, rz) end
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
  return calls
end

-- the haze: a dust gradient (heavier at the horizon) + two wind-scrolled noise layers
function M.drawHaze(A, d, rx, rz)
  local g = love.graphics
  local s = math.min(1, d.storm)
  local vw, vh = d.vw, d.vh
  if not noiseImg then noiseImg = M.makeNoise() end
  local L = d.light and d.light.lights
  local amb = L and L.amb or { 0.5, 0.5, 0.5 }
  local sun = L and L.inf and L.inf[1] or { 0, 1, 0, 0.6, 0.6, 0.55 }
  local H = M.HAZE
  local lr, lg, lb = math.min(1, amb[1] + sun[4] * 0.8), math.min(1, amb[2] + sun[5] * 0.8), math.min(1, amb[3] + sun[6] * 0.8)
  local hr, hg, hb = H[1] * lr, H[2] * lg, H[3] * lb
  local S3 = require("src.colosseum.plus.fx.SandSheet3") -- cpfxp3: painted once, by distance, over the finished picture (flat layers)
  if S3.on() then S3.put(s, 0, d.wind.x * rx + d.wind.z * rz, d.wind.x, d.wind.z, hr, hg, hb); M.stats.overlay = M.stats.overlay + 1; return 0 end -- cpfxp3
  g.push("all")
  g.setShader()
  g.setDepthMode("always", false)
  g.origin()
  g.setBlendMode("alpha")
  A.hazeMesh = A.hazeMesh or g.newMesh({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { 0, 0 }, { 1, 0 } }, "strip", "dynamic")
  local m = A.hazeMesh
  local yh = vh * 0.5
  local aTop, aMid, aBot = 0.46 * s, 0.64 * s, 0.30 * s
  m:setVertices({
    { 0, 0, 0, 0, hr, hg, hb, aTop }, { vw, 0, 0, 0, hr, hg, hb, aTop },
    { 0, yh, 0, 0, hr, hg, hb, aMid }, { vw, yh, 0, 0, hr, hg, hb, aMid },
    { 0, vh, 0, 0, hr * 0.95, hg * 0.92, hb * 0.9, aBot }, { vw, vh, 0, 0, hr * 0.95, hg * 0.92, hb * 0.9, aBot } })
  g.draw(m)
  -- the blowing sand: the wind's sideways share on the screen scrolls the layers
  local side = (d.wind.x * rx + d.wind.z * rz)
  A.scroll1 = (A.scroll1 or 0) + side * (d.dt or 1 / 60) * (0.55 + 0.6 * s)
  A.scroll2 = (A.scroll2 or 0) + side * (d.dt or 1 / 60) * (0.95 + 0.9 * s)
  A.drift = (A.drift or 0) + (d.dt or 1 / 60) * 0.05
  A.q1 = A.q1 or g.newQuad(0, 0, 1, 1, 128, 128)
  A.q2 = A.q2 or g.newQuad(0, 0, 1, 1, 128, 128)
  local sc1, sc2 = 2.6, 1.25
  A.q1:setViewport(-A.scroll1 * 128 * 1.0, A.drift * 128, vw / sc1, vh / sc1, 128, 128)
  A.q2:setViewport(-A.scroll2 * 128 * 1.6 + 37, -A.drift * 90 + 11, vw / sc2, vh / sc2, 128, 128)
  g.setColor(math.min(1, hr * 1.25), math.min(1, hg * 1.18), math.min(1, hb * 1.08), 0.42 * s)
  g.draw(noiseImg, A.q1, 0, 0, 0, sc1, sc1)
  g.setColor(hr * 0.9, hg * 0.84, hb * 0.76, 0.36 * s)
  g.draw(noiseImg, A.q2, 0, 0, 0, sc2, sc2)
  g.pop()
  M.stats.overlay = M.stats.overlay + 1
  return 3
end

return M
