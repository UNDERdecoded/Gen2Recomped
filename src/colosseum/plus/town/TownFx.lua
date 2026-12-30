-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 12: LAVA, GLOW and the VOLCANO for assembled rooms (hm/HmGround) - the volcano town CINDERSTEP
-- and the EMBER STATION's hall (COLOSSEUM_PLUS.md 16.17).
--
-- A + room may carry
--   fx = {
--     lava  = { { x0, z0, x1, z1, y } ... },          -- lava surfaces (pools, channels, the moat): animated, glowing
--     discs = { { x, z, r, y } ... },                  -- round lava pools
--     falls = { { x0, x1, z, y0, y1, face = -1|1 } },  -- LAVAFALLS down a tier face at z (face: the side they pour to)
--     vents = { { x, y, z } },                         -- steam / smoke puffs (cinder vents)
--     embers = n?,                                     -- sparks rising off the lava (per second, default by area)
--     glow = { r, g, b }?,                             -- the light the lava spills on the rock around it
--     volcano = { x, z, r, h, crater, y? },            -- a cone behind the room (own far projection), plume + crater glow
--     haze = { r, g, b, a }?,                          -- a warm screen haze (the heat in the air)
--   }
-- The COLLISION is the room's own (lava = ground `blocks`, as water blocks: nobody walks into it); this module only
-- draws. Everything is RECONSTRUCTED / ORIGINAL (the disc has no lava surface): the lava look follows ROAD round 3's
-- road/RoadBiomeFx (three scrolling layers of an original value noise: hot core, dark crust plates, a pulse), copied
-- here so the town does not depend on the road module's internals; the falls add a downward flow. LOW / phones:
-- fewer embers, no shimmer.
--
-- Called by hm/HmGround ("-- plus12" lines): build on enter, release on exit, update per tick, drawBack before
-- the room, draw3d after the actors (inside the post chain), drawScreen after it.

local M = {}
M.stats = { builds = 0, lava = 0, falls = 0, embers = 0, puffs = 0, drawMs = 0, volcano = 0 }
local sqrt, sin, cos, floor, min, max, abs = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs

-- ---- pure helpers (tests) -----------------------------------------------------------------------------------
-- the area (u^2) of a room's lava, for the ember rate
function M.lavaArea(fx)
  local a = 0
  for _, l in ipairs(fx and fx.lava or {}) do a = a + abs((l[3] - l[1]) * (l[4] - l[2])) end
  for _, d in ipairs(fx and fx.discs or {}) do a = a + math.pi * d[3] * d[3] end
  for _, fl in ipairs(fx and fx.falls or {}) do a = a + abs((fl[2] - fl[1]) * (fl[5] - fl[4])) end
  return a
