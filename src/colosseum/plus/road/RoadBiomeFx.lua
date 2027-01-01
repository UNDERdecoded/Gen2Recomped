-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 3: what the road BIOMES and the SEABED MAP draw beyond terrain and pieces.
--   * the VOLCANO (segment.volcano, road units): a big distant cone with ash-streaked flanks and glowing lava
--     rivulets, a glowing crater and a rising, drifting SMOKE PLUME, drawn behind the land with its own far
--     projection (seen from the road for a long stretch) and an aerial haze toward the clock's horizon colour;
--   * LAVA (road/RoadBiome pools and flows): an unlit, glowing, slowly churning surface (crust plates over a hot
--     core, a pulse), HEAT SHIMMER over it (faint wavering bands), steam from cinder vents;
--   * ground DECALS (road/RoadBiomeDecor.decals): cracks, tyre tracks, scattered stones, ripples, leaf litter, ash -
--     one batch, depth-tested, lit by the clock's light;
--   * the SEABED (road/RoadSeabed): the underwater light set (lightAt wrapped while a seabed road is up), the sea
--     surface seen from below (the disc's pool water, animated - plus/water/DiscWater), sun RAYS slanting down, a
--     brighter ray column over every surfacing spot, SCHOOLS of fish circling, and hm/HmUnderwater's screen pass
--     (blue hue, caustics, bubbles).
-- All textures here are ORIGINAL (painted at run time); the water is the disc's by reference. One draw call per
-- layer; LOW / phones: fewer fish / rays, no shimmer.

local M = {}
M.stats = { builds = 0, volcano = 0, lava = 0, decals = 0, fish = 0, rays = 0, drawMs = 0, lowRuns = 0 }
local sqrt, sin, cos, floor, min, max, abs = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs

-- ---- shaders ------------------------------------------------------------------------------------------------
local VS = [[
varying vec3 vWorld;
#ifdef VERTEX
// and1: vertex-only uniforms inside VERTEX (shared ones are highp vs mediump: OpenGL ES refuses to link)
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
]]
local SH_TEX = VS .. [[
#ifdef PIXEL
uniform vec3 eye;
uniform float fadeFar;
uniform vec3 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    c.rgb *= tint;
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and1: GLES mediump (fp16): the squared distance overflowed past 256 u
    c.a *= clamp((fadeFar - d) / (fadeFar * 0.25), 0.0, 1.0);
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]
local SH_LAVA = VS .. [[
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 q = vWorld.xz / 170.0;
    float n1 = Texel(noiseTex, q + vec2(t * 0.010, t * 0.006)).r;
    float n2 = Texel(noiseTex, q * 2.3 - vec2(t * 0.015, -t * 0.011)).r;
    float n3 = Texel(noiseTex, q * 0.5 + vec2(-t * 0.004, t * 0.007)).r;
    float flow = n1 * 0.55 + n2 * 0.3 + n3 * 0.15;
    float crust = smoothstep(0.52, 0.66, flow);              // dark plates
    float pulse = 0.85 + 0.15 * sin(t * 1.7 + n3 * 6.0);
    vec3 hot = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.86, 0.42), smoothstep(0.25, 0.05, abs(flow - 0.38)));
    vec3 c = mix(hot * pulse, vec3(0.16, 0.06, 0.04), crust * 0.85);
    return vec4(c, 1.0) * vec4(1.0, 1.0, 1.0, color.a);
}
#endif
]]
local SH_SHIMMER = VS .. [[
#ifdef PIXEL
uniform float t;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float w = sin(uv.y * 26.0 - t * 5.0 + sin(uv.x * 9.0 + t * 1.3) * 2.0);
    float a = (0.5 + 0.5 * w) * (1.0 - uv.y) * smoothstep(0.0, 0.15, uv.y) * smoothstep(0.0, 0.2, uv.x) * smoothstep(1.0, 0.8, uv.x);
    return vec4(1.0, 0.82, 0.6, a * 0.10 * color.a);
}
#endif
]]
local SH_VOLC = [[
varying vec3 vWorld;
varying vec3 vNorm;
#ifdef VERTEX
// and1: vertex-only uniforms inside VERTEX (shared ones are highp vs mediump: OpenGL ES refuses to link)
uniform mat4 viewProj;
uniform float flipY;
attribute vec3 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vNorm = VertexNormal;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 eye;
uniform vec3 sunDir;
uniform vec3 sunCol;
uniform vec3 amb;
uniform vec3 haze;
uniform float hazeK;
uniform float t;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 n = normalize(vNorm);
    vec3 lit = amb + sunCol * max(0.0, dot(n, normalize(sunDir)));
    vec3 c = color.rgb * lit;
    // lava rivulets (vertex alpha < 1 = glow share): unlit, pulsing
    float g = 1.0 - color.a;
    float pulse = 0.75 + 0.25 * sin(t * 1.3 + vWorld.y * 0.01);
    c = mix(c, vec3(1.0, 0.42, 0.10) * pulse, g);
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and1: GLES mediump (fp16): the squared distance overflowed past 256 u
    float f = clamp(1.0 - exp(-d / hazeK), 0.0, 0.78);
    c = mix(c, haze, f * (1.0 - g * 0.6));
    return vec4(c, 1.0);
}
#endif
]]
-- (debug only: BFX_TRACE=<file> logs each draw stage, flushed - finds a stage that takes the process down)
local TRACE = os.getenv and os.getenv("BFX_TRACE")
local function trace(msg)
  if not TRACE then return end
  local fh = io.open(TRACE, "a")
  if fh then fh:write(msg, string.char(10)); fh:close() end
end
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shaders[name] or nil
end
local function sendVP(sh, vp, flipY)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", flipY or -1)
end

-- ---- original textures --------------------------------------------------------------------------------------
local imgs = {}
local function vn(x, y, s) return require("src.colosseum.plus.road.RoadBiome").vnoise(x, y, s, 9) end
-- a tileable value noise (128 x 128)
local function noiseImage()
  if imgs.noise then return imgs.noise end
  local im = love.graphics.newImage(require("src.colosseum.plus.road.TerrainTex").prewarmTake("noise") or M.noiseData()) -- road9: the prewarm thread's
  im:setWrap("repeat", "repeat")
  im:setFilter("linear", "linear")
  imgs.noise = im
  return im
