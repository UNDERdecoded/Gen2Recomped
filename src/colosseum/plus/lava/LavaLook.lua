-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 1: THE DEEP LAVA CAVERN's moving parts, drawn (LQ04, COLOSSEUM_PLUS.md 22). The rooms' rock,
-- floors and pieces are the disc's by reference (Mt. Battle's magma cavern D2_magma_1, the Cipher lab's panels, the Under
-- kit); the lava, falls, glow, embers and haze are town/TownFx's; this module adds, as ORIGINAL geometry and shaders:
--   * CRUST PLATES on the rift's river (lava.crusts): dark cooling crust with glowing cracks; the cracks flare in the
--     warning second, the plate sinks and fades as it melts, and hardens again;
--   * the SLUICE CHANNELS' crust (lava.channels): a channel the flow has left darkens and crusts over (its glow fading
--     out over its `cool` seconds); a channel the flow runs in shows the lava;
--   * SLUICE GATES (lava.gates = { { id, x, z, f, w, h, var } }): a riveted steel gate in a frame, up / down by its var;
--   * VALVES (lava.valves = { { id, x, z, f, line = "A" } }): a red hand-wheel on a stand with a gauge face whose needle
--     shows the line's reading (LavaRules.pressure);
--   * HEAT CONDUITS (lava.conduits = { { pts, r, lit = <cond> } }): the remnant's drain pipes, violet with Shadow energy
--     pulsing along them toward the lab - gold once `lit` holds (the relay re-tuned);
--   * GLOWING CRACKS (lava.cracks = { { pts = { {x, z}, ... }, w } }) in the floor, and soft additive GLOWS
--     (lava.glows = { { x, y, z, r, c = { r, g, b }, when } });
--   * the HEAT METER (lava.heat): a gauge on the screen while Wes is in a hot hall, the lead's rate beside it, a red
--     flash when the heat drives him back.
-- Hooked from LightField.install (LIGHT line): LegendLook.draw3d / drawScreen wrapped once (no shared file edited).

local Rules = require("src.colosseum.plus.lava.LavaRules")

local M = {}
M.stats = { draws = 0, crusts = 0, channels = 0, conduits = 0, hud = 0, drawMs = 0 }
local sin, cos, sqrt, min, max, abs, floor, pi = math.sin, math.cos, math.sqrt, math.min, math.max, math.abs, math.floor, math.pi

local function LF() return package.loaded["src.colosseum.plus.lava.LavaField"] end

-- ---- pure geometry (tests) -----------------------------------------------------------------------------------------
local function quad(v, a, b, c, d)
  v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c
  v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d
end
M.quad = quad
-- a slab over a rect: its top at y, its sides down `depth`; colour r g b a per vertex (r = glow, g = shade, a = alpha)
function M.slabVerts(v, r, y, depth, glow, alpha, inset)
  inset = inset or 0
  local x0, z0, x1, z1 = min(r[1], r[3]) + inset, min(r[2], r[4]) + inset, max(r[1], r[3]) - inset, max(r[2], r[4]) - inset
  if x1 <= x0 or z1 <= z0 then return v end
  local nx, nz = max(1, math.ceil((x1 - x0) / 40)), max(1, math.ceil((z1 - z0) / 40))
  for i = 0, nx - 1 do
    for j = 0, nz - 1 do
      local ax, bx = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx
      local az, bz = z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz
      quad(v, { ax, y, az, ax, az, glow, 1, 0, alpha }, { bx, y, az, bx, az, glow, 1, 0, alpha }, { bx, y, bz, bx, bz, glow, 1, 0, alpha }, { ax, y, bz, ax, bz, glow, 1, 0, alpha })
    end
  end
  local yb = y - (depth or 4)
  local sh = 0.62
  quad(v, { x0, y, z1, x0, 0, glow, sh, 0, alpha }, { x1, y, z1, x1, 0, glow, sh, 0, alpha }, { x1, yb, z1, x1, 4, glow, sh, 0, alpha }, { x0, yb, z1, x0, 4, glow, sh, 0, alpha })
  quad(v, { x1, y, z0, x1, 0, glow, sh * 0.8, 0, alpha }, { x0, y, z0, x0, 0, glow, sh * 0.8, 0, alpha }, { x0, yb, z0, x0, 4, glow, sh * 0.8, 0, alpha }, { x1, yb, z0, x1, 4, glow, sh * 0.8, 0, alpha })
  quad(v, { x0, y, z0, z0, 0, glow, sh * 0.9, 0, alpha }, { x0, y, z1, z1, 0, glow, sh * 0.9, 0, alpha }, { x0, yb, z1, z1, 4, glow, sh * 0.9, 0, alpha }, { x0, yb, z0, z0, 4, glow, sh * 0.9, 0, alpha })
  quad(v, { x1, y, z1, z1, 0, glow, sh * 0.9, 0, alpha }, { x1, y, z0, z0, 0, glow, sh * 0.9, 0, alpha }, { x1, yb, z0, z0, 4, glow, sh * 0.9, 0, alpha }, { x1, yb, z1, z1, 4, glow, sh * 0.9, 0, alpha })
  return v
