-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ FLOOR TEXTURES round 2: the ROADS, the seas and every other map drawn as a road segment (user: "audit all
-- original area floor textures for textures that dont blend well and look like theyre repeating squares of the texture").
-- -- cpfloor2
--
-- road/TerrainTex paints 256 px maps, one every 128 - 224 u, from a noise whose hash is LINEAR in the cell number (each
-- lattice point = the last one plus a fixed step): the "noise" was a regular grid of dimples on the road, stair-shaped
-- ripples in the sand, rows of dashes in the grass, and the same picture came back 5 - 30 times across the view. Here:
--   * M.image: the same six surfaces (sand, crust, road, rock, snow, grass) painted ONCE by the GPU, 1024 px over
--     448 - 576 u, from true random numbers and gradient noise. All ours, nothing from the disc. No shader: the old maps,
--     laid several times into the wider span (exactly the old look);
--   * M.units: the world span of one picture (every reader of TerrainTex.UV_UNITS_K asks this; the terrain worker too);
--   * M.vn / M.macro: smooth noise with a scrambled hash, for the soft light / dark and warm / cool sweeps in the vertex
--     colours (never repeat): the land (Terrain.mesh, RoadOffroad1.colourInstall) and the road ribbon;
--   * M.ribbon / M.verge: the road ribbon in several columns (two worn wheel lanes, an uneven tone) and a verge whose
--     width wanders, in place of a ruler line.
-- Per frame it costs what it did: one texture read, the same draws. M.ON = false: everything as before.

local M = {}
M.ON = true
M.PX = 1024
M.PX_K = { [3] = 2048 } -- a computer's road (under the camera most of the time): 4 pixels a unit; the rest 2, as the old maps had
M.MULT = { [1] = 4, [2] = 1, [3] = 4, [4] = 3, [5] = 2, [6] = 3 } -- x TerrainTex.UV_UNITS_K
M.stats = { bakes = 0, ms = 0, fails = 0 }
local floor, sin, cos, min, max, pi = math.floor, math.sin, math.cos, math.min, math.max, math.pi

function M.units(TT, k)
  local u = (TT.UV_UNITS_K and TT.UV_UNITS_K[k]) or TT.UV_UNITS or 128
  return M.ON and u * (M.MULT[k] or 1) or u
end

-- each triangle's texture coordinates moved by whole pictures to lie near 0: a phone keeps about 10 bits of them, so 40 pictures
-- down a road the ground broke into blocks 8 u wide. v = 12 numbers a vertex, 3 a triangle (changed in place)
function M.near(v)
  if not M.ON then return v end
  for i = 0, #v - 36, 36 do
    local a, b = floor(min(v[i + 4], v[i + 16], v[i + 28])), floor(min(v[i + 5], v[i + 17], v[i + 29]))
    v[i + 4], v[i + 16], v[i + 28] = v[i + 4] - a, v[i + 16] - a, v[i + 28] - a
    v[i + 5], v[i + 17], v[i + 29] = v[i + 5] - b, v[i + 17] - b, v[i + 29] - b
  end
  return v
end

-- ---- noise with a scrambled hash (exact in doubles; the terrain worker's too) -------------------------------------
local function hash(i, j, s)
  local h = (i * 73856093 + j * 19349663 + s * 83492791) % 2147483647
  local q = h % 46337
  h = (h + q * q * 7 + 1013) % 2147483647
  h = (h * 48271) % 2147483647
  q = h % 46337
  h = (h + q * q * 13) % 2147483647
  return ((h * 48271) % 2147483647) / 2147483647
end
M.hash = hash
function M.vn(x, z, cell, s)
  x, z = x / cell, z / cell
  local i, j = floor(x), floor(z)
  local a, b = x - i, z - j
  a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
  local p, q, r, t = hash(i, j, s), hash(i + 1, j, s), hash(i, j + 1, s), hash(i + 1, j + 1, s)
  local top = p + (q - p) * a
  return top + ((r + (t - r) * a) - top) * b
end
local vn = M.vn
-- the sweeps at a world point -> brightness factor, warmth (-1 .. 1)
function M.macro(x, z, seed)
  -- (turned off the axes: value noise is flat along its own lattice lines)
  local a, b = x * 0.8 + z * 0.6, z * 0.8 - x * 0.6
  local k = 1 + 0.10 * (vn(a, b, 310, seed) - 0.5) + 0.10 * (vn(x, z, 137, seed + 1) - 0.5) + 0.06 * (vn(b, a, 71, seed + 2) - 0.5)
  return k, (vn(b, a, 420, seed + 3) - 0.5) * 2
end

-- ---- the pictures (GPU) ---------------------------------------------------------------------------------------------
local VERT = [[
varying LOVE_HIGHP_OR_MEDIUMP vec2 fp;
vec4 position(mat4 transform_projection, vec4 vertex_position) { fp = VertexTexCoord.xy; return transform_projection * vertex_position; }
]]
local HEAD = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
varying HP vec2 fp;
uniform HP Image rnd;                 // 256 x 256 random texels
uniform float px;                     // the picture's side in pixels
const float TAU = 6.2831853;
vec4 R(HP vec2 c, HP vec2 per, float s) {
  c = mod(mod(c, per) + vec2(floor(mod(s * 37.0, 256.0)), floor(mod(s * 91.0, 256.0))), 256.0);
  return Texel(rnd, (c + 0.5) / 256.0);
}
float grain(float s) {                // one value a pixel; each block of 256 takes another part of the table
  HP vec2 c = floor(fp * px);
  vec2 o = floor(R(floor(c / 256.0), vec2(256.0), s + 3.0).xy * 255.0);
  return R(c + o, vec2(4096.0), s).x;
}
// gradient noise, n cells across the picture (it wraps), about -1 .. 1
float gn(HP vec2 p, HP vec2 n, float s) {
  HP vec2 q = p * n;
  HP vec2 i = floor(q);
  vec2 f = q - i;
  vec2 w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  float a = R(i, n, s).x * TAU, b = R(i + vec2(1.0, 0.0), n, s).x * TAU, c = R(i + vec2(0.0, 1.0), n, s).x * TAU, d = R(i + vec2(1.0), n, s).x * TAU;
  float x = mix(dot(vec2(cos(a), sin(a)), f), dot(vec2(cos(b), sin(b)), f - vec2(1.0, 0.0)), w.x);
  float y = mix(dot(vec2(cos(c), sin(c)), f - vec2(0.0, 1.0)), dot(vec2(cos(d), sin(d)), f - vec2(1.0)), w.x);
  return mix(x, y, w.y) * 1.5;
}
float g1(HP vec2 p, float n, float s) { return gn(p, vec2(n), s); }
HP vec2 warp(HP vec2 p, float n, float amp, float s) { return p + amp * vec2(g1(p, n, s), g1(p, n, s + 1.0)); }
// cells: x = the distance to the nearest border (cell units), y = the cell's own random value
vec2 cells(HP vec2 p, float n, float s) {
  HP vec2 q = p * n;
  HP vec2 i = floor(q);
  float d1 = 9.0, d2 = 9.0, id = 0.0;
  for (int oy = -1; oy <= 1; oy++) for (int ox = -1; ox <= 1; ox++) {
    HP vec2 c = i + vec2(float(ox), float(oy));
    vec4 r = R(c, vec2(n), s);
    float d = length(q - (c + 0.1 + 0.8 * r.xy));
    if (d < d1) { d2 = d1; d1 = d; id = r.z; } else if (d < d2) { d2 = d; }
  }
  return vec2(d2 - d1, id);
}
// loose stones: x = how much of one covers this point, y = its tone, z = the dark rim round it
vec3 stones(HP vec2 p, float n, float share, float r0, float r1, float s) {
  HP vec2 q = p * n;
  HP vec2 i = floor(q);
  vec3 o = vec3(0.0);
  float soft = max(0.05, 1.2 * n / px);
  for (int oy = -1; oy <= 1; oy++) for (int ox = -1; ox <= 1; ox++) {
    HP vec2 c = i + vec2(float(ox), float(oy));
    vec4 r = R(c, vec2(n), s);
    vec4 e = R(c, vec2(n), s + 5.0);
    if (r.z < share) {
      vec2 d = q - (c + 0.15 + 0.7 * r.xy);
      float a = e.x * TAU;
      d = vec2(d.x * cos(a) - d.y * sin(a), (d.x * sin(a) + d.y * cos(a)) * (1.0 + 0.7 * e.y));
      float rad = mix(r0, r1, e.z * e.z);
      float l = mix(length(d), max(max(abs(d.x), abs(d.x * 0.5 + d.y * 0.87)), abs(d.x * 0.62 - d.y * 0.78)) * 1.12, 0.75); // (broken, not round)
      l *= 1.0 + 0.16 * sin(d.x * 9.0 / max(rad, 0.05) * 0.4 + e.w * TAU);
      float m = 1.0 - smoothstep(rad - soft, rad + soft, l);
      if (m > o.x) { o.x = m; o.y = r.w; }
      o.z = max(o.z, 1.0 - smoothstep(rad, rad + soft * 2.5, l));
    }
  }
  return o;
}
]]
local BODY = {}
BODY[3] = [[ // ROAD: packed earth, grit, loose stones, faint drag marks along the way
vec3 land(HP vec2 p) {
  HP vec2 w = warp(p, 13.0, 0.006, 1.0);
  float l = 0.845 + 0.045 * g1(p, 5.0, 3.0) + 0.05 * g1(w, 17.0, 4.0) + 0.04 * g1(w, 47.0, 5.0) + 0.035 * g1(p, 121.0, 6.0);
  l += 0.035 * gn(w, vec2(61.0, 7.0), 7.0) * smoothstep(-0.3, 0.4, g1(p, 6.0, 8.0));
  l += 0.09 * (grain(9.0) - 0.5) + 0.05 * g1(p, 251.0, 10.0);
  vec3 a = stones(p, 97.0, 0.20, 0.08, 0.25, 11.0), b = stones(p, 211.0, 0.50, 0.12, 0.32, 21.0), e = stones(p, 256.0, 0.40, 0.12, 0.28, 31.0);
  float grit = smoothstep(-0.35, 0.30, g1(w, 9.0, 12.0) + 0.5 * g1(p, 31.0, 13.0)); // (grit lies in drifts, not evenly)
  float ge = 0.35 + 0.65 * (1.0 - grit);
  l -= 0.08 * e.z * ge + 0.08 * b.z * (0.25 + 0.75 * grit) + 0.09 * a.z * (0.4 + 0.6 * grit);
  l = mix(l, 0.76 + 0.24 * e.y, e.x * 0.75 * ge);
  l = mix(l, 0.75 + 0.27 * b.y, b.x * 0.9 * (0.25 + 0.75 * grit));
  l = mix(l, 0.74 + 0.28 * a.y, a.x * 0.95 * (0.4 + 0.6 * grit));
  return vec3(0.995 - 0.02 * a.x, 0.99, 0.985 + 0.02 * a.x) * l;
}]]
BODY[1] = [[ // SAND: wind ripples that fork, fade and come back, finer ones between them
vec3 land(HP vec2 p) {
  float bend = 1.55 * g1(p, 4.0, 1.0) + 0.75 * g1(p, 9.0, 2.0) + 0.24 * g1(p, 23.0, 3.0);
  float a = TAU * (p.y * 33.0 + p.x * 6.0 + bend);
  float rip = sin(a) + 0.22 * sin(2.0 * a + 0.9);
  float m = smoothstep(-0.30, 0.38, g1(p, 6.0, 4.0) + 0.45 * g1(p, 15.0, 5.0));
  float fine = sin(TAU * (p.y * 88.0 + p.x * 23.0 + 1.9 * bend + 0.35 * g1(p, 41.0, 6.0)));
  float l = 0.882 + 0.040 * rip * (0.12 + 0.88 * m) + 0.012 * fine * (1.0 - m);
  l += 0.035 * g1(p, 5.0, 7.0) + 0.022 * g1(p, 27.0, 8.0) + 0.018 * g1(p, 113.0, 9.0) + 0.04 * (grain(10.0) - 0.5);
  return vec3(1.0, 0.99 - 0.004 * rip * m, 0.97 - 0.012 * rip * m) * l;
}]]
BODY[2] = [[ // CRUST: mottled hard ground, cracked in patches
vec3 land(HP vec2 p) {
  HP vec2 w = warp(warp(p, 7.0, 0.020, 1.0), 31.0, 0.0045, 3.0);
  float patchy = smoothstep(-0.02, 0.42, g1(p, 4.0, 5.0) + 0.5 * g1(p, 11.0, 6.0));
  float big = smoothstep(-0.2, 0.25, g1(p, 5.0, 7.0));
  vec2 a = cells(w, 11.0, 8.0), b = cells(w, 23.0, 9.0), c = cells(w, 53.0, 10.0);
  float wa = 0.020 + 0.022 * (0.5 + 0.5 * g1(p, 29.0, 11.0));
  float crack = max((1.0 - smoothstep(0.0, wa * 1.6, a.x)) * big, (1.0 - smoothstep(0.0, wa * 2.6, b.x)) * (1.0 - big));
  float hair = (1.0 - smoothstep(0.0, 0.07, c.x)) * smoothstep(0.1, 0.4, g1(p, 13.0, 12.0));
  float l = 0.892 + 0.04 * g1(p, 5.0, 13.0) + 0.045 * g1(w, 19.0, 14.0) + 0.03 * g1(p, 67.0, 15.0) + 0.02 * g1(p, 151.0, 16.0) + 0.045 * (grain(17.0) - 0.5);
  l += 0.03 * (mix(b.y, a.y, big) - 0.5) * patchy;
  l -= 0.15 * crack * patchy + 0.045 * hair * patchy;
  vec3 st = stones(p, 83.0, 0.12, 0.08, 0.20, 18.0);
  l = mix(l - 0.05 * st.z, 0.80 + 0.16 * st.y, st.x * 0.7);
  return vec3(1.0, 0.98, 0.96) * l;
}]]
BODY[4] = [[ // ROCK: bent strata, mottling, a few broken cracks
vec3 land(HP vec2 p) {
  HP vec2 w = warp(p, 9.0, 0.014, 1.0);
  float band = sin(TAU * (p.y * 14.0 + p.x * 2.0 + 2.1 * g1(p, 4.0, 2.0) + 0.7 * g1(p, 11.0, 3.0)));
  float l = 0.855 + 0.045 * band * (0.45 + 0.55 * smoothstep(-0.3, 0.3, g1(p, 5.0, 4.0))) + 0.045 * g1(w, 23.0, 5.0) + 0.04 * g1(w, 61.0, 6.0) + 0.05 * (grain(7.0) - 0.5);
  vec2 c = cells(w, 15.0, 8.0);
  l += 0.035 * (c.y - 0.5);
  l -= 0.17 * (1.0 - smoothstep(0.0, 0.055, c.x)) * smoothstep(-0.05, 0.3, g1(p, 8.0, 9.0));
  return vec3(1.0, 0.97, 0.95) * l;
}]]
BODY[5] = [[ // SNOW: soft hollows, wind-cut ridges in patches, sparkle
vec3 land(HP vec2 p) {
  float bend = 1.6 * g1(p, 4.0, 1.0) + 0.6 * g1(p, 11.0, 2.0);
  float sas = sin(TAU * (p.y * 15.0 + p.x * 4.0 + bend)) + 0.4 * sin(TAU * (p.y * 37.0 + p.x * 9.0 + 2.2 * bend));
  float m = smoothstep(-0.05, 0.45, g1(p, 6.0, 3.0));
  float l = 0.902 + 0.03 * g1(p, 4.0, 4.0) + 0.013 * sas * m + 0.018 * g1(p, 33.0, 5.0) + 0.012 * g1(p, 97.0, 6.0);
  float s = grain(7.0);
  l += 0.07 * step(0.993, s) - 0.025 * step(s, 0.004) + 0.012 * (grain(8.0) - 0.5);
  return vec3(0.98, 0.99, 1.0) * l;
}]]
BODY[6] = [[ // GRASS: short strokes leaning every way, clumps, thin dry patches
vec3 land(HP vec2 p) {
  HP vec2 w = warp(p, 21.0, 0.010, 1.0);
  float turf = 0.55 * gn(w, vec2(230.0, 83.0), 3.0) + 0.45 * gn(warp(p, 17.0, 0.012, 23.0), vec2(97.0, 199.0), 4.0);
  vec2 c = cells(warp(p, 41.0, 0.006, 5.0), 37.0, 7.0);
  float clump = g1(p, 29.0, 8.0);
  float l = 0.862 + 0.085 * turf * (0.7 + 0.5 * clump) + 0.045 * clump + 0.035 * (c.y - 0.5) + 0.035 * g1(p, 6.0, 9.0) + 0.04 * (grain(10.0) - 0.5);
  l -= 0.07 * smoothstep(0.28, 0.6, g1(w, 53.0, 11.0));
  float dry = smoothstep(0.12, 0.5, g1(p, 7.0, 12.0) + 0.4 * g1(p, 19.0, 13.0));
  l += 0.02 * dry;
  return vec3(0.97 + 0.055 * dry, 1.0 - 0.01 * dry, 0.94 - 0.03 * dry) * l;
}]]
local FOOT = "\nvec4 effect(vec4 color, Image t, vec2 tc, vec2 sc) { return vec4(clamp(land(fp), 0.0, 1.0), 1.0); }\n"
function M.code(k) return BODY[k] and (HEAD .. BODY[k] .. FOOT) end