end
-- road9: the noise's pixels (thread-safe)
function M.noiseData()
  local N = 128
  local d = love.image.newImageData(N, N)
  local B = require("src.colosseum.plus.road.RoadBiome")
  local F2 = require("src.colosseum.plus.polish.FloorTex2")
  if F2.ON then B = F2 end -- cpfloor2: the scrambled hash (lava, smoke and spray had the linear one's rows)
  local function tile(x, y, cell, seed)
    -- tileable: wrap the lattice
    local fx, fy = x / cell, y / cell
    local ix, iy = floor(fx), floor(fy)
    local tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    local P = N / cell
    local function h(a, b) return B.hash(a % P, b % P, seed) end
    local a, b, c, e = h(ix, iy), h(ix + 1, iy), h(ix, iy + 1), h(ix + 1, iy + 1)
    return (a + (b - a) * tx) + ((c + (e - c) * tx) - (a + (b - a) * tx)) * ty
  end
  d:mapPixel(function(x, y)
    local v = tile(x, y, 32, 3) * 0.55 + tile(x, y, 16, 5) * 0.3 + tile(x, y, 8, 7) * 0.15
    return v, v, v, 1
  end)
  return d
end
-- a soft round puff (smoke, glow)
local function puffImage()
  if imgs.puff then return imgs.puff end
  local N = 64
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local r = sqrt(dx * dx + dy * dy)
    local a = max(0, 1 - r) ^ 1.6 * (0.75 + 0.25 * vn(x * 3, y * 3, 9))
    return 1, 1, 1, a
  end)
  imgs.puff = love.graphics.newImage(d)
  return imgs.puff
end
-- the decal atlas: 4 x 2 cells of 128 px: crack, tyre, stones, ripple, leaves, ash, shells, (spare)
M.DECAL_CELL = { crack = 0, tyre = 1, stones = 2, ripple = 3, leaves = 4, ash = 5, shells = 6 }
local function decalAtlas()
  if imgs.decal then return imgs.decal end
  local pre = require("src.colosseum.plus.road.TerrainTex").prewarmTake("decal") -- road9: built on the prewarm thread (this cost the first road frame 0.3-1.4 s)
  local im = love.graphics.newImage(pre or M.decalData())
  im:setFilter("linear", "linear")
  imgs.decal = im
  return im
end
-- rpol1 (ROAD-POLISH r1): pebble k of the STONES cell (u, v, radius). It was (hash(k, 3), hash(k, 4), hash(k, 5)) - the hash is
-- linear in its first argument, so u and v moved together and the radius grew with them: the 14 pebbles lay on ONE diagonal,
-- smallest to largest - on every road a "brown chain" lying in the sand. Mixed with k^2 per coordinate they scatter.
function M.pebble(k)
  local B = require("src.colosseum.plus.road.RoadBiome")
  local cx = 0.08 + 0.84 * B.hash(k * k + 3, k, 41)
  local cy = 0.08 + 0.84 * B.hash(k, k * k + 7, 59)
  local r = 0.025 + B.hash(k * 3 + k * k, 11, 67) * 0.045
  return cx, cy, r
end
-- road9: the atlas's pixels (thread-safe: no love.graphics) - decalAtlas / the prewarm thread
function M.decalData()
  local CW = 128
  local d = love.image.newImageData(CW * 4, CW * 2)
  local B = require("src.colosseum.plus.road.RoadBiome")
  local function cell(k, fn)
    local ox, oy = (k % 4) * CW, floor(k / 4) * CW
    for y = 0, CW - 1 do
      for x = 0, CW - 1 do
        local r, g, b, a = fn(x / CW, y / CW, x, y)
        local e = min(x, y, CW - 1 - x, CW - 1 - y) / 10 -- soft cell edges
        d:setPixel(ox + x, oy + y, r, g, b, a * min(1, e))
      end
    end
  end
  -- crack: branching dark lines
  cell(0, function(u, v, x, y)
    local a = 0
    local w1 = abs((v - 0.5) - 0.18 * sin(u * 9) - 0.08 * sin(u * 23)) -- the main crack
    local w2 = abs((u - 0.62) - 0.12 * sin(v * 11)) + (v < 0.5 and 1 or 0)
    local w3 = abs((u - 0.3) + 0.1 * sin(v * 13)) + (v > 0.55 and 1 or 0)
    local w = min(w1, w2 * 1.3, w3 * 1.3)
    a = max(0, 1 - w / 0.022) * 0.85
    return 0.22, 0.15, 0.1, a
  end)
  -- tyre tracks: two treaded bands along v
  cell(1, function(u, v)
    local band = (abs(u - 0.3) < 0.06 or abs(u - 0.7) < 0.06) and 1 or 0
    local tread = 0.6 + 0.4 * ((floor(v * 32) % 2 == 0) and 1 or 0)
    return 0.36, 0.28, 0.2, band * tread * 0.42
  end)
  -- stones: small pebble discs
  cell(2, function(u, v, x, y)
    local a, sh = 0, 0.5
    for k = 1, 14 do
      local cx, cy, r = M.pebble(k)
      local dd = sqrt((u - cx) ^ 2 + (v - cy) ^ 2)
      if dd < r then a = 1; sh = 0.4 + 0.5 * (1 - dd / r) * (u < cx and 1 or 0.6) end
    end
    return 0.48 * sh + 0.2, 0.42 * sh + 0.16, 0.34 * sh + 0.12, a * 0.9
  end)
  -- ripples: soft light / dark bands
  cell(3, function(u, v)
    local w = sin((v + 0.06 * sin(u * 8)) * 40)
    local rr = sqrt((u - 0.5) ^ 2 + (v - 0.5) ^ 2) * 2 -- offroad3: a round soft patch (its square cell showed as lighter rectangles beside the road)
    return w > 0 and 0.62 or 0.3, w > 0 and 0.55 or 0.26, w > 0 and 0.44 or 0.2, abs(w) * 0.12 * max(0, 1 - rr) ^ 1.5
  end)
  -- leaves: scattered small leaf ovals
  cell(4, function(u, v)
    local a, c = 0, 0.5
    for k = 1, 26 do
      local cx, cy = B.hash(k, 6, 43), B.hash(k, 7, 43)
      local ang = B.hash(k, 8, 43) * 6.28
      local du, dv = u - cx, v - cy
      local ru, rv = du * cos(ang) + dv * sin(ang), -du * sin(ang) + dv * cos(ang)
      if (ru / 0.035) ^ 2 + (rv / 0.015) ^ 2 < 1 then a = 1; c = B.hash(k, 9, 43) end
    end
    return 0.35 + c * 0.35, 0.3 + c * 0.15, 0.12, a * 0.8
  end)
  -- ash: dark soft blotches
  cell(5, function(u, v, x, y)
    local n = vn(x * 2, y * 2, 20)
    local r = sqrt((u - 0.5) ^ 2 + (v - 0.5) ^ 2)
    return 0.14, 0.13, 0.13, max(0, n - 0.35) * 1.4 * max(0, 1 - r * 2) * 0.8
  end)
  -- shells
  cell(6, function(u, v)
    local a = 0
    for k = 1, 9 do
      local cx, cy = B.hash(k, 10, 47), B.hash(k, 11, 47)
      local dd = sqrt((u - cx) ^ 2 + (v - cy) ^ 2)
      if dd < 0.03 then a = 1 end
    end
    return 0.95, 0.88, 0.8, a * 0.85
  end)
  return d
