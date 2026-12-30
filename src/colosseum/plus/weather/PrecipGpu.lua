-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER, CPLUS-FXPOLISH-1 (-- cpfxp1): the road's RAIN, HAIL and LIGHTNING, second look (weather/Precip2 calls it; its
-- first version stays behind the switch Precip2.CPU = true).
--   * the falling drops / stones are ONE static mesh moved by the vertex shader: 1,200 drops a frame were a Lua loop, 3,000 ground
--     samples a second and a mesh rewritten each frame. Each drop falls along the wind's slant and its streak lies on that path
--     (bright at the head, thin toward the tail), a new spot for every fall; two depths of rain: near streaks and a far, fine
--     curtain to ~650 u that gives the shower body. A streak thinner than a pixel is drawn a pixel wide and fainter: no shimmer.
--   * where they land: a small pool of SPOTS near the target, each asking the ground once per hit: a crown on the ground, a double
--     ring on water, low spray drifting over the road; hailstones hop twice, lie and melt. Painted by fx/FieldFx (one draw).
--   * LIGHTNING: a forked bolt far off over the land with its glow in the clouds and a soft lift of the picture, in place of the
--     white full-screen flash (0.55 added over everything, twice in a row).
-- Everything drifts in game time; drops within 30 u of the eye are gone, full from 90 u.

local M = {}
M.COUNT = { rain = { high = 4200, medium = 3200, low = 1800 }, hail = { high = 2600, medium = 2000, low = 1100 } } -- (moved on the graphics chip: thin quads, no code a frame)
M.SPOTS = { rain = { high = 90, medium = 70, low = 30 }, hail = { high = 80, medium = 60, low = 26 } }
M.SPEED = { rain = 640, hail = 430 }
M.PERIOD = 64          -- s: the time sent to the shader wraps here, every drop having fallen a whole number of times
M.TOP, M.LOW = 250, 70 -- the fall: from TOP over the target to LOW under it (the land hides the rest)
M.NEAR_R = 165         -- the hits lie this near the target
M.LIFT = 0.10          -- the picture's lift at a bolt's peak
M.stats = { draws = 0, drops = 0, hits = 0, samples = 0, bolts = 0, ms = 0, err = nil }

local sin, cos, sqrt, random, floor, min, max = math.sin, math.cos, math.sqrt, math.random, math.floor, math.min, math.max