end
-- a solid box (lit by face): { x0, y0, z0, x1, y1, z1 }, colour c = { r, g, b }, rotated by f (deg) about (cx, cz)
function M.boxVerts(v, b, c, f, cx, cz)
  local a = math.rad(f or 0)
  local ca, sa = cos(a), sin(a)
  local function P(x, y, z)
    local dx, dz = x - (cx or 0), z - (cz or 0)
    return (cx or 0) + dx * ca + dz * sa, y, (cz or 0) - dx * sa + dz * ca
  end
  local function face(p1, p2, p3, p4, k)
    local q = {}
    for i, pp in ipairs({ p1, p2, p3, p4 }) do local x, y, z = P(pp[1], pp[2], pp[3]); q[i] = { x, y, z, 0, 0, c[1] * k, c[2] * k, c[3] * k, c[4] or 1 } end
    quad(v, q[1], q[2], q[3], q[4])
  end
  local x0, y0, z0, x1, y1, z1 = b[1], b[2], b[3], b[4], b[5], b[6]
  face({ x0, y1, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x0, y1, z1 }, 1.0)   -- top
  face({ x0, y1, z1 }, { x1, y1, z1 }, { x1, y0, z1 }, { x0, y0, z1 }, 0.78)  -- front (+z, the camera)
  face({ x1, y1, z0 }, { x0, y1, z0 }, { x0, y0, z0 }, { x1, y0, z0 }, 0.5)   -- back
  face({ x0, y1, z0 }, { x0, y1, z1 }, { x0, y0, z1 }, { x0, y0, z0 }, 0.64)  -- west
  face({ x1, y1, z1 }, { x1, y1, z0 }, { x1, y0, z0 }, { x1, y0, z1 }, 0.64)  -- east
  return v
end
-- a tube along a polyline (n sides), colour per vertex; u along the tube (for the pulse), v round it
function M.tubeVerts(v, pts, r, c, sides)
  sides = sides or 8
  local L = 0
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local len = sqrt(dx * dx + dy * dy + dz * dz)
    if len > 1e-6 then
      local tx, ty, tz = dx / len, dy / len, dz / len
      -- a frame round the segment
      local ux, uy, uz = 0, 1, 0
      if abs(ty) > 0.9 then ux, uy, uz = 1, 0, 0 end
      local nx, ny, nz = ty * uz - tz * uy, tz * ux - tx * uz, tx * uy - ty * ux
      local nl = sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / nl, ny / nl, nz / nl
      local bx, by, bz = ty * nz - tz * ny, tz * nx - tx * nz, tx * ny - ty * nx
      for s = 0, sides - 1 do
        local a0, a1 = s / sides * 2 * pi, (s + 1) / sides * 2 * pi
        local function ring(p, ang, u)
          local cx, cy = cos(ang), sin(ang)
          local ox, oy, oz = (nx * cx + bx * cy) * r, (ny * cx + by * cy) * r, (nz * cx + bz * cy) * r
          local lit = 0.55 + 0.45 * max(0, oy / r)
          return { p[1] + ox, p[2] + oy, p[3] + oz, u, ang / (2 * pi), c[1] * lit, c[2] * lit, c[3] * lit, c[4] or 1 }
        end
        quad(v, ring(a, a0, L), ring(b, a0, L + len), ring(b, a1, L + len), ring(a, a1, L))
      end
      L = L + len
    end
  end
  return v, L
end

