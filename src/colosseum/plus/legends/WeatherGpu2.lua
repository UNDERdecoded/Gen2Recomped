-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LegendLook's falling SNOW, RAIN and rising EMBERS, second look (CPLUS-FXPOLISH-2, -- cpfxp2). legends/WeatherGpu.draw hands over to
-- it; M.OFF = true gives the first look back. The counts, boxes, colours and speeds of the rooms' data stay; what changed:
--   * with the next-gen anti-aliasing on, a drop or spark that stands somewhere for one frame all but vanished (it keeps a tenth of a new
--     frame): all three are painted AFTER the post chain against the frame's own depth texture (M.late, from LegendLook.drawScreen);
--   * SNOW: tumbling lumps and six-armed crystals (FieldFx' own picture) in place of round dots, each swaying on its own curve, plus a
--     far, fine curtain that gives the fall depth;
--   * RAIN: streaks that lie on the drop's path (bright head, thin tail), never thinner than a pixel (fainter instead: no shimmer), a far
--     curtain, and crowns where it lands on the walkable ground;
--   * EMBERS: drawn out along their curling flight, white-hot -> orange -> dull red, twinkling as they die; now and then a larger flake;
--   * nothing within 14 u of the eye, full from 45 u.
-- One static mesh and one draw a kind; no table is made per frame.

local M = {}
M.OFF = false
M.FAR = { snow = 1.6, rain = 1.4, embers = 0.5 } -- this many more, small and far (embers: near ones too, thin)
M.CAP = { [false] = 1100, [true] = 420 }         -- high / low
M.SPOTS = { [false] = 60, [true] = 24 }
M.stats = { draws = 0, late = 0, samples = 0, err = nil }

local floor, min, max, sqrt, sin, cos, random = math.floor, math.min, math.max, math.sqrt, math.sin, math.cos, math.random

M.SHADER = [[
varying highp vec2 vUv;
varying vec4 vCol;
varying vec2 vEdge;   // rain: across, along
uniform highp float mode; // 0 snow, 1 rain, 2 embers (both stages: one precision)
#ifdef VERTEX
uniform highp mat4 viewProj;
uniform highp float flipY;
uniform highp float t;
uniform highp vec3 camC;
uniform highp vec3 camR;
uniform highp vec3 camU;
uniform highp vec3 eye;
uniform highp vec4 box;
uniform highp vec4 prm;   // as WeatherGpu's; w = a pixel's size at 1 u
highp float h1(highp float n) { return fract(sin(n) * 43758.5453); }
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    highp float bx = vertex_position.x, bz = vertex_position.y, ph = vertex_position.z;
    vec2 cn = VertexTexCoord.xy * 2.0 - 1.0;
    highp vec4 r = VertexColor;
    highp float far = step(0.5, r.a);
    highp vec2 W = mode > 1.5 ? vec2(1.0) : mix(vec2(340.0, 340.0), vec2(620.0, 700.0), far);
    highp vec3 p, ax, ay;
    highp float cell = 8.0, k = 1.0;
    vEdge = cn;
    if (mode < 0.5) {
        highp float vy = 8.0 + r.r * 9.0;
        highp float H = max(1.0, prm.x - prm.y);
        highp float y = prm.y + mod(ph * H - t * vy, H);
        highp vec2 q = vec2(bx, bz) * W + vec2(prm.z * t - cos(t * 1.3 + ph * 6.0) * 2.6 + sin(t * 0.37 + ph * 31.0) * 4.0, sin(t * 0.9 + ph * 6.0) * 2.4);
        q = camC.xz + mod(q - camC.xz, W) - W * 0.5;
        p = vec3(q.x, y, q.y);
        highp float s = 0.30 + r.g * r.g * 0.46;
        highp float an = ph * 6.2832 + t * (r.b - 0.5) * 2.4;
        highp float c = cos(an), n = sin(an);
        highp float turn = 0.45 + 0.55 * abs(cos(t * (0.7 + r.b * 1.3) + ph * 19.0)); // (it tumbles)
        cell = r.b < 0.34 ? 14.0 : (r.b < 0.67 ? 0.0 : 2.0);
        if (cell > 13.0) s *= 1.25;
        ax = (camR * c + camU * n) * s * turn; ay = (camU * c - camR * n) * s;
        vCol = vec4(1.0, 1.0, 1.0, 0.95);
    } else if (mode < 1.5) {
        highp float vy = 190.0 + r.r * 70.0;
        highp float H = max(1.0, prm.x + camC.y - prm.y);
        highp float y = prm.y + mod(ph * H - t * vy, H);
        highp float fallen = prm.x + camC.y - y;
        highp vec2 q = vec2(bx, bz) * W + vec2(prm.z / vy * fallen * 1.15, 0.0);
        q = camC.xz + mod(q - camC.xz, W) - W * 0.5;
        p = vec3(q.x, y, q.y);
        highp vec3 dir = normalize(vec3(prm.z * 1.15, -vy, 0.0));
        highp vec3 side = normalize(cross(dir, p - eye));
        highp float d = max(1.0, distance(p, eye));
        highp float w0 = mix(0.15, 0.27, far), wd = max(w0, d * prm.w * 0.62);
        k = w0 / wd;
        ax = side * wd; ay = -dir * mix(7.0, 15.0, far) * (0.7 + 0.6 * r.g);
        vCol = vec4(0.83, 0.89, 0.98, mix(0.85, 0.6, far));
    } else {
        highp float life = 1.2 + r.r * 1.6;
        highp float tt = t + ph * life * 7.0;
        highp float a = mod(tt, life), n = floor(tt / life), u = a / life;
        highp float px = box.x + (box.z - box.x) * h1(n * 12.9898 + bx * 78.233);
        highp float pz = box.y + (box.w - box.y) * h1(n * 39.3468 + bz * 11.135);
        highp float up = 10.0 + r.g * 15.0;
        highp float w1 = 2.6 + ph * 2.0, w2 = 2.1 + r.b * 1.7;
        p = vec3(px + sin(a * w1 + ph * 6.0) * (0.6 + 2.6 * u), prm.x + r.b * 2.0 + up * a, pz + cos(a * w2 + ph * 9.0) * (0.6 + 2.6 * u));
        highp vec3 v = vec3(cos(a * w1 + ph * 6.0) * w1 * 2.0, up, -sin(a * w2 + ph * 9.0) * w2 * 2.0);
        highp vec3 dir = normalize(v), side = normalize(cross(dir, p - eye));
        highp float s = (far > 0.5 ? 0.38 : 0.62 + r.a * 1.3) * (1.0 - 0.55 * u);
        ax = side * s; ay = dir * s * 1.9;
        float tw = 0.62 + 0.38 * sin(t * (15.0 + ph * 9.0) + ph * 40.0) * u + 0.38 * (1.0 - u);
        vCol = vec4(1.0, mix(0.86, 0.26, min(1.0, u * 1.25)), mix(0.55, 0.06, min(1.0, u * 2.0)), min(1.0, u * 12.0) * (1.0 - u * u) * tw);
        if (p.y > prm.y) vCol.a = 0.0;
    }
    highp float d = distance(p, eye);
    if (mode < 0.5 || mode > 1.5) { highp float m = d * prm.w * 0.9, s = length(ay); if (s < m) { k = max(0.25, s / m); ax *= m / s; ay *= m / s; } }
    vCol.a *= k * clamp((d - 14.0) / 31.0, 0.0, 1.0);
    if (mode < 1.5) vCol.a *= 1.0 - smoothstep(0.80, 1.0, max(abs(p.x - camC.x) / W.x, abs(p.z - camC.z) / W.y) * 2.0); // (no wall where the window ends)
    if (mode < 1.5 && (p.x < box.x || p.x > box.z || p.z < box.y || p.z > box.w)) vCol.a = 0.0;
    vUv = (vec2(mod(cell, 8.0), floor(cell / 8.0)) + vec2(cn.x, -cn.y) * 0.5 + 0.5) / vec2(8.0, 3.0);
    highp vec4 o = viewProj * vec4(p + ax * cn.x + ay * cn.y, 1.0);
    if (vCol.a < 0.004) o = vec4(2.0, 2.0, 2.0, 1.0);
    o.y *= flipY;
    return o;
}
#endif
#ifdef PIXEL
uniform vec3 tint;
uniform float late;
uniform highp sampler2D depthTex;
uniform highp vec2 scr;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    if (late > 0.5) { highp float z = Texel(depthTex, gl_FragCoord.xy / scr).r; if (gl_FragCoord.z > z) discard; }
    vec4 c = vCol;
    if (mode < 0.5) { vec4 q = Texel(tex, vUv); c.a *= min(1.0, q.a * 1.35); c.rgb *= tint * (0.55 + 0.45 * q.r); }
    else if (mode < 1.5) { float a = 0.5 - vEdge.y * 0.5, x = 1.0 - vEdge.x * vEdge.x; c.a *= x * a * a * smoothstep(1.0, 0.92, a) ; c.rgb *= tint; }
    else { float r = clamp(1.0 - length(vEdge), 0.0, 1.0); c.rgb = mix(c.rgb, vec3(1.0, 0.96, 0.82), smoothstep(0.45, 0.9, r) * 0.8); c.a *= min(1.0, r * r * 1.9); }
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]

local gpu, dead
function M.kit()
  if gpu or dead then return gpu end
  local ok, r = pcall(function()
    local K = require("src.colosseum.plus.fx.FieldFx")
    return { sh = love.graphics.newShader(M.SHADER), img = assert(K.kit(), "no picture").img, eye = { 0, 0, 0 }, r = { 0, 0, 0 }, u = { 0, 0, 0 }, scr = { 0, 0 } }
  end)
  if ok then gpu = r else dead = true; M.stats.err = tostring(r) end
  return gpu
end
function M.on()
  local K = package.loaded["src.colosseum.plus.fx.FieldFx"]
  return not M.OFF and not (K and K.OFF) and love and love.graphics and M.kit() ~= nil
end

-- the vertex list of n near + m far ones (the seeds: WeatherGpu.verts; the last byte's upper half marks a far one)
function M.verts(n, m, seed)
  local v, map = require("src.colosseum.plus.legends.WeatherGpu").verts(n + m, seed)
  for i = 1, #v do local far = floor((i - 1) / 4) >= n; local b = v[i][9]; v[i][9] = far and 128 + floor(b / 2) or floor(b / 2) end
  return v, map
end
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local MODE = { snow = 0, rain = 1, embers = 2 }

local function lowOf(o) return o.n <= (({ snow = 160, rain = 220, embers = 60 })[o.kind] or 0) end
local function prepare(o, kind)
  o.kind = kind
  local low = lowOf(o)
  local m = floor(o.n * M.FAR[kind] * (low and 0.7 or 1) + 0.5)
  m = max(0, min(m, M.CAP[low] - o.n))
  local v, map = M.verts(o.n, m, kind == "snow" and 101 or kind == "rain" and 202 or 303)
  local mesh = love.graphics.newMesh(FMT, v, "triangles", "static")
  mesh:setVertexMap(map); mesh:setTexture(gpu.img)
  local d = o.def
  local q = { mesh = mesh, low = low, vp = {}, cam = { 0, 0, 0 }, tint = { 1, 1, 1 }, kind = kind }
  if kind == "snow" then q.box, q.prm = { d.x0 or -200, d.z0 or -300, d.x1 or 200, d.z1 or 300 }, { d.top or 110, d.floor or 0, d.wind or 4, 0 }
  elseif kind == "rain" then q.box, q.prm = { d.x0 or -300, d.z0 or -400, d.x1 or 300, d.z1 or 400 }, { d.top or 160, d.floor or -20, d.slant or 18, 0 }
  else q.box, q.prm = { d.x0 or -10, d.z0 or -10, d.x1 or 10, d.z1 or 10 }, { d.y or 0, d.top or 200, 0, 0 } end
  o.two = q
  return q
end

local function paint(q, late)
  local g, sh = love.graphics, gpu.sh
  g.push("all")
  g.setShader(sh)
  sh:send("late", late and 1 or 0)
  if late then sh:send("depthTex", q.depth); sh:send("scr", gpu.scr) end
  sh:send("viewProj", q.vp); sh:send("flipY", -1); sh:send("t", q.t); sh:send("mode", MODE[q.kind])
  sh:send("camC", q.cam); sh:send("camR", gpu.r); sh:send("camU", gpu.u); sh:send("eye", gpu.eye)
  sh:send("box", q.box); sh:send("prm", q.prm); sh:send("tint", q.tint)
  if late then g.origin(); g.setDepthMode("always", false) else g.setDepthMode("lequal", false) end
  g.setMeshCullMode("none")
  g.setBlendMode(q.kind == "embers" and "add" or "alpha")
  g.setColor(1, 1, 1, 1)
  g.draw(q.mesh)
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

-- where the drops land: a crown on the ground near Wes (each spot asks the ground once per hit)
local function hits(q, t, owner)
  local coll = owner and owner.coll
  if not (coll and coll.floorAt) then return end
  local K = package.loaded["src.colosseum.plus.fx.FieldFx"]
  local S = q.spots or {}
  q.spots = S
  local p = owner.player
  local py = p and p.y or 0
  -- the ground is asked at most once in FOUR frames (a question costs ~2 ms on a phone in WHIRL SHOALS) and kept: the drops land on a
  -- random one of the kept points; over open sea (forty answers without ground) once in thirty
  local G = q.ground or { n = 0, miss = 0, wait = 0 }
  q.ground = G
  G.wait = G.wait - 1
  if G.wait <= 0 then
    G.wait = G.miss > 40 and 30 or 4
    local a, r = random() * 6.2832, 150 * sqrt(random())
    local x, z = q.cam[1] + cos(a) * r, q.cam[3] + sin(a) * r
    M.stats.samples = M.stats.samples + 1
    local ok, y = pcall(coll.floorAt, coll, x, z, py + 30, py)
    y = ok and tonumber(y) or nil
    if x < q.box[1] or x > q.box[3] or z < q.box[2] or z > q.box[4] then y = nil end
    if y then
      G.miss = 0
      local i = G.n < 180 and G.n + 1 or 1 + floor(random() * 180) % 180
      G.n = max(G.n, i)
      local e = G[i] or {}; G[i] = e
      e.x, e.y, e.z = x, y, z
    else G.miss = G.miss + 1 end
  end
  if G.n < 1 then return end
  for i = 1, M.SPOTS[q.low] do
    local s = S[i]
    if not s then s = { t0 = t - random() * 0.3 }; S[i] = s end
    local u = (t - s.t0) / 0.26
    if u >= 1 or u < -2 or not s.id then
      local e = G[1 + floor(random() * G.n) % G.n]
      s.x, s.y, s.z = e.x + random() * 2 - 1, e.y, e.z + random() * 2 - 1
      if (e.x - q.cam[1]) ^ 2 + (e.z - q.cam[3]) ^ 2 > 200 * 200 then s.y = nil end -- (left behind)
      s.t0, s.h, s.id = t + random() * 0.12, random(), floor(random() * 9973) + 1
    elseif u >= 0 and s.y then
      K.sprite("crown", s.x, s.y + 0.2, s.z, 0.75 + s.h * 0.7, u, 0.86, 0.92, 1, 0.8, s.id)
    end
  end
end

-- one kind, inside the room's 3D pass (o = WeatherGpu's { mesh, n, def }); true = done or put by for M.late
function M.draw(o, kind, vp, view, t, cam, tint)
  local G = M.kit()
  if not G then return false end
  local q = o.two or prepare(o, kind)
  local g = love.graphics
  for i = 1, 16 do q.vp[i] = vp[i] end
  local v = view
  G.r[1], G.r[2], G.r[3], G.u[1], G.u[2], G.u[3] = v[1], v[2], v[3], v[5], v[6], v[7]
  G.eye[1] = -(v[1] * v[4] + v[5] * v[8] + v[9] * v[12]); G.eye[2] = -(v[2] * v[4] + v[6] * v[8] + v[10] * v[12]); G.eye[3] = -(v[3] * v[4] + v[7] * v[8] + v[11] * v[12])
  q.cam[1], q.cam[2], q.cam[3] = cam[1] or 0, cam[2] or 0, cam[3] or 0
  q.tint[1], q.tint[2], q.tint[3] = tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1
  q.t = t
  local cv = g.getCanvas()
  q.prm[4] = 2 / (max(0.2, sqrt(vp[5] * vp[5] + vp[6] * vp[6] + vp[7] * vp[7])) * (cv and cv:getHeight() or g.getHeight()))
  local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local fr = Gx and Gx.frame
  if kind == "rain" and fr then hits(q, t, fr.owner) end
  q.depth = fr and fr.ng and fr.jitter and fr.depth or nil
  if q.depth then M.wait = M.wait or {}; M.wait[kind] = q else paint(q) end
  return true
end
-- after the post chain, the room's canvas bound (LegendLook.drawScreen)
function M.late(vw, vh)
  local w = M.wait
  if not (w and gpu) then return end
  gpu.scr[1], gpu.scr[2] = vw, vh
  for kind in pairs(MODE) do
    local q = w[kind]
    if q then w[kind] = nil; if q.depth then paint(q, true); q.depth = nil; M.stats.late = M.stats.late + 1 end end
  end
end

return M