M.SHADER = [[
varying vec2 vUv;
varying vec4 vC;
#ifdef VERTEX
uniform highp mat4 viewProj;
uniform highp vec3 cam;   // the target
uniform highp vec3 eye;
uniform highp vec4 fall;  // time / period, height, top, falls a period
uniform highp vec4 wnd;   // slant x, z (u a u of fall), a pixel's size at 1 u, 0 rain | 1 hail
uniform highp float flipY;
uniform vec3 tint;
highp float h1(highp float n) { return fract(sin(n) * 43758.5453); }
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    highp float far = step(0.5, VertexColor.b);
    highp float W = mix(340.0, 900.0, far);
    highp float n = floor(fall.w * (0.86 + 0.28 * VertexColor.r));
    highp float c = n * fall.x + vertex_position.z;
    highp float cyc = mod(floor(c), n);
    highp float down = fract(c) * fall.y;
    highp vec2 q = vec2(h1(vertex_position.x + cyc * 0.731), h1(vertex_position.y + cyc * 1.137)) * W + wnd.xy * down;
    highp vec3 p = vec3(0.0, cam.y + fall.z - down, 0.0);
    p.xz = cam.xz + mod(q - cam.xz, W) - 0.5 * W;
    highp vec3 dir = normalize(vec3(wnd.x, -1.0, wnd.y));
    highp vec3 ray = p - eye;
    highp float d = length(ray);
    highp vec3 side = normalize(cross(dir, ray));
    highp float s = 0.75 + 0.5 * VertexColor.g;
    highp float hail = wnd.w;
    highp float w0 = mix(mix(0.17, 0.3, far), 0.62, hail) * s;
    highp float len = mix(mix(15.0, 34.0, far) * s, w0 * 1.7, hail);
    highp float wd = max(w0, d * wnd.z * 0.62);
    float a = mix(mix(0.72, 0.6, far), 0.95, hail) * (w0 / wd);
    a *= clamp((d - 30.0) / 60.0, 0.0, 1.0) * clamp((mix(260.0, 540.0, far) - d) / mix(90.0, 240.0, far), 0.0, 1.0);
    highp vec2 cn = VertexTexCoord.xy;
    p += side * (wd * cn.x) - dir * (len * (cn.y * 0.5 + 0.5));
    vUv = cn;
    vC = vec4(tint, a);
    highp vec4 o = viewProj * vec4(p, 1.0);
    if (a < 0.004) o = vec4(2.0, 2.0, 2.0, 1.0); // (nothing to paint)
    o.y *= flipY;
    return o;
}
#endif
#ifdef PIXEL
uniform float stone;
uniform float late;                  // 1: drawn over the finished picture, the depth read from its texture
uniform highp sampler2D depthTex;
uniform highp vec2 scr;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    if (late > 0.5) { highp float z = Texel(depthTex, gl_FragCoord.xy / scr).r; if (gl_FragCoord.z > z) discard; }
    float across = 1.0 - vUv.x * vUv.x;
    if (stone > 0.5) {
        float r = dot(vUv, vUv);
        float lit = 0.86 - 0.16 * vUv.x + 0.14 * vUv.y;
        return vec4(vC.rgb * lit, vC.a * clamp((1.0 - r) * 3.0, 0.0, 1.0));
    }
    float t = vUv.y * 0.5 + 0.5;               // 0 the head .. 1 the tail
    float along = (1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.05, t);
    return vec4(vC.rgb, vC.a * across * along);
}
#endif
]]
-- the bolt: a ribbon, bright in the middle with a wide halo
M.BOLT = [[
varying vec2 vUv;
#ifdef VERTEX
uniform highp mat4 viewProj;
uniform highp float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    highp vec4 o = viewProj * vec4(vertex_position.xyz, 1.0);
    o.z = min(o.z, o.w * 0.99999); // (beyond the far plane: at it)
    o.y *= flipY;
    vUv = VertexTexCoord.xy;
    return o;
}
#endif
#ifdef PIXEL
uniform float k;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float x = abs(vUv.x);
    float halo = (1.0 - x) * (1.0 - x) * 0.30;
    float core = smoothstep(0.16, 0.04, x);
    if (vUv.y < 0.0) { float r = clamp(1.0 - length(vUv + vec2(0.0, 2.0)), 0.0, 1.0); return vec4(vec3(0.62, 0.70, 1.0) * r * r * 0.42 * k, 1.0); } // the glow in the clouds
    return vec4((vec3(0.55, 0.66, 1.0) * halo + vec3(1.0, 0.98, 0.95) * core) * vUv.y * k, 1.0);
}
#endif
]]

local gpu, dead
function M.kit()
  if gpu or dead then return gpu end
  local ok, r = pcall(function()
    local g = love.graphics
    local N = M.COUNT.rain.high
    local rng = love.math.newRandomGenerator(77)
    local v, map = {}, {}
    local C = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
    for i = 0, N - 1 do
      local a, b, c = rng:random() * 97, rng:random() * 89, rng:random()
      local s1, s2, far, s4 = rng:random(), rng:random(), (i % 5 >= 3) and 1 or 0, rng:random()
      for k = 1, 4 do v[i * 4 + k] = { a, b, c, C[k][1], C[k][2], s1, s2, far, s4 } end
      local o, m = i * 4, i * 6
      map[m + 1], map[m + 2], map[m + 3], map[m + 4], map[m + 5], map[m + 6] = o + 1, o + 2, o + 3, o + 1, o + 3, o + 4
    end
    local mesh = g.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }, v, "triangles", "static")
    mesh:setVertexMap(map)
    return { sh = g.newShader(M.SHADER), bolt = g.newShader(M.BOLT), mesh = mesh, cam = { 0, 0, 0 }, eye = { 0, 0, 0 }, fall = { 0, 0, 0, 0 }, wnd = { 0, 0, 0, 0 }, tint = { 1, 1, 1 } }
  end)
  if ok then gpu = r else dead = true; M.stats.err = tostring(r) end
  return gpu
