-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro1): THE RENDERER'S PIECES, all original code.
--   * Geo: a mesh builder (boxes, cylinders, tori, spheres, cones, panels) with per-vertex colour + emissive (vertex alpha);
--   * LIT: the set's shader (sun + sky ambient + 4 point lights + specular + fresnel + distance fog; `alphaMul` for glass);
--   * SKY: one full-screen pass (gradient sky, sun disc + halo, stars + aurora at night, a sea of clouds below or a desert
--     floor, high cirrus), per-pixel view rays from the camera basis;
--   * FX: camera-facing particles (additive / alpha) and ribbon trails, built per frame into one stream mesh each;
--   * POST: bright pass -> quarter-size blur -> bloom, colour grade, vignette, grain, letterbox bars, flash / fade.
-- Phones: lower render scale, 3 cloud octaves, fewer particles (CpIntro decides). -- cpintro1

local Cam = require("src.colosseum.plus.intro.CpiCam")
local M = {}
M.stats = { meshes = 0, shaderFails = 0, particles = 0 }
-- droid604: OpenGL ES: every shader of the opening and the credits' montage in highp whoever plays them (the game's runtime has
-- done this already; a player built on its own drew the ground and the lower picture black: fp16 squares of distances over 256 u).
-- Does nothing on desktop GL or when it is on already.
pcall(function() if love and love.graphics then require("src.colosseum.render.gfx.GfxEsPrecision").install() end end)
local sin, cos, sqrt, pi, floor, min, max = math.sin, math.cos, math.sqrt, math.pi, math.floor, math.min, math.max

local function compile(name, src)
  local CS = require("src.render.ClipSpaceCompat")
  local ok, sh = pcall(love.graphics.newShader, CS.shader(src))
  if not ok then M.stats.shaderFails = M.stats.shaderFails + 1; print("cpintro1 shader " .. name .. ": " .. tostring(sh)); return nil end
  return sh
end
local function sendMat(sh, name, m)
  sh:send(name, "row", { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } })
end
M.sendMat = sendMat