-- ---- shaders ------------------------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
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
-- the CRUST: dark basalt with ropy wrinkles (noise), glowing cracks whose heat comes from the vertex colour's r
local SH_CRUST = VS .. [[
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform vec3 amb;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float glow = color.r;
    float shade = color.g;
    vec2 q = vWorld.xz / 60.0;
    float n1 = Texel(noiseTex, q).r;
    float n2 = Texel(noiseTex, q * 3.1 + vec2(0.3, 0.7)).r;
    float n3 = Texel(noiseTex, q * 7.3 + vec2(0.11, 0.53)).r;
    vec2 g = vWorld.xz / 9.0 + vec2(n1 - 0.5, n2 - 0.5) * 1.2;
    vec2 ig = floor(g); vec2 fg = fract(g);
    float f1 = 8.0; float f2 = 8.0;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 o = vec2(float(i), float(j));
        vec2 r = h2(ig + o);
        float d = length(o + r - fg);
        if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
    float crack = 1.0 - smoothstep(0.02, 0.09 + glow * 0.08, f2 - f1);
    vec3 rock = mix(vec3(0.075, 0.06, 0.058), vec3(0.17, 0.12, 0.10), n2 * 0.7 + n3 * 0.3);
    rock *= (0.75 + 0.5 * n1) * shade;
    rock = rock * (amb * 1.4 + vec3(0.25, 0.16, 0.12));
    float pulse = 0.8 + 0.2 * sin(t * 3.0 + n1 * 9.0);
    float heat = 0.18 + glow * 0.95;
    vec3 c = rock + vec3(1.0, 0.38, 0.07) * crack * heat * pulse;
    c = mix(c, vec3(1.0, 0.55, 0.15), glow * glow * 0.35 * (0.6 + 0.4 * n2));
    return vec4(c, color.a);
}
#endif
]]
-- lit vertex colour (steel, wheels, gauges); alpha < 1 marks EMISSIVE colour (not darkened by the ambient)
local CUT = require("src.colosseum.plus.polish.CutAway1") -- townfit6: the hole round Wes (opened by deeplab/DeepLook for its shutters)
local SH_SOLID = VS .. [[
#ifdef PIXEL
]] .. CUT.DECL .. [[
uniform vec3 amb;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
]] .. CUT.HIT .. [[
    vec3 lit = color.rgb * (amb * 1.3 + vec3(0.30, 0.22, 0.18));
    vec3 c = mix(color.rgb, lit, step(0.999, color.a));
    return vec4(c, 1.0);
}
#endif
]]
-- the conduits: vertex colour = the pipe's light; uv.x = distance along it (u) -> pulses running toward the lab
local SH_PIPE = VS .. [[
#ifdef PIXEL
uniform float t;
uniform float speed;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float k = fract(uv.x / 46.0 - t * speed);
    float pulse = smoothstep(0.0, 0.12, k) * smoothstep(0.42, 0.12, k);
    float band = 0.55 + 0.45 * sin(uv.y * 6.2831 * 2.0);
    vec3 c = color.rgb * (0.45 + 0.25 * band) + color.rgb * pulse * 1.1;
    return vec4(c, 1.0);
}
#endif
]]
local SH_ADD = VS .. [[
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    if (c.a < 0.004) discard;
    return c;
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
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end
local imgs = {}
local function hash(x, y, s) local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
local function noiseImage()
  if imgs.noise then return imgs.noise end
  local N = 128
  local d = love.image.newImageData(N, N)
  local function vn(x, y, per)
    local x0, y0 = floor(x), floor(y)
    local fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    local function h(a, b) return hash(a % per, b % per, 5) end
    local a, b, c, e = h(x0, y0), h(x0 + 1, y0), h(x0, y0 + 1), h(x0 + 1, y0 + 1)
    return a + (b - a) * fx + (c - a) * fy + (a - b - c + e) * fx * fy
  end
  d:mapPixel(function(x, y)
    local v = vn(x / 16, y / 16, 8) * 0.55 + vn(x / 8, y / 8, 16) * 0.3 + vn(x / 4, y / 4, 32) * 0.15
    return v, v, v, 1
  end)
  imgs.noise = love.graphics.newImage(d)
  imgs.noise:setWrap("repeat", "repeat")
  imgs.noise:setFilter("linear", "linear")
  return imgs.noise
end
local function puff()
  if imgs.puff then return imgs.puff end
  local d = love.image.newImageData(64, 64)
  d:mapPixel(function(x, y) local dx, dy = (x + 0.5) / 32 - 1, (y + 0.5) / 32 - 1; local r = sqrt(dx * dx + dy * dy); local a = max(0, 1 - r); return 1, 1, 1, a * a end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end

local stream, streamN
local function drawVerts(v, tex)
  if #v == 0 then return end
  if not stream or streamN < #v then
    if stream then pcall(stream.release, stream) end
    streamN = max(#v, 4096)
    stream = love.graphics.newMesh(FMT, streamN, "triangles", "stream")
  end
  stream:setVertices(v, 1, #v)
  stream:setDrawRange(1, #v)
  stream:setTexture(tex)
  love.graphics.draw(stream)
end

local function store()
  local LFl = package.loaded["src.colosseum.plus.light.LightField"]
  local s = LFl and LFl.session
  return s and s.store, s
end
local function test(c) local st = store(); if not st then return c == nil end; return Rules.test(c, st) end

local function ambOf(st)
  local light = st and st.light or {}
  local Ls = light.lights or {}
  local a = Ls.amb or { 0.4, 0.35, 0.33 }
  return { a[1], a[2], a[3] }
end

-- ---- the 3D pass ------------------------------------------------------------------------------------------------------
M.FADE = {}
function M.draw3d(st, f, vp, view)
  if M.OFF then return end
  local L = LF()
  local s = L and L.state
  local lv = L and L.def(f)
  if not (lv and s and s.f == f) then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local t = s.t
  local amb = ambOf(st)
  -- groudon2: the lava's light on the rock and the floor (plus/lava/LavaGlow: an additive pass, built once per room)
  do local okG, eG = pcall(require("src.colosseum.plus.lava.LavaGlow").draw3d, st, f, vp, t); if not okG then M.lastError = "glow: " .. tostring(eG) end end
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  -- the crust: plates + crusted channels
  local cs = shader("crust", SH_CRUST)
  if cs then
    local v = {}
    local nC = 0
    for _, c in ipairs(lv.arcs and {} or lv.crusts or {}) do -- (groudon2: a room's `arcs` plates are steel grates, drawn below)
      local state, left = Rules.crustState(c, t)
      local glow, alpha, y = 0.05, 1, (c.y or 0) + 0.7
      if state == "warn" then glow = 0.5 + 0.5 * (0.5 + 0.5 * sin(t * 14)); y = y - (1 - min(1, left / (c.warn or 1.2))) * 1.2 end
      if state == "molten" then
        local period, solid = c.period or 6, c.solid or (c.period or 6) * 0.6
        local into = (period - solid) - left
        alpha = max(0, 1 - into / 0.45)
        glow = 1
        y = y - 2.5 - into * 4
        -- hardening again just before its turn: the crust grows back over the last 0.5 s
        if left < 0.5 then alpha = 1 - left / 0.5; glow = 0.6; y = (c.y or 0) + 0.7 - left * 3 end
      end
      if alpha > 0.01 then M.slabVerts(v, Rules.rect(c), y, 5, glow, alpha, 1.2); nC = nC + 1 end
    end
    for _, ch in ipairs(lv.channels or {}) do
      local k = min(1, (s.cooled[ch.id] or 0) / (ch.cool or 3))
      if k > 0.02 then M.slabVerts(v, Rules.rect(ch), (ch.y or 0) + 0.6 - (1 - k) * 3, 4, 1 - k * 0.95, min(1, k * 1.6), 0); nC = nC + 1 end
    end
    if #v > 0 then
      g.setShader(cs); sendVP(cs, vp); cs:send("t", t); cs:send("noiseTex", noiseImage()); cs:send("amb", amb)
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      drawVerts(v, noiseImage())
    end
    M.stats.crusts = nC
  end
  -- steel: sluice gates, valves (wheels + gauges), the relay socket
  local ss = shader("solid", SH_SOLID)
  if ss then
    local v = {}
    for _, gt in ipairs(lv.gates or {}) do
      local up = gt.var and (test({ var = gt.var, eq = 1 }) and 1 or 0) or 0
      if gt.invert then up = 1 - up end
      s.gateLift = s.gateLift or {}
      local cur = s.gateLift[gt.id] or up
      cur = cur + (up - cur) * min(1, 0.06)
      s.gateLift[gt.id] = cur
      local w, h = gt.w or 40, gt.h or 30
      local x, z = gt.x, gt.z
      local steel, dark = { 0.36, 0.34, 0.33 }, { 0.2, 0.18, 0.17 }
      M.boxVerts(v, { x - w / 2 - 5, 0, z - 3, x - w / 2, h + 14, z + 3 }, dark, gt.f, x, z)
      M.boxVerts(v, { x + w / 2, 0, z - 3, x + w / 2 + 5, h + 14, z + 3 }, dark, gt.f, x, z)
      M.boxVerts(v, { x - w / 2 - 5, h + 14, z - 4, x + w / 2 + 5, h + 19, z + 4 }, dark, gt.f, x, z)
      local y0 = -6 + cur * (h + 2)
      M.boxVerts(v, { x - w / 2, y0, z - 1.5, x + w / 2, y0 + h * 0.9, z + 1.5 }, steel, gt.f, x, z)
      for k = 1, 3 do M.boxVerts(v, { x - w / 2, y0 + k * h * 0.22, z + 1.4, x + w / 2, y0 + k * h * 0.22 + 1.6, z + 2.4 }, { 0.46, 0.3, 0.18 }, gt.f, x, z) end
      -- the gate's own red wheel on its post
      local wx, wz = gt.wx or (x + w / 2 + 12), gt.wz or (z + 6)
      M.boxVerts(v, { wx - 1.5, 0, wz - 1.5, wx + 1.5, 16, wz + 1.5 }, dark, 0, wx, wz)
      for k = 0, 11 do
        local a0, a1 = k / 12 * 2 * pi + cur * pi, (k + 1) / 12 * 2 * pi + cur * pi
        local r = 6
        M.boxVerts(v, { wx + cos(a0) * r - 0.9, 17 + sin(a0) * r - 0.9, wz + 1, wx + cos(a0) * r + 0.9, 17 + sin(a0) * r + 0.9, wz + 2.4 }, { 0.75, 0.12, 0.1 }, 0, wx, wz)
      end
    end
    for _, vl in ipairs(lv.valves or {}) do
      local x, z = vl.x, vl.z
      local A, B, C, open = 0, 0, 0, {}
      local sto = store()
      if sto then
        local ok, o = pcall(sto.var, sto, "lq04.vorder")
        local P; P, open = Rules.pressure(ok and o or "")
        A, B, C = P.A, P.B, P.C
      end
      local P = ({ A = A, B = B, C = C })[vl.line or "A"] or 0
      local isOpen = open[vl.line or "A"]
      local dark = { 0.22, 0.2, 0.2 }
      M.boxVerts(v, { x - 6, 0, z - 4, x + 6, 22, z + 4 }, dark, 0, x, z)
      M.boxVerts(v, { x - 9, 22, z - 5, x + 9, 25, z + 5 }, { 0.3, 0.28, 0.27 }, 0, x, z)
      -- the wheel (turned a quarter when open)
      local rot = isOpen and pi / 2 or 0
      for k = 0, 15 do
        local a = k / 16 * 2 * pi + rot
        M.boxVerts(v, { x + cos(a) * 8 - 1, 31 + sin(a) * 8 - 1, z + 5, x + cos(a) * 8 + 1, 31 + sin(a) * 8 + 1, z + 7 }, isOpen and { 0.3, 0.6, 0.3 } or { 0.78, 0.12, 0.1 }, 0, x, z)
      end
      M.boxVerts(v, { x - 1, 26, z + 4, x + 1, 36, z + 6 }, { 0.5, 0.48, 0.46 }, 0, x, z)
      -- the gauge: a pale face with a red needle (0..12 bar over 270 degrees); emissive (alpha 0.99)
      local gx, gy, gz = x, 14, z + 4.6
      local face = { 0.92, 0.88, 0.74, 0.99 }
      local n = 14
      for k = 0, n - 1 do
        local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
        local tri = { { gx, gy, gz, 0, 0, face[1], face[2], face[3], face[4] }, { gx + cos(a0) * 4.5, gy + sin(a0) * 4.5, gz, 0, 0, face[1], face[2], face[3], face[4] },
          { gx + cos(a1) * 4.5, gy + sin(a1) * 4.5, gz, 0, 0, face[1], face[2], face[3], face[4] } }
        for _, q in ipairs(tri) do v[#v + 1] = q end
      end
      local ang = pi * 1.25 - (min(12, P) / 12) * pi * 1.5
      local hot = P >= 8 and { 1, 0.15, 0.1, 0.99 } or { 0.8, 0.1, 0.08, 0.99 }
      local nx, ny = cos(ang), sin(ang)
      local px, py = -ny * 0.5, nx * 0.5
      v[#v + 1] = { gx + px, gy + py, gz + 0.2, 0, 0, hot[1], hot[2], hot[3], hot[4] }
      v[#v + 1] = { gx - px, gy - py, gz + 0.2, 0, 0, hot[1], hot[2], hot[3], hot[4] }
      v[#v + 1] = { gx + nx * 4, gy + ny * 4, gz + 0.2, 0, 0, hot[1], hot[2], hot[3], hot[4] }
    end
    -- the BULKHEAD (lava.bulkheads = { { x, z, r, y? } }): a round riveted steel door in a square frame, a great wheel
    for _, bh in ipairs(lv.bulkheads or {}) do
      local x, z, r = bh.x, bh.z, bh.r or 30
      -- groudon2: an OPEN bulkhead (its condition holds) has rolled aside into the rock (the frame stays)
      s.bhOpen = s.bhOpen or {}
      local want = (bh.open ~= nil and test(bh.open)) and 1 or 0
      local ok0 = s.bhOpen[bh] or want
      ok0 = ok0 + (want - ok0) * 0.02
      s.bhOpen[bh] = ok0
      local slide = ok0 * (r * 2 + 8)
      local y = (bh.y or 0) + r + 4
      local frame, door = { 0.2, 0.19, 0.19 }, { 0.36, 0.33, 0.31 }
      M.boxVerts(v, { x - r - 10, 0, z - 6, x - r - 2, 2 * r + 12, z + 2 }, frame, 0, x, z)
      M.boxVerts(v, { x + r + 2, 0, z - 6, x + r + 10, 2 * r + 12, z + 2 }, frame, 0, x, z)
      M.boxVerts(v, { x - r - 10, 2 * r + 12, z - 6, x + r + 10, 2 * r + 20, z + 2 }, frame, 0, x, z)
      local n = 24
      for k = 0, n - 1 do
        local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
        local c = door
        local q = { { x + slide, y, z + 1, 0, 0, c[1], c[2], c[3], 1 }, { x + slide + cos(a0) * r, y + sin(a0) * r, z + 1, 0, 0, c[1] * 0.85, c[2] * 0.85, c[3] * 0.85, 1 },
          { x + slide + cos(a1) * r, y + sin(a1) * r, z + 1, 0, 0, c[1] * 0.85, c[2] * 0.85, c[3] * 0.85, 1 } }
        for _, qq in ipairs(q) do v[#v + 1] = qq end
        -- the rim of rivets
        M.boxVerts(v, { x + slide + cos(a0) * (r - 3) - 1, y + sin(a0) * (r - 3) - 1, z + 1, x + slide + cos(a0) * (r - 3) + 1, y + sin(a0) * (r - 3) + 1, z + 2.6 }, { 0.5, 0.46, 0.4 }, 0, x, z)
      end
      -- the black sun stamped on it, and the wheel
      for k = 0, 11 do
        local a = k / 12 * 2 * pi
        M.boxVerts(v, { x + slide + cos(a) * (r * 0.5) - 1.6, y + sin(a) * (r * 0.5) - 1.6, z + 1.2, x + slide + cos(a) * (r * 0.5) + 1.6, y + sin(a) * (r * 0.5) + 1.6, z + 2 }, { 0.08, 0.07, 0.07 }, 0, x, z)
      end
      for k = 0, 17 do
        local a = k / 18 * 2 * pi
        M.boxVerts(v, { x + slide + cos(a) * (r * 0.32) - 1.4, y + sin(a) * (r * 0.32) - 1.4, z + 2, x + slide + cos(a) * (r * 0.32) + 1.4, y + sin(a) * (r * 0.32) + 1.4, z + 5 }, { 0.62, 0.14, 0.1 }, 0, x, z)
      end
      for k = 0, 3 do
        local a = k / 4 * pi
        M.boxVerts(v, { x + slide - cos(a) * r * 0.3, y - sin(a) * r * 0.3 - 0.8, z + 3, x + slide + cos(a) * r * 0.3, y + sin(a) * r * 0.3 + 0.8, z + 4 }, { 0.5, 0.12, 0.1 }, 0, x, z)
      end
    end
    -- groudon2: THE SPAN's sections (steel decks with rails; a dropped one falls, tilting, into the magma)
    local SP = lv.span
    if SP then
      local st2 = s.span or { down = {} }
      for _, c in ipairs(SP.sections or {}) do
        local r = Rules.rect(c)
        local down = st2.down and st2.down[c.id]
        local dy, ok = 0, true
        if c.broken then ok = false
        elseif down then local k = t - down; if k > 0 then dy = -k * k * 50; if k > 1.4 then ok = false end end end
        local MP3L = package.loaded["src.colosseum.plus.modelsplus.MpLava3"] or (function() local okM, m = pcall(require, "src.colosseum.plus.modelsplus.MpLava3"); return okM and m or nil end)() -- modelsplus3
        if ok and MP3L and MP3L.span(v, c, r, dy) then -- modelsplus3: the rebuilt deck section (plus/modelsplus/MpLava3)
        elseif ok then
          local deck, rail = { 0.3, 0.28, 0.27 }, { 0.42, 0.2, 0.12 }
          M.boxVerts(v, { r[1] + 0.5, dy - 3, r[2] + 0.5, r[3] - 0.5, dy + 0.25, r[4] - 0.5 }, deck, 0, 0, 0)
          local long = (r[3] - r[1]) < (r[4] - r[2]) and "z" or "x"
          if long == "z" then
            M.boxVerts(v, { r[1] + 0.5, dy, r[2], r[1] + 2, dy + 9, r[4] }, rail, 0, 0, 0)
            M.boxVerts(v, { r[3] - 2, dy, r[2], r[3] - 0.5, dy + 9, r[4] }, rail, 0, 0, 0)
          else
            M.boxVerts(v, { r[1], dy, r[2] + 0.5, r[3], dy + 9, r[2] + 2 }, rail, 0, 0, 0)
            M.boxVerts(v, { r[1], dy, r[4] - 2, r[3], dy + 9, r[4] - 0.5 }, rail, 0, 0, 0)
          end
          M.boxVerts(v, { (r[1] + r[3]) / 2 - 1.5, dy - 22, (r[2] + r[4]) / 2 - 1.5, (r[1] + r[3]) / 2 + 1.5, dy - 3, (r[2] + r[4]) / 2 + 1.5 }, { 0.18, 0.16, 0.15 }, 0, 0, 0)
        elseif c.broken then
          -- the sheared tip: a torn stub of deck hanging down
          M.boxVerts(v, { r[1] + 2, -14, r[2] + 2, r[3] - 2, -10, (r[2] + r[4]) / 2 }, { 0.22, 0.18, 0.16 }, 25, (r[1] + r[3]) / 2, r[2])
        end
      end
    end
    -- groudon2: THE RIG (clamps round the captive), THE PUMPS, THE SHADOW COIL
    for _, rg in ipairs(lv.rigs or {}) do
      if rg.when == nil or test(rg.when) then
        local x, z, r = rg.x, rg.z, rg.r or 50
        for k = 0, 3 do
          local a = (k + 0.5) / 4 * 2 * pi
          local cx, cz = x + cos(a) * r, z + sin(a) * r
          M.boxVerts(v, { cx - 5, -6, cz - 5, cx + 5, (rg.h or 100) * 0.9, cz + 5 }, { 0.24, 0.22, 0.21 }, 0, 0, 0)
          -- the clamp arm reaching in to the shoulders
          local ix, iz = x + cos(a) * r * 0.45, z + sin(a) * r * 0.45
          local steps = 6
          for q = 0, steps - 1 do
            local u0 = q / steps
            local px, pz = cx + (ix - cx) * u0, cz + (iz - cz) * u0
            local py = (rg.h or 100) * (0.82 - 0.25 * u0)
            M.boxVerts(v, { px - 3, py - 3, pz - 3, px + 3, py + 3, pz + 3 }, { 0.36, 0.3, 0.28 }, 0, 0, 0)
          end
          M.boxVerts(v, { ix - 7, (rg.h or 100) * 0.5, iz - 7, ix + 7, (rg.h or 100) * 0.6, iz + 7 }, { 0.5, 0.14, 0.1 }, 0, 0, 0)
        end
      end
    end
    for _, pm in ipairs(lv.pumps or {}) do
      local x, z = pm.x, pm.z
      local lit = pm.lit ~= nil and test(pm.lit)
      M.boxVerts(v, { x - 16, 0, z - 14, x + 16, 10, z + 14 }, { 0.2, 0.19, 0.19 }, 0, 0, 0)
      M.boxVerts(v, { x - 10, 10, z - 10, x + 10, 34, z + 10 }, { 0.32, 0.3, 0.29 }, 0, 0, 0)
      local beat = 0.5 + 0.5 * sin(t * (lit and 1.5 or 4) + x)
      local band = lit and { 1.0, 0.75 * (0.7 + 0.3 * beat), 0.3, 0.99 } or { 0.55 + 0.3 * beat, 0.18, 0.9, 0.99 }
      M.boxVerts(v, { x - 10.5, 20, z - 10.5, x + 10.5, 23, z + 10.5 }, band, 0, 0, 0)
      M.boxVerts(v, { x - 4, 34, z - 4, x + 4, 46, z + 4 }, { 0.26, 0.24, 0.23 }, 0, 0, 0)
    end
    for _, co in ipairs(lv.coils or {}) do
      local x, z, r, h = co.x, co.z, co.r or 24, co.h or 140
      local lit = co.lit ~= nil and test(co.lit)
      s.coilLit = s.coilLit or {}
      local k0 = s.coilLit[co] or (lit and 1 or 0)
      k0 = k0 + ((lit and 1 or 0) - k0) * 0.025
      s.coilLit[co] = k0
      local n = 16
      for b = 0, math.floor(h / 12) do
        local y0 = -8 + b * 12
        local beat = 0.5 + 0.5 * sin(t * 3 - b * 0.7)
        local col = { 0.55 + 0.45 * k0, 0.16 + 0.6 * k0, 0.9 - 0.62 * k0, 0.99 }
        local m = 0.45 + 0.55 * beat
        for q = 0, n - 1 do
          local a0 = q / n * 2 * pi
          local cx, cz = x + cos(a0) * r, z + sin(a0) * r
          M.boxVerts(v, { cx - 5, y0, cz - 5, cx + 5, y0 + 4, cz + 5 }, { col[1] * m, col[2] * m, col[3] * m, 0.99 }, 0, 0, 0)
          M.boxVerts(v, { cx - 4, y0 + 4, cz - 4, cx + 4, y0 + 12, cz + 4 }, { 0.2, 0.19, 0.2 }, 0, 0, 0)
        end
      end
      M.boxVerts(v, { x - r * 0.5, -8, z - r * 0.5, x + r * 0.5, h, z + r * 0.5 }, { 0.16, 0.14, 0.16 }, 0, 0, 0)
    end
    -- groudon2: the core's DISCHARGE GRATES (lava.arcs: steel grates that arc in turn)
    if lv.arcs then
      for _, c in ipairs(lv.crusts or {}) do
        if c.when == nil or test(c.when) then
          local r = Rules.rect(c)
          local stt = Rules.crustState(c, t)
          local hot = stt == "molten" and { 0.85, 0.55, 1.0, 0.99 } or (stt == "warn" and { 0.5 + 0.3 * sin(t * 20), 0.25, 0.8, 0.99 } or { 0.24, 0.22, 0.24 })
          local MP3L = package.loaded["src.colosseum.plus.modelsplus.MpLava3"] or (function() local okM, m = pcall(require, "src.colosseum.plus.modelsplus.MpLava3"); return okM and m or nil end)() -- modelsplus3
          if not (MP3L and MP3L.grate(v, c, r)) then M.boxVerts(v, { r[1], 0, r[2], r[3], 1.1, r[4] }, { 0.2, 0.19, 0.2 }, 0, 0, 0) end -- modelsplus3: the rebuilt grate frame
          for gx = r[1] + 4, r[3] - 4, 8 do M.boxVerts(v, { gx - 1, 1.1, r[2] + 2, gx + 1, 1.7, r[4] - 2 }, hot, 0, 0, 0) end
        end
      end
    end
    if #v > 0 then
      g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      drawVerts(v, nil)
    end
    local MP3L = package.loaded["src.colosseum.plus.modelsplus.MpLava3"]; if MP3L then pcall(MP3L.drawStatic, ss, sendVP, vp, amb) end -- modelsplus3: the standing span sections + grate frames (one static mesh)
  end
  -- the conduits
  local ps = shader("pipe", SH_PIPE)
  local cds = lv.conduits
  if lv.rigs then
    -- groudon2: the rig's CROWN of drain conduits (a ring over the captive's head, spokes down to the clamps)
    cds = {}
    for _, cd in ipairs(lv.conduits or {}) do cds[#cds + 1] = cd end
    for _, rg in ipairs(lv.rigs) do
      if rg.when == nil or test(rg.when) then
        rg._crown = rg._crown or (function()
          local out, ring = {}, {}
          local H, R = rg.h or 100, (rg.r or 50) * 0.62
          for q = 0, 16 do local a = q / 16 * 2 * pi; ring[#ring + 1] = { rg.x + cos(a) * R, H + 6 * sin(a * 3), rg.z + sin(a) * R } end
          out[#out + 1] = { pts = ring, r = 3.4, lit = rg.lit }
          for k = 0, 3 do
            local a = (k + 0.5) / 4 * 2 * pi
            out[#out + 1] = { pts = { { rg.x + cos(a) * R, H, rg.z + sin(a) * R }, { rg.x + cos(a) * (rg.r or 50), H * 0.9, rg.z + sin(a) * (rg.r or 50) } }, r = 2.6, lit = rg.lit }
          end
          for k = 0, 5 do
            local a = k / 6 * 2 * pi
            out[#out + 1] = { pts = { { rg.x + cos(a) * R, H, rg.z + sin(a) * R }, { rg.x + cos(a) * R * 0.35, H * 0.62, rg.z + sin(a) * R * 0.35 } }, r = 2.0, lit = rg.lit }
          end
          return out
        end)()
        for _, cd in ipairs(rg._crown) do cds[#cds + 1] = cd end
      end
    end
  end
  if ps and cds then
    local v = {}
    for _, cd in ipairs(cds) do
      local lit = cd.lit ~= nil and test(cd.lit)
      s.pipeLit = s.pipeLit or {}
      local k = s.pipeLit[cd] or (lit and 1 or 0)
      k = k + ((lit and 1 or 0) - k) * 0.03
      s.pipeLit[cd] = k
      local col = { 0.62 + (1.0 - 0.62) * k, 0.2 + (0.66 - 0.2) * k, 0.95 + (0.22 - 0.95) * k, 1 }
      M.tubeVerts(v, cd.pts, cd.r or 3, col, 8)
    end
    g.setShader(ps); sendVP(ps, vp); ps:send("t", t); ps:send("speed", 0.7)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    drawVerts(v, nil)
    M.stats.conduits = #cds
  end
  -- glowing cracks (thin emissive strips lying on the floor) and the additive glows
  local as = shader("add", SH_ADD)
  if as then
    local v = {}
    local rx, ry, rz, ux, uy, uz = view[1], view[2], view[3], view[5], view[6], view[7]
    for _, ck in ipairs(lv.cracks or {}) do
      local w = ck.w or 2.2
      local pts = ck.pts or {}
      for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local L = sqrt(dx * dx + dz * dz); if L > 1e-6 then dx, dz = dx / L, dz / L end
        local nx, nz = -dz * w, dx * w
        local y = (ck.y or 0) + 0.35
        local p1 = 0.6 + 0.4 * sin(t * 2.2 + i * 1.7 + (ck.ph or 0))
        local c = { 1.0 * p1, 0.42 * p1, 0.08 * p1, 0.85 }
        quad(v, { a[1] - nx, y, a[2] - nz, 0, 0.5, c[1], c[2], c[3], 0 }, { b[1] - nx, y, b[2] - nz, 1, 0.5, c[1], c[2], c[3], 0 },
          { b[1], y, b[2], 1, 0.5, c[1], c[2], c[3], c[4] }, { a[1], y, a[2], 0, 0.5, c[1], c[2], c[3], c[4] })
        quad(v, { a[1], y, a[2], 0, 0.5, c[1], c[2], c[3], c[4] }, { b[1], y, b[2], 1, 0.5, c[1], c[2], c[3], c[4] },
          { b[1] + nx, y, b[2] + nz, 1, 0.5, c[1], c[2], c[3], 0 }, { a[1] + nx, y, a[2] + nz, 0, 0.5, c[1], c[2], c[3], 0 })
      end
    end
    local function bill(x, y, z, sz, r, gg, b, a)
      quad(v, { x - rx * sz - ux * sz, y - ry * sz - uy * sz, z - rz * sz - uz * sz, 0, 1, r, gg, b, a }, { x + rx * sz - ux * sz, y + ry * sz - uy * sz, z + rz * sz - uz * sz, 1, 1, r, gg, b, a },
        { x + rx * sz + ux * sz, y + ry * sz + uy * sz, z + rz * sz + uz * sz, 1, 0, r, gg, b, a }, { x - rx * sz + ux * sz, y - ry * sz + uy * sz, z - rz * sz + uz * sz, 0, 0, r, gg, b, a })
    end
    for _, gl in ipairs(lv.glows or {}) do
      if gl.when == nil or test(gl.when) then
        local c = gl.c or { 1, 0.5, 0.15 }
        local p1 = 0.8 + 0.2 * sin(t * (gl.pulse or 2) + gl[1] * 0.1)
        bill(gl[1], gl[2], gl[3], gl[4] or 20, c[1], c[2], c[3], (gl.a or 0.4) * p1)
      end
    end
    -- the channels / plates glow on the cavern air while hot (a soft red over the molten ones)
    for _, ch in ipairs(lv.channels or {}) do
      if s.hotSet and s.hotSet[ch.id] then
        local r = Rules.rect(ch)
        local cx, cz = (r[1] + r[3]) / 2, (r[2] + r[4]) / 2
        local span = max(abs(r[3] - r[1]), abs(r[4] - r[2]))
        for k = -2, 2 do
          local ax = abs(r[3] - r[1]) >= abs(r[4] - r[2])
          bill(ax and (cx + k * span / 5) or cx, 8, ax and cz or (cz + k * span / 5), 26, 1, 0.38, 0.08, 0.16)
        end
      end
    end
    -- groudon2: heat shimmer rising off the lava and the falls (plus/lava/LavaGlow)
    pcall(function() M.stats.shimmer = require("src.colosseum.plus.lava.LavaGlow").shimmer(f.rec.plusRoom, t, bill) end)
    if #v > 0 then
      g.setShader(as); sendVP(as, vp)
      g.setDepthMode("lequal", false); g.setBlendMode("add")
      drawVerts(v, puff())
    end
  end
  g.setShader()
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- ---- the screen pass: the HEAT METER -----------------------------------------------------------------------------------
-- the gauge's layout for a screen of w x h (pure: the tests check it stays on screen and clear of the text box)
function M.meterRect(w, h)
  local s = max(1, min(w, h) / 480)
  local bw, bh = floor(150 * s), floor(12 * s)
  local x, y = floor(16 * s), floor(16 * s)
  return x, y, bw, bh, s
end
function M.drawScreen(st, f, vw, vh)
  if M.OFF then return end
  local L = LF()
  local s = L and L.state
  local lv = L and L.def(f)
  if not (lv and s and s.f == f) then return end
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  if (s.flash or 0) > 0 then
    g.setColor(1, 0.25, 0.05, 0.45 * s.flash)
    g.rectangle("fill", 0, 0, vw, vh)
  end
  if lv.heat and not f.battle then
    local x, y, bw, bh, sc = M.meterRect(vw, vh)
    local h = s.heat or 0
    local k = h / 100
    -- frame (the game's dark panel with a light rim)
    g.setColor(0.05, 0.03, 0.03, 0.78)
    g.rectangle("fill", x - 4 * sc, y - 4 * sc, bw + 8 * sc, bh + 38 * sc, 4 * sc, 4 * sc)
    g.setColor(0.95, 0.75, 0.5, 0.9)
    g.setLineWidth(max(1, sc))
    g.rectangle("line", x - 4 * sc, y - 4 * sc, bw + 8 * sc, bh + 38 * sc, 4 * sc, 4 * sc)
    g.setColor(0.18, 0.1, 0.08, 1)
    g.rectangle("fill", x, y, bw, bh)
    local pulse = (k > 0.8) and (0.75 + 0.25 * sin(love.timer.getTime() * 12)) or 1
    local r, gg, b = 1.0, 0.75 - 0.55 * k, 0.25 - 0.2 * k
    g.setColor(r * pulse, gg * pulse, b * pulse, 1)
    g.rectangle("fill", x, y, bw * k, bh)
    for i = 1, 4 do g.setColor(0, 0, 0, 0.35); g.rectangle("fill", x + bw * i / 5, y, max(1, sc), bh) end
    local font = g.getFont()
    local label = "HEAT"
    if s.inPocket then label = "HEAT - COOL SEEP" end
    g.setColor(1, 0.92, 0.8, 1)
    g.print(label, x, y + bh + 3 * sc, 0, sc * 0.9, sc * 0.9)
    local m = s.mult or 1
    local tag = (m < 1) and ("x%.2f"):format(m) or "x1.00"
    if (s.leadTier or 0) >= 2 then tag = tag .. " RADIANT" elseif (s.leadTier or 0) >= 1 then tag = tag .. " LIGHT" end
    if s.leadWater then tag = tag .. " WATER" end
    g.setColor(m < 1 and { 1, 0.95, 0.55, 1 } or { 0.9, 0.8, 0.75, 1 })
    g.print("LEAD " .. tag, x, y + bh + 19 * sc, 0, sc * 0.9, sc * 0.9)
    M.stats.hud = M.stats.hud + 1
  end
  g.pop()
end

-- registeel1: the drawing kit for plus/deeplab/DeepLook (the same shaders / stream / geometry, nothing duplicated)
function M.kit()
  return { quad = quad, boxVerts = M.boxVerts, tubeVerts = M.tubeVerts, slabVerts = M.slabVerts, shader = shader, sendVP = sendVP,
    drawVerts = drawVerts, noiseImage = noiseImage, puff = puff, ambOf = ambOf, test = test,
    SH_SOLID = SH_SOLID, SH_PIPE = SH_PIPE, SH_ADD = SH_ADD, SH_CRUST = SH_CRUST }
end
-- wrap LegendLook's draw3d / drawScreen once (HmGround calls them through require every frame)
function M.install()
  local ok, LL = pcall(require, "src.colosseum.plus.legends.LegendLook")
  if not ok or LL._lava1 then return false end
  LL._lava1 = true
  local o3, oS = LL.draw3d, LL.drawScreen
  -- groudon2: the sculpted rock joins the room's dressed parts (plus/lava/LavaRock); the light pass keeps those parts
  local oE = LL.extend
  LL.extend = function(f, def, parts)
    local p = oE(f, def, parts)
    local okR, pR = pcall(require("src.colosseum.plus.lava.LavaRock").parts, f, def, p)
    if okR and pR then p = pR elseif not okR then M.lastError = "rock: " .. tostring(pR) end
    pcall(require("src.colosseum.plus.lava.LavaGlow").capture, f, p)
    return p
  end
  LL.draw3d = function(st, f, vp, view, vw, vh)
    o3(st, f, vp, view, vw, vh)
    local okD, err = pcall(M.draw3d, st, f, vp, view)
    if not okD then M.lastError = tostring(err) end
    local okDL, eDL = pcall(function() require("src.colosseum.plus.deeplab.DeepLook").draw3d(st, f, vp, view) end) -- registeel1: LQ12's plates, curtains, shutters, beam (plus/deeplab)
    if not okDL then M.deepError = tostring(eDL) end
    local okSL, eSL = pcall(function() require("src.colosseum.plus.spire.SpireLook").draw3d(st, f, vp, view) end) -- rayquaza1: LQ09's clouds, airship, rig, wind (plus/spire)
    if not okSL then M.spireError = tostring(eSL) end
  end
  LL.drawScreen = function(st, f, vw, vh)
    oS(st, f, vw, vh)
    local okD, err = pcall(M.drawScreen, st, f, vw, vh)
    if not okD then M.lastError = tostring(err) end
    local okDL, eDL = pcall(function() require("src.colosseum.plus.deeplab.DeepLook").drawScreen(st, f, vw, vh) end) -- registeel1: LQ12's charge / window HUD
    if not okDL then M.deepError = tostring(eDL) end
    local okSL, eSL = pcall(function() require("src.colosseum.plus.spire.SpireLook").drawScreen(st, f, vw, vh) end) -- rayquaza1: LQ09's wind / dampers / glow HUD
    if not okSL then M.spireError = tostring(eSL) end
  end
  return true
end

pcall(function() require("src.colosseum.plus.modelsplus.MpLava").install(M) end) -- modelsplus1
pcall(function() require("src.colosseum.plus.modelsplus.MpLava2").install(M) end) -- modelsplus2
return M