end
function M.on() return love and love.graphics and M.kit() ~= nil end

-- ---- where they land ---------------------------------------------------------------------------------------------------------
local function hit(P, s, o)
  local B = M.NEAR_R
  local a, r = random() * 6.2832, B * sqrt(random())
  s.x, s.z = o.cx + cos(a) * r, o.cz + sin(a) * r
  M.stats.samples = M.stats.samples + 1
  local ok, y = pcall(o.sample, s.x, s.z)
  s.y = ok and tonumber(y) or o.cy or 0
  s.wet = nil
  if o.water then
    local okW, cls, lv = pcall(o.water, s.x, s.z)
    if okW and (cls == "deep" or cls == "shallow") and type(lv) == "number" and lv >= s.y then s.y, s.wet = lv, true end
  end
  s.t, s.h = 0, random()
  s.life = o.kind == "hail" and (s.wet and 0.6 or 1.5) or (s.wet and 0.7 or 0.26)
  s.id = floor(s.h * 9973) + 1
  M.stats.hits = M.stats.hits + 1
end

-- one frame (Precip2.update's own `o`): time, the spots
function M.update(P, o)
  local dt = min(o.dt or 0, 1 / 20)
  P.gt = (P.gt or 0) + dt
  P.kind, P.k, P.q = o.kind, o.k or 0, o.quality or "medium"
  if not o.kind then return end
  P.cx, P.cy, P.cz, P.wind = o.cx, o.cy, o.cz, o.wind
  local want = floor((M.SPOTS[o.kind][P.q] or 60) * P.k + 0.5)
  local S = P.spots or {}
  P.spots = S
  for i = 1, want do
    local s = S[i]
    if not s then s = {}; S[i] = s; hit(P, s, o); s.t = -random() * s.life end
    s.t = s.t + dt
    if s.t >= s.life then hit(P, s, o); s.t = -random() * 0.12 end
  end
  P.nSpots = want
end

local function light(L)
  local low = L and L.low
  local amb = L and L.lights and L.lights.amb
  return min(1, 0.35 + (amb and (amb[1] + amb[2] + amb[3]) / 3 or 0.5) * 0.6 + (low and (low[1] + low[2] + low[3]) / 3 or 0.72) * 0.35)
end

local function drawSpots(P)
  local ok, K = pcall(require, "src.colosseum.plus.fx.FieldFx")
  if not (ok and K.on()) then return end
  local w = P.wind
  local wx, wz = w and w.x * (w.strength or 0) or 0, w and w.z * (w.strength or 0) or 0
  local hail = P.kind == "hail"
  for i = 1, P.nSpots or 0 do
    local s = P.spots[i]
    local t = s.t
    if t >= 0 then
      local u = t / s.life
      if s.wet then K.sprite("ripple", s.x, s.y + 0.3, s.z, 1.2 + (2.6 + s.h * 2) * u, u, 0.86, 0.93, 1, 0.9, s.id)
      elseif hail then
        local y = 0
        if t < 0.34 then local q = t / 0.34; y = 4 * q * (1 - q) * (5 + s.h * 6) elseif t < 0.52 then local q = (t - 0.34) / 0.18; y = 4 * q * (1 - q) * (1.4 + s.h * 1.4) end
        local run = min(t, 0.52) * (8 + s.h * 14)
        K.sprite("hail", s.x + cos(s.h * 40) * run, s.y + 0.45 + y, s.z + sin(s.h * 40) * run, 0.5 + s.h * 0.35, max(0, (t - 0.9) / 0.6), 0.97, 0.99, 1, 1, s.id)
        if t < 0.14 then K.sprite("dust", s.x, s.y + 0.5, s.z, 0.9, t / 0.14, 0.95, 0.97, 1, 0.5, s.id) end
      else
        K.sprite("crown", s.x, s.y, s.z, 0.75 + s.h * 0.75, u, 0.86, 0.92, 1, 0.75, s.id)
      end
      if not hail and i % 9 == 0 then -- low spray drifting along the ground
        K.sprite("spray", s.x + wx * 60 * t, s.y + 3, s.z + wz * 60 * t, 9 + s.h * 7, u, 0.82, 0.88, 0.96, 1, s.id)
      end
    end
  end
end

-- inside the road's 3D pass: o = Precip2.draw's own
function M.draw(P, o)
  if not P.kind or (P.k or 0) <= 0.01 or not P.cx then return 0 end
  local G = M.kit()
  local g = love.graphics
  local hail = P.kind == "hail"
  local n = floor((M.COUNT[P.kind][P.q] or 700) * P.k + 0.5)
  if n < 1 then return 0 end
  local v, eye = o.view, o.eye
  local w = P.wind or { x = 0, z = 0, strength = 0 }
  local sl = (hail and 0.16 or 0.3) * (w.strength or 0)
  G.cam[1], G.cam[2], G.cam[3] = P.cx, P.cy or 0, P.cz
  if eye then G.eye[1], G.eye[2], G.eye[3] = eye[1], eye[2], eye[3]
  else
    G.eye[1] = -(v[1] * v[4] + v[5] * v[8] + v[9] * v[12]); G.eye[2] = -(v[2] * v[4] + v[6] * v[8] + v[10] * v[12]); G.eye[3] = -(v[3] * v[4] + v[7] * v[8] + v[11] * v[12])
  end
  local H = M.TOP + M.LOW
  G.fall[1], G.fall[2], G.fall[3], G.fall[4] = (P.gt % M.PERIOD) / M.PERIOD, H, M.TOP, M.PERIOD * M.SPEED[P.kind] / H
  local vp = o.vp
  local focal = max(0.2, sqrt(vp[5] * vp[5] + vp[6] * vp[6] + vp[7] * vp[7]))
  local cv = g.getCanvas()
  G.wnd[1], G.wnd[2], G.wnd[3], G.wnd[4] = w.x * sl, w.z * sl, 2 / (focal * (cv and cv:getHeight() or g.getHeight())), hail and 1 or 0
  local b = light(o.light)
  if hail then G.tint[1], G.tint[2], G.tint[3] = min(1, 0.95 * b + 0.1), min(1, 0.97 * b + 0.1), min(1, b + 0.1)
  else b = max(0.6, b); G.tint[1], G.tint[2], G.tint[3] = 0.84 * b, 0.89 * b, 0.98 * b end
  G.n, G.hail, G.flip, G.vp = min(n, M.COUNT.rain.high), hail, o.flipY or -1, vp
  -- the next-gen picture's anti-aliasing keeps a tenth of a new frame: a streak there for one frame all but vanished ("pouring" rain nobody
  -- saw). With it on, the drops are painted after it (M.late), against the frame's own depth texture.
  local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local fr = Gx and Gx.frame
  G.depth = fr and fr.ng and fr.jitter and fr.depth or nil
  if not G.depth then M.paint(G) end
  drawSpots(P)
  M.stats.draws, M.stats.drops = M.stats.draws + 1, n
  return 1