-- ==== GEO ====================================================================================================
local Geo = {}
Geo.__index = Geo
M.FORMAT = { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 }, { "VertexColor", "float", 4 } }
function M.geo() return setmetatable({ v = {} }, Geo) end
-- one vertex: position, normal, colour {r,g,b}, emissive 0..1
function Geo:vert(p, n, c, e) local v = self.v; v[#v + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], c[1], c[2], c[3], e or 0 } end
function Geo:tri(a, b, c, col, e, n)
  n = n or Cam.norm(Cam.cross(Cam.sub(b, a), Cam.sub(c, a)))
  self:vert(a, n, col, e); self:vert(b, n, col, e); self:vert(c, n, col, e)
end
function Geo:quad(a, b, c, d, col, e) self:tri(a, b, c, col, e); self:tri(a, c, d, col, e) end
-- a box from two corners (optionally transformed by fn(p) -> p, e.g. a rotation)
function Geo:box(x0, y0, z0, x1, y1, z1, col, e, fn)
  local function P(x, y, z) local p = { x, y, z }; return fn and fn(p) or p end
  local a, b, c, d = P(x0, y0, z0), P(x1, y0, z0), P(x1, y0, z1), P(x0, y0, z1)
  local A, B, C, D = P(x0, y1, z0), P(x1, y1, z0), P(x1, y1, z1), P(x0, y1, z1)
  self:quad(A, D, C, B, col, e) -- top
  self:quad(a, b, c, d, col, e) -- bottom
  self:quad(a, A, B, b, col, e); self:quad(b, B, C, c, col, e); self:quad(c, C, D, d, col, e); self:quad(d, D, A, a, col, e)
end
-- a vertical cylinder / cone frustum (r0 at y0, r1 at y1), smooth normals, optional caps
function Geo:cyl(cx, cz, r0, r1, y0, y1, seg, col, e, caps, cy)
  cy = cy or 0
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    local c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
    local slope = (r0 - r1) / max(1e-3, y1 - y0)
    local n0, n1 = Cam.norm({ c0, slope, s0 }), Cam.norm({ c1, slope, s1 })
    local p00, p10 = { cx + c0 * r0, cy + y0, cz + s0 * r0 }, { cx + c1 * r0, cy + y0, cz + s1 * r0 }
    local p01, p11 = { cx + c0 * r1, cy + y1, cz + s0 * r1 }, { cx + c1 * r1, cy + y1, cz + s1 * r1 }
    self:vert(p00, n0, col, e); self:vert(p01, n0, col, e); self:vert(p11, n1, col, e)
    self:vert(p00, n0, col, e); self:vert(p11, n1, col, e); self:vert(p10, n1, col, e)
    if caps then
      self:tri({ cx, cy + y1, cz }, p11, p01, col, e, { 0, 1, 0 })
      self:tri({ cx, cy + y0, cz }, p00, p10, col, e, { 0, -1, 0 })
    end
  end
end
-- a horizontal torus (ring) round (cx, cy, cz): major R, minor r
function Geo:torus(cx, cy, cz, R, r, seg, sides, col, e, fn)
  local function P(a, b)
    local ca, sa, cb, sb = cos(a), sin(a), cos(b), sin(b)
    local p = { cx + (R + r * cb) * ca, cy + r * sb, cz + (R + r * cb) * sa }
    local n = { cb * ca, sb, cb * sa }
    if fn then p, n = fn(p, n) end
    return p, n
  end
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    for j = 0, sides - 1 do
      local b0, b1 = j / sides * 2 * pi, (j + 1) / sides * 2 * pi
      local p1, n1 = P(a0, b0); local p2, n2 = P(a1, b0); local p3, n3 = P(a1, b1); local p4, n4 = P(a0, b1)
      self:vert(p1, n1, col, e); self:vert(p4, n4, col, e); self:vert(p3, n3, col, e)
      self:vert(p1, n1, col, e); self:vert(p3, n3, col, e); self:vert(p2, n2, col, e)
    end
  end
end
-- a sphere / dome (lat from la0 to la1 radians, -pi/2..pi/2), squashed by sy
function Geo:sphere(cx, cy, cz, r, seg, rings, col, e, la0, la1, sy)
  la0, la1, sy = la0 or -pi / 2, la1 or pi / 2, sy or 1
  local function P(lo, la) local n = { cos(la) * cos(lo), sin(la), cos(la) * sin(lo) }; return { cx + n[1] * r, cy + n[2] * r * sy, cz + n[3] * r }, Cam.norm({ n[1], n[2] / sy, n[3] }) end
  for i = 0, seg - 1 do
    local lo0, lo1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    for j = 0, rings - 1 do
      local la_0 = la0 + (la1 - la0) * j / rings
      local la_1 = la0 + (la1 - la0) * (j + 1) / rings
      local p1, n1 = P(lo0, la_0); local p2, n2 = P(lo1, la_0); local p3, n3 = P(lo1, la_1); local p4, n4 = P(lo0, la_1)
      self:vert(p1, n1, col, e); self:vert(p4, n4, col, e); self:vert(p3, n3, col, e)
      self:vert(p1, n1, col, e); self:vert(p3, n3, col, e); self:vert(p2, n2, col, e)
    end
  end
end
function Geo:mesh()
  if #self.v == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, M.FORMAT, self.v, "triangles", "static")
  if not ok then print("cpintro1 mesh: " .. tostring(m)); return nil end
  M.stats.meshes = M.stats.meshes + 1
  return m
end
function Geo:count() return #self.v end

-- ==== LIT shader ===============================================================================================
M.LIT = [[
varying vec3 vN; varying vec3 vW; varying vec4 vC;
#ifdef VERTEX
uniform mat4 viewProj; uniform mat4 model; uniform float flipY;
attribute vec3 VertexNormal;
vec4 position(mat4 tp, vec4 vp) {
  vec4 w = model * vec4(vp.xyz, 1.0);
  vW = w.xyz; vN = (model * vec4(VertexNormal, 0.0)).xyz; vC = VertexColor;
  vec4 p = viewProj * w; p.y *= flipY; return p;
}
#endif
#ifdef PIXEL
uniform vec3 sunDir; uniform vec3 sunCol; uniform vec3 ambTop; uniform vec3 ambBot; uniform vec3 eye;
uniform vec3 fogCol; uniform float fogDen; uniform float alphaMul; uniform float emitMul;
uniform vec3 pPos[4]; uniform vec3 pCol[4]; uniform float clipY; uniform vec3 tint;
uniform LOVE_HIGHP_OR_MEDIUMP float cutZ; uniform LOVE_HIGHP_OR_MEDIUMP vec4 cutHole; uniform float cutLow; // cptc1: polish/CutAway1's hole round Wes (0 = none)
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  if (cutZ > 0.0 && gl_FragCoord.z < cutZ) {
    vec2 cq = (sc / love_ScreenSize.xy - cutHole.xy) * cutHole.zw; float cd = dot(cq, cq);
    if (cq.y < cutLow && (cd < 0.75 || (cd < 1.0 && mod(floor(sc.x) + floor(sc.y), 2.0) < 0.5))) discard;
  }
  if (vW.y < clipY) discard; // the desert floor is drawn by the sky pass: nothing shows below the sand
  vec3 n = normalize(vN);
  vec3 v = normalize(eye - vW);
  if (dot(n, v) < 0.0) n = -n;
  vec3 base = vC.rgb * tint;
  float em = vC.a * emitMul;
  vec3 L = -sunDir;
  float d = max(dot(n, L), 0.0);
  vec3 amb = mix(ambBot, ambTop, n.y * 0.5 + 0.5);
  vec3 h = normalize(v + L);
  float sp = pow(max(dot(n, h), 0.0), 48.0) * 0.55;
  vec3 pl = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec3 dl = pPos[i] - vW; float dd = dot(dl, dl);
    vec3 ln = dl * inversesqrt(max(dd, 0.0001));
    float att = 1.0 / (1.0 + dd * 0.00035);
    pl += pCol[i] * (max(dot(n, ln), 0.0) * att + pow(max(dot(n, normalize(v + ln)), 0.0), 32.0) * att * 0.5);
  }
  float fr = pow(1.0 - max(dot(n, v), 0.0), 3.0);
  vec3 col = base * (amb + sunCol * d + pl) + sunCol * sp + ambTop * fr * 0.22;
  col = mix(col, base * 2.4, clamp(em, 0.0, 1.0));
  float f = 1.0 - exp(-fogDen * length(eye - vW));
  col = mix(col, fogCol, clamp(f, 0.0, 1.0));
  return vec4(col, alphaMul * (1.0 + fr * 0.6 * (1.0 - alphaMul)));
}
#endif
]]
local lit
function M.litShader() if lit == nil then lit = compile("lit", M.LIT) or false end; return lit or nil end

