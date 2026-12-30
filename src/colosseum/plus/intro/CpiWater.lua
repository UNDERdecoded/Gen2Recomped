-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC: REAL WATER for the beast shots (cpintro7; first user: 1.4c SUICUNE, THE MIST LAKE -
-- "Suicune reads poorly - low contrast against grey mist and flat water"). A planar mirror without render targets
-- (phones: no extra canvas, no second scene pass):
--   1. base   (in S.set, first, depth write off): the water disc shaded with the SKY's reflection along the rippled
--             normal - the gradient, the sun's glint path and the reflection of one glow (Suicune's aura);
--   2. mirror (in S.set): the land / props drawn again through M.MIRROR (y -> -y) with a copy of CpiGfx's LIT shader
--             that keeps only what lands below the surface (the real land is drawn with clipY = 0, so the lake bed
--             never hides a reflection); the beast's own reflection is an actor drawn upside down (up = -y);
--   3. surface (in S.glass, translucent): the deep colour weighted by (1 - Fresnel) over the mirror image, ripple
--             highlights, the glints again, ring ripples from up to 4 points (a paw, a geyser, a buoy) with foam crests.
-- Original code. -- cpintro7

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local M = {}
local sin, cos, pi = math.sin, math.cos, math.pi

M.MIRROR = { 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }

M.WATER = [[
varying vec3 vW;
#ifdef VERTEX
uniform mat4 viewProj; uniform float flipY;
vec4 position(mat4 tp, vec4 vp) {
  vW = vp.xyz;
  vec4 p = viewProj * vec4(vp.xyz, 1.0); p.y *= flipY; return p;
}
#endif
#ifdef PIXEL
uniform vec3 eye; uniform vec3 sunDir; uniform vec3 sunCol; uniform vec3 zenith; uniform vec3 horizon; uniform vec3 deep;
uniform vec3 fogCol; uniform float fogDen; uniform float time; uniform float mode; uniform float alphaK; uniform float detail;
uniform vec3 rings[4]; uniform float ringAmp[4]; uniform vec3 glowPos; uniform vec3 glowCol; uniform float ice;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
vec2 wave(vec2 p, vec2 d, float k, float sp, float a) { float c = cos(dot(p, d) * k + time * sp) * a * k; return d * c; }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec2 p = vW.xz;
  float dist = length(eye - vW);
  float fade = exp(-dist * 0.004); // far ripples flatten (no aliasing at the horizon)
  vec2 s = wave(p, vec2(0.8, 0.6), 0.11, 1.3, 0.35) + wave(p, vec2(-0.5, 0.86), 0.17, 1.9, 0.22)
         + wave(p, vec2(0.96, -0.28), 0.29, 2.6, 0.12) + wave(p, vec2(-0.2, -0.98), 0.47, 3.4, 0.06);
  if (detail > 0.5) {
    vec2 q = p * 0.35 + vec2(time * 0.21, time * 0.13);
    float h0 = vn(q), hx = vn(q + vec2(0.07, 0.0)), hz = vn(q + vec2(0.0, 0.07));
    s += vec2(hx - h0, hz - h0) * 9.0 * 0.35;
  }
  float foam = 0.0;
  for (int i = 0; i < 4; i++) {
    vec2 dp = p - rings[i].xy; float d = length(dp) + 0.001;
    float age = rings[i].z; float r = age * 16.0;
    float band = exp(-pow((d - r) / (2.0 + age * 2.0), 2.0)) * ringAmp[i] * exp(-age * 0.9);
    s += (dp / d) * band * cos((d - r) * 1.4) * 1.4;
    foam += band * max(0.0, sin((d - r) * 1.4)) * 0.6;
  }
  s *= fade * (1.0 - ice * 0.85);
  vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
  vec3 v = normalize(eye - vW);
  vec3 r = reflect(-v, n);
  if (r.y < 0.02) r.y = 0.02;
  vec3 L = -sunDir;
  float sd = max(dot(r, L), 0.0);
  vec3 sky = mix(horizon, zenith, pow(r.y, 0.55));
  vec3 glint = sunCol * (pow(sd, 900.0) * 6.0 + pow(sd, 60.0) * 0.5);
  vec3 tg = glowPos - vW; float gl = max(dot(r, normalize(tg)), 0.0);
  vec3 aura = glowCol * (pow(gl, 120.0) * 2.5 + pow(gl, 12.0) * 0.25) / (1.0 + dot(tg, tg) * 0.0004);
  float F = 0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
  vec3 iceCol = vec3(0.78, 0.9, 0.97);
  vec3 col; float a;
  if (mode < 0.5) {
    col = sky + glint + aura;
    a = 1.0;
  } else {
    // the surface over the mirror image: the lake's own deep colour where the eye looks down into it, the glints and
    // the aura on top, foam on the ring crests; ice (the stasis field) turns it pale and opaque
    col = deep * (0.55 + 0.45 * max(dot(n, L), 0.0)) + glint * 0.8 + aura * 0.8 + vec3(0.85, 0.95, 1.0) * foam;
    a = clamp((1.0 - F) * alphaK + foam * 0.5 + (pow(sd, 60.0) * 0.4), 0.0, 1.0);
    col = mix(col, iceCol * (0.7 + 0.3 * max(dot(n, L), 0.0)) + glint * 0.3, ice);
    a = mix(a, 0.92, ice);
  }
  float f = 1.0 - exp(-fogDen * dist);
  col = mix(col, fogCol, clamp(f, 0.0, 1.0));
  return vec4(col, a);
}
#endif
]]