end
-- after the post chain, the road's canvas bound (Weather2's drawScreen wrapper)
function M.late(vw, vh)
  local G = gpu
  if not (G and G.depth) then return end
  G.scr = G.scr or { 0, 0 }; G.scr[1], G.scr[2] = vw, vh
  M.paint(G, true)
  G.depth = nil
end
function M.paint(G, late)
  local g, hail, vp = love.graphics, G.hail, G.vp
  g.push("all")
  g.setShader(G.sh)
  pcall(G.sh.send, G.sh, "late", late and 1 or 0)
  if late then G.sh:send("depthTex", G.depth); G.sh:send("scr", G.scr) end
  G.sh:send("viewProj", vp); G.sh:send("cam", G.cam); G.sh:send("eye", G.eye); G.sh:send("fall", G.fall); G.sh:send("wnd", G.wnd)
  G.sh:send("tint", G.tint); G.sh:send("flipY", G.flip); G.sh:send("stone", hail and 1 or 0)
  if late then g.origin(); g.setDepthMode("always", false) else g.setDepthMode("lequal", false) end
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  G.mesh:setDrawRange(1, G.n * 6)
  g.draw(G.mesh)
  g.pop()
end

-- ---- lightning ---------------------------------------------------------------------------------------------------------------
-- B = { mesh, t }: struck by M.strike (Weather2's thunder clock), one path with two or three forks; the bolt flickers once, dimly
local B = {}
M.BOLT_S = 0.55
function M.strike(eye, yaw)
  if not (eye and M.on()) then return end
  local a = (yaw or 0) + math.pi + (random() - 0.5) * 1.1 -- (ahead of the camera, a little to a side)
  local d = 1150 + random() * 500
  local cx, cz = eye[1] + sin(a) * d, eye[3] + cos(a) * d
  local rx, rz = cos(a), -sin(a) -- across the view
  local top = eye[2] + 620 + random() * 120
  local v = {}
  local function seg(x1, y1, x2, y2, w1, w2, k1, k2)
    local dx, dy = x2 - x1, y2 - y1; local l = max(1, sqrt(dx * dx + dy * dy)); local nx, ny = -dy / l, dx / l
    local function V(x, y, w, s, k) v[#v + 1] = { cx + rx * (x + nx * w * s), y + ny * w * s, cz + rz * (x + nx * w * s), s, k } end
    V(x1, y1, w1, -1, k1); V(x1, y1, w1, 1, k1); V(x2, y2, w2, 1, k2); V(x1, y1, w1, -1, k1); V(x2, y2, w2, 1, k2); V(x2, y2, w2, -1, k2)
  end
  local function path(x, y, y1, n, w, k, drift, forks)
    local dy = (y1 - y) / n
    for i = 1, n do
      local x2, y2 = x + (random() - 0.5) * 78 + drift, y + dy * (0.75 + random() * 0.5)
      local u = i / n
      seg(x, y, x2, y2, w * (1 - 0.45 * (i - 1) / n), w * (1 - 0.45 * u), forks and k or k * (1 - (i - 1) / n), forks and k or k * (1 - u))
      if forks and (i == 4 or i == 8 or i == 11) then path(x2, y2, y2 - 170 - random() * 90, 6, w * 0.55, k * 0.6, (random() < 0.5 and -1 or 1) * (18 + random() * 22), false) end
      x, y = x2, y2
    end
  end
  -- the cloud's glow behind it (v < 0 marks it for the shader)
  local R = 520
  local function gv(sx, sy) v[#v + 1] = { cx + rx * R * sx, top - 40 + R * 0.55 * sy, cz + rz * R * sx, sx, sy - 2 } end
  gv(-1, -1); gv(1, -1); gv(1, 1); gv(-1, -1); gv(1, 1); gv(-1, 1)
  path(0, top, eye[2] - 160, 15, 17, 1, 0, true)
  if B.mesh then B.mesh:release() end
  B.mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 } }, v, "triangles", "static")
  B.t = 0
  M.stats.bolts = M.stats.bolts + 1