-- env = { vp, eye, sunDir, sunCol, ambTop, ambBot, fogCol, fogDen, points = { {pos, col} x<=4 } }
function M.beginLit(env)
  local sh = M.litShader()
  if not sh then return nil end
  love.graphics.setShader(sh)
  sendMat(sh, "viewProj", env.vp)
  sh:send("flipY", env.flipY or -1)
  -- cpintro5: defaults (a frame before a shot's first run had an empty env: send(nil) threw inside the player's canvas)
  sh:send("sunDir", env.sunDir or { 0, 1, 0 }); sh:send("sunCol", env.sunCol or { 1, 1, 1 })
  sh:send("ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); sh:send("ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
  sh:send("eye", env.eye or { 0, 0, 0 }); sh:send("fogCol", env.fogCol or { 0, 0, 0 }); sh:send("fogDen", env.fogDen or 0)
  local pp, pc = {}, {}
  for i = 1, 4 do local p = env.points and env.points[i]; pp[i] = p and p[1] or { 0, -9999, 0 }; pc[i] = p and p[2] or { 0, 0, 0 } end
  sh:send("pPos", unpack(pp)); sh:send("pCol", unpack(pc))
  sh:send("alphaMul", 1); sh:send("emitMul", 1); sh:send("clipY", env.clipY or -1e9)
  local cu = env.cut -- cptc1
  if sh:hasUniform("cutZ") then sh:send("cutZ", cu and cu[6] or 0); if cu then sh:send("cutHole", { cu[1], cu[2], cu[3], cu[4] }); sh:send("cutLow", cu[5]) end end
  return sh
end
M.IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
function M.drawLit(sh, mesh, model, alpha, emit, tint)
  if not (sh and mesh) then return end
  sendMat(sh, "model", model or M.IDENT)
  sh:send("alphaMul", alpha or 1); sh:send("emitMul", emit or 1); sh:send("tint", tint or { 1, 1, 1 })
  love.graphics.draw(mesh)
end

-- ==== SKY ======================================================================================================
M.SKY = [[
uniform vec3 camR; uniform vec3 camU; uniform vec3 camF; uniform vec2 tanFov; uniform vec3 eye;
uniform vec3 sunDir; uniform vec3 zenith; uniform vec3 horizon; uniform vec3 sunCol; uniform vec3 cloudLit; uniform vec3 cloudDark;
uniform float cloudY; uniform float cloudK; uniform float time; uniform float night; uniform float desert; uniform float octaves;
uniform vec3 sandA; uniform vec3 sandB; uniform float cirrus;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { if (float(i) >= octaves) break; s += a * vn(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; } return s; }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec2 ndc = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
  vec3 d = normalize(camF + camR * ndc.x * tanFov.x + camU * ndc.y * tanFov.y);
  vec3 L = -sunDir;
  float up = max(d.y, 0.0);
  vec3 col = mix(horizon, zenith, pow(up, 0.55));
  float sd = max(dot(d, L), 0.0);
  col += sunCol * (pow(sd, 1400.0) * 3.0 + pow(sd, 40.0) * 0.25 + pow(sd, 5.0) * 0.08) * (1.0 - night * 0.85);
  if (night > 0.0 && d.y > 0.0) {
    vec2 sp = d.xz / (d.y + 0.25) * 220.0;
    float st = step(0.996, hash(floor(sp))) * (0.5 + 0.5 * sin(time * 3.0 + hash(floor(sp) + 3.0) * 40.0));
    col += vec3(st) * night * smoothstep(0.0, 0.25, d.y);
    // aurora: curtains along x, waving in time
    vec2 ap = d.xz / (d.y + 0.08);
    float band = fbm(vec2(ap.x * 0.6 + time * 0.05, ap.y * 0.15));
    float cur = smoothstep(0.45, 0.75, band) * smoothstep(0.02, 0.25, d.y) * (1.0 - smoothstep(0.5, 0.9, d.y));
    float rays = 0.6 + 0.4 * sin(ap.x * 14.0 + time * 0.8 + band * 6.0);
    col += mix(vec3(0.1, 0.9, 0.55), vec3(0.5, 0.25, 0.95), smoothstep(0.1, 0.45, d.y)) * cur * rays * night * 0.9;
  }
  // high cirrus above
  if (d.y > 0.0 && cirrus > 0.0) {
    vec3 p = d * ((cloudY + 2400.0 - eye.y) / max(d.y, 0.02));
    float c = smoothstep(0.55, 0.9, fbm(p.xz * 0.0006 + vec2(time * 0.004, 0.0)) ) * cirrus * smoothstep(0.08, 0.4, d.y); // faded well above the horizon (grazing rays alias into bright bands)
    col = mix(col, mix(cloudLit, sunCol, 0.3) , c * 0.5);
  }
  // below: a sea of clouds, or the desert floor
  if (d.y < 0.0 && eye.y > cloudY) {
    float t = (cloudY - eye.y) / d.y;
    vec3 p = eye + d * t;
    vec3 floorCol;
    if (desert > 0.5) {
      vec2 q = p.xz * 0.0012;
      float h = fbm(q + vec2(fbm(q * 0.5) * 1.5, 0.0));
      float hx = fbm(q + vec2(0.01, 0.0) + vec2(fbm((q + vec2(0.01, 0.0)) * 0.5) * 1.5, 0.0)) - h;
      float ridge = clamp(0.5 + hx * 40.0 * dot(normalize(vec2(L.x, L.z) + 0.0001), vec2(1.0, 0.0)), 0.0, 1.0);
      floorCol = mix(sandB, sandA, ridge) * (0.75 + 0.5 * h);
    } else {
      vec2 q = p.xz * cloudK + vec2(time * 0.006, time * 0.002);
      // cpintro6: cloud-sea detail - a domain warp curls the masses into billows, a ridged fine layer gives the tops a
      // cauliflower crust (faded out with distance, so far rays don't alias), the edges facing the sun get a silver rim,
      // and a thin second deck of wisps drifts above at a different speed (parallax while the camera moves).
      // Phones (octaves 3) keep the warp off and the crust at one octave.
      // the crust is sized in world units (~25 u and ~11 u billows), so it reads even from just above the deck (1.1),
      // and fades out by ~1500 u
      float near = exp(-t * 0.0011);
      if (octaves > 3.5) q += vec2(vn(q * 0.8 + 3.1), vn(q * 0.8 + 7.7)) * 0.55;
      float c = fbm(q);
      vec2 toSun = normalize(vec2(L.x, L.z) + 0.0001);
      float c2 = fbm(q + toSun * 0.06);
      vec2 qc = p.xz * 0.025 + vec2(time * 0.05, 0.0);
      float crust = sqrt(abs(2.0 * vn(qc) - 1.0)); // billows: rounded tops, creases between (ridged noise read as waves)
      float crustS = sqrt(abs(2.0 * vn(qc + toSun * 0.3) - 1.0));
      if (octaves > 3.5) {
        vec2 qf = p.xz * 0.06 - vec2(0.0, time * 0.07);
        crust = crust * 0.65 + 0.35 * sqrt(abs(2.0 * vn(qf) - 1.0));
        crustS = crustS * 0.65 + 0.35 * sqrt(abs(2.0 * vn(qf + toSun * 0.3) - 1.0));
      }
      float dens = smoothstep(0.30, 0.70, c + (crust - 0.5) * 0.22 * near);
      float lit = clamp(0.5 + (c - c2) * 6.0 + ((crust - crustS) * 1.1 + (crust - 0.6) * 0.45) * near, 0.0, 1.0);
      floorCol = mix(cloudDark, cloudLit, lit * 0.75 + dens * 0.25);
      floorCol = mix(cloudDark * 0.62, floorCol, 0.3 + 0.7 * dens); // the gaps show a deeper, bluer layer
      float rim = smoothstep(0.25, 0.5, dens) * (1.0 - smoothstep(0.5, 0.85, dens)) * clamp((c - c2) * 12.0, 0.0, 1.0);
      floorCol += sunCol * (pow(sd, 8.0) * 0.18 * dens + rim * (0.10 + 0.35 * pow(sd, 3.0)));
      // the upper deck: thin wisps 9% of the way up to the eye, their own drift, darker undersides
      float tw = (cloudY + (eye.y - cloudY) * 0.09 - eye.y) / d.y;
      vec2 qw = (eye + d * tw).xz * cloudK * 1.7 + vec2(time * 0.011, -time * 0.004);
      float w = smoothstep(0.55, 0.8, vn(qw) * 0.65 + vn(qw * 2.7) * 0.35) * 0.55;
      floorCol = mix(floorCol, mix(cloudLit, sunCol, 0.25) * (0.85 + 0.25 * pow(sd, 4.0)), w);
    }
    float haze = 1.0 - exp(-t * 0.00011);
    col = mix(floorCol, horizon, clamp(haze, 0.0, 1.0));
  }
  return vec4(col, 1.0);
}
]]
local sky, quad
function M.skyShader() if sky == nil then sky = compile("sky", M.SKY) or false end; return sky or nil end
local function screenQuad()
  if quad then return quad end
  quad = love.graphics.newMesh({ { 0, 0, 0, 0 }, { 1, 0, 1, 0 }, { 1, 1, 1, 1 }, { 0, 1, 0, 1 } }, "fan", "static")
  return quad
