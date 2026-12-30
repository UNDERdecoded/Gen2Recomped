-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER round 2: RAIN and HAIL in the world (plus/weather/Weather2 drives it), ORIGINAL sprites / sounds
-- made at run time (the disc has no rain or hail on the field):
--   * RAIN: streaks falling through a box round the camera's target (camera-relative: the box moves with the view, a drop
--     leaving it comes back in on the other side), tilted by the wind, lit by the road's light set; where a drop lands
--     near the eye a SPLASH (a little crown) on the ground or a RIPPLE ring spreading on water (road/RoadRiver's water:
--     the road segment's waterAt); in heavy rain THUNDER (a white flash, the rumble a moment after).
--   * HAIL: white pellets falling faster and straight, BOUNCING where they land (two hops, losing height), then lying a
--     moment and melting away; a white-out screen layer.
--   * The sounds: an ORIGINAL rain loop (filtered noise + drop ticks), hail (ticks on the ground) and the wind (low
--     filtered noise) made with love.sound at run time; thunder an original low rumble. Volumes follow the game's
--     sound-effect level (ColosseumAudio.VOLUME).
-- All particles go into ONE streamed mesh (one draw call, depth-tested against the road / Wes / the bike, no depth write);
-- counts by graphics quality (LOW / phones about a third).

local M = {}
M.OFF = false
M.COUNT = { rain = { high = 1200, medium = 850, low = 300 }, hail = { high = 700, medium = 520, low = 180 } }
M.BOX = { rain = 230, hail = 210 }     -- half-size of the box round the target (u)
M.TOP = { rain = 260, hail = 240 }     -- height of the box over the ground
M.SPEED = { rain = 720, hail = 520 }   -- fall speed u/s
M.SPLASH_NEAR = 170                     -- splashes / ripples only this near the target (u)
M.stats = { drops = 0, splashes = 0, ripples = 0, bounces = 0, samples = 0, drawn = 0, thunder = 0, ms = 0 }

local sin, cos, sqrt, random, floor, min, max, abs = math.sin, math.cos, math.sqrt, math.random, math.floor, math.min, math.max, math.abs

-- ---- the atlas (ORIGINAL, run time): 4 cells of 32 x 64 -------------------------------------------------------------
-- cell 1: a rain streak (thin, bright core, soft ends); 2: a splash crown; 3: a ripple ring; 4: a hail pellet (lit ball)
local atlas
function M.makeAtlas()
  local W, H = 128, 64
  local id = love.image.newImageData(W, H)
  for y = 0, H - 1 do
    for x = 0, 31 do
      -- streak
      local dx = abs(x - 15.5) / 3.2
      local a = max(0, 1 - dx * dx) * (sin(math.pi * (y + 0.5) / H) ^ 0.6)
      id:setPixel(x, y, 0.9, 0.94, 1, a * 0.9)
    end
    for x = 0, 31 do
      -- splash crown: droplets thrown up in a fan from the bottom
      local px, py = (x - 15.5) / 15.5, (H - 1 - y) / (H - 1)
      local a = 0
      for i = -3, 3 do
        local ang = i * 0.32
        local lx, ly = sin(ang) * py * 0.9, cos(ang) * py
        if py < 0.85 and ly >= 0 then a = max(a, max(0, 1 - abs(px - lx) * 9) * (1 - py) ^ 0.5 * ((i % 2 == 0) and 1 or 0.7)) end
      end
      id:setPixel(32 + x, y, 0.92, 0.96, 1, min(1, a))
    end
    for x = 0, 31 do
      -- ripple ring (uses the full 32 x 32 top half; bottom half empty)
      local a = 0
      if y < 32 then
        local dx, dy = (x - 15.5) / 15.5, (y - 15.5) / 15.5
        local r = sqrt(dx * dx + dy * dy)
        a = max(0, 1 - abs(r - 0.82) / 0.12)
      end
      id:setPixel(64 + x, y, 1, 1, 1, a)
    end
    for x = 0, 31 do
      -- hail pellet (top half): a lit white ball with a soft rim
      local a, r0, g0, b0 = 0, 1, 1, 1
      if y < 32 then
        local dx, dy = (x - 15.5) / 15.5, (y - 15.5) / 15.5
        local r = sqrt(dx * dx + dy * dy)
        if r < 1 then
          a = min(1, (1 - r) * 4)
          local lit = 0.72 + 0.28 * max(0, -(dx * 0.5 + dy * 0.7)) / 0.86
          r0, g0, b0 = lit * 0.94, lit * 0.97, lit
        end
      end
      id:setPixel(96 + x, y, r0, g0, b0, a)
    end
  end
  local img = love.graphics.newImage(id)
  img:setFilter("linear", "linear")
  return img
end
M.UV = { streak = { 0, 0, 0.25, 1 }, splash = { 0.25, 0, 0.5, 1 }, ring = { 0.5, 0, 0.75, 0.5 }, pellet = { 0.75, 0, 1, 0.5 } }

-- ---- the GPU side (Ambience's pattern) ------------------------------------------------------------------------------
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

local function quad(bt, cx, cy, cz, ax, ay, az, bx, by, bz, uv, r, g, b, a)
  if bt.n >= bt.max then return end
  local o = bt.n * 4
  bt.n = bt.n + 1
  local V = bt.verts
  local u0, v0, u1, v1 = uv[1], uv[2], uv[3], uv[4]
  local p = V[o + 1]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx - ax - bx, cy - ay - by, cz - az - bz, u0, v1, r, g, b, a
  p = V[o + 2]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx + ax - bx, cy + ay - by, cz + az - bz, u1, v1, r, g, b, a
  p = V[o + 3]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx + ax + bx, cy + ay + by, cz + az + bz, u1, v0, r, g, b, a
  p = V[o + 4]; p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = cx - ax + bx, cy - ay + by, cz - az + bz, u0, v0, r, g, b, a
end

-- ---- the simulation -------------------------------------------------------------------------------------------------
-- P = { kind, parts = {}, fx = {}, t }
function M.new() return { parts = {}, fx = {}, t = 0, kind = nil } end

local function wrap(v, c, h) -- keep v within [c - h, c + h)
  local w = 2 * h
  return v - floor((v - (c - h)) / w) * w
end

local function groundAt(P, x, z)
  M.stats.samples = M.stats.samples + 1
  local s = P.sample
  if not s then return 0, nil end
  local ok, y, _, _, _, kind = pcall(s, x, z)
  return ok and tonumber(y) or 0, kind
end

-- the water level at a point (road/RoadRiver through the segment), or nil
local function waterAt(P, x, z)
  local w = P.water
  if not w then return nil end
  local ok, cls, lv = pcall(w, x, z)
  if ok and (cls == "deep" or cls == "shallow") and type(lv) == "number" then return lv end
  return nil
end

local function spawn(P, d, cx, cz, top, kind)
  local B = M.BOX[kind]
  d.x, d.z = cx + (random() * 2 - 1) * B, cz + (random() * 2 - 1) * B
  d.gy = nil
  d.y = (P.cy or 0) + top * (0.25 + 0.75 * random())
  d.vy = -M.SPEED[kind] * (0.85 + 0.3 * random())
  d.hop, d.rest = 0, nil
  d.s = kind == "hail" and (1.0 + random() * 1.1) or (0.55 + random() * 0.35)
end

-- one frame. o = { kind, k (0..1 strength), cx, cy, cz (the box centre: camera target), dt, sample(x, z), water(x, z),
-- wind = { x, z, strength }, quality }
-- cpfxp1: the second look (weather/PrecipGpu: the drops on the graphics chip, hits, a bolt); CPU = true: this file's first one
M.CPU = false
function M.gpu()
  if M.CPU or not (love and love.graphics and love.graphics.newMesh) then return nil end
  local ok, G = pcall(require, "src.colosseum.plus.weather.PrecipGpu")
  return ok and G.on() and G or nil
end
function M.update(P, o)
  if M.OFF then return end
  do local G = M.gpu(); if G then -- cpfxp1
    local tg = love.timer.getTime()
    G.update(P, o)
    if #P.parts > 0 then P.parts, P.fx = {}, {} end
    M.stats.drops, M.stats.ms = P.nSpots or 0, (love.timer.getTime() - tg) * 1000
    return
  end end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local kind, k, dt = o.kind, o.k or 0, math.min(o.dt or 0, 1 / 20)
  P.t = P.t + dt
  P.sample, P.water = o.sample, o.water
  P.cy = o.cy
  if kind ~= P.kind then P.parts, P.fx, P.kind = {}, {}, kind end
  if not kind then return end
  local q = o.quality or "medium"
  local want = floor((M.COUNT[kind][q] or M.COUNT[kind].medium) * k + 0.5)
  local parts = P.parts
  local B, top = M.BOX[kind], M.TOP[kind]
  local cx, cz = o.cx, o.cz
  local wind = o.wind or { x = 0, z = 0, strength = 0 }
  local wx, wz = wind.x * (wind.strength or 0), wind.z * (wind.strength or 0)
  local drift = kind == "rain" and 140 or 60
  while #parts < want do
    local d = {}
    spawn(P, d, cx, cz, top, kind)
    parts[#parts + 1] = d
  end
  while #parts > want do parts[#parts] = nil end
  local near2 = M.SPLASH_NEAR * M.SPLASH_NEAR
  local fx = P.fx
  for i = 1, #parts do
    local d = parts[i]
    -- the box follows the target: wrap round it
    d.x, d.z = wrap(d.x, cx, B), wrap(d.z, cz, B)
    if not d.gy then
      d.gy = groundAt(P, d.x, d.z)
      d.wl = ((d.x - cx) ^ 2 + (d.z - cz) ^ 2 < near2) and waterAt(P, d.x, d.z) or nil -- (the water only where splashes show)
    end
    local floorY = d.wl and math.max(d.wl, d.gy) or d.gy
    if d.rest then
      d.rest = d.rest - dt
      if d.rest <= 0 then spawn(P, d, cx, cz, top, kind); d.y = floorY + top * (0.6 + 0.4 * random()) end
    else
      d.x, d.z = d.x + wx * drift * dt, d.z + wz * drift * dt
      if kind == "hail" and d.hop > 0 then d.vy = d.vy - 900 * dt end
      d.y = d.y + d.vy * dt
      if d.y <= floorY then
        local dd = (d.x - cx) ^ 2 + (d.z - cz) ^ 2
        if kind == "rain" then
          if dd < near2 and #fx < 260 then
            if d.wl and d.wl >= d.gy then fx[#fx + 1] = { k = "ring", x = d.x, y = d.wl + 0.3, z = d.z, t = 0, life = 0.75, s = 2 + random() * 2 }; M.stats.ripples = M.stats.ripples + 1
            else fx[#fx + 1] = { k = "splash", x = d.x, y = d.gy, z = d.z, t = 0, life = 0.2, s = 0.9 + random() * 0.9 }; M.stats.splashes = M.stats.splashes + 1 end
          end
          spawn(P, d, cx, cz, top, kind)
          d.y = (d.gy or floorY) + top * (0.7 + 0.3 * random())
          d.gy = nil
        else
          -- hail: bounce twice (the pellet keeps a third of its speed), then lie and melt; on water a ring
          if d.wl and d.wl >= d.gy then
            if dd < near2 and #fx < 260 then fx[#fx + 1] = { k = "ring", x = d.x, y = d.wl + 0.3, z = d.z, t = 0, life = 0.5, s = 1.5 + random() } end
            spawn(P, d, cx, cz, top, kind); d.gy = nil
          elseif d.hop < 2 then
            d.y = floorY
            d.vy = abs(d.vy) * (d.hop == 0 and 0.3 or 0.25)
            d.hop = d.hop + 1
            M.stats.bounces = M.stats.bounces + 1
          else
            d.y, d.vy, d.rest = floorY + 0.4, 0, 0.5 + random() * 0.9
          end
        end
      end
    end
  end
  for i = #fx, 1, -1 do
    local e = fx[i]
    e.t = e.t + dt
    if e.t >= e.life then table.remove(fx, i) end
  end
  M.stats.drops = #parts
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
end

-- ---- drawing (inside the road's 3D pass) ----------------------------------------------------------------------------
-- o = { vp, view, flipY, light, k, wind, eye }
function M.draw(P, o)
  if not M.OFF then local G = M.gpu(); if G then return G.draw(P, o) end end -- cpfxp1
  if M.OFF or not P.kind or (#P.parts == 0 and #P.fx == 0) then return 0 end
  local g = love.graphics
  if not atlas then atlas = M.makeAtlas() end
  if not shader then shader = g.newShader(SHADER) end
  local need = #P.parts + #P.fx
  if not P.batch or P.batch.max < need then
    if P.batch and P.batch.mesh.release then P.batch.mesh:release() end
    P.batch = newBatch(math.max(need, 256) + 64)
    P.batch.mesh:setTexture(atlas)
  end
  local bt = P.batch
  bt.n = 0
  local v = o.view
  -- camera right / up (rows of the view matrix)
  local rx, ry, rz = v[1], v[2], v[3]
  local ux, uy, uz = v[5], v[6], v[7]
  local L = o.light
  local lowc = L and L.low or { 0.7, 0.72, 0.76 }
  local amb = L and L.lights and L.lights.amb or { 0.5, 0.5, 0.5 }
  local bright = math.min(1, 0.35 + (amb[1] + amb[2] + amb[3]) / 3 * 0.6 + (lowc[1] + lowc[2] + lowc[3]) / 3 * 0.35)
  local wind = o.wind or { x = 0, z = 0, strength = 0 }
  local eye = o.eye
  if P.kind == "rain" then
    local tilt = 0.32 * (wind.strength or 0) -- the streak leans with the wind (x / z per unit of fall)
    local sx, sz = wind.x * tilt, wind.z * tilt
    local lit = math.max(0.72, bright)
    local cr, cg, cb = 0.82 * lit, 0.87 * lit, 0.97 * lit
    for _, d in ipairs(P.parts) do
      if not d.rest then
        local len = 20 * d.s
        -- the streak runs from the drop back along its motion: up and upwind (half axis B)
        local bx, by, bz = -sx * len * 0.5, len * 0.5, -sz * len * 0.5
        -- the width axis: perpendicular to the streak and the eye's ray (B x ray)
        local ex, ey, ez = 0, 0, 1
        if eye then ex, ey, ez = d.x - eye[1], d.y - eye[2], d.z - eye[3] end
        local wx, wy, wz = by * ez - bz * ey, bz * ex - bx * ez, bx * ey - by * ex
        local wl = sqrt(wx * wx + wy * wy + wz * wz)
        if wl < 1e-5 then wx, wy, wz, wl = rx, ry, rz, 1 end
        local wd = 0.42 * d.s
        local a = 0.75
        if eye then local dd = sqrt(ex * ex + ey * ey + ez * ez); a = a * math.max(0, math.min(1, (dd - 22) / 40)) end -- (no streak right at the eye: they filled the screen - fill rate)
        if a > 0.01 then
          -- the streak's quad: A = across (width, the atlas' u), B = along the fall (v)
          quad(bt, d.x + bx, d.y + by, d.z + bz, wx / wl * wd, wy / wl * wd, wz / wl * wd, bx, by, bz, M.UV.streak, cr, cg, cb, a)
        end
      end
    end
  else
    local cr, cg, cb = math.min(1, 0.9 * bright + 0.12), math.min(1, 0.93 * bright + 0.12), math.min(1, 0.98 * bright + 0.12)
    for _, d in ipairs(P.parts) do
      local s = d.s * 0.55
      local a = d.rest and math.min(1, d.rest * 2) or 1
      quad(bt, d.x, d.y + s, d.z, rx * s, ry * s, rz * s, ux * s, uy * s, uz * s, M.UV.pellet, cr, cg, cb, a)
    end
  end
  for _, e in ipairs(P.fx) do
    local u = e.t / e.life
    if e.k == "ring" then
      local r = e.s * (0.4 + 1.8 * u)
      quad(bt, e.x, e.y, e.z, r, 0, 0, 0, 0, r, M.UV.ring, 0.85 * bright, 0.9 * bright, 1 * bright, 0.55 * (1 - u))
    else
      local s = e.s * (0.6 + 0.8 * u)
      quad(bt, e.x, e.y + s * 0.45, e.z, rx * s * 0.7, ry * s * 0.7, rz * s * 0.7, ux * s * 0.45, uy * s * 0.45, uz * s * 0.45, M.UV.splash, 0.9 * bright, 0.94 * bright, 1 * bright, 0.45 * (1 - u))
    end
  end
  if bt.n == 0 then return 0 end
  bt.mesh:setVertices(bt.verts, 1, bt.n * 4)
  bt.mesh:setDrawRange(1, bt.n * 6)
  g.push("all")
  g.setShader(shader)
  shader:send("viewProj", o.vp)
  shader:send("flipY", o.flipY or -1)
  g.setDepthMode("lequal", false)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  g.draw(bt.mesh)
  g.pop()
  M.stats.drawn = bt.n
  return 1
end

-- ---- sounds (ORIGINAL, run time) --------------------------------------------------------------------------------------
local sounds = {}
local function noise(seed) seed = (seed * 1103515245 + 12345) % 2147483648; return seed, seed / 2147483648 * 2 - 1 end
function M.synth(kind)
  if sounds[kind] ~= nil then return sounds[kind] or nil end
  local ok, src = pcall(function()
    local rate = 22050
    local len = (kind == "thunder") and 3.2 or 4.0
    local n = floor(rate * len)
    local sd = love.sound.newSoundData(n, rate, 16, 1)
    local seed, lp, lp2, hp = (kind == "hail") and 99 or 7, 0, 0, 0
    local buf = {}
    for i = 0, n - 1 do
      local r
      seed, r = noise(seed)
      local v = 0
      if kind == "rain" then
        -- a hiss (band-passed noise) + now and then a drop tick
        lp = lp + (r - lp) * 0.45; hp = lp - lp2; lp2 = lp2 + (lp - lp2) * 0.08
        v = hp * 0.5
      elseif kind == "hail" then
        lp = lp + (r - lp) * 0.6; hp = lp - lp2; lp2 = lp2 + (lp - lp2) * 0.2
        v = hp * 0.12
      elseif kind == "wind" then
        local tt = i / rate
        local f = 0.012 + 0.01 * sin(2 * math.pi * tt / len) + 0.006 * sin(2 * math.pi * tt * 2 / len)
        lp = lp + (r - lp) * f; lp2 = lp2 + (lp - lp2) * f
        v = lp2 * 6
      elseif kind == "thunder" then
        local tt = i / rate
        lp = lp + (r - lp) * 0.02; lp2 = lp2 + (lp - lp2) * 0.04
        local env = (tt < 0.05 and tt / 0.05 or 1) * math.exp(-tt * 1.1) * (1 + 0.5 * sin(tt * 11) * math.exp(-tt * 2))
        v = lp2 * 9 * env
      end
      buf[i] = v
    end
    -- ticks (drops / pellets): short decaying clicks at random spots
    if kind == "rain" or kind == "hail" then
      local ticks = kind == "rain" and 340 or 520
      local s2 = 4242
      for _ = 1, ticks do
        local r1, r2
        s2, r1 = noise(s2); s2, r2 = noise(s2)
        local at = floor((r1 * 0.5 + 0.5) * (n - 400))
        local amp = (kind == "rain" and 0.18 or 0.3) * (0.4 + 0.6 * (r2 * 0.5 + 0.5))
        local fq = kind == "rain" and 1400 or 2600
        for j = 0, 300 do
          local tt = j / rate
          buf[at + j] = buf[at + j] + sin(2 * math.pi * fq * tt) * math.exp(-tt * (kind == "rain" and 260 or 420)) * amp
        end
      end
    end
    -- a seamless loop: the last 0.25 s cross-faded into the start
    if kind ~= "thunder" then
      local fade = floor(rate * 0.25)
      for j = 0, fade - 1 do
        local u = j / fade
        buf[j] = buf[j] * u + buf[n - fade + j] * (1 - u)
      end
      n = n - fade
      local sd2 = love.sound.newSoundData(n, rate, 16, 1)
      for i = 0, n - 1 do sd2:setSample(i, max(-1, min(1, buf[i]))) end
      sd = sd2
    else
      for i = 0, n - 1 do sd:setSample(i, max(-1, min(1, buf[i]))) end
    end
    local s = love.audio.newSource(sd, "static")
    if kind ~= "thunder" then s:setLooping(true) end
    return s
  end)
  sounds[kind] = ok and src or false
  if not ok then M.lastError = tostring(src) end
  return sounds[kind] or nil
end

function M.volume()
  local A = package.loaded["src.colosseum.ColosseumAudio"]
  return (A and type(A.VOLUME) == "number") and A.VOLUME or 0.8
end

-- keep a loop at volume v (0 = stopped)
function M.loop(kind, v)
  if v <= 0.005 then
    local s = sounds[kind]
    if s and s:isPlaying() then s:stop() end
    return
  end
  local s = M.synth(kind)
  if not s then return end
  s:setVolume(math.min(1, v) * M.volume())
  if not s:isPlaying() then s:play() end
end

function M.stopAll()
  for _, s in pairs(sounds) do if s and s.isPlaying and s:isPlaying() then pcall(s.stop, s) end end
end

function M.thunder(v)
  local s = M.synth("thunder")
  if not s then return end
  pcall(function() local c = s:clone(); c:setVolume(math.min(1, v) * M.volume()); c:play() end)
  M.stats.thunder = M.stats.thunder + 1
end

return M