local compiled, mirrorSh
local function compile(name, src)
  local ok, sh = pcall(love.graphics.newShader, src)
  if not ok then print("cpintro7 " .. name .. " shader: " .. tostring(sh)); Gfx.stats.shaderFails = (Gfx.stats.shaderFails or 0) + 1; return false end
  return sh
end
function M.shader() if compiled == nil then compiled = compile("water", M.WATER) end; return compiled or nil end
-- the mirror copy of the LIT shader: keeps what lands below the surface (clipY) instead of what is above it
function M.mirrorShader()
  if mirrorSh == nil then
    local src, n = Gfx.LIT:gsub("if %(vW%.y < clipY%) discard;", "if (vW.y > clipY) discard;")
    mirrorSh = n == 1 and compile("mirror", src) or false
  end
  return mirrorSh or nil
end

-- the water disc: rings of quads (dense near the centre), radius R, at y = 0
function M.disc(R, low)
  local g = Gfx.geo()
  local nr, ns = low and 10 or 18, low and 32 or 64
  local col, nrm = { 0, 0, 0 }, { 0, 1, 0 }
  local function rad(i) local u = i / nr; return R * u * u end
  for i = 0, nr - 1 do
    local r0, r1 = rad(i), rad(i + 1)
    for j = 0, ns - 1 do
      local a0, a1 = j / ns * 2 * pi, (j + 1) / ns * 2 * pi
      local p00, p10 = { cos(a0) * r0, 0, sin(a0) * r0 }, { cos(a1) * r0, 0, sin(a1) * r0 }
      local p01, p11 = { cos(a0) * r1, 0, sin(a0) * r1 }, { cos(a1) * r1, 0, sin(a1) * r1 }
      g:tri(p00, p01, p11, col, 0, nrm); if i > 0 then g:tri(p00, p11, p10, col, 0, nrm) end
    end
  end
  return g:mesh()
end