end
-- s = { camR, camU, camF, fov, aspect, eye, sunDir, zenith, horizon, sunCol, cloudLit, cloudDark, cloudY, cloudK, night, desert, octaves, time, sandA, sandB, cirrus }
function M.drawSky(s, w, h)
  local sh = M.skyShader()
  local g = love.graphics
  if not sh then g.clear(s.horizon[1], s.horizon[2], s.horizon[3], 1); return end
  g.setShader(sh)
  local tf = math.tan(math.rad(s.fov) / 2)
  sh:send("camR", s.camR); sh:send("camU", s.camU); sh:send("camF", s.camF); sh:send("tanFov", { tf * s.aspect, tf })
  sh:send("eye", s.eye); sh:send("sunDir", s.sunDir or { 0, -1, 0 }); sh:send("zenith", s.zenith); sh:send("horizon", s.horizon)
  sh:send("sunCol", s.sunCol); sh:send("cloudLit", s.cloudLit or { 1, 1, 1 }); sh:send("cloudDark", s.cloudDark or { 0.5, 0.55, 0.7 })
  sh:send("cloudY", s.cloudY or 0); sh:send("cloudK", s.cloudK or 0.0012); sh:send("time", s.time or 0)
  sh:send("night", s.night or 0); sh:send("desert", s.desert or 0); sh:send("octaves", s.octaves or 5)
  sh:send("sandA", s.sandA or { 0.95, 0.72, 0.45 }); sh:send("sandB", s.sandB or { 0.45, 0.28, 0.2 }); sh:send("cirrus", s.cirrus or 0.6)
  g.setColor(1, 1, 1, 1)
  g.draw(screenQuad(), 0, 0, 0, w, h)
  g.setShader()