end
-- is (x, z) over lava (the drawn surfaces; the room's blocks are the walking rule)?
function M.overLava(fx, x, z, pad)
  pad = pad or 0
  for _, l in ipairs(fx and fx.lava or {}) do
    if x >= min(l[1], l[3]) - pad and x <= max(l[1], l[3]) + pad and z >= min(l[2], l[4]) - pad and z <= max(l[2], l[4]) + pad then return true end
  end
  for _, d in ipairs(fx and fx.discs or {}) do if (x - d[1]) ^ 2 + (z - d[2]) ^ 2 <= (d[3] + pad) ^ 2 then return true end end
  return false
end
-- a random point on the lava (for embers): rnd() in [0,1)
function M.pointOnLava(fx, rnd)
  local list, total = {}, 0
  for _, l in ipairs(fx.lava or {}) do local a = abs((l[3] - l[1]) * (l[4] - l[2])); total = total + a; list[#list + 1] = { a = a, l = l } end
  for _, d in ipairs(fx.discs or {}) do local a = math.pi * d[3] * d[3]; total = total + a; list[#list + 1] = { a = a, d = d } end
  for _, fl in ipairs(fx.falls or {}) do local a = abs((fl[2] - fl[1]) * (fl[5] - fl[4])) * 0.5; total = total + a; list[#list + 1] = { a = a, fl = fl } end
  if total <= 0 then return nil end
  local k = rnd() * total
  for _, e in ipairs(list) do
    k = k - e.a
    if k <= 0 then
      if e.l then local l = e.l; return l[1] + (l[3] - l[1]) * rnd(), (l[5] or 0) + 0.6, l[2] + (l[4] - l[2]) * rnd() end
      if e.d then local d = e.d; local a, r = rnd() * math.pi * 2, d[3] * sqrt(rnd()); return d[1] + sin(a) * r, (d[4] or 0) + 0.6, d[2] + cos(a) * r end
      local fl = e.fl
      return fl[1] + (fl[2] - fl[1]) * rnd(), fl[4] + 1, fl[3] + (fl.face or 1) * 2
    end
  end
  return nil
end

-- ---- shaders (the lava look after road/RoadBiomeFx, ROAD round 3) ----------------------------------------------
local VS = [[
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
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
uniform vec3 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    c.rgb *= tint;
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]
local SH_LAVA = VS .. [[
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform float quality;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    // plus13: the vertex colour carries the FLOW (rg = direction, b = speed); the crust drifts with it
    vec2 dir = color.rg * 2.0 - 1.0;
    float spd = color.b;
    vec2 drift = dir * t * spd;
    vec2 q = (vWorld.xz - drift * 5.0) / 90.0;
    float n1 = Texel(noiseTex, q + vec2(t * 0.004, t * 0.003)).r;
    float n2 = Texel(noiseTex, q * 2.3 - vec2(t * 0.010, -t * 0.007)).r;
    float n3 = Texel(noiseTex, q * 0.5 + vec2(-t * 0.002, t * 0.004)).r;
    float n4 = Texel(noiseTex, q * 6.1 + vec2(t * 0.02, -t * 0.014)).r;
    float flow = n1 * 0.5 + n2 * 0.3 + n3 * 0.12 + n4 * 0.16 - 0.04;
    float pulse = 0.86 + 0.14 * sin(t * 1.7 + n3 * 6.0);
    vec3 hot = mix(vec3(0.86, 0.20, 0.03), vec3(1.0, 0.62, 0.16), smoothstep(0.20, 0.02, abs(flow - 0.36)));
    hot = mix(hot, vec3(1.0, 0.86, 0.42), smoothstep(0.62, 0.9, n4) * 0.5);
    // dark COOLING CRUST: plates (cells) floating on the flow, BRIGHT CRACKS between them
    float cover = smoothstep(0.24, 0.5, n1 * 0.62 + n3 * 0.5 - 0.05);
    float crack = 0.0;
    if (quality > 0.5) {
        vec2 g = (vWorld.xz - drift * 7.0) / 11.0 + vec2(n2 - 0.5, n4 - 0.5) * 0.9;
        vec2 ig = floor(g); vec2 fg = fract(g);
        float f1 = 8.0; float f2 = 8.0;
        for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
            vec2 o = vec2(float(i), float(j));
            vec2 r = h2(ig + o);
            r = 0.5 + 0.38 * sin(t * 0.25 + 6.2831 * r);
            float d = length(o + r - fg);
            if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
        }
        crack = (1.0 - smoothstep(0.015, 0.08, f2 - f1)) * (0.55 + 0.45 * n2);
    } else {
        crack = smoothstep(0.42, 0.5, n2) * (1.0 - smoothstep(0.5, 0.58, n2));
    }
    vec3 crust = mix(vec3(0.09, 0.045, 0.035), vec3(0.20, 0.08, 0.05), n4);
    float k = cover * (1.0 - crack);
    vec3 c = mix(hot * pulse, crust, k * 0.94);
    c += vec3(1.0, 0.42, 0.08) * crack * cover * 0.55 * pulse;
    return vec4(c, 1.0);
}
#endif
]]
-- a LAVAFALL: the same core / crust, pouring down (uv.y runs down the face), brighter at the lip and the foot
local SH_FALL = VS .. [[
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    // plus13: uv.x across, uv.y down the curved sheet; the streaks stretch as it falls (it speeds up)
    float fall = uv.y * uv.y * 1.6 + uv.y * 0.4;
    vec2 q = vec2(uv.x * 2.2 + (vWorld.x + vWorld.z) / 240.0, fall * 1.2 - t * 0.55);
    float n1 = Texel(noiseTex, q).r;
    float n2 = Texel(noiseTex, vec2(q.x * 2.7, q.y * 1.7 - t * 0.25)).r;
    float n3 = Texel(noiseTex, vec2(q.x * 5.3, q.y * 0.7 - t * 0.4)).r;
    float flow = n1 * 0.55 + n2 * 0.3 + n3 * 0.15;
    float crust = smoothstep(0.52, 0.7, flow) * (0.85 - 0.6 * uv.y);
    vec3 hot = mix(vec3(0.9, 0.22, 0.03), vec3(1.0, 0.64, 0.18), smoothstep(0.22, 0.03, abs(flow - 0.40)));
    // ragged, streaming sides (not a panel): the edge wanders with the flow
    float ex = uv.x + (n2 - 0.5) * 0.30 + (n1 - 0.5) * 0.12;
    float edge = smoothstep(0.02, 0.2, ex) * smoothstep(0.98, 0.8, ex);
    float lip = 1.0 + 0.4 * smoothstep(0.12, 0.0, uv.y) + 0.45 * smoothstep(0.8, 1.0, uv.y);
    vec3 c = mix(hot * lip, vec3(0.16, 0.06, 0.04), crust);
    float a = color.a * edge * (0.82 + 0.18 * n3);
    if (a < 0.02) discard;
    return vec4(c, a);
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
    return vec4(1.0, 0.82, 0.6, a * 0.12 * color.a);
}
#endif
]]
local SH_VOLC = [[
varying vec3 vWorld;
varying vec3 vNorm;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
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
    float g = 1.0 - color.a;
    float pulse = 0.75 + 0.25 * sin(t * 1.3 + vWorld.y * 0.01);
    c = mix(c, vec3(1.0, 0.42, 0.10) * pulse, g);
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and2: GLES mediump (fp16): the squared distance overflowed past 256 u
    float f = clamp(1.0 - exp(-d / hazeK), 0.0, 0.7);
    c = mix(c, haze, f * (1.0 - g * 0.6));
    return vec4(c, 1.0);
}
#endif
]]
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shaders[name] or nil
end
local function sendVP(sh, vp)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end

-- ---- original textures -------------------------------------------------------------------------------------
local imgs = {}
local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453
  return n - floor(n)
end
-- a tileable value noise (128 x 128)
local function noiseImage()
  if imgs.noise then return imgs.noise end
  local N = 128
  local d = love.image.newImageData(N, N)
  local function tile(x, y, cell, seed)
    local P = N / cell
    local fx, fy = x / cell, y / cell
    local ix, iy = floor(fx), floor(fy)
    local tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    local function h(a, b) return hash(a % P, b % P, seed) end
    local a, b, c, e = h(ix, iy), h(ix + 1, iy), h(ix, iy + 1), h(ix + 1, iy + 1)
    return (a + (b - a) * tx) + ((c + (e - c) * tx) - (a + (b - a) * tx)) * ty
  end
  d:mapPixel(function(x, y)
    local v = tile(x, y, 32, 3) * 0.55 + tile(x, y, 16, 5) * 0.3 + tile(x, y, 8, 7) * 0.15
    return v, v, v, 1
  end)
  local im = love.graphics.newImage(d)
  im:setWrap("repeat", "repeat")
  im:setFilter("linear", "linear")
  imgs.noise = im
  return im
end
-- a soft round puff (smoke, glow, embers)
local function puffImage()
  if imgs.puff then return imgs.puff end
  local N = 64
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local r = sqrt(dx * dx + dy * dy)
    local a = max(0, 1 - r) ^ 1.6
    return 1, 1, 1, a
  end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end

-- ---- geometry ----------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local FMT_N = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexNormal", "float", 3 } }

local function quad(v, a, b, c, d)
  v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c
  v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d
end
-- the lava surfaces (world, y + LIFT over the floor so the rock never shows through). plus13: the vertex colour
-- carries the FLOW (r, g = direction 0..1, b = speed): a rect's `flow = { dx, dz, speed? }` (default: still)
M.LIFT = 0.45
local function flowCol(l)
  local fl = l and l.flow
  if type(fl) ~= "table" then return 0.5, 0.5, 0.15 end
  local dx, dz = fl[1] or 0, fl[2] or 0
  local L = sqrt(dx * dx + dz * dz)
  if L > 1e-6 then dx, dz = dx / L, dz / L end
  return 0.5 + 0.5 * dx, 0.5 + 0.5 * dz, fl[3] or 1
end
M.flowCol = flowCol
function M.lavaVerts(fx)
  local v = {}
  for _, l in ipairs(fx.lava or {}) do
    local y = (l[5] or 0) + M.LIFT
    local x0, z0, x1, z1 = min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4])
    local r, g, b = flowCol(l)
    -- cut into <= 60 u cells (big flat quads lose depth precision at grazing angles)
    local nx, nz = max(1, math.ceil((x1 - x0) / 60)), max(1, math.ceil((z1 - z0) / 60))
    for i = 0, nx - 1 do
      for j = 0, nz - 1 do
        local ax, bx = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx
        local az, bz = z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz
        quad(v, { ax, y, az, 0, 0, r, g, b, 1 }, { bx, y, az, 1, 0, r, g, b, 1 }, { bx, y, bz, 1, 1, r, g, b, 1 }, { ax, y, bz, 0, 1, r, g, b, 1 })
      end
    end
  end
  for _, d in ipairs(fx.discs or {}) do
    local y = (d[4] or 0) + M.LIFT
    local n = 36
    for i = 0, n - 1 do
      local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
      local r0, r1 = d[3] * (1 + 0.05 * sin(a0 * 5)), d[3] * (1 + 0.05 * sin(a1 * 5))
      v[#v + 1] = { d[1], y, d[2], 0.5, 0.5, 0.5, 0.5, 0.12, 1 }
      v[#v + 1] = { d[1] + sin(a0) * r0, y, d[2] + cos(a0) * r0, 0, 0, 0.5, 0.5, 0.12, 1 }
      v[#v + 1] = { d[1] + sin(a1) * r1, y, d[2] + cos(a1) * r1, 1, 0, 0.5, 0.5, 0.12, 1 }
    end
  end
  return v
end
-- plus13: a lavafall is a CURVED sheet: it leaves the lip moving out and drops on a parabola (the horizontal reach
-- grows with the square root of the drop), a little wider at the foot; rows of quads, uv.y = 0 at the lip, 1 at the foot
M.FALL_ROWS = 10
function M.fallPoint(fl, t)
  local s = fl.face or 1
  local top, bot = max(fl[4], fl[5]), min(fl[4], fl[5])
  local H = top - bot
  local reach = fl.reach or min(14, 2.5 + H * 0.16)
  local y = top - 1.0 - (H - 1.0) * t
  local z = fl[3] + s * (0.9 + reach * sqrt(t))
  local flare = 1 + 0.3 * t
  return y, z, flare
end
function M.fallVerts(fx)
  local v = {}
  for _, fl in ipairs(fx.falls or {}) do
    local x0, x1, z = fl[1], fl[2], fl[3]
    local s = fl.face or 1
    local top = max(fl[4], fl[5])
    local cx, hw = (x0 + x1) / 2, (x1 - x0) / 2
    local lip = top + M.LIFT
    -- the lip: from 5 u back in the channel, rounding over the edge
    local y0, z0 = M.fallPoint(fl, 0)
    quad(v, { x0, lip, z - s * 5, 0, 0, 1, 1, 1, 1 }, { x1, lip, z - s * 5, 1, 0, 1, 1, 1, 1 }, { x1, y0, z0, 1, 0.02, 1, 1, 1, 1 }, { x0, y0, z0, 0, 0.02, 1, 1, 1, 1 })
    local N = M.FALL_ROWS
    for k = 0, N - 1 do
      local ta, tb = k / N, (k + 1) / N
      local ya, za, fa = M.fallPoint(fl, ta)
      local yb, zb, fb = M.fallPoint(fl, tb)
      -- the sheet's middle bulges out a little (a rope of lava, not a panel)
      local cols = 4
      for c = 0, cols - 1 do
        local ua, ub = c / cols, (c + 1) / cols
        local function X(u, fl2) return cx + (u * 2 - 1) * hw * fl2 end
        local function B(u) return s * 1.4 * sin(u * math.pi) end
        quad(v, { X(ua, fa), ya, za + B(ua), ua, ta, 1, 1, 1, 1 }, { X(ub, fa), ya, za + B(ub), ub, ta, 1, 1, 1, 1 },
          { X(ub, fb), yb, zb + B(ub), ub, tb, 1, 1, 1, 1 }, { X(ua, fb), yb, zb + B(ua), ua, tb, 1, 1, 1, 1 })
      end
    end
  end
  return v
end
-- glow: additive soft quads lying on the rock around every lava piece, and standing halos at the falls
function M.glowVerts(fx, sfx)
  local v = {}
  local c = fx.glow or { 1, 0.45, 0.12 }
  local function flat(x0, z0, x1, z1, y, a)
    quad(v, { x0, y, z0, 0, 0, c[1], c[2], c[3], a }, { x1, y, z0, 1, 0, c[1], c[2], c[3], a }, { x1, y, z1, 1, 1, c[1], c[2], c[3], a }, { x0, y, z1, 0, 1, c[1], c[2], c[3], a })
  end
  for _, l in ipairs(fx.lava or {}) do
    local x0, z0, x1, z1 = min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4])
    local pad = 18
    -- tiles of the puff along long channels (one puff stretched over 200 u looks like a slab)
    local nx, nz = max(1, floor((x1 - x0) / 70 + 0.5)), max(1, floor((z1 - z0) / 70 + 0.5))
    for i = 0, nx - 1 do for j = 0, nz - 1 do
      local ax, bx = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx
      local az, bz = z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz
      flat(ax - pad, az - pad, bx + pad, bz + pad, (l[5] or 0) + 0.3, 0.42)
    end end
  end
  for _, d in ipairs(fx.discs or {}) do
    local r = d[3] + 26
    flat(d[1] - r, d[2] - r, d[1] + r, d[2] + r, (d[4] or 0) + 0.3, 0.5)
  end
  for _, fl in ipairs((sfx or fx).falls or {}) do -- (plus13: the sunk falls)
    local s = fl.face or 1
    local w = (fl[2] - fl[1]) * 0.5 + 16
    local cx = (fl[1] + fl[2]) * 0.5
    local top, bot = max(fl[4], fl[5]), min(fl[4], fl[5])
    local z = fl[3] + s * 2.5
    -- a standing halo in front of the sheet, a pool of light at its foot
    quad(v, { cx - w, bot - 4, z, 0, 1, c[1], c[2], c[3], 0.34 }, { cx + w, bot - 4, z, 1, 1, c[1], c[2], c[3], 0.34 },
      { cx + w, top + 8, z, 1, 0, c[1], c[2], c[3], 0.34 }, { cx - w, top + 8, z, 0, 0, c[1], c[2], c[3], 0.34 })
    flat(cx - w - 10, fl[3] - 4, cx + w + 10, fl[3] + s * 40, bot + 0.3, 0.5)
  end
  return v
end
function M.shimmerVerts(fx)
  local v = {}
  local placed = {} -- polishC2: one sheet per ~45 u (LavaShape's lakes come as dozens of 6 u row rects: a sheet on each stacked into a pale banded veil over the lava)
  local function wall(ax, az, bx, bz, y, h)
    do local cx, cz = (ax + bx) / 2, (az + bz) / 2; for _, p in ipairs(placed) do if (p[1] - cx) ^ 2 + (p[2] - cz) ^ 2 < 45 * 45 then return end end; placed[#placed + 1] = { cx, cz } end -- polishC2
    quad(v, { ax, y, az, 0, 0, 1, 1, 1, 1 }, { bx, y, bz, 1, 0, 1, 1, 1, 1 }, { bx, y + h, bz, 1, 1, 1, 1, 1, 1 }, { ax, y + h, az, 0, 1, 1, 1, 1, 1 })
  end
  for _, l in ipairs(fx.lava or {}) do
    local y = (l[5] or 0) + 1
    local x0, z0, x1, z1 = min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4])
    -- along the long axis, a sheet every ~90 u
    if x1 - x0 >= z1 - z0 then
      for x = x0, x1 - 30, 90 do wall(x, (z0 + z1) / 2, min(x1, x + 90), (z0 + z1) / 2, y, 36) end
    else
      for z = z0, z1 - 30, 90 do wall((x0 + x1) / 2, z, (x0 + x1) / 2, min(z1, z + 90), y, 36) end
    end
  end
  for _, d in ipairs(fx.discs or {}) do wall(d[1] - d[3] * 0.8, d[2], d[1] + d[3] * 0.8, d[2], (d[4] or 0) + 1, 46) end
  return v
end

-- the volcano cone (world units): rings from a wide apron to the rim, the crater inside; lava rivulets in vertex alpha
function M.volcanoVerts(V)
  local cx, cz = V.x, V.z
  local R, H, C = V.r or 1800, V.h or 1400, V.crater or 260
  local base = V.y or 0
  local SEG, RINGS = 48, 14
  local rivers = V.rivulets or { 0.25, 2.9, 3.4, 5.6 }
  local pts = {}
  local function ringRadius(t) return C + (R - C) * (1 - t) ^ 1.6 end
  local function ringHeight(t) return base + (H - base) * t ^ 1.2 end
  for k = 0, RINGS + 3 do
    pts[k] = {}
    for i = 0, SEG do
      local a = i / SEG * math.pi * 2
      local r, y
      if k <= RINGS then
        local t = k / RINGS
        r = ringRadius(t) * (0.92 + 0.16 * hash(i % SEG, k, 3))
        y = ringHeight(t) + (hash(i % SEG, k, 4) - 0.5) * 90 * t * (1 - t) * 2
      else
        local q = (k - RINGS) / 3
        r = C * (1 - q * 0.55)
        y = H - q * C * 0.45
      end
      local x, z = cx + sin(a) * r, cz + cos(a) * r
      local t = min(1, k / RINGS)
      local ash = t ^ 2
      local col = { 58 + 52 * ash, 48 + 46 * ash, 46 + 40 * ash }
      local glow = 0
      if k > RINGS then col = { 70, 40, 30 }; glow = (k - RINGS) / 3 * 0.85
      else
        for _, ra in ipairs(rivers) do
          local da = abs(((a - ra + math.pi) % (2 * math.pi)) - math.pi)
          local width = 0.04 + 0.05 * (1 - t)
          if da < width and t > 0.4 and t < 0.98 then glow = max(glow, (1 - da / width) * min(1, (t - 0.4) / 0.15) * 0.9) end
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

-- ---- build / release -----------------------------------------------------------------------------------------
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

local function mesh(verts, fmt)
  if #verts == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, fmt or FMT, verts, "triangles", "static")
  return ok and m or nil
end

-- the fx record of a room (its plusRoom.fx), or nil
function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local fx = pr and pr.fx
  if type(fx) == "table" then return fx end
  return nil
end

-- plus13: does a fall's TOP (its BOTTOM) meet a lava rect at that height along its face? (only then is that end sunk
-- with the channel: a fall pouring off a wall's top with no lava behind it keeps its lip)
function M.fallEnds(def, fl)
  local top, bot = max(fl[4], fl[5]), min(fl[4], fl[5])
  local x0, x1 = min(fl[1], fl[2]), max(fl[1], fl[2])
  local topLava, botLava = false, false
  for _, l in ipairs(def.lava or {}) do
    local lx0, lx1, lz0, lz1 = min(l[1], l[3]), max(l[1], l[3]), min(l[2], l[4]), max(l[2], l[4])
    local xo = lx1 > x0 + 0.5 and lx0 < x1 - 0.5
    if xo and abs((l[5] or 0) - top) < 0.6 and (abs(lz0 - fl[3]) < 2 or abs(lz1 - fl[3]) < 2) then topLava = true end
    if xo and abs((l[5] or 0) - bot) < 0.6 and fl[3] >= lz0 - 2 and fl[3] <= lz1 + 2 then botLava = true end
  end
  return topLava, botLava
end
-- plus13: a copy of a room's fx with the lava rects and the falls lowered by `sink` (the pools / discs stay)
function M.sunk(def, sink)
  if not sink or sink <= 0 then return def end
  local out = setmetatable({}, { __index = def })
  out.lava, out.falls = {}, {}
  for i, l in ipairs(def.lava or {}) do
    out.lava[i] = { l[1], l[2], l[3], l[4], (l[5] or 0) - sink, flow = l.flow }
  end
  for i, fl in ipairs(def.falls or {}) do
    local tl, bl = M.fallEnds(def, fl)
    local hiIs4 = fl[4] >= fl[5]
    local a, b = fl[4], fl[5]
    if hiIs4 then a = a - (tl and sink or 0); b = b - (bl and sink or 0) else a = a - (bl and sink or 0); b = b - (tl and sink or 0) end
    out.falls[i] = { fl[1], fl[2], fl[3], a, b, face = fl.face, reach = fl.reach }
  end
  return out
end

function M.build(st, f)
  if M.OFF then return nil end
  local def = M.def(f)
  if not def or not (love and love.graphics) then return nil end
  local fx = { t = 0, def = def, low = lowGfx(), embers = {}, puffs = {}, plume = {}, spray = {} }
  -- plus13: the channels SUNK below the walkway (town/TownTerrain cut the floor under them when the room is dressed)
  local T = st and st.def and st.def.terrain
  fx.sink = (type(T) == "table" and st.dressTris and tonumber(T.sink)) or 0
  fx.sdef = M.sunk(def, fx.sink)
  local OSrc = require("src.colosseum.plus.ocean.OceanSource") -- falls2
  local okL, lfx = pcall(OSrc.lavaFx, f and f.rec and f.rec.plusRoom, fx.sdef) -- falls2: the lavafalls hung from their source basins' lips
  if okL and lfx then fx.sdef = lfx end -- falls2
  fx.lava = mesh(fx.sdef._basins and OSrc.lavaPoolVerts(M.lavaVerts(fx.sdef), fx.sdef, M.LIFT - 0.15) or M.lavaVerts(fx.sdef)) -- falls2: + the magma source pools
  fx.falls = mesh(M.fallVerts(fx.sdef))
  fx.glow = mesh(M.glowVerts(def, fx.sdef))
  if not fx.low then fx.shimmer = mesh(M.shimmerVerts(fx.sdef)) end
  if type(def.volcano) == "table" then
    local vv, top = M.volcanoVerts(def.volcano)
    fx.volcano = mesh(vv, FMT_N)
    fx.crater = top
    if fx.volcano then M.stats.volcano = M.stats.volcano + 1 end
  end
  fx.area = M.lavaArea(def)
  fx.emberRate = def.embers or min(60, fx.area / 900)
  if fx.low then fx.emberRate = fx.emberRate * 0.4 end
  st.townFx = fx
  M.stats.builds = M.stats.builds + 1
  M.stats.lava = (#M.lavaVerts(def)) / 3
  M.stats.falls = #(def.falls or {})
  return fx
end

function M.release(st)
  local fx = st and st.townFx
  if not fx then return end
  for _, k in ipairs({ "lava", "falls", "glow", "shimmer", "volcano", "stream" }) do if fx[k] and fx[k].release then pcall(fx[k].release, fx[k]) end; fx[k] = nil end
  st.townFx = nil
end

-- ---- per frame -------------------------------------------------------------------------------------------------
function M.update(st, f, dt)
  local fx = st and st.townFx
  if not fx then return end
  fx.t = fx.t + dt
  local def = fx.def
  -- embers: sparks lifted off the lava, drifting, flickering out
  fx.eAcc = (fx.eAcc or 0) + dt * fx.emberRate
  local cam = f.camTarget or { 0, 0, 0 }
  while fx.eAcc >= 1 do
    fx.eAcc = fx.eAcc - 1
    local x, y, z = M.pointOnLava(fx.sdef or def, math.random)
    if x and (x - cam[1]) ^ 2 + (z - cam[3]) ^ 2 < 900 * 900 and #fx.embers < 260 then
      fx.embers[#fx.embers + 1] = { x = x, y = y, z = z, vx = (math.random() - 0.5) * 8, vy = 14 + math.random() * 22, vz = (math.random() - 0.5) * 8,
        age = 0, life = 1.6 + math.random() * 2.2, s = 0.7 + math.random() * 0.9, ph = math.random() * 6 }
      M.stats.embers = M.stats.embers + 1
    end
  end
  for i = #fx.embers, 1, -1 do
    local e = fx.embers[i]
    e.age = e.age + dt
    e.x, e.y, e.z = e.x + (e.vx + sin(fx.t * 2 + e.ph) * 4) * dt, e.y + e.vy * dt, e.z + e.vz * dt
    e.vy = e.vy * (1 - 0.25 * dt)
    if e.age > e.life then table.remove(fx.embers, i) end
  end
  -- smoke from the vents and the feet of the falls
  for _, vt in ipairs(def.vents or {}) do
    if math.random() < dt * 2.2 then fx.puffs[#fx.puffs + 1] = { x = vt[1], y = vt[2], z = vt[3], age = 0, life = 4, s = 6, vy = 18, dark = vt.dark } end
  end
  -- plus13: SPRAY at the foot of every fall: glowing droplets thrown up and out, falling back
  for _, fl in ipairs((fx.sdef or def).falls or {}) do
    if #fx.spray < (fx.low and 60 or 180) then
      local nS = dt * (fx.low and 8 or 22)
      fx.sAcc = (fx.sAcc or 0) + nS
      while fx.sAcc >= 1 do
        fx.sAcc = fx.sAcc - 1
        local s = fl.face or 1
        local y1, z1 = M.fallPoint(fl, 1)
        fx.spray[#fx.spray + 1] = { x = fl[1] + (fl[2] - fl[1]) * math.random(), y = y1 + 0.5, z = z1 + s * math.random() * 2,
          vx = (math.random() - 0.5) * 14, vy = 10 + math.random() * 18, vz = s * (4 + math.random() * 10), age = 0, life = 0.7 + math.random() * 0.6, s = 0.6 + math.random() * 0.8 }
      end
    end
  end
  for i = #fx.spray, 1, -1 do
    local e = fx.spray[i]
    e.age = e.age + dt
    e.x, e.y, e.z = e.x + e.vx * dt, e.y + e.vy * dt, e.z + e.vz * dt
    e.vy = e.vy - 46 * dt
    if e.age > e.life then table.remove(fx.spray, i) end
  end
  for _, fl in ipairs((fx.sdef or def).falls or {}) do
    if math.random() < dt * 1.6 then
      local s = fl.face or 1
      local _, zf = M.fallPoint(fl, 1)
      fx.puffs[#fx.puffs + 1] = { x = fl[1] + (fl[2] - fl[1]) * math.random(), y = min(fl[4], fl[5]) + 2, z = zf + s * 3, age = 0, life = 3.2, s = 7, vy = 22 }
    end
  end
  for i = #fx.puffs, 1, -1 do
    local p = fx.puffs[i]
    p.age = p.age + dt
    p.y = p.y + p.vy * dt; p.x = p.x + 5 * dt; p.s = p.s + 8 * dt
    if p.age > p.life then table.remove(fx.puffs, i) end
  end
  M.stats.puffs = #fx.puffs
  -- the plume over the crater
  if fx.crater then
    fx.spawn = (fx.spawn or 0) + dt * (fx.low and 2 or 4.5)
    while fx.spawn >= 1 do
      fx.spawn = fx.spawn - 1
      local c = fx.crater
      local a = math.random() * math.pi * 2
      fx.plume[#fx.plume + 1] = { x = c.x + sin(a) * c.crater * 0.4, y = c.y + 30, z = c.z + cos(a) * c.crater * 0.4, age = 0, life = 10,
        s = c.crater * (0.45 + math.random() * 0.35), vy = 70 + math.random() * 40 }
    end
    for i = #fx.plume, 1, -1 do
      local p = fx.plume[i]
      p.age = p.age + dt
      p.x, p.y, p.z = p.x + 46 * dt, p.y + p.vy * dt, p.z + 14 * dt
      p.vy = p.vy * (1 - 0.08 * dt)
      if p.age > p.life then table.remove(fx.plume, i) end
    end
  end
end

-- ---- drawing ---------------------------------------------------------------------------------------------------
local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp1
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  a = (a or 1) * FX9.nearK(x, y, z, s) -- cpfxp1: never over the whole picture when the camera is close
  if a <= 0 then return end -- cpfxp1
  quad(v, { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, 0, 1, r, g, b, a },
    { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, 1, 1, r, g, b, a },
    { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, 1, 0, r, g, b, a },
    { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, 0, 0, r, g, b, a })
end
local function drawStream(fx, verts, tex)
  if #verts == 0 then return end
  local g = love.graphics
  local need = #verts
  if not fx.stream or fx.streamN < need then
    if fx.stream then pcall(fx.stream.release, fx.stream) end
    fx.streamN = max(need, 1536)
    fx.stream = g.newMesh(FMT, fx.streamN, "triangles", "stream")
  end
  fx.stream:setVertices(verts, 1, need)
  fx.stream:setDrawRange(1, need)
  fx.stream:setTexture(tex)
  g.draw(fx.stream)
end
local function eyeOf(f)
  local c = f.camTarget or { 0, 0, 0 }
  local cp = cos(f.camPitch or 0.3)
  local dist = f.camDistEff or f.camDist or 95
  return c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.3) * dist, c[3] + cos(f.camYaw or 0) * cp * dist
end
local function phaseNight(light)
  local ph = light and light.phase
  return (ph == "night") and 1 or (ph == "dusk" or ph == "dawn") and 0.6 or 0.25
end

-- behind the room: the volcano, its crater glow and plume (own far projection, no depth)
function M.drawBack(st, f, view, vw, vh)
  local fx = st and st.townFx
  if M.OFF or not (fx and fx.volcano) then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local vpFar = MM.mul4(MM.perspective(math.rad(45), vw / vh, 20, 60000), view)
  local sh = shader("volc", SH_VOLC)
  if not sh then return end
  local ex, ey, ez = eyeOf(f)
  local light = st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1] or { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 }
  g.push("all")
  g.setDepthMode("always", false)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setShader(sh)
  sendVP(sh, vpFar)
  sh:send("eye", { ex, ey, ez })
  sh:send("sunDir", { sun[1], sun[2], sun[3] })
  sh:send("sunCol", { sun[4] * 1.1, sun[5] * 1.1, sun[6] * 1.1 })
  sh:send("amb", { Ls.amb[1] * 1.05, Ls.amb[2] * 1.0, Ls.amb[3] * 1.0 })
  local low = light.low or { 0.8, 0.7, 0.62 }
  sh:send("haze", { low[1], low[2] * 0.95, low[3] * 0.9 })
  sh:send("hazeK", 13000)
  sh:send("t", fx.t)
  g.setColor(1, 1, 1, 1)
  g.draw(fx.volcano)
  local tex = shader("tex", SH_TEX)
  if tex then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    local v = {}
    local c = fx.crater
    local night = phaseNight(light)
    local pulse = 0.8 + 0.2 * sin(fx.t * 1.1)
    bill(v, c.x, c.y + c.crater * 0.12, c.z, rx, ry, rz, ux, uy, uz, c.crater * 1.6, 1, 0.45, 0.12, (0.4 + 0.5 * night) * pulse)
    for _, p in ipairs(fx.plume) do
      local k = p.age / p.life
      local s = p.s * (1 + k * 2.6)
      local a = min(1, p.age / 1.2) * (1 - k) * 0.6
      local glowK = max(0, 1 - k * 3) * night
      local gr = 0.36 + 0.2 * (1 - k)
      bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, s, gr + glowK * 0.5, gr + glowK * 0.12, gr - 0.02, a)
    end
    g.setShader(tex)
    sendVP(tex, vpFar)
    local amb = Ls.amb
    tex:send("tint", { min(1.2, amb[1] + sun[4]), min(1.2, amb[2] + sun[5]), min(1.2, amb[3] + sun[6]) })
    drawStream(fx, v, puffImage())
  end
  g.setShader()
  g.pop()
end

-- in the scene (depth-tested): lava, falls, glow, shimmer, smoke, embers
function M.draw3d(st, f, vp, view, vw, vh)
  local fx = st and st.townFx
  if M.OFF or not fx then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  g.push("all")
  g.setMeshCullMode("none")
  local noise = noiseImage()
  local sh = shader("lava", SH_LAVA)
  if fx.lava and sh then
    g.setShader(sh); sendVP(sh, vp); sh:send("t", fx.t); sh:send("noiseTex", noise)
    pcall(sh.send, sh, "quality", fx.low and 0 or 1) -- plus13: the crust cells off on LOW / phones
    g.setDepthMode("lequal", true); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
    g.draw(fx.lava)
  end
  local shF = shader("fall", SH_FALL)
  if fx.falls and shF then
    g.setShader(shF); sendVP(shF, vp); shF:send("t", fx.t); shF:send("noiseTex", noise)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
    g.draw(fx.falls)
  end
  local tex = shader("tex", SH_TEX)
  local light = st.light or {}
  local night = phaseNight(light)
  if fx.glow and tex then
    g.setShader(tex); sendVP(tex, vp)
    local k = 0.8 + 0.35 * night + 0.08 * sin(fx.t * 2.1)
    tex:send("tint", { k, k, k })
    g.setDepthMode("lequal", false); g.setBlendMode("add"); g.setColor(1, 1, 1, 1)
    fx.glow:setTexture(puffImage())
    g.draw(fx.glow)
  end
  local shS = shader("shimmer", SH_SHIMMER)
  if fx.shimmer and shS then
    g.setShader(shS); sendVP(shS, vp); shS:send("t", fx.t)
    g.setDepthMode("lequal", false); g.setBlendMode("add"); g.setColor(1, 1, 1, 1)
    g.draw(fx.shimmer)
  end
  if tex then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    g.setShader(tex); sendVP(tex, vp)
    g.setDepthMode("lequal", false)
    -- smoke (alpha), lit a little by the clock
    local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0, 1, 0, 0.5, 0.5, 0.5 } } }
    local sun = Ls.inf[1] or { 0, 1, 0, 0.5, 0.5, 0.5 }
    tex:send("tint", { min(1.1, Ls.amb[1] + sun[4] * 0.8), min(1.1, Ls.amb[2] + sun[5] * 0.8), min(1.1, Ls.amb[3] + sun[6] * 0.8) })
    -- cpfxp1: vent smoke, embers and sparks through the painter (fx/FieldFx: billows that break up, streaks along the flight; no table a frame)
    local kit = FX9.on()
    if kit then
      for i, p in ipairs(fx.puffs) do
        if not p.id then p.id = FX9.id() end
        local c = p.dark and 0.5 or 0.95
        FX9.sprite("steam", p.x, p.y, p.z, p.s, p.age / p.life, c, c * 0.96, c * 0.93, 1, p.id)
      end
      for _, e in ipairs(fx.embers) do
        if not e.id then e.id = FX9.id() end
        local k = e.age / e.life
        FX9.sprite("ember", e.x, e.y, e.z, e.s, k, 1, 0.62 - 0.3 * k, 0.24 - 0.14 * k, 0.65 + 0.35 * sin(fx.t * 17 + e.ph * 7), e.id, e.vx, e.vy, e.vz)
      end
      for _, e in ipairs(fx.spray or {}) do
        if not e.id then e.id = FX9.id() end
        local k = e.age / e.life
        FX9.sprite("spark", e.x, e.y, e.z, e.s, k, 1, 0.72 - 0.35 * k, 0.3 - 0.2 * k, 1, e.id, e.vx, e.vy, e.vz)
      end
    end
    local v = {}
    for _, p in ipairs(kit and {} or fx.puffs) do
      local k = p.age / p.life
      local c = p.dark and 0.35 or 0.62
      bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s, c, c * 0.95, c * 0.92, (1 - k) * min(1, p.age * 2) * 0.42)
    end
    g.setBlendMode("alpha")
    drawStream(fx, v, puffImage())
    -- embers (additive, unlit)
    tex:send("tint", { 1, 1, 1 })
    v = {}
    for _, e in ipairs(kit and v or fx.embers) do -- cpfxp1 (v is empty here)
      local k = e.age / e.life
      local fl = 0.65 + 0.35 * sin(fx.t * 17 + e.ph * 7)
      bill(v, e.x, e.y, e.z, rx, ry, rz, ux, uy, uz, e.s, 1, 0.55 + 0.3 * (1 - k), 0.18, (1 - k) * fl)
    end
    for _, e in ipairs(not kit and fx.spray or {}) do -- plus13 (cpfxp1: kit)
      local k = e.age / e.life
      bill(v, e.x, e.y, e.z, rx, ry, rz, ux, uy, uz, e.s, 1, 0.5 + 0.35 * (1 - k), 0.12, (1 - k) * 0.95)
    end
    g.setBlendMode("add")
    drawStream(fx, v, puffImage())
  end
  g.setShader()
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- after the post chain: a faint warm heat haze over the whole view (the canvas bound by the caller)
function M.drawScreen(st, f, vw, vh)
  local fx = st and st.townFx
  local hz = fx and fx.def.haze
  if M.OFF or not hz then return end
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  g.setColor(hz[1], hz[2], hz[3], (hz[4] or 0.06) * (0.9 + 0.1 * sin(fx.t * 0.7)))
  g.rectangle("fill", 0, 0, vw, vh)
  g.pop()
  g.setColor(1, 1, 1, 1)
end

return M