-- w = { mesh, env, sky, time, deep, rings = {{x,z,age,amp}...}, glowPos, glowCol, alphaK, low, ice }
local function send(sh, w, mode)
  local env, sky = w.env, w.sky
  Gfx.sendMat(sh, "viewProj", env.vp); sh:send("flipY", env.flipY or -1)
  sh:send("eye", env.eye); sh:send("sunDir", sky.sunDir or env.sunDir or { 0, -1, 0 }); sh:send("sunCol", sky.sunCol or { 1, 1, 1 })
  sh:send("zenith", sky.zenith); sh:send("horizon", sky.horizon); sh:send("deep", w.deep or { 0.03, 0.08, 0.1 })
  sh:send("fogCol", env.fogCol or { 0, 0, 0 }); sh:send("fogDen", env.fogDen or 0); sh:send("time", w.time or 0)
  sh:send("mode", mode); sh:send("alphaK", w.alphaK or 0.8); sh:send("detail", w.low and 0 or 1); sh:send("ice", w.ice or 0)
  local rp, ra = {}, {}
  for i = 1, 4 do local q = w.rings and w.rings[i]; rp[i] = q and { q[1], q[2], q[3] } or { 0, 0, 99 }; ra[i] = q and q[4] or 0 end
  sh:send("rings", unpack(rp)); sh:send("ringAmp", unpack(ra))
  sh:send("glowPos", w.glowPos or { 0, -999, 0 }); sh:send("glowCol", w.glowCol or { 0, 0, 0 })
end
local function draw(w, mode)
  local sh = M.shader()
  if not (sh and w.mesh) then return false end
  local g = love.graphics
  local prev = g.getShader()
  g.setShader(sh)
  send(sh, w, mode)
  g.setColor(1, 1, 1, 1)
  g.draw(w.mesh)
  g.setShader(prev)
  return true
end
-- 1. the base (call first in S.set): opaque sky reflection, no depth written (everything after draws over it)
function M.base(w)
  local g = love.graphics
  local dm, dw = g.getDepthMode()
  g.setDepthMode("lequal", false)
  draw(w, 0)
  g.setDepthMode(dm, dw)
end
-- 3. the surface (call in S.glass)
function M.surface(w) draw(w, 1) end

-- 2. the mirror: draw(fn) runs fn(lit) with lit(mesh, model, alpha, emit, tint) going through the mirror shader;
--    restores R's own lit shader afterwards
function M.mirror(R, env, fn)
  local sh = M.mirrorShader()
  if not sh then return end
  local g = love.graphics
  g.setShader(sh)
  Gfx.sendMat(sh, "viewProj", env.vp); sh:send("flipY", env.flipY or -1)
  sh:send("sunDir", env.sunDir or { 0, 1, 0 }); sh:send("sunCol", env.sunCol or { 1, 1, 1 })
  sh:send("ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); sh:send("ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
  sh:send("eye", env.eye or { 0, 0, 0 }); sh:send("fogCol", env.fogCol or { 0, 0, 0 }); sh:send("fogDen", env.fogDen or 0)
  local pp, pc = {}, {}
  for i = 1, 4 do
    local q = env.points and env.points[i]
    pp[i] = q and { q[1][1], -q[1][2], q[1][3] } or { 0, -9999, 0 } -- the lights mirrored too
    pc[i] = q and q[2] or { 0, 0, 0 }
  end
  sh:send("pPos", unpack(pp)); sh:send("pCol", unpack(pc))
  sh:send("alphaMul", 1); sh:send("emitMul", 1); sh:send("clipY", 0.02)
  local function lit(mesh, model, alpha, emit, tint)
    Gfx.drawLit(sh, mesh, Cam.mul4(M.MIRROR, model or Gfx.IDENT), alpha, emit, tint)
  end
  pcall(fn, lit)
  g.setShader(R.litSh)
end

-- the beast's reflection as an actor spec: the same clip / phase, upside down at the surface (a 180 degree turn round
-- its own forward axis: a mirror plus a left-right swap, which a side-on beast never shows), darker
function M.reflectSpec(spec, k)
  local r = {}
  for key, v in pairs(spec) do r[key] = v end
  r.pos = { spec.pos[1], -(spec.pos[2] or 0), spec.pos[3] }
  local u = spec.up or { 0, 1, 0 }
  r.up = { u[1], -u[2], u[3] } -- cpintro9: mirrors the action layer's lean too
  local l = spec.light or { 1, 1, 1 }
  k = k or 0.6
  r.light = { l[1] * k, l[2] * k, l[3] * k * 1.05 }
  r.reflection = true
  return r
end

return M
