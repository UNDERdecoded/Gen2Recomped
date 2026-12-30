-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SUMMONING PILLAR (CPLUS-FXPOLISH-2, -- cpfxp2). It was 19 soft balls stacked on each other (20 draw calls). Now one mesh, one
-- draw: a column of light with streaks climbing in it, three ribbons of light winding up round it, sparks drawn up along it, a
-- circle of signs turning on the ground (it lights first), and a ring of light running out over the ground when it bursts.
-- Everything is moved by the vertex shader from the clock; no table is made per frame. summon/SummonField.draw3d calls M.draw.
-- M.OFF = true (or FieldFx.OFF) gives the stacked glows back.

local M = {}
M.OFF = false
M.stats = { draws = 0, err = nil }
M.TILE = 64

M.SHADER = [[
varying highp vec2 vUv;   // the part's own picture coordinates
varying highp float vPart;
varying highp float vA;
uniform highp float clock;
#ifdef VERTEX
uniform highp mat4 viewProj;
uniform highp vec3 eye;
uniform highp vec4 base;  // x, y, z, height of the light now
uniform highp vec4 pw;    // strength of: the column, the ribbons, the ground circle, the running ring (its radius / 90)
uniform highp float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    highp float part = floor(VertexColor.r * 255.0 + 0.5);
    highp vec2 q = vertex_position.xy;    // x across -1..1, y along 0..1
    highp float seed = vertex_position.z;
    highp vec3 p = base.xyz;
    highp vec3 look = vec3(p.x - eye.x, 0.0, p.z - eye.z);
    look /= max(length(look), 1.0);
    highp vec3 side = vec3(-look.z, 0.0, look.x);
    vUv = q; vPart = part; vA = 1.0;
    if (part < 0.5) {                     // the column: a card that turns to the eye about the vertical
        highp float w = 21.0 + 15.0 * q.y * q.y + 9.0 * (1.0 - smoothstep(0.0, 0.10, q.y));
        p += side * (q.x * w); p.y += q.y * base.w;
        vA = pw.x;
    } else if (part < 1.5) {              // a ribbon
        highp float a = seed * 6.2832 + q.y * 11.0 - clock * 3.1;
        highp float r = 19.0 - 7.0 * q.y + 2.0 * sin(q.y * 9.0 + clock * 2.0 + seed * 9.0);
        highp vec3 o = vec3(cos(a), 0.0, sin(a));
        p += o * r; p.y += q.y * base.w * 0.86 + q.x * 2.7;
        vA = pw.y * (0.55 + 0.45 * dot(o, -look)); // (the far side of the turn is dimmer)
    } else if (part < 2.5) {              // the circle on the ground
        p += vec3(q.x, 0.0, q.y * 2.0 - 1.0) * 41.0; p.y += 1.1;
        vUv = vec2(q.x, q.y * 2.0 - 1.0);
        vA = pw.z;
    } else if (part < 3.5) {              // the ring that runs out
        p += vec3(q.x, 0.0, q.y * 2.0 - 1.0) * (90.0 * pw.w); p.y += 1.6;
        vUv = vec2(q.x, q.y * 2.0 - 1.0);
        vA = pw.w > 0.0 ? (1.0 - pw.w) * (1.0 - pw.w) : 0.0;
    } else {                              // a spark drawn up
        highp float c = clock * (0.55 + 0.5 * fract(seed * 7.0)) + seed * 13.0;
        highp float n = floor(c), u = c - n;
        highp float a = fract(sin((n + seed * 91.0) * 12.9898) * 43758.5453) * 6.2832 + u * 2.4;
        highp float r = mix(33.0, 7.0, sqrt(u));
        p += vec3(cos(a), 0.0, sin(a)) * r + side * (q.x * 0.55);
        p.y += u * u * base.w * 0.8 + q.y * (3.0 + 11.0 * u);
        vA = pw.x * min(1.0, u * 8.0) * (1.0 - u);
    }
    highp vec4 o = viewProj * vec4(p, 1.0);
    if (part > 1.5 && part < 3.5) { highp vec4 k = viewProj * vec4(p + normalize(eye - p) * 5.0, 1.0); if (k.w > 1.0) o.z = k.z / k.w * o.w; } // (over the dais' own steps)
    if (vA < 0.004) o = vec4(2.0, 2.0, 2.0, 1.0);
    o.y *= flipY;
    return o;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 c; float a;
    vec3 violet = vec3(0.56, 0.36, 1.0), warm = vec3(1.0, 0.93, 0.80);
    if (vPart < 0.5) {
        highp float y = vUv.y;
        float n1 = Texel(tex, vec2(vUv.x * 0.55 + 0.13, y * 0.75 - clock * 0.62)).r;
        float n2 = Texel(tex, vec2(vUv.x * 1.25 - 0.31, y * 0.35 - clock * 0.95)).r;
        float n = n1 * 0.6 + n2 * 0.55;
        float x = abs(vUv.x) * (0.86 + 0.5 * n);              // a torn edge
        float body = clamp(1.0 - x, 0.0, 1.0); body *= body;
        float core = smoothstep(0.30, 0.02, abs(vUv.x));
        float top = (1.0 - smoothstep(0.55, 1.0, y + (n - 0.5) * 0.22));
        float foot = 1.0 + 0.8 * (1.0 - smoothstep(0.0, 0.14, y));
        a = (body * (0.30 + 0.75 * n) * 0.8 + core * (0.45 + 0.45 * n) * 0.6) * top * foot;
        c = mix(violet, warm, clamp(core * 0.75 + body * 0.18, 0.0, 1.0));
    } else if (vPart < 1.5) {
        float x = 1.0 - abs(vUv.x);
        float run = Texel(tex, vec2(vUv.y * 1.7 - clock * 0.5, 0.37)).r;
        a = x * x * smoothstep(0.0, 0.08, vUv.y) * (1.0 - smoothstep(0.6, 1.0, vUv.y)) * (0.25 + 1.1 * run);
        c = mix(violet, vec3(0.86, 0.80, 1.0), x * x);
    } else if (vPart < 2.5) {
        float r = length(vUv);
        if (r > 1.0) discard;
        float an = atan(vUv.y, vUv.x);
        float ring = smoothstep(0.035, 0.0, abs(r - 0.93)) + smoothstep(0.022, 0.0, abs(r - 0.70)) * 0.9 + smoothstep(0.02, 0.0, abs(r - 0.36)) * 0.7;
        // the signs between the two outer circles: 16 of them, each its own three strokes
        float s = (an + clock * 0.35) / 6.28318 * 16.0;
        float id = floor(s), fx = fract(s) * 2.0 - 1.0, fy = (r - 0.815) / 0.075;
        float h = fract(sin(mod(id, 16.0) * 12.9898) * 437.585);
        float st = smoothstep(0.16, 0.05, abs(fx + (h - 0.5) * 0.7)) + smoothstep(0.24, 0.08, abs(fy - (h - 0.5))) * step(0.34, h) + smoothstep(0.2, 0.07, abs(fx * 0.8 + fy * (h > 0.5 ? 0.7 : -0.7))) * step(h, 0.72);
        ring += min(1.0, st) * step(abs(fx), 0.62) * step(abs(fy), 0.85) * 0.85;
        // a turning star of six points inside
        float a6 = mod(an - clock * 0.22, 1.0472) - 0.5236;
        ring += smoothstep(0.02, 0.0, abs(r * cos(a6) - 0.60)) * step(r, 0.70) * 0.6;
        float haze = (1.0 - r) * (1.0 - r) * (0.35 + 0.5 * Texel(tex, vUv * 0.5 + clock * 0.03).r);
        a = min(1.0, ring) * (0.8 + 0.2 * sin(clock * 3.0)) + haze * 0.7;
        c = mix(violet * 1.1, warm, haze * 0.8 + min(1.0, ring) * 0.35);
    } else if (vPart < 3.5) {
        float r = length(vUv);
        if (r > 1.0) discard;
        float n = Texel(tex, vUv * 0.8).r;
        a = smoothstep(0.62, 0.93, r) * smoothstep(1.0, 0.95, r) * (0.5 + 0.7 * n);
        c = mix(violet, warm, 0.45);
    } else {
        float x = 1.0 - abs(vUv.x);
        a = x * vUv.y * smoothstep(1.0, 0.85, vUv.y);
        c = vec3(1.0, 0.90, 0.72);
    }
    a = min(1.0, a) * vA;
    if (a < 0.003) discard;
    return vec4(c * a, a * 0.34);          // light that also covers a little: it reads on sunlit sand
}
#endif
]]