end
-- a fish silhouette (side view, facing +u), 64 x 32, two tints in the rows of a 64 x 64 atlas
local function fishImage()
  if imgs.fish then return imgs.fish end
  local d = love.image.newImageData(64, 64)
  d:mapPixel(function(x, y)
    local row = floor(y / 32)
    local u, v = (x + 0.5) / 64, ((y % 32) + 0.5) / 32
    -- body: an ellipse from u .25 to .9; tail: a triangle u .05-.28
    local bu, bv = (u - 0.58) / 0.32, (v - 0.5) / 0.22
    local body = bu * bu + bv * bv < 1
    local tail = u > 0.05 and u < 0.3 and abs(v - 0.5) < (0.3 - u) * 1.3
    if not (body or tail) then return 0, 0, 0, 0 end
    local belly = v > 0.55 and 1 or 0
    local r, g, b
    if row == 0 then r, g, b = 0.75 + belly * 0.2, 0.82 + belly * 0.15, 0.9 else r, g, b = 0.95, 0.66 + belly * 0.2, 0.34 + belly * 0.3 end
    if body and (u - 0.8) ^ 2 + (v - 0.45) ^ 2 < 0.002 then r, g, b = 0.05, 0.05, 0.08 end
    return r, g, b, 1
  end)
  imgs.fish = love.graphics.newImage(d)
  imgs.fish:setFilter("linear", "linear")
  return imgs.fish
end
-- a vertical light ray strip (bright core, soft edges, streaks)
local function rayImage()
  if imgs.ray then return imgs.ray end
  local d = love.image.newImageData(64, 128)
  d:mapPixel(function(x, y)
    local u, v = (x + 0.5) / 64, (y + 0.5) / 128
    local a = sin(u * math.pi) ^ 2 * (0.6 + 0.4 * vn(x * 4, 1, 7)) * (1 - v) ^ 0.7
    return 1, 1, 1, a
  end)
  imgs.ray = love.graphics.newImage(d)
  imgs.ray:setFilter("linear", "linear")
  return imgs.ray
end

-- ---- geometry ----------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local FMT_N = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexNormal", "float", 3 } }