end

-- ==== FX: particles and ribbons ===============================================================================
M.FX = [[
varying vec2 vUV; varying vec4 vC;
#ifdef VERTEX
uniform mat4 viewProj; uniform float flipY;
vec4 position(mat4 tp, vec4 vp) { vUV = VertexTexCoord.xy; vC = VertexColor; vec4 p = viewProj * vec4(vp.xyz, 1.0); p.y *= flipY; return p; }
#endif
#ifdef PIXEL
uniform float ribbon;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  float a;
  if (ribbon > 0.5) { float x = vUV.y * 2.0 - 1.0; a = (1.0 - x * x) * (1.0 - x * x) * vUV.x; }
  else { vec2 q = vUV * 2.0 - 1.0; float r = dot(q, q); a = max(0.0, 1.0 - r); a = a * a; if (vUV.x > 1.5) a = 1.0; }
  return vec4(vC.rgb, vC.a * a);
}
#endif
]]
M.FX_FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local fxsh
function M.fxShader() if fxsh == nil then fxsh = compile("fx", M.FX) or false end; return fxsh or nil end

-- a particle pool: p = { pos, vel, life, age, size, grow, col = {r,g,b,a}, add = bool, drag, grav, spin? }
function M.pool(cap) return { list = {}, cap = cap or 1200 } end
function M.emit(pool, p)
  if #pool.list >= pool.cap then return nil end
  p.age = 0
  pool.list[#pool.list + 1] = p
  return p
end
function M.step(pool, dt)
  -- cpsalv4: compacted in place (was a new `keep` table every frame: per-frame garbage on the field's SKYFALL draw)
  local list, w = pool.list, 0
  local n = #list
  for i = 1, n do
    local p = list[i]
    p.age = p.age + dt
    if p.age < p.life then
      local dr = math.exp(-(p.drag or 0) * dt)
      p.vel[1], p.vel[2], p.vel[3] = p.vel[1] * dr, (p.vel[2] - (p.grav or 0) * dt) * dr, p.vel[3] * dr
      p.pos[1], p.pos[2], p.pos[3] = p.pos[1] + p.vel[1] * dt, p.pos[2] + p.vel[2] * dt, p.pos[3] + p.vel[3] * dt
      w = w + 1
      list[w] = p
    end
  end
  for i = w + 1, n do list[i] = nil end
end
local function pushQuad(v, c, r, u, s, col, a)
  local rx, ry, rz, ux, uy, uz = r[1] * s, r[2] * s, r[3] * s, u[1] * s, u[2] * s, u[3] * s
  local p1 = { c[1] - rx - ux, c[2] - ry - uy, c[3] - rz - uz, 0, 0, col[1], col[2], col[3], a }
  local p2 = { c[1] + rx - ux, c[2] + ry - uy, c[3] + rz - uz, 1, 0, col[1], col[2], col[3], a }
  local p3 = { c[1] + rx + ux, c[2] + ry + uy, c[3] + rz + uz, 1, 1, col[1], col[2], col[3], a }
  local p4 = { c[1] - rx + ux, c[2] - ry + uy, c[3] - rz + uz, 0, 1, col[1], col[2], col[3], a }
  v[#v + 1] = p1; v[#v + 1] = p2; v[#v + 1] = p3; v[#v + 1] = p1; v[#v + 1] = p3; v[#v + 1] = p4
end
-- cpsalv4: drawPool reuses its vertex tables and two streaming meshes (was: 4 new tables per particle + two new meshes per
-- frame - the SKYFALL field's GC spikes). Same vertices, same order, same blend passes.
local FXV = { a = { arr = {}, store = {}, mesh = nil, cap = 0 }, b = { arr = {}, store = {}, mesh = nil, cap = 0 } }
local function putV(B, i, x, y, z, tu, tv, col, a)
  local t = B.store[i]
  if not t then t = {}; B.store[i] = t end
  t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9] = x, y, z, tu, tv, col[1], col[2], col[3], a
  B.arr[i] = t
end
local function putQuad(B, n, c, r, u, s, col, a)
  local rx, ry, rz, ux, uy, uz = r[1] * s, r[2] * s, r[3] * s, u[1] * s, u[2] * s, u[3] * s
  local x1, y1, z1 = c[1] - rx - ux, c[2] - ry - uy, c[3] - rz - uz
  local x2, y2, z2 = c[1] + rx - ux, c[2] + ry - uy, c[3] + rz - uz
  local x3, y3, z3 = c[1] + rx + ux, c[2] + ry + uy, c[3] + rz + uz
  local x4, y4, z4 = c[1] - rx + ux, c[2] - ry + uy, c[3] - rz + uz
  putV(B, n + 1, x1, y1, z1, 0, 0, col, a); putV(B, n + 2, x2, y2, z2, 1, 0, col, a); putV(B, n + 3, x3, y3, z3, 1, 1, col, a)
  putV(B, n + 4, x1, y1, z1, 0, 0, col, a); putV(B, n + 5, x3, y3, z3, 1, 1, col, a); putV(B, n + 6, x4, y4, z4, 0, 1, col, a)
  return n + 6
end
local function flushFx(B, n, mode)
  local arr = B.arr
  for i = n + 1, #arr do arr[i] = nil end
  if n == 0 then return end
  if not B.mesh or n > B.cap then
    if B.mesh then B.mesh:release() end
    B.cap = math.max(n, B.cap * 2, 600)
    B.mesh = love.graphics.newMesh(M.FX_FORMAT, B.cap, "triangles", "stream")
  end
  B.mesh:setVertices(arr)
  B.mesh:setDrawRange(1, n)
  love.graphics.setBlendMode(mode)
  love.graphics.draw(B.mesh)
end
local SR, SU = { 0, 0, 0 }, { 0, 0, 0 }
-- draw the pool's particles (two batches: alpha then additive), camera right / up given
function M.drawPool(pool, vp, camR, camU, eye)
  local sh = M.fxShader()
  if not sh or #pool.list == 0 then return 0 end
  if pool.field and eye and require("src.colosseum.plus.fx.FieldFx").pool(pool, vp, camR, camU, eye) then return #pool.list end -- cpfxp3: a scene that asks for the field's own dust and sparks (mine/MineCine8)
  local g = love.graphics
  local na, nb = 0, 0
  local A, Bb = FXV.a, FXV.b
  for _, p in ipairs(pool.list) do
    local k = p.age / p.life
    local fade = (p.fadeIn and min(1, p.age / p.fadeIn) or 1) * (1 - k * k)
    local s = p.size * (1 + (p.grow or 0) * k)
    local r, u = camR, camU
    if p.spin then
      local a = p.spin * p.age; local ca, sa = cos(a), sin(a)
      SR[1], SR[2], SR[3] = camR[1] * ca + camU[1] * sa, camR[2] * ca + camU[2] * sa, camR[3] * ca + camU[3] * sa
      SU[1], SU[2], SU[3] = camU[1] * ca - camR[1] * sa, camU[2] * ca - camR[2] * sa, camU[3] * ca - camR[3] * sa
      r, u = SR, SU
    end
    if p.stretch then -- a shard / spark stretched along its velocity
      local vel = Cam.norm(p.vel)
      r = Cam.scale(vel, p.stretch); u = Cam.norm(Cam.cross(vel, Cam.cross(camR, camU)))
    end
    local col = p.col
    if p.add then nb = putQuad(Bb, nb, p.pos, r, u, s, col, (col[4] or 1) * fade)
    else na = putQuad(A, na, p.pos, r, u, s, col, (col[4] or 1) * fade) end
  end
  g.setShader(sh)
  sendMat(sh, "viewProj", vp); sh:send("flipY", -1); sh:send("ribbon", 0)
  g.setDepthMode("lequal", false)
  flushFx(A, na, "alpha")
  flushFx(Bb, nb, "add")
  g.setBlendMode("alpha")
  g.setShader()
  M.stats.particles = #pool.list
  return #pool.list
end
-- a ribbon trail along pts (oldest first), facing the eye; width w, colour col; additive
function M.drawRibbon(pts, eye, vp, w, col, alpha)
  local sh = M.fxShader()
  if not sh or #pts < 2 then return end
  local v = {}
  local n = #pts
  for i = 1, n do
    local p = pts[i]
    local q = pts[min(n, i + 1)]
    local o = pts[max(1, i - 1)]
    local tg = Cam.norm(Cam.sub(q, o))
    local side = Cam.norm(Cam.cross(tg, Cam.sub(eye, p)))
    local k = (i - 1) / (n - 1)
    local ww = w * (0.25 + 0.75 * k)
    local a = (alpha or 1) * k
    v[#v + 1] = { p[1] - side[1] * ww, p[2] - side[2] * ww, p[3] - side[3] * ww, a, 0, col[1], col[2], col[3], 1 }
    v[#v + 1] = { p[1] + side[1] * ww, p[2] + side[2] * ww, p[3] + side[3] * ww, a, 1, col[1], col[2], col[3], 1 }
  end
  local g = love.graphics
  g.setShader(sh)
  sendMat(sh, "viewProj", vp); sh:send("flipY", -1); sh:send("ribbon", 1)
  g.setDepthMode("lequal", false)
  g.setBlendMode("add")
  local m = love.graphics.newMesh(M.FX_FORMAT, v, "strip", "stream")
  g.draw(m); m:release()
  g.setBlendMode("alpha")
  g.setShader()
end

-- ==== POST =======================================================================================================
M.BRIGHT = [[
uniform float thresh;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec3 c = Texel(tex, uv).rgb;
  float l = max(c.r, max(c.g, c.b));
  return vec4(c * smoothstep(thresh, thresh + 0.35, l), 1.0);
}
]]
M.BLUR = [[
uniform vec2 dir;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec3 s = Texel(tex, uv).rgb * 0.227;
  s += Texel(tex, uv + dir * 1.385).rgb * 0.316; s += Texel(tex, uv - dir * 1.385).rgb * 0.316;
  s += Texel(tex, uv + dir * 3.231).rgb * 0.070; s += Texel(tex, uv - dir * 3.231).rgb * 0.070;
  return vec4(s, 1.0);
}
]]
M.FINAL = [[
uniform Image bloom; uniform float bloomK; uniform vec3 lift; uniform vec3 gain; uniform float sat; uniform float vig;
uniform float grain; uniform float time; uniform float flash; uniform float fade; uniform float aberr;
uniform float invert; uniform float zblur; uniform vec2 zc; uniform vec2 mblur; // cpintro9: impact frame, crash-zoom / whip smear
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec2 cc = uv - 0.5;
  vec3 c;
  if (aberr > 0.0) { c = vec3(Texel(tex, uv + cc * aberr).r, Texel(tex, uv).g, Texel(tex, uv - cc * aberr).b); }
  else c = Texel(tex, uv).rgb;
  if (zblur > 0.0 || abs(mblur.x) + abs(mblur.y) > 0.0) { // cpintro9: 6 taps toward the zoom centre / along the pan
    vec3 acc = c;
    for (int i = 1; i <= 6; i++) { float f = float(i) / 6.0; acc += Texel(tex, uv - (uv - zc) * zblur * f - mblur * f).rgb; }
    c = acc / 7.0;
  }
  c += Texel(bloom, uv).rgb * bloomK;
  c = c * gain + lift * (1.0 - c);
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = mix(vec3(l), c, sat);
  c = c / (1.0 + c * 0.12) * 1.12; // a soft shoulder (no hard clip in the flashes)
  c *= 1.0 - vig * smoothstep(0.35, 0.85, length(cc * vec2(1.25, 1.0)));
  c += (hash(uv * 911.0 + time) - 0.5) * grain;
  c = mix(c, vec3(1.0), flash);
  if (invert > 0.0) { float li = dot(c, vec3(0.299, 0.587, 0.114)); c = mix(c, vec3(1.0) - mix(vec3(li), c, 0.35) * 1.15, invert); } // cpintro9: the inverted impact frame (mostly mono, punchy)
  c *= 1.0 - fade;
  return vec4(c, 1.0);
}
]]
local bright, blur, final
function M.post(scene, P, grade)
  local g = love.graphics
  bright = bright == nil and (compile("bright", M.BRIGHT) or false) or bright
  blur = blur == nil and (compile("blur", M.BLUR) or false) or blur
  final = final == nil and (compile("final", M.FINAL) or false) or final
  local w, h = scene:getDimensions()
  local bw, bh = max(8, floor(w / 4)), max(8, floor(h / 4))
  if not (P.b1 and P.b1:getWidth() == bw and P.b1:getHeight() == bh) then
    if P.b1 then P.b1:release(); P.b2:release() end
    P.b1, P.b2 = g.newCanvas(bw, bh), g.newCanvas(bw, bh)
    P.b1:setFilter("linear", "linear"); P.b2:setFilter("linear", "linear")
  end
  g.push("all")
  g.setDepthMode()
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  if bright and blur then
    g.setCanvas(P.b1); g.clear(0, 0, 0, 1)
    g.setShader(bright); bright:send("thresh", grade.thresh or 0.75)
    g.draw(scene, 0, 0, 0, bw / w, bh / h)
    for _ = 1, 2 do
      g.setCanvas(P.b2); g.setShader(blur); blur:send("dir", { 1 / bw, 0 }); g.draw(P.b1)
      g.setCanvas(P.b1); blur:send("dir", { 0, 1 / bh }); g.draw(P.b2)
    end
  end
  g.pop()
  return P.b1
end
-- the final image onto the screen rect (x, y, sw, sh); grade = { bloom, lift, gain, sat, vig, grain, flash, fade, aberr, time }
function M.final(scene, bloomTex, grade, x, y, sw, sh)
  local g = love.graphics
  if not final then g.setColor(1, 1, 1, 1); g.draw(scene, x, y, 0, sw / scene:getWidth(), sh / scene:getHeight()); return end
  g.setShader(final)
  final:send("bloom", bloomTex or scene); final:send("bloomK", bloomTex and (grade.bloom or 0.8) or 0)
  final:send("lift", grade.lift or { 0, 0, 0 }); final:send("gain", grade.gain or { 1, 1, 1 }); final:send("sat", grade.sat or 1)
  final:send("vig", grade.vig or 0.45); final:send("grain", grade.grain or 0.025); final:send("time", grade.time or 0)
  final:send("flash", grade.flash or 0); final:send("fade", grade.fade or 0); final:send("aberr", grade.aberr or 0)
  -- cpintro9 (one pcall each: a shader compiler may strip an unused uniform)
  pcall(final.send, final, "invert", grade.invert or 0); pcall(final.send, final, "zblur", grade.zblur or 0)
  pcall(final.send, final, "zc", grade.zc or { 0.5, 0.5 }); pcall(final.send, final, "mblur", grade.mblur or { 0, 0 })
  g.setColor(1, 1, 1, 1)
  g.draw(scene, x, y, 0, sw / scene:getWidth(), sh / scene:getHeight())
  g.setShader()
end

return M