end
-- its strength at t: up in 0.03 s, down, one dim return stroke
function M.boltAt(t)
  if not t or t < 0 or t >= M.BOLT_S then return 0 end
  local k = min(1, t / 0.03) * math.exp(-t * 7)
  if t > 0.17 then k = k + 0.4 * min(1, (t - 0.17) / 0.04) * math.exp(-(t - 0.17) * 9) end
  return min(1, k) * min(1, (M.BOLT_S - t) / 0.12)
end
function M.tickBolt(dt) if B.t then B.t = B.t + dt; if B.t >= M.BOLT_S then B.t = nil end end end
function M.boltOn() return B.t ~= nil end
function M.drawBolt(vp, vw, vh)
  local k = M.boltAt(B.t)
  if k <= 0.01 or not B.mesh then return 0 end
  local G = M.kit()
  if not G then return 0 end
  local g = love.graphics
  g.push("all")
  g.setMeshCullMode("none")
  g.setBlendMode("add", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.setShader(G.bolt)
  G.bolt:send("viewProj", vp); G.bolt:send("flipY", -1); G.bolt:send("k", k)
  g.setDepthMode("lequal", false)
  g.draw(B.mesh)
  g.setShader()
  g.setDepthMode("always", false)
  g.origin()
  g.setBlendMode("add")
  g.setColor(0.72, 0.8, 1, M.LIFT * k)
  g.rectangle("fill", 0, 0, vw, vh)
  g.pop()
  return 2
end

return M