-- the volcano cone (world units): rings from a wide apron to the rim, the crater inside; lava rivulets in vertex alpha
function M.volcanoVerts(V, frame, seed)
  local B = require("src.colosseum.plus.road.RoadBiome")
  local cx, cz = frame:toWorld(V.x, V.z)
  local R, H, C = V.r or 4200, V.h or 3200, V.crater or 650
  local SEG, RINGS = 56, 16
  local base = V.y or -260
  local rivers = V.rivulets or { 0.35, 1.7, 3.9, 5.1 }
  local pts = {}
  -- profile: r(t) from the apron (t 0) to the rim (t 1), then down into the crater
  local function ringRadius(t) return C + (R * 1.7 - C) * (1 - t) ^ 1.8 end
  local function ringHeight(t) return base + (H - base) * t ^ 1.25 end
  for k = 0, RINGS + 3 do
    pts[k] = {}
    for i = 0, SEG do
      local a = i / SEG * math.pi * 2
      local r, y
      if k <= RINGS then
        local t = k / RINGS
        r = ringRadius(t) * (0.9 + 0.2 * B.vnoise(a * 300, t * 400, 140, seed + 3))
        y = ringHeight(t) + (B.vnoise(a * 500, t * 700, 160, seed + 4) - 0.5) * 260 * t * (1 - t) * 2
      else
        local q = (k - RINGS) / 3
        r = C * (1 - q * 0.55)
        y = H - q * C * 0.45
      end
      local x, z = cx + sin(a) * r, cz + cos(a) * r
      -- colour: ash grey at the top, brown-black below; rivulets of lava on the upper flanks
      local t = min(1, k / RINGS)
      local ash = t ^ 2
      local col = { 74 + 60 * ash, 64 + 52 * ash, 60 + 48 * ash }
      local glow = 0
      if k > RINGS then col = { 70, 40, 30 }; glow = (k - RINGS) / 3 * 0.85
      else
        for _, ra in ipairs(rivers) do
          local da = abs(((a - ra + math.pi) % (2 * math.pi)) - math.pi)
          local width = 0.035 + 0.05 * (1 - t)
          if da < width and t > 0.45 and t < 0.98 then glow = max(glow, (1 - da / width) * min(1, (t - 0.45) / 0.15) * 0.9) end
        end
      end
      pts[k][i] = { x, y, z, col[1], col[2], col[3], glow }
    end
  end
  local verts = {}
  local function normal(k, i)
    local p = pts[k][i]
    local a = pts[k][(i + 1) % SEG] or pts[k][1]
    local b = pts[min(RINGS + 3, k + 1)][i]
    local ux, uy, uz = a[1] - p[1], a[2] - p[2], a[3] - p[3]
    local vx, vy, vz = b[1] - p[1], b[2] - p[2], b[3] - p[3]
    if k == RINGS + 3 then vx, vy, vz = p[1] - pts[k - 1][i][1], p[2] - pts[k - 1][i][2], p[3] - pts[k - 1][i][3] end
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    if ny < 0 and k <= RINGS then nx, ny, nz = -nx, -ny, -nz end
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    if l < 1e-6 then return 0, 1, 0 end
    return nx / l, ny / l, nz / l
  end
  local function put(k, i)
    local p = pts[k][i]
    local nx, ny, nz = normal(k, i)
    verts[#verts + 1] = { p[1], p[2], p[3], 0, 0, p[4] / 255, p[5] / 255, p[6] / 255, 1 - p[7], nx, ny, nz }
  end
  for k = 0, RINGS + 2 do
    for i = 0, SEG - 1 do
      put(k, i); put(k + 1, i); put(k, i + 1)
      put(k, i + 1); put(k + 1, i); put(k + 1, i + 1)
    end
  end
  return verts, { x = cx, y = H, z = cz, crater = C }
end

-- a lava surface (world): pools as discs at their level, flows as ribbons riding the land
function M.lavaVerts(seg, st)
  local LV = seg.lava
  if not LV then return {} end
  local fr = seg.frame
  local v = {}
  local function put(lx, lz, y)
    local x, z = fr:toWorld(lx, lz)
    v[#v + 1] = { x, y, z, 0, 0, 1, 1, 1, 1 }
  end
  for _, p in ipairs(LV.pools) do
    if not p.level then seg.heightL(p.x, p.z) end
    local y = (p.level or 0) - 2.2
    local n = 40
    for i = 0, n - 1 do
      local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
      local r0 = p.r * (1 + 0.04 * sin(a0 * 5)) + 2
      local r1 = p.r * (1 + 0.04 * sin(a1 * 5)) + 2
      put(p.x, p.z, y); put(p.x + sin(a0) * r0, p.z + cos(a0) * r0, y); put(p.x + sin(a1) * r1, p.z + cos(a1) * r1, y)
    end
  end
  for _, fl in ipairs(LV.flows) do
    -- resample the polyline every 40 u
    local pts = {}
    for i = 1, #fl.pts - 1 do
      local a, b = fl.pts[i], fl.pts[i + 1]
      local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
      local n = max(1, floor(L / 40))
      for k = 0, n - 1 do pts[#pts + 1] = { a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n } end
    end
    pts[#pts + 1] = fl.pts[#fl.pts]
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = sqrt(dx * dx + dz * dz)
      if l > 1e-6 then
        local sx, sz = -dz / l * (fl.hw + 2), dx / l * (fl.hw + 2)
        local ya = seg.heightL(a[1], a[2]) + 3.0
        local yb = seg.heightL(b[1], b[2]) + 3.0
        put(a[1] - sx, a[2] - sz, ya); put(a[1] + sx, a[2] + sz, ya); put(b[1] - sx, b[2] - sz, yb)
        put(b[1] - sx, b[2] - sz, yb); put(a[1] + sx, a[2] + sz, ya); put(b[1] + sx, b[2] + sz, yb)
      end
    end
  end
  return v
end

-- heat shimmer quads standing over the lava (world)
function M.shimmerVerts(seg)
  local LV = seg.lava
  if not LV then return {} end
  local fr = seg.frame
  local v = {}
  local function quad(ax, az, bx, bz, y, h)
    local x0, z0 = fr:toWorld(ax, az)
    local x1, z1 = fr:toWorld(bx, bz)
    v[#v + 1] = { x0, y, z0, 0, 0, 1, 1, 1, 1 }; v[#v + 1] = { x1, y, z1, 1, 0, 1, 1, 1, 1 }; v[#v + 1] = { x0, y + h, z0, 0, 1, 1, 1, 1, 1 }
    v[#v + 1] = { x0, y + h, z0, 0, 1, 1, 1, 1, 1 }; v[#v + 1] = { x1, y, z1, 1, 0, 1, 1, 1, 1 }; v[#v + 1] = { x1, y + h, z1, 1, 1, 1, 1, 1, 1 }
  end
  for _, p in ipairs(LV.pools) do
    local y = (p.level or 0) - 1
    for k = 0, 2 do
      local a = k / 3 * math.pi
      quad(p.x - sin(a) * p.r * 0.8, p.z - cos(a) * p.r * 0.8, p.x + sin(a) * p.r * 0.8, p.z + cos(a) * p.r * 0.8, y, 70)
    end
  end
  for _, fl in ipairs(LV.flows) do
    for i = 1, #fl.pts - 1, 2 do
      local a, b = fl.pts[i], fl.pts[i + 1]
      quad(a[1], a[2], b[1], b[2], seg.heightL(a[1], a[2]) + 2, 50)
    end
  end
  return v
end

-- decal quads (world), lying on the land
-- road6 (user bug 2026-12-16: "sand planes over the road areas, no-clip, the player goes UNDER them"): a decal was ONE quad
-- (36-114 u across) with only its four corners on the land - over a dip its middle floated above the ground Wes walks on
-- (he walked under it), over a hump it sank in. Each decal is now a GRID of cells of at most M.DECAL_STEP u, every vertex
-- on the land's own height (the height the terrain mesh and its collision are built from) + M.DECAL_LIFT; a decal whose
-- ground varies more than M.DECAL_STEEP across it (a slope, a ridge, a bank) is still left out.
M.DECAL_STEP = 16
M.DECAL_LIFT = 0.5
M.DECAL_STEEP = 6
function M.decalVerts(st)
  local seg = st.seg
  local fr = seg.frame
  local v = {}
  local CW = 0.25
  local step = M.DECAL_STEP
  for _, d in ipairs(st.decals or {}) do
    local c = M.DECAL_CELL[d[1]] or 2
    local u0, v0 = (c % 4) * CW, floor(c / 4) * 0.5
    local half = d[4] / 2
    local ca, sa = cos(d[5]), sin(d[5])
    local n = math.max(1, math.ceil(d[4] / step))
    local grid = {}
    local lo, hi = math.huge, -math.huge
    for j = 0, n do
      grid[j] = {}
      for i = 0, n do
        local a, b = -half + d[4] * i / n, -half + d[4] * j / n
        local lx = d[2] + a * ca + b * sa
        local lz = d[3] - a * sa + b * ca
        local x, z = fr:toWorld(lx, lz)
        local h = seg.height(x, z)
        if h < lo then lo = h end
        if h > hi then hi = h end
        grid[j][i] = { x, h + M.DECAL_LIFT, z, u0 + CW * i / n, v0 + 0.5 * j / n, 1, 1, 1, 1 }
      end
    end
    if hi - lo <= M.DECAL_STEEP then
      for j = 0, n - 1 do
        for i = 0, n - 1 do
          local p1, p2, p3, p4 = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
          v[#v + 1] = p1; v[#v + 1] = p2; v[#v + 1] = p3
          v[#v + 1] = p1; v[#v + 1] = p3; v[#v + 1] = p4
        end
      end
    else
      M.stats.decalsSteep = (M.stats.decalsSteep or 0) + 1
    end
  end
  return v
end

-- the sea surface seen from below (world, facing down): the disc's pool water (plus/water/DiscWater)
function M.ceilingVerts(seg, tile, step)
  local fr = seg.frame
  local y = (seg.seabed.level or 0)
  local v = {}
  step = step or 512
  local function put(lx, lz)
    local x, z = fr:toWorld(lx, lz)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = x / tile, z / tile
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = 255, 255, 255, 255
    v[i + 10], v[i + 11], v[i + 12] = 0, -1, 0
  end
  for z = seg.lz0, seg.lz1 - step, step do
    for x = seg.lx0, seg.lx1 - step, step do
      put(x, z); put(x + step, z); put(x, z + step)
      put(x + step, z); put(x + step, z + step); put(x, z + step)
    end
  end
  return v
end

-- ---- the seabed's light (RoadPatch.lightAt wrapped while a seabed road is up) --------------------------------
-- under1: with the water pass the haze is the pass's own (the models' fog starts far out); on LOW the fog closes where the gardens stop being
-- drawn (RoadMerge / RoadDecor: 0.6 of their reach), so nothing pops up in clear water
function M.seabedFog(k)
  local UF = require("src.colosseum.plus.under.UnderFx1")
  if UF.OFF then return { 180, 1500, 0.05 * k + 0.01, 0.20 * k + 0.03, 0.30 * k + 0.05 } end
  if UF.low() then return { 160, 800, 0.05 * k + 0.01, 0.24 * k + 0.03, 0.36 * k + 0.05 } end
  return { 420, 1450, 0.04 * k + 0.01, 0.22 * k + 0.03, 0.36 * k + 0.05 }
end
function M.seabedLight(base)
  local k = ({ night = 0.42, dawn = 0.75, day = 1.0, dusk = 0.72 })[base.phase] or 1
  local amb = { 0.20 * k + 0.04, 0.34 * k + 0.05, 0.46 * k + 0.06 }
  local inf = { { 0.15, 0.95, 0.25, 0.40 * k, 0.60 * k, 0.74 * k } }
  return { phase = base.phase, sky = { 0.10 * k + 0.02, 0.32 * k + 0.04, 0.46 * k + 0.06 }, low = { 0.04 * k + 0.01, 0.16 * k + 0.03, 0.26 * k + 0.05 },
    fog = M.seabedFog(k), lights = { amb = amb, inf = inf }, underwater = true }
end
function M.install()
  if M._installed then return end
  M._installed = true
  local R = require("src.colosseum.plus.road.RoadPatch")
  -- the gfx CHARACTER DISTANCE (GfxSettings `lod`: 600 u on MEDIUM, 300 on LOW) skipped every road piece beyond it - the
  -- roadside decor (marked lodKeep, with its own reach: RoadDecor.update hides it beyond DRAW_FAR / drawFar) was never
  -- seen past 600 u. Wrapped from outside (no edit of the gfx module): a lodKeep actor on a road keeps drawing.
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if okG and type(Gfx) == "table" and Gfx.lodSkip and not Gfx._road3 then
    Gfx._road3 = true
    local skip = Gfx.lodSkip
    Gfx.lodSkip = function(a)
      if a and a.lodKeep and R.state and R.state.isSegment then return false end
      return skip(a)
    end
  end
  local la = R.lightAt
  R.lightAt = function(minute)
    local l = la(minute)
    local st = R.state
    if st and st.seg and st.seg.seabed then return M.seabedLight(l) end
    return l
  end
end

-- ---- build / release ----------------------------------------------------------------------------------------
local function lowGfx()
  local low = false
  pcall(function()
    local GS = package.loaded["src.colosseum.GfxSettings"] or require("src.colosseum.GfxSettings")
    local e = GS and GS.eff and GS.eff()
    low = e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) or false
  end)
  local okP, Platform = pcall(require, "src.core.Platform")
  if okP and Platform and Platform.isMobile and Platform.isMobile() then low = true end
  return low
end
M.lowGfx = lowGfx

local function mesh(verts, fmt, mode)
  if #verts == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, fmt or FMT, verts, mode or "triangles", "static")
  return ok and m or nil
end

function M.build(st, f, session)
  if M.OFF then return end
  M.install()
  if not (love and love.graphics) then return end
  local seg, def = st.seg, st.segDef
  local fx = { t = 0, low = lowGfx(), plume = {}, steam = {}, fish = {}, rays = {} }
  st.bfx = fx
  if fx.low then M.stats.lowRuns = M.stats.lowRuns + 1 end
  -- the volcano
  if type(def.volcano) == "table" then
    local vv, top = M.volcanoVerts(def.volcano, seg.frame, seg.seed or 7)
    fx.volcano = mesh(vv, FMT_N)
    fx.crater = top
    if fx.volcano then M.stats.volcano = M.stats.volcano + 1 end
  end
  -- lava + shimmer
  fx.lava = mesh(M.lavaVerts(seg, st))
  if fx.lava then M.stats.lava = M.stats.lava + 1 end
  if not fx.low then fx.shimmer = mesh(M.shimmerVerts(seg)) end
  -- decals
  local dv = M.decalVerts(st)
  fx.decals = mesh(dv)
  fx.decalCount = #dv / 6
  M.stats.decals = fx.decalCount
  -- the seabed
  if seg.seabed then
    local DW = require("src.colosseum.plus.water.DiscWater")
    local okC, cm = pcall(DW.build, f, { { verts = M.ceilingVerts(seg, DW.SPECS.pool.tile), water = "pool" } })
    fx.ceiling = okC and cm or nil
    -- fish schools: one per open shape (two in the long ones), more in kelp
    local S = seg.seabed
    local n = 0
    for i, sh in ipairs(S.shapes) do
      local schools = (sh.r > 400 and 2 or 1) * (fx.low and 1 or 1)
      for k = 1, schools do
        n = n + 1
        local t = (k - 0.5) / schools
        local ax, az = sh.a[1] + (sh.b[1] - sh.a[1]) * t, sh.a[2] + (sh.b[2] - sh.a[2]) * t
        local x, z = seg.frame:toWorld(ax, az)
        local y = seg.height(x, z) + 40 + (i % 3) * 18
        local sc = { x = x, y = y, z = z, r = min(240, sh.r * 0.5), w = (0.18 + (n % 4) * 0.05) * ((n % 2 == 0) and 1 or -1), ph = n * 1.7,
          tint = n % 3 == 0 and 1 or 0, fish = {} }
        for j = 1, (fx.low and 6 or 14) do
          sc.fish[j] = { da = (j / 14) * 0.9 + (j % 3) * 0.05, dr = (j % 5) * 9 - 18, dy = (j % 4) * 6 - 9, s = 5 + (j % 3) * 1.6 }
        end
        fx.fish[#fx.fish + 1] = sc
      end
    end
    M.stats.fish = n
    -- ray columns over the surfacing spots (light shafts) - the room's shaft obstacles
    local room = st.rec and st.rec.plusRoom or {}
    for _, o in ipairs(room.obstacles or {}) do
      if o.kind == "shaft" then
        local x, z = seg.frame:toWorld(o.x, o.z)
        fx.rays[#fx.rays + 1] = { x = x, z = z, w = 46, bright = 1.0, lean = 0.12, fixed = true }
      end
    end
  end
  M.stats.builds = M.stats.builds + 1
end

function M.release(st)
  local fx = st and st.bfx
  if not fx then return end
  for _, k in ipairs({ "volcano", "lava", "shimmer", "decals", "stream" }) do if fx[k] and fx[k].release then pcall(fx[k].release, fx[k]) end; fx[k] = nil end
  if fx.ceiling then pcall(fx.ceiling.release, fx.ceiling); fx.ceiling = nil end
  st.bfx = nil
end

-- ---- per frame --------------------------------------------------------------------------------------------------
function M.update(st, f, dt)
  local fx = st.bfx
  if not fx then return end
  fx.t = fx.t + dt
  -- the seabed: the light shafts (hm obstacles, written at the surface's y) stand on the sea floor
  if st.seg.seabed and not fx.shaftsSeated then
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local hs = HO and HO.state
    if hs and hs.f == f and hs.list then
      local n = 0
      for _, o in ipairs(hs.list) do
        if o.kind == "shaft" and o.actor then local y = st.seg.height(o.x, o.z); o.y, o.actor.y = y, y; n = n + 1 end
      end
      if n > 0 then fx.shaftsSeated = n end
    end
  end
  -- the plume: puffs rise from the crater, drift with the wind, grow and fade
  if fx.crater then
    local wantN = fx.low and 18 or 46
    fx.spawn = (fx.spawn or 0) + dt * wantN / 9
    while fx.spawn >= 1 do
      fx.spawn = fx.spawn - 1
      local c = fx.crater
      local a = math.random() * math.pi * 2
      fx.plume[#fx.plume + 1] = { x = c.x + sin(a) * c.crater * 0.4, y = c.y + 60, z = c.z + cos(a) * c.crater * 0.4, age = 0, life = 9,
        s = c.crater * (0.5 + math.random() * 0.4), vx = 0, vy = 170 + math.random() * 90, vz = 0 }
    end
    for i = #fx.plume, 1, -1 do
      local p = fx.plume[i]
      p.age = p.age + dt
      p.x, p.y, p.z = p.x + (p.vx + 120) * dt, p.y + p.vy * dt, p.z + (p.vz + 40) * dt
      p.vy = p.vy * (1 - 0.08 * dt)
      if p.age > p.life then table.remove(fx.plume, i) end
    end
  end
  -- vent steam
  local vents = st.vents or {}
  if #vents > 0 then
    local cam = f.camTarget or { 0, 0, 0 }
    for _, vt in ipairs(vents) do
      if (vt.x - cam[1]) ^ 2 + (vt.z - cam[3]) ^ 2 < 2000 * 2000 and math.random() < dt * 3 then
        fx.steam[#fx.steam + 1] = { x = vt.x, y = vt.y, z = vt.z, age = 0, life = 3.5, s = 8, vy = 26 }
      end
    end
  end
  for i = #fx.steam, 1, -1 do
    local p = fx.steam[i]
    p.age = p.age + dt
    p.y = p.y + p.vy * dt; p.x = p.x + 6 * dt; p.s = p.s + 9 * dt
    if p.age > p.life then table.remove(fx.steam, i) end
  end
end

-- a quad batch helper (camera-facing billboards / oriented quads) -> verts list
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, u0, v0, u1, v1, r, g, b, a)
  local p1 = { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, u0, v1, r, g, b, a }
  local p2 = { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, u1, v1, r, g, b, a }
  local p3 = { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, u1, v0, r, g, b, a }
  local p4 = { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, u0, v0, r, g, b, a }
  v[#v + 1] = p1; v[#v + 1] = p2; v[#v + 1] = p3
  v[#v + 1] = p1; v[#v + 1] = p3; v[#v + 1] = p4
end

local function drawStream(fx, verts, tex)
  if #verts == 0 then return 0 end
  trace("stream " .. #verts .. " / " .. tostring(fx.streamN))
  local g = love.graphics
  local need = #verts
  if not fx.stream or fx.streamN < need then
    if fx.stream then pcall(fx.stream.release, fx.stream) end
    fx.streamN = math.max(need, 1536)
    fx.stream = g.newMesh(FMT, fx.streamN, "triangles", "stream")
  end
  fx.stream:setVertices(verts, 1, need)
  fx.stream:setDrawRange(1, need)
  fx.stream:setTexture(tex)
  g.draw(fx.stream)
  return 1
end

local function eyeOf(f)
  local c = f.camTarget or { 0, 0, 0 }
  local cp = cos(f.camPitch or 0.3)
  local dist = f.camDistEff or f.camDist or 95
  return c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.3) * dist, c[3] + cos(f.camYaw or 0) * cp * dist
end
M.eyeOf = eyeOf

-- behind the land: the volcano, its glow and plume (own far projection, no depth)
function M.drawBack(st, f, view, vw, vh)
  if M.OFF then return end
  local fx = st.bfx
  if not fx then return end
  -- darkened volcanic disc rocks (a light set of their own)
  local L = st.light and st.light.lights
  if L and st.decor then
    local dark = fx.darkLights
    if not dark or fx.darkSrc ~= L then
      dark = { amb = { L.amb[1] * 0.42, L.amb[2] * 0.4, L.amb[3] * 0.42 }, inf = {} }
      for i, l in ipairs(L.inf or {}) do dark.inf[i] = { l[1], l[2], l[3], l[4] * 0.45, l[5] * 0.42, l[6] * 0.42 } end
      fx.darkLights, fx.darkSrc = dark, L
    end
    for _, a in ipairs(st.decor) do if a.darkRock and a.m and a.m.rec then a.m.rec.lights = dark end end
  end
  if not fx.volcano then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local vpFar = MM.mul4(MM.perspective(math.rad(st.fov or 45), vw / vh, 40, 220000), view)
  local sh = shader("volc", SH_VOLC)
  if not sh then return end
  local ex, ey, ez = eyeOf(f)
  local light = st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1]
  g.push("all")
  g.setDepthMode("always", false)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setShader(sh)
  sendVP(sh, vpFar, -1)
  sh:send("eye", { ex, ey, ez })
  sh:send("sunDir", { sun[1], sun[2], sun[3] })
  sh:send("sunCol", { sun[4] * 1.2, sun[5] * 1.2, sun[6] * 1.2 })
  sh:send("amb", { Ls.amb[1] * 1.1, Ls.amb[2] * 1.1, Ls.amb[3] * 1.1 })
  local low = light.low or { 0.85, 0.82, 0.77 }
  sh:send("haze", { low[1], low[2], low[3] })
  sh:send("hazeK", 42000)
  sh:send("t", fx.t)
  g.setColor(1, 1, 1, 1)
  g.draw(fx.volcano)
  g.setShader()
  -- the crater glow + the plume (billboards in the far projection)
  local tex = shader("tex", SH_TEX)
  if tex then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    local v = {}
    local c = fx.crater
    local night = (light.phase == "night") and 1 or (light.phase == "dusk" or light.phase == "dawn") and 0.6 or 0.3
    local pulse = 0.8 + 0.2 * sin(fx.t * 1.1)
    bill(v, c.x, c.y + c.crater * 0.15, c.z, rx, ry, rz, ux, uy, uz, c.crater * 1.5, 0, 0, 1, 1, 1, 0.45, 0.12, (0.35 + 0.5 * night) * pulse)
    for _, p in ipairs(fx.plume) do
      local k = p.age / p.life
      local s = p.s * (1 + k * 2.6)
      local a = min(1, p.age / 1.2) * (1 - k) * 0.55
      local glowK = max(0, 1 - k * 3) * night
      local gr = 0.42 + 0.2 * (1 - k)
      bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, s, 0, 0, 1, 1, gr + glowK * 0.5, gr + glowK * 0.12, gr - 0.02, a)
    end
    g.setShader(tex)
    sendVP(tex, vpFar, -1)
    tex:send("eye", { ex, ey, ez })
    tex:send("fadeFar", 400000)
    local amb = Ls.amb
    tex:send("tint", { min(1.2, amb[1] + sun[4]), min(1.2, amb[2] + sun[5]), min(1.2, amb[3] + sun[6]) })
    drawStream(fx, v, puffImage())
    g.setShader()
  end
  g.pop()
end

-- in the scene: lava, shimmer, decals, steam, fish, rays, the sea surface from below
function M.draw3d(st, f, vp, view, vw, vh)
  if M.OFF then return end
  local fx = st.bfx
  if not fx then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local ex, ey, ez = eyeOf(f)
  local light = st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1]
  local lt = { min(1.15, Ls.amb[1] + sun[4] * 0.9), min(1.15, Ls.amb[2] + sun[5] * 0.9), min(1.15, Ls.amb[3] + sun[6] * 0.9) }
  g.push("all")
  g.setMeshCullMode("none")
  -- the sea surface above the seabed (the disc's animated water)
  trace("ceiling")
  if fx.ceiling then
    pcall(fx.ceiling.draw, fx.ceiling, vp, { flipY = -1, texMatrix = true, lights = Ls })
  end
  local tex = shader("tex", SH_TEX)
  trace("decals")
  -- decals (on the land, no depth write)
  if fx.decals and tex then
    g.setShader(tex)
    sendVP(tex, vp, -1)
    tex:send("eye", { ex, ey, ez })
    tex:send("fadeFar", fx.low and 1800 or 3200)
    tex:send("tint", lt)
    g.setDepthMode("lequal", false)
    g.setBlendMode("alpha")
    g.setColor(1, 1, 1, 1)
    fx.decals:setTexture(decalAtlas())
    g.draw(fx.decals)
  end
  trace("lava")
  -- lava (unlit glow, writes depth)
  if fx.lava then
    local sh = shader("lava", SH_LAVA)
    if sh then
      g.setShader(sh)
      sendVP(sh, vp, -1)
      sh:send("t", fx.t)
      sh:send("noiseTex", noiseImage())
      g.setDepthMode("lequal", true)
      g.setBlendMode("alpha")
      g.setColor(1, 1, 1, 1)
      g.draw(fx.lava)
    end
  end
  if fx.shimmer then
    local sh = shader("shimmer", SH_SHIMMER)
    if sh then
      g.setShader(sh)
      sendVP(sh, vp, -1)
      sh:send("t", fx.t)
      g.setDepthMode("lequal", false)
      g.setBlendMode("add")
      g.setColor(1, 1, 1, 1)
      g.draw(fx.shimmer)
      g.setBlendMode("alpha")
    end
  end
  if tex then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    g.setShader(tex)
    sendVP(tex, vp, -1)
    tex:send("eye", { ex, ey, ez })
    g.setDepthMode("lequal", false)
    trace("steam")
    -- vent steam
    if #fx.steam > 0 then
      local v = {}
      for _, p in ipairs(fx.steam) do
        local k = p.age / p.life
        bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s, 0, 0, 1, 1, 0.92, 0.9, 0.88, (1 - k) * min(1, p.age * 2) * 0.5)
      end
      tex:send("fadeFar", 2400)
      tex:send("tint", lt)
      drawStream(fx, v, puffImage())
    end
    -- the seabed: fish schools, sun rays
    local UF = package.loaded["src.colosseum.plus.under.UnderFx1"] -- under1: its own fish, plants and light (OFF: the ones below)
    if st.seg.seabed and UF and UF.on(f) then local okU, eU = pcall(UF.draw3d, f, vp, view, light); if not okU then UF.stats.err = tostring(eU) end
    elseif st.seg.seabed then
      local v = {}
      local cam = f.camTarget or { ex, ey, ez }
      for _, sc in ipairs(fx.fish) do
        if (sc.x - cam[1]) ^ 2 + (sc.z - cam[3]) ^ 2 < 1600 * 1600 then
          local base = fx.t * sc.w + sc.ph
          for _, fi in ipairs(sc.fish) do
            local a = base - fi.da * (sc.w > 0 and 1 or -1)
            local r = sc.r + fi.dr + sin(fx.t * 0.7 + fi.da * 5) * 14
            local x, z = sc.x + sin(a) * r, sc.z + cos(a) * r
            local y = sc.y + fi.dy + sin(fx.t * 1.6 + fi.da * 9) * 4
            -- heading: the tangent of the circle (direction of travel)
            local hx, hz = cos(a) * (sc.w > 0 and 1 or -1), -sin(a) * (sc.w > 0 and 1 or -1)
            local s = fi.s
            local wig = sin(fx.t * 9 + fi.da * 13) * 0.12
            local v0 = sc.tint == 1 and 0.5 or 0
            -- a vertical quad along the heading (u forward)
            local ax, az = hx * s, hz * s
            local by = s * 0.5
            local p1 = { x - ax, y - by, z - az, 0, v0 + 0.5, 1, 1, 1, 0.92 }
            local p2 = { x + ax + hz * wig * s, y - by, z + az - hx * wig * s, 1, v0 + 0.5, 1, 1, 1, 0.92 }
            local p3 = { x + ax + hz * wig * s, y + by, z + az - hx * wig * s, 1, v0, 1, 1, 1, 0.92 }
            local p4 = { x - ax, y + by, z - az, 0, v0, 1, 1, 1, 0.92 }
            v[#v + 1] = p1; v[#v + 1] = p2; v[#v + 1] = p3; v[#v + 1] = p1; v[#v + 1] = p3; v[#v + 1] = p4
          end
        end
      end
      trace("fish " .. #v)
      tex:send("fadeFar", 1500)
      tex:send("tint", { 0.85, 0.95, 1.05 })
      g.setBlendMode("alpha")
      drawStream(fx, v, fishImage())
      -- rays: a few slanting near the camera + the fixed columns over the surfacing spots
      local rv = {}
      local level = st.seg.seabed.level or 0
      local nR = fx.low and 5 or 12
      for k = 1, nR do
        local a = k * 2.399 + floor(fx.t / 13) * 0.3
        local d = 120 + (k * 97) % 700
        local x, z = cam[1] + sin(a) * d, cam[3] + cos(a) * d
        local sway = sin(fx.t * 0.35 + k) * 30
        local w = 22 + (k % 4) * 12
        local fl = st.seg.height(x, z)
        local alpha = (0.10 + 0.06 * sin(fx.t * 0.5 + k * 1.3)) * (light.phase == "night" and 0.3 or 1)
        local function rayQuad(x0, z0, w0, top, bot, lean, aMul)
          local bx, bz = x0 + lean * (top - bot), z0 + lean * 0.4 * (top - bot)
          -- face the camera across: the ray's width along the view's right vector
          local rx2, rz2 = view[1], view[3]
          local rl = sqrt(rx2 * rx2 + rz2 * rz2)
          rx2, rz2 = rx2 / rl * w0, rz2 / rl * w0
          local c1 = { x0 - rx2 + sway, top, z0 - rz2, 0, 0, 0.8, 0.95, 1, aMul }
          local c2 = { x0 + rx2 + sway, top, z0 + rz2, 1, 0, 0.8, 0.95, 1, aMul }
          local c3 = { bx + rx2 * 1.6, bot, bz + rz2 * 1.6, 1, 1, 0.8, 0.95, 1, aMul }
          local c4 = { bx - rx2 * 1.6, bot, bz - rz2 * 1.6, 0, 1, 0.8, 0.95, 1, aMul }
          rv[#rv + 1] = c1; rv[#rv + 1] = c2; rv[#rv + 1] = c3; rv[#rv + 1] = c1; rv[#rv + 1] = c3; rv[#rv + 1] = c4
        end
        rayQuad(x, z, w, level, fl, 0.18, alpha)
      end
      for _, r in ipairs(fx.rays) do
        local fl = st.seg.height(r.x, r.z)
        local rx2, rz2 = view[1], view[3]
        local rl = sqrt(rx2 * rx2 + rz2 * rz2)
        rx2, rz2 = rx2 / rl * r.w, rz2 / rl * r.w
        local a = 0.32 + 0.08 * sin(fx.t * 1.4 + r.x)
        local c1 = { r.x - rx2, level, r.z - rz2, 0, 0, 0.9, 1, 1, a }
        local c2 = { r.x + rx2, level, r.z + rz2, 1, 0, 0.9, 1, 1, a }
        local c3 = { r.x + rx2 * 0.8, fl, r.z + rz2 * 0.8, 1, 1, 0.9, 1, 1, a }
        local c4 = { r.x - rx2 * 0.8, fl, r.z - rz2 * 0.8, 0, 1, 0.9, 1, 1, a }
        rv[#rv + 1] = c1; rv[#rv + 1] = c2; rv[#rv + 1] = c3; rv[#rv + 1] = c1; rv[#rv + 1] = c3; rv[#rv + 1] = c4
      end
      M.stats.rays = #rv / 6
      trace("rays " .. #rv)
      tex:send("fadeFar", 2600)
      tex:send("tint", { 1, 1, 1 })
      g.setBlendMode("add")
      drawStream(fx, rv, rayImage())
      g.setBlendMode("alpha")
    end
  end
  g.setShader()
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
  trace("draw3d done")
end

-- road7: the shared fx kit for road/RoadFalls (spray / mist billboards, the noise, the textured shader)
function M.fxKit()
  return { shader = shader, sendVP = sendVP, noise = noiseImage, puff = puffImage, bill = bill, SH_TEX = SH_TEX }
end

-- after the 3D: the underwater screen pass on the seabed map (hm/HmUnderwater, the canvas bound)
function M.drawScreen(st, f, vw, vh)
  if M.OFF then return end
  if not (st.seg and st.seg.seabed and f.canvas) then return end
  local HU = require("src.colosseum.plus.hm.HmUnderwater")
  trace("screen")
  if not HU.isUnder(f) then return end
  HU.drawFx(f, f.canvas, vw, vh)
end

return M