local rndImg
local function randoms()
  if rndImg then return rndImg end
  local r = love.math.newRandomGenerator(20261229)
  local d = love.image.newImageData(256, 256)
  d:mapPixel(function() return floor(r:random() * 255.999) / 255, floor(r:random() * 255.999) / 255, floor(r:random() * 255.999) / 255, floor(r:random() * 255.999) / 255 end)
  rndImg = love.graphics.newImage(d)
  rndImg:setFilter("nearest", "nearest"); rndImg:setWrap("repeat", "repeat")
  return rndImg
end

-- the picture of kind k -> ImageData (the GPU's), or nil + why
function M.bake(k, n)
  local code = M.code(k)
  if not code then return nil, "no picture" end
  local g = love.graphics
  local ok, d = pcall(function()
    local sh = g.newShader(code, VERT)
    local cv = g.newCanvas(n, n, { dpiscale = 1 })
    local quad = g.newMesh({ { 0, 0, 0, 0 }, { n, 0, 1, 0 }, { n, n, 1, 1 }, { 0, n, 0, 1 } }, "fan", "static")
    g.push("all")
    local okD, e = pcall(function()
      g.reset(); g.setCanvas(cv); g.setBlendMode("replace", "premultiplied")
      sh:send("rnd", randoms()); sh:send("px", n)
      g.setShader(sh); g.draw(quad); g.setShader(); g.setCanvas()
    end)
    g.pop()
    if not okD then error(e, 0) end
    local id = cv:newImageData()
    cv:release(); quad:release(); sh:release()
    return id
  end)
  if ok then return d end
  return nil, tostring(d)
end

-- TerrainTex.image (one "-- cpfloor2" line): the wide picture of kind k, or nil (the old one)
function M.image(TT, k)
  if not M.ON or not M.MULT[k] then return nil end
  local t0 = love.timer.getTime()
  local n = M.PX
  pcall(function() if not require("src.colosseum.render.gfx.Gfx").caps().phone then n = M.PX_K[k] or n end end)
  pcall(function() n = min(n, love.graphics.getSystemLimits().texturesize) end)
  local d, why = M.bake(k, n)
  if d then M.stats.bakes = M.stats.bakes + 1
  else
    -- (the old map laid MULT times each way: the old look at the new span)
    M.stats.fails = M.stats.fails + 1; M.lastError = why
    pcall(function() require("src.core.Logger").warn("road ground: picture %d: %s - the plain map instead", k, tostring(why)) end)
    local o, m = TT.imageData(k), M.MULT[k]
    if m == 1 then d = o
    else
      local w, h = o:getDimensions()
      d = love.image.newImageData(w * m, h * m)
      for j = 0, m - 1 do for i = 0, m - 1 do d:paste(o, i * w, j * h, 0, 0, w, h) end end
    end
  end
  local im = love.graphics.newImage(d, { mipmaps = true })
  im:setFilter("linear", "linear"); pcall(im.setMipmapFilter, im, "linear")
  im:setWrap("repeat", "repeat")
  pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
  pcall(function() require("src.colosseum.render.gfx.GfxHeight").NATIVE[im] = true end) -- (its relief map at its own size)
  if k ~= 7 then pcall(function() require("src.colosseum.render.gfx.GfxDroid60").solid[im] = true end) end -- droid604: the land pictures are written with alpha 1 (FOOT / TerrainTex.imageData; 7 = the cover's shapes)
  M.stats.ms = M.stats.ms + (love.timer.getTime() - t0) * 1000
  return im
end

-- ---- laid floor pieces (road/RoadMerge.bakeMulti: outposts, visited bases) -----------------------------------------
-- a flat square piece (foundation, board floor, deck): its own shade, the broad sweeps over all of them, and every other
-- one turned half round (the joints still meet) -> tone(x, z) or nil, half
function M.slab(a)
  if not M.ON then return nil end
  local r = a and a.m and a.m.rec
  local lo, hi = r and r.bmin, r and r.bmax
  if not (lo and hi and lo[1] and hi[3]) then return nil end
  local w, d, h = hi[1] - lo[1], hi[3] - lo[3], hi[2] - lo[2]
  if w < 20 or d < 20 or h > 8 or w > 100 or d > 100 then return nil end
  local i, j = floor(a.x / 8 + 0.5), floor(a.z / 8 + 0.5)
  local own = 0.93 + 0.07 * hash(i, j, 5)
  local half = math.abs(lo[1] + hi[1]) < 0.4 and math.abs(lo[3] + hi[3]) < 0.4 and math.abs(w - d) < 1 and hash(i, j, 9) > 0.5
  if half then -- op2: only a piece that LIES FLAT is turned: a roof panel or a roof corner turned round in its own slope opened the hip roofs
    local ok, W = pcall(function() return a:world() end)
    local up = ok and type(W) == "table" and W[6]
    if up and up < 0.995 * math.sqrt(W[2] * W[2] + W[6] * W[6] + W[10] * W[10]) then half = false end
    if type(a.m.key or r.id or r.name) == "string" and tostring(a.m.key or r.id or r.name):find("roof_tri", 1, true) then half = false end
  end
  return function(x, z) return own * (0.90 + 0.10 * vn(x, z, 97, 31)) end, half
end

-- ---- the road ribbon ----------------------------------------------------------------------------------------------
-- its columns (shares of the half width) and each one's tone: worn lanes either side, a pale crown, darker edges
M.COLS = { { 1, 0.96 }, { 0.8, 0.975 }, { 0.6, 0.955 }, { 0.42, 0.92 }, { 0.24, 0.97 }, { 0, 1.0 }, { -0.24, 0.97 }, { -0.42, 0.92 }, { -0.6, 0.955 }, { -0.8, 0.975 }, { -1, 0.96 } }
-- the tone at a point of the ribbon: x, z = world, zr = the way along it, side = the column's share
local function tone(col, x, z, tn, seed)
  local k, w = M.macro(x, z, seed)
  k = k * tn * (1 + 0.07 * (vn(x, z, 43, seed + 7) - 0.5))
  return min(255, col[1] * k * (1 + 0.015 * w)), min(255, col[2] * k), min(255, col[3] * k * (1 - 0.03 * w))
end
M.tone = tone
-- the ribbon's rows along the road: every `step`, and one at each bridge deck's ends (`inset` u inside it)
function M.rowsAt(len, step, decks, inset)
  local out = {}
  for i = 0, math.ceil(len / step) do out[#out + 1] = min(len, i * step) end
  for _, d in ipairs(decks or {}) do
    for _, z in ipairs({ d.z0 + inset, d.z1 - inset }) do if z > 0 and z < len then out[#out + 1] = z end end
  end
  table.sort(out)
  local r = {}
  for _, z in ipairs(out) do if not r[1] or z - r[#r] > 1e-6 then r[#r + 1] = z end end
  return r
end
-- + a row between two (twice at most) where the drawn land stands over the straight line between them
function M.refine(seg, zs, land, half)
  local fr = seg.frame
  local function tops(z)
    local x, t = seg.roadX(z), {}
    for i, s in ipairs({ -0.9, -0.45, 0, 0.45, 0.9 }) do local wx, wz = fr:toWorld(x + s * half, z); t[i] = land(wx, wz) end
    return t
  end
  for _ = 1, 2 do
    local out, prev = {}, nil
    for i, z in ipairs(zs) do
      local cur = tops(z)
      if prev and z - zs[i - 1] > 5 then
        local zm = (z + zs[i - 1]) / 2
        local m = tops(zm)
        for q = 1, 5 do if m[q] > (prev[q] + cur[q]) / 2 + 0.5 then out[#out + 1] = zm; break end end
      end
      out[#out + 1] = z
      prev = cur
    end
    zs = out
  end
  return zs
end
-- rows = { { ax, ya, az, bx, yb, bz, cx, yc, cz, z, onDeck } ... } as RoadRibbon.verts makes them (edge A = +half) -> verts
-- land = the drawn land (M.facets), raise = how far over it the road lies
function M.ribbon(rows, col, half, U, seed, land, raise)
  local v, n = {}, 0
  local C = M.COLS
  local prev
  for _, r in ipairs(rows) do
    local cur = { deck = r[11], z = r[10] }
    for i, c in ipairs(C) do
      local s = c[1]
      local t = s >= 0 and s or -s
      local o = s >= 0 and 1 or 4
      local x, y, z = r[7] + (r[o] - r[7]) * t, r[8] + (r[o + 1] - r[8]) * t, r[9] + (r[o + 2] - r[9]) * t
      if land then y = max(y, land(x, z) + raise) end
      local cr, cg, cb = tone(col, x, z, c[2], seed)
      cur[i] = { x, y, z, s * half / U, r[10] / U, cr, cg, cb }
    end
    if prev and not (prev.deck or cur.deck) then
      for i = 1, #C - 1 do
        for _, p in ipairs({ prev[i], cur[i], prev[i + 1], prev[i + 1], cur[i], cur[i + 1] }) do
          for q = 1, 8 do v[n + q] = p[q] end
          v[n + 9], v[n + 10], v[n + 11], v[n + 12] = 255, 0, 1, 0
          n = n + 12
        end
      end
    end
    prev = cur
  end
  return v
end

-- the DRAWN land's height at a world point: the terrain's 32 u triangles (Terrain.mesh's own diagonal), not the smooth
-- height under them - the verge laid by the latter dived under every rising facet and ended in bright triangles
local memos = setmetatable({}, { __mode = "k" }) -- (the ribbon and its verge ask the same points)
function M.facets(seg, S)
  local memo = memos[seg] or {}
  memos[seg] = memo
  local function H(i, j)
    local k = i * 1048576 + j
    local h = memo[k]
    if not h then h = seg.height(i * S, j * S); memo[k] = h end
    return h
  end
  return function(x, z)
    local i, j = floor(x / S), floor(z / S)
    local a, b = x / S - i, z / S - j
    if a + b <= 1 then local h = H(i, j); return h + (H(i + 1, j) - h) * a + (H(i, j + 1) - h) * b end
    local h = H(i + 1, j + 1)
    return h + (H(i, j + 1) - h) * (1 - a) + (H(i + 1, j) - h) * (1 - b)
  end
end

-- the verge's width at a point of the road's edge (side = 1 / -1): it wanders between 0.4 and 1.4 W (not past the road's flat pad)
function M.vergeWidth(W, x, z, side, seed)
  return W * (0.4 + 0.65 * vn(x, z, 88, seed + 20 + side) + 0.35 * vn(x, z, 37, seed + 24 + side))
end

return M