local gpu, dead
local floor, min, max = math.floor, math.min, math.max
-- pure: the vertex list and its map
function M.verts()
  local v, map = {}, {}
  local function strip(part, seed, n)
    for i = 0, n do
      local y = i / n
      v[#v + 1] = { -1, y, seed, part, 0, 0, 255 }
      v[#v + 1] = { 1, y, seed, part, 0, 0, 255 }
      if i < n then local o = #v - 1; map[#map + 1], map[#map + 2], map[#map + 3], map[#map + 4], map[#map + 5], map[#map + 6] = o, o + 1, o + 3, o, o + 3, o + 2 end
    end
  end
  strip(2, 0, 1)
  strip(3, 0, 1)
  strip(0, 0, 12)
  for k = 0, 2 do strip(1, k / 3, 44) end
  for i = 1, 34 do strip(4, (i * 0.61803) % 1, 1) end
  return v, map
end
local function cloud() -- a small repeating noise (its left edge meets its right, its top its bottom)
  local N = M.TILE
  local d = love.image.newImageData(N, N)
  local nz = love.math.noise
  local function at(x, y) return nz(x * 5, y * 5, 3.7) * 0.6 + nz(x * 11, y * 11, 9.1) * 0.4 end
  d:mapPixel(function(px, py)
    local x, y = px / N, py / N
    local a = at(x, y) * (1 - x) * (1 - y) + at(x - 1, y) * x * (1 - y) + at(x, y - 1) * (1 - x) * y + at(x - 1, y - 1) * x * y
    a = min(1, max(0, (a - 0.5) * 1.9 + 0.5))
    return a, a, a, 1
  end)
  local img = love.graphics.newImage(d, { mipmaps = true })
  img:setWrap("repeat", "repeat"); img:setFilter("linear", "linear")
  return img
end
function M.kit()
  if gpu or dead then return gpu end
  local ok, r = pcall(function()
    local g = love.graphics
    local v, map = M.verts()
    local mesh = g.newMesh({ { "VertexPosition", "float", 3 }, { "VertexColor", "byte", 4 } }, v, "triangles", "static")
    mesh:setVertexMap(map); mesh:setTexture(cloud())
    return { sh = g.newShader(M.SHADER), mesh = mesh, eye = { 0, 0, 0 }, base = { 0, 0, 0, 0 }, pw = { 0, 0, 0, 0 } }
  end)
  if ok then gpu = r else dead = true; M.stats.err = tostring(r) end
  return gpu
end
function M.on()
  local K = package.loaded["src.colosseum.plus.fx.FieldFx"]
  return not M.OFF and not (K and K.OFF) and love and love.graphics and M.kit() ~= nil
end

local function ease(u) u = min(1, max(0, u)); return u * u * (3 - 2 * u) end
-- pure: the four strengths and the height at time t of a phase
function M.shape(phase, t)
  if phase == "charge" then -- the circle first, then the ribbons, then the light climbs
    return 0.8 * ease((t - 0.6) / 1.6), ease((t - 0.3) / 1.2), ease(t / 0.7), 0, 20 + 150 * ease((t - 0.6) / 2.2)
  elseif phase == "burst" then
    return 0.8 + 0.2 * ease(t / 0.2), 1, 1, t < 0.9 and max(0.02, 1 - (1 - t / 0.9) * (1 - t / 0.9)) or 0, 170 + 95 * ease(t / 0.35)
  elseif phase == "reveal" then
    local k = ease(1 - t / 1.1)
    return k, k, 0.25 + 0.75 * ease(1 - t / 3), 0, 265
  elseif phase == "after" then
    local k = 0.55 * ease(1 - t / 4)
    return k, k, 1.4 * k, 0, 265
  end
  local k = ease(1 - t / 1.5)
  return k * 0.8, k * 0.8, k, 0, 265
end

-- inside the road's 3D pass
function M.draw(vp, view, x, y, z, phase, t, clock)
  local G = M.kit()
  if not (G and vp and view) then return false end
  local a, b, c, d, h = M.shape(phase, t)
  if a + b + c + d < 0.01 then return true end
  local v = view
  G.eye[1] = -(v[1] * v[4] + v[5] * v[8] + v[9] * v[12]); G.eye[2] = -(v[2] * v[4] + v[6] * v[8] + v[10] * v[12]); G.eye[3] = -(v[3] * v[4] + v[7] * v[8] + v[11] * v[12])
  local dx, dz = x - G.eye[1], z - G.eye[3]
  local dist = math.sqrt(dx * dx + dz * dz)
  a = a * ease((dist - 26) / 50) -- (the eye inside the light: no white screen)
  G.base[1], G.base[2], G.base[3], G.base[4] = x, y, z, h
  G.pw[1], G.pw[2], G.pw[3], G.pw[4] = a, b, min(1, c), d
  local g, sh = love.graphics, G.sh
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", vp); sh:send("eye", G.eye); sh:send("base", G.base); sh:send("pw", G.pw); sh:send("clock", clock % 512)
  sh:send("flipY", g.getCanvas() and -1 or 1)
  g.setDepthMode("lequal", false); g.setMeshCullMode("none")
  g.setBlendMode("alpha", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.draw(G.mesh)
  g.pop()
  M.stats.draws = M.stats.draws + 1
  return true
end

return M
