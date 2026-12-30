-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ UMBRAL round 1: THE UMBRAL WORKS' MACHINERY (chapter E17, COLOSSEUM_PLUS.md 21). The remnant's dark lab
-- keeps DARKNESS CONCENTRATE in glass TANKS and pumps it through TUBES into captive POKeMON in PODS; Wes takes the
-- system over section by section and floods it with light. This module draws and runs that machinery in a + room's
-- `umbral` record (original geometry and shaders built in code - the disc has no such tanks; the rooms' walls, floors,
-- lab machines and props stay the disc's by reference):
--
--   umbral = {
--     section = <cond>,                                   -- the room's TAKEOVER: once it holds, the tanks / tubes / pods /
--                                                         -- glows turn from DARK (violet) to LIGHT (gold); a chime + a flare
--     tanks = { { id, x, z, r, h, y?, level? (0..1), lit = <cond>? } },     -- glass tanks of churning concentrate
--     tubes = { { id, pts = { { x, y, z } ... }, r?, flow = <cond>?, lit = <cond>? } }, -- tubes; pulses run first -> last
--     pods = { { id, x, z, f?, species, h, r?, free = <cond> } },           -- glass pods with a captive POKeMON (its disc
--                                                         -- battle model by reference, the idle clip); `free` empties it
--     trenches = { { id, x0, z0, x1, z1, flood = <cond> } },  -- a spill trench: flooded = blocked + a dark pool
--     films = { { id, x0, x1, z, h, open = <cond> } },     -- the UMBRAL FILM across a doorway: blocks until `open`
--     clouds = { { id, x0, z0, x1, z1, h, clear = <cond> } }, -- a bank of darkness: blocks until `clear` (the purge)
--     vents = { { id, x, z, r?, period?, dur?, phase?, hurt? (fraction), off = <cond>? } }, -- puffing hazard vents
--     glows = { { x, y, z, r, a?, lit = <cond>? } },        -- violet light that turns gold with the section
--     wheels = { { id, x, y, z, var, r? } },              -- VALVE WHEELS facing the camera; a quarter turn per position of
--                                                         -- the + var (0 / 1), the turn animated; a white arrow shows the way
--     grade = { a, vignette }                              -- the screen's violet grade (gold, faint, once taken over)
--   }
-- <cond> = a PlusCond record, or { var = "ns.x", eq = value, default? } (a + var; unset = default), or { all / any = { ... } }.
-- Installed by two "-- umbral1" lines in hm/HmGround (tick, draw3d) and one in its screen pass; a room without
-- `umbral` costs one table lookup. LOW / phones: fewer puffs.

local M = {}
M.stats = { builds = 0, takeovers = 0, hurts = 0, pods = 0, drawMs = 0, flips = 0 }
M.SOUND_TAKEOVER = 0x3CA -- the disc's jingle row (by reference; the Day-Care's hatch flash uses it too)
M.SOUND_HURT = 0x47
M.SOUND_OPEN = 0x44
M.PLINTH = 3.2 -- umbral2: a tank stands on its stepped plinth
local sqrt, sin, cos, floor, min, max, abs, pi = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi

-- ---- pure helpers (tests) -----------------------------------------------------------------------------------
-- a condition with + vars besides PlusCond's kinds; ctx = { cond = fn(c) -> bool (PlusCond through the field), var = fn(k) }
function M.test(c, ctx)
  if c == nil then return true end
  if type(c) ~= "table" then return c and true or false end
  if c.var then
    local v = ctx.var and ctx.var(c.var)
    if v == nil then v = c.default end -- a var the quest has not written yet reads as its default
    if c.eq ~= nil then return v == c.eq end
    if c.ne ~= nil then return v ~= c.ne end
    return v ~= nil and v ~= false and v ~= 0
  end
  if c.all then for _, s in ipairs(c.all) do if not M.test(s, ctx) then return false end end return true end
  if c.any then for _, s in ipairs(c.any) do if M.test(s, ctx) then return true end end return false end
  if c["not"] ~= nil then return not M.test(c["not"], ctx) end -- umbral2
  if c.lens then return ctx.lens and ctx.lens(c.lens) or false end -- umbral2: a GymMech14 receiver lit right now (P4's bypass)
  return ctx.cond and ctx.cond(c) or false
end
-- ease a value toward a target at `rate` per second
function M.ease(v, to, rate, dt)
  local d = to - v
  local s = rate * dt
  if abs(d) <= s then return to end
  return v + (d > 0 and s or -s)
end
-- a polyline's length
function M.len(pts)
  local L = 0
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    L = L + sqrt((b[1] - a[1]) ^ 2 + ((b[2] or 0) - (a[2] or 0)) ^ 2 + (b[3] - a[3]) ^ 2)
  end
  return L
end
-- a vent's puff: active during [phase, phase + dur) of each period
function M.puffOn(v, t)
  local per = v.period or 4
  local k = (t + (v.phase or 0)) % per
  return k < (v.dur or 1.2), k
end
-- the hurt of a vent on one member (fraction of max HP, rounded up, never below 1 HP left; a fainted one is skipped)
function M.hurtOf(m, frac)
  if type(m) ~= "table" or (m.hp or 0) <= 0 then return 0 end
  local mx = m.max or m.hp
  local d = math.ceil(mx * (frac or 0.1))
  return max(0, min(d, m.hp - 1))
end
-- umbral2: the fog's light radius round Wes by the LEAD's tier (0 none, 1 LIGHT, 2 RADIANT, 3 IRIDESCENT); FLASH has
-- no part in it (concentrate fog eats plain light)
M.FOG_R = { [0] = 14, 40, 70, 92 }
function M.fogRadius(tier, radii)
  radii = radii or M.FOG_R
  tier = math.max(0, math.min(3, tonumber(tier) or 0))
  return radii[tier] or M.FOG_R[tier]
end
-- is a point inside an axis box { x0, z0, x1, z1 }
function M.inRect(x, z, r) return x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 end
-- the push-back direction away from a point (unit x, z)
function M.away(px, pz, x, z)
  local dx, dz = px - x, pz - z
  local L = sqrt(dx * dx + dz * dz)
  if L < 0.01 then return 0, 1 end
  return dx / L, dz / L
end

-- ---- shaders ------------------------------------------------------------------------------------------------
local VS = [[
varying vec3 vWorld;
varying vec2 vUv;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vUv = VertexTexCoord.xy;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
]]
-- the CONCENTRATE: a slow churn (layered noise turned about the tank's axis and drifting up / down), dark violet with
-- bright violet veins; LIGHT = gold and white. uv.x = the angle (0..1 round the tank), uv.y = the height in units.
local SH_FLUID = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float t;
uniform float lit;
uniform float tint;
uniform float top;
uniform float bot;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float a = vUv.x * 6.2831853;
    float h = vUv.y;
    float sw = sin(h * 0.09 + t * 0.35) * 0.18;
    vec2 q1 = vec2(vUv.x * 3.0 + t * 0.020 + sw, h / 34.0 - t * 0.045);
    vec2 q2 = vec2(vUv.x * 5.0 - t * 0.031 - sw * 0.6, h / 21.0 + t * 0.028);
    float n1 = Texel(noiseTex, q1).r;
    float n2 = Texel(noiseTex, q2).r;
    float n3 = Texel(noiseTex, vec2(vUv.x * 9.0, h / 9.0 - t * 0.06)).r;
    float swirl = smoothstep(0.42, 0.78, n1 * 0.6 + n2 * 0.5);
    float vein = smoothstep(0.80, 0.97, 1.0 - abs(n2 - n1) * 3.2) * (0.5 + 0.5 * n3);
    vec3 darkA = vec3(0.07, 0.015, 0.11);
    vec3 darkB = vec3(0.32, 0.08, 0.52);
    vec3 darkV = vec3(0.70, 0.35, 1.00);
    vec3 lightA = vec3(0.95, 0.62, 0.22);
    vec3 lightB = vec3(1.00, 0.88, 0.55);
    vec3 lightV = vec3(1.00, 0.99, 0.90);
    vec3 dk = mix(darkA, darkB, swirl) + darkV * vein * 0.55;
    vec3 lt = mix(lightA, lightB, swirl) + lightV * vein * 0.6;
    vec3 col = mix(dk, lt, lit);
    // the front catches the room's light; the sides fall off (no normals: the angle in uv.x, the camera looks north)
    float face = 0.55 + 0.45 * max(0.0, cos(a));
    col *= mix(face, 1.0, lit * 0.5) * tint;
    // umbral2: the MENISCUS - a bright wobbling band where the concentrate meets the glass (walls only: the cap disc
    // is drawn with a 0.9 colour), and a darker settled layer at the foot
    float wob = sin(vUv.x * 18.85 + t * 1.7) * 0.6 + sin(vUv.x * 31.4 - t * 2.3) * 0.35;
    float men = smoothstep(top - 3.2 + wob, top - 0.4 + wob, h) * step(0.95, color.r);
    col = mix(col, mix(vec3(0.85, 0.55, 1.0), vec3(1.0, 0.97, 0.85), lit), men * 0.75);
    col *= 0.72 + 0.28 * smoothstep(bot, bot + 9.0, h);
    return vec4(col * color.rgb, color.a);
}
#endif
]]
-- GLASS: a clear tint that thickens toward the silhouette (uv.x = the angle) with a highlight stripe
local SH_GLASS = VS .. [[
#ifdef PIXEL
uniform float lit;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float a = vUv.x * 6.2831853;
    float rim = 1.0 - abs(cos(a));
    float stripe = smoothstep(0.035, 0.0, abs(vUv.x - 0.06)) + smoothstep(0.02, 0.0, abs(vUv.x - 0.11)) * 0.6;
    vec3 dk = vec3(0.55, 0.42, 0.75);
    vec3 lt = vec3(1.0, 0.93, 0.75);
    vec3 col = mix(dk, lt, lit) * color.rgb + vec3(0.9) * stripe * 0.5;
    float al = color.a * (0.10 + 0.55 * rim * rim) + stripe * 0.25;
    return vec4(col, al);
}
#endif
]]
-- TUBES: an inner core whose pulses run along the tube (uv.x = the distance along it) while it flows
local SH_TUBE = VS .. [[
#ifdef PIXEL
uniform float t;
uniform float lit;
uniform float flow;
uniform float speed;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float s = vUv.x;
    float k = fract((s - t * speed) / 46.0);
    float pulse = smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.08, 0.34, k));
    float a = vUv.y * 6.2831853;
    float face = 0.55 + 0.45 * max(0.0, cos(a));
    vec3 dk = mix(vec3(0.10, 0.02, 0.16), vec3(0.78, 0.38, 1.0), pulse * flow);
    vec3 lt = mix(vec3(0.85, 0.6, 0.25), vec3(1.0, 0.97, 0.82), pulse * flow);
    vec3 col = mix(dk, lt, lit) * face * color.rgb;
    return vec4(col, color.a);
}
#endif
]]
-- LIT surfaces with a baked shade in the vertex colour (the steel rings, caps, pod bases, trench lips)
local CUT = require("src.colosseum.plus.polish.CutAway1") -- townfit6: the hole round Wes goes through this module's own steel too
local SH_LIT = VS .. [[
#ifdef PIXEL
]] .. CUT.DECL .. [[
uniform vec3 tint;
uniform Image noiseTex;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
]] .. CUT.HIT .. [[
    float n = Texel(noiseTex, vWorld.xz / 17.0 + vWorld.y / 29.0).r;
    return vec4(color.rgb * tint * (0.86 + 0.28 * n), color.a);
}
#endif
]]
-- the DARK POOL of a flooded trench / the UMBRAL FILM: rippling concentrate; `open` burns it away from the middle with a
-- gold edge (uv = 0..1 across the sheet)
local SH_SHEET = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float t;
uniform float open;
uniform float lit;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vec2(vWorld.x + vWorld.z, vWorld.y + vWorld.z * 0.5);
    float n1 = Texel(noiseTex, p / 40.0 + vec2(t * 0.03, -t * 0.05)).r;
    float n2 = Texel(noiseTex, p / 17.0 + vec2(-t * 0.06, t * 0.02)).r;
    float r = n1 * 0.6 + n2 * 0.4;
    vec3 col = mix(vec3(0.05, 0.01, 0.09), vec3(0.42, 0.12, 0.66), smoothstep(0.5, 0.85, r));
    col = mix(col, vec3(0.95, 0.75, 0.35), lit);
    // the burn: distance from the sheet's middle against the opening front
    vec2 c = vUv - vec2(0.5);
    float d = length(c * vec2(1.0, 0.7)) * 1.6 + (n2 - 0.5) * 0.25;
    float front = open * 1.35;
    if (d < front - 0.06) discard;
    float edge = smoothstep(front + 0.10, front - 0.02, d) * step(0.001, open);
    col = mix(col, vec3(1.0, 0.85, 0.45), edge);
    float a = color.a * (0.82 + 0.18 * r) + edge * 0.5;
    return vec4(col, min(1.0, a));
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
-- umbral2: a plain colour (the STEEL SHADE multiply over the lab's floor / walls, light shafts)
local SH_COL = VS .. [[
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) { return color; }
#endif
]]
-- umbral2: HAZARD STRIPING (yellow / near-black diagonal bands in world space, worn by noise)
local SH_STRIPE = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float lit;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float s = fract((vWorld.x + vWorld.z) / 9.0);
    float band = step(0.5, s);
    float wear = Texel(noiseTex, vWorld.xz / 23.0).r;
    vec3 yel = mix(vec3(0.62, 0.46, 0.06), vec3(0.85, 0.70, 0.20), lit);
    vec3 blk = vec3(0.045, 0.04, 0.05);
    vec3 col = mix(blk, yel, band * smoothstep(0.18, 0.42, wear));
    return vec4(col * (0.8 + 0.3 * wear), color.a);
}
#endif
]]
-- umbral2: the FOG of the settling galleries (screen space): near-black violet with holes - Wes's circle and lit spots.
-- holes[i] = (x, y, r); rim = the lead's tier colour (umbral3: only a faint tint of the falloff - no bright ring)
M.SH_FOG_SRC = nil -- set below (tests read the source)
local SH_FOG = [[
uniform vec3 holes[12];
uniform int n;
uniform vec3 rim;
uniform float t;
vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) {
  // umbral3 (critique: a PALE BEIGE HALO ring sat at the circle's edge - the rim colour was mixed in at the edge): the
  // light now FADES into darkness - a wide eased falloff from clear through deep violet to near-black, no band of
  // colour; the lead's tier only tints the falloff's violet faintly (always darker than what it covers)
  float a = 0.975;
  float dmin = 9.0;
  for (int i = 0; i < 12; i++) {
    if (i >= n) break;
    float d = distance(sc, holes[i].xy) / max(1.0, holes[i].z);
    d += 0.035 * sin(atan(sc.y - holes[i].y, sc.x - holes[i].x) * 7.0 + t * 1.3);
    float k = smoothstep(0.5, 1.3, d);
    a = min(a, 0.975 * k * k * (3.0 - 2.0 * k));
    dmin = min(dmin, d);
  }
  vec3 deep = vec3(0.03, 0.004, 0.05) + rim * 0.006; // linear (the screen is gamma-corrected: 0.14 read as a pale ring)
  vec3 col = mix(deep, vec3(0.012, 0.0, 0.024), smoothstep(0.75, 1.35, dmin));
  return vec4(col, a * c.a);
}
]]
M.SH_FOG_SRC = SH_FOG
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = name .. ": " .. tostring(sh) end
  end
  return shaders[name] or nil
end
local function sendVP(sh, vp)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end
local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
local imgs = {}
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
    local v = tile(x, y, 32, 13) * 0.5 + tile(x, y, 16, 15) * 0.3 + tile(x, y, 8, 17) * 0.2
    return v, v, v, 1
  end)
  local im = love.graphics.newImage(d)
  im:setWrap("repeat", "repeat")
  im:setFilter("linear", "linear")
  imgs.noise = im
  return im
end
local function puffImage()
  if imgs.puff then return imgs.puff end
  local N = 64
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local a = max(0, 1 - sqrt(dx * dx + dy * dy)) ^ 1.5
    local n = hash(floor(x / 6), floor(y / 6), 5)
    return 1, 1, 1, a * (0.75 + 0.25 * n)
  end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end

-- ---- geometry -----------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
local function quad(v, a, b, c, d) tri(v, a, b, c); tri(v, a, c, d) end
local function mesh(verts, usage)
  if #verts == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, FMT, verts, "triangles", usage or "static")
  return ok and m or nil
end
local KEY = { 0.25, 0.85, 0.46 }
local function shade(nx, ny, nz, ambK)
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L == 0 then return 1 end
  local d = (nx * KEY[1] + ny * KEY[2] + nz * KEY[3]) / L
  return (ambK or 0.5) + (1 - (ambK or 0.5)) * max(0, d)
end
-- a cylinder wall from y0 to y1 (uv.x = angle 0..1, uv.y = height in units); rgba; seg sides
function M.cylinder(v, x, z, r, y0, y1, seg, col, shaded)
  seg = seg or 20
  local c = col or { 1, 1, 1, 1 }
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    local x0, z0, x1, z1 = x + sin(a0) * r, z + cos(a0) * r, x + sin(a1) * r, z + cos(a1) * r
    local k = shaded and shade(sin((a0 + a1) / 2), 0, cos((a0 + a1) / 2), 0.45) or 1
    local cr, cg, cb = c[1] * k, c[2] * k, c[3] * k
    quad(v, { x0, y0, z0, i / seg, y0, cr, cg, cb, c[4] }, { x1, y0, z1, (i + 1) / seg, y0, cr, cg, cb, c[4] },
      { x1, y1, z1, (i + 1) / seg, y1, cr, cg, cb, c[4] }, { x0, y1, z0, i / seg, y1, cr, cg, cb, c[4] })
  end
end
-- a flat disc (a cap) at y
function M.disc(v, x, z, r, y, seg, col, up)
  seg = seg or 20
  local c = col or { 1, 1, 1, 1 }
  local k = up == false and 0.4 or 1
  local cr, cg, cb = c[1] * k, c[2] * k, c[3] * k
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    tri(v, { x, y, z, 0.5, y, cr, cg, cb, c[4] }, { x + sin(a0) * r, y, z + cos(a0) * r, i / seg, y, cr, cg, cb, c[4] },
      { x + sin(a1) * r, y, z + cos(a1) * r, (i + 1) / seg, y, cr, cg, cb, c[4] })
  end
end
-- a ring band (a short thick cylinder with its top and bottom annuli)
local function ring(v, x, z, r0, r1, y0, y1, col)
  M.cylinder(v, x, z, r1, y0, y1, 20, col, true)
  local seg = 20
  local c = col
  for _, y in ipairs({ y1, y0 }) do
    local k = y == y1 and 1 or 0.4
    local cr, cg, cb = c[1] * k, c[2] * k, c[3] * k
    for i = 0, seg - 1 do
      local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
      quad(v, { x + sin(a0) * r0, y, z + cos(a0) * r0, 0, 0, cr, cg, cb, c[4] }, { x + sin(a1) * r0, y, z + cos(a1) * r0, 0, 0, cr, cg, cb, c[4] },
        { x + sin(a1) * r1, y, z + cos(a1) * r1, 0, 0, cr, cg, cb, c[4] }, { x + sin(a0) * r1, y, z + cos(a0) * r1, 0, 0, cr, cg, cb, c[4] })
    end
  end
end
-- a box (steel), shaded faces
local function box(v, x0, y0, z0, x1, y1, z1, col)
  local function face(a, b, c, d, nx, ny, nz)
    local k = shade(nx, ny, nz, 0.45)
    local cr, cg, cb = col[1] * k, col[2] * k, col[3] * k
    quad(v, { a[1], a[2], a[3], 0, 0, cr, cg, cb, col[4] }, { b[1], b[2], b[3], 1, 0, cr, cg, cb, col[4] },
      { c[1], c[2], c[3], 1, 1, cr, cg, cb, col[4] }, { d[1], d[2], d[3], 0, 1, cr, cg, cb, col[4] })
  end
  face({ x0, y1, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x0, y1, z1 }, 0, 1, 0)
  face({ x0, y0, z1 }, { x1, y0, z1 }, { x1, y1, z1 }, { x0, y1, z1 }, 0, 0, 1)
  face({ x1, y0, z0 }, { x0, y0, z0 }, { x0, y1, z0 }, { x1, y1, z0 }, 0, 0, -1)
  face({ x0, y0, z0 }, { x0, y0, z1 }, { x0, y1, z1 }, { x0, y1, z0 }, -1, 0, 0)
  face({ x1, y0, z1 }, { x1, y0, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, 1, 0, 0)
end
M.box = box
-- a tube along a polyline: rings of `seg` sides; uv.x = the distance along, uv.y = the angle 0..1
function M.tubeVerts(v, pts, r, seg, col)
  seg = seg or 8
  local c = col or { 1, 1, 1, 1 }
  local s = 0
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local ax, ay, az, bx, by, bz = a[1], a[2] or 0, a[3], b[1], b[2] or 0, b[3]
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local L = sqrt(dx * dx + dy * dy + dz * dz)
    if L > 0.01 then
      dx, dy, dz = dx / L, dy / L, dz / L
      -- two axes across the segment
      local ux, uy, uz = 0, 1, 0
      if abs(dy) > 0.9 then ux, uy, uz = 1, 0, 0 end
      local px, py, pz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
      local pl = sqrt(px * px + py * py + pz * pz); px, py, pz = px / pl, py / pl, pz / pl
      local qx, qy, qz = dy * pz - dz * py, dz * px - dx * pz, dx * py - dy * px
      for k = 0, seg - 1 do
        local a0, a1 = k / seg * 2 * pi, (k + 1) / seg * 2 * pi
        local c0x, c0y, c0z = (px * cos(a0) + qx * sin(a0)) * r, (py * cos(a0) + qy * sin(a0)) * r, (pz * cos(a0) + qz * sin(a0)) * r
        local c1x, c1y, c1z = (px * cos(a1) + qx * sin(a1)) * r, (py * cos(a1) + qy * sin(a1)) * r, (pz * cos(a1) + qz * sin(a1)) * r
        local kk = shade(c0x + c1x, c0y + c1y, c0z + c1z, 0.5)
        local cr, cg, cb = c[1] * kk, c[2] * kk, c[3] * kk
        quad(v, { ax + c0x, ay + c0y, az + c0z, s, k / seg, cr, cg, cb, c[4] }, { bx + c0x, by + c0y, bz + c0z, s + L, k / seg, cr, cg, cb, c[4] },
          { bx + c1x, by + c1y, bz + c1z, s + L, (k + 1) / seg, cr, cg, cb, c[4] }, { ax + c1x, ay + c1y, az + c1z, s, (k + 1) / seg, cr, cg, cb, c[4] })
      end
      s = s + L
    end
  end
  return s
end

-- a VALVE WHEEL in the camera's plane (x / y) at angle `ang` (radians): rim, four spokes, hub, a pointer arrow
function M.wheelVerts(v, w, ang)
  local R = w.r or 7
  local x, y, z = w.x, w.y or 20, w.z
  local rim = {}
  for k = 0, 16 do local a = k / 16 * 2 * pi; rim[#rim + 1] = { x + cos(a) * R, y + sin(a) * R, z } end
  M.tubeVerts(v, rim, 0.9, 6, { 0.62, 0.1, 0.08, 1 })
  for k = 0, 3 do
    local a = ang + k * pi / 2
    M.tubeVerts(v, { { x, y, z }, { x + cos(a) * R, y + sin(a) * R, z } }, 0.5, 5, { 0.55, 0.1, 0.08, 1 })
  end
  M.tubeVerts(v, { { x, y, z - 1.2 }, { x, y, z + 1.4 } }, 1.6, 8, { 0.3, 0.28, 0.32, 1 })
  -- the pointer: a white arrow along the first spoke, past the rim
  local a = ang
  local ex, ey = x + cos(a) * (R + 4), y + sin(a) * (R + 4)
  M.tubeVerts(v, { { x + cos(a) * (R - 1), y + sin(a) * (R - 1), z + 1.2 }, { ex, ey, z + 1.2 } }, 0.7, 5, { 0.95, 0.93, 0.85, 1 })
  return v
end

local STEEL = { 0.345, 0.337, 0.384, 1 }
local STEEL_D = { 0.204, 0.196, 0.235, 1 }
local BRASS = { 0.47, 0.39, 0.27, 1 }

-- umbral2: a disc standing in the camera's plane (x / y) facing +z (a gauge face, a lamp lens)
function M.faceDisc(v, x, y, z, r, seg, col)
  seg = seg or 14
  local c = col or { 1, 1, 1, 1 }
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    tri(v, { x, y, z, 0.5, 0.5, c[1], c[2], c[3], c[4] }, { x + cos(a0) * r, y + sin(a0) * r, z, 0, 0, c[1], c[2], c[3], c[4] },
      { x + cos(a1) * r, y + sin(a1) * r, z, 0, 0, c[1], c[2], c[3], c[4] })
  end
end
-- umbral2: a ring of rivet heads round a band at height y (radius rr)
local function rivets(v, x, z, rr, y, n, col)
  for k = 0, (n or 16) - 1 do
    local a = (k + 0.5) / (n or 16) * 2 * pi
    local cx, cz = x + sin(a) * rr, z + cos(a) * rr
    box(v, cx - 0.75, y - 0.75, cz - 0.75, cx + 0.75, y + 0.75, cz + 0.75, col or STEEL)
  end
end
-- umbral2: a horizontal hand wheel (a valve on a cap): rim + 3 spokes + a stem
local function capValve(v, x, y, z, R)
  local rim = {}
  for k = 0, 12 do local a = k / 12 * 2 * pi; rim[#rim + 1] = { x + cos(a) * R, y, z + sin(a) * R } end
  M.tubeVerts(v, rim, 0.55, 5, { 0.58, 0.09, 0.07, 1 })
  for k = 0, 2 do local a = k / 3 * 2 * pi; M.tubeVerts(v, { { x, y, z }, { x + cos(a) * R, y, z + sin(a) * R } }, 0.35, 4, { 0.5, 0.08, 0.06, 1 }) end
  M.tubeVerts(v, { { x, y - 4, z }, { x, y + 0.8, z } }, 0.9, 6, STEEL_D)
end
-- umbral2: a pressure GAUGE facing the camera: a brass bezel, a pale face, a red needle
local function gauge(v, x, y, z, r, ang)
  M.faceDisc(v, x, y, z, r + 0.8, 14, BRASS)
  M.faceDisc(v, x, y, z + 0.25, r, 14, { 0.86, 0.84, 0.76, 1 })
  local a = ang or 0.6
  box(v, x - 0.2, y - 0.2, z + 0.4, x + 0.2, y + 0.2, z + 0.6, { 0.1, 0.1, 0.1, 1 })
  local ex, ey = x + cos(a) * r * 0.85, y + sin(a) * r * 0.85
  M.tubeVerts(v, { { x, y, z + 0.5 }, { ex, ey, z + 0.5 } }, 0.22, 4, { 0.8, 0.1, 0.08, 1 })
end
M.gauge = gauge
-- the static steel of a tank (umbral2: a stepped PLINTH, riveted bands, uprights, a domed cap with a VALVE wheel and a
-- vent stub, a pressure GAUGE on a neck at the front, a brass name plate)
function M.tankSteel(v, t)
  local x, z, r, h, y = t.x, t.z, t.r or 18, t.h or 60, t.y or 0
  -- the plinth: two square steps (near-black steel) under the footing ring
  box(v, x - r - 8, y, z - r - 8, x + r + 8, y + 1.6, z + r + 8, { 0.13, 0.12, 0.15, 1 })
  box(v, x - r - 5.5, y + 1.6, z - r - 5.5, x + r + 5.5, y + M.PLINTH, z + r + 5.5, STEEL_D)
  y = y + M.PLINTH
  ring(v, x, z, 0, r + 4, y, y + 3, STEEL_D)
  ring(v, x, z, r - 0.5, r + 2.4, y + 3, y + 9, STEEL)
  rivets(v, x, z, r + 2.6, y + 6, 18)
  ring(v, x, z, r - 0.5, r + 1.6, y + h * 0.5 - 1.5, y + h * 0.5 + 1.5, STEEL_D)
  rivets(v, x, z, r + 1.8, y + h * 0.5, 14, STEEL_D)
  ring(v, x, z, r - 0.5, r + 2.4, y + h - 6, y + h, STEEL)
  rivets(v, x, z, r + 2.6, y + h - 3, 18)
  -- the domed cap: three shrinking discs
  ring(v, x, z, 0, r + 2.4, y + h, y + h + 1.2, STEEL)
  ring(v, x, z, 0, r * 0.82, y + h + 1.2, y + h + 3.4, STEEL_D)
  ring(v, x, z, 0, r * 0.5, y + h + 3.4, y + h + 5.2, STEEL)
  -- the vent stub (the feed's socket) and the cap's VALVE wheel
  M.cylinder(v, x - r * 0.35, z, r * 0.16, y + h + 3.4, y + h + 10, 10, STEEL_D, true)
  M.disc(v, x - r * 0.35, z, r * 0.16, y + h + 10, 10, STEEL_D)
  capValve(v, x + r * 0.3, y + h + 9, z, math.max(2.6, r * 0.2))
  -- four uprights round the glass with a cross-brace at the middle band
  for k = 0, 3 do
    local a = (k + 0.5) / 4 * 2 * pi
    local cx, cz = x + sin(a) * (r + 1.6), z + cos(a) * (r + 1.6)
    box(v, cx - 1.1, y + 9, cz - 1.1, cx + 1.1, y + h - 6, cz + 1.1, STEEL_D)
  end
  -- the front: a gauge on a neck, a brass plate under it
  box(v, x - 1, y + 20, z + r + 1.2, x + 1, y + 26, z + r + 3.2, STEEL_D)
  gauge(v, x, y + 29, z + r + 3.4, math.max(2.4, r * 0.17), 0.4 + (t.level or 0.86) * 2.2)
  box(v, x - 5, y + 11, z + r + 1.6, x + 5, y + 17, z + r + 2.6, BRASS)
end
-- a pod: a plinth, a footing, a riveted glass capsule above it, a cap with the tube's socket (umbral2: + plinth, rivets,
-- a status lamp spot on the cap)
function M.podSteel(v, p)
  local x, z, r, h = p.x, p.z, p.r or 10, p.h or 26
  box(v, x - r - 5, 0, z - r - 5, x + r + 5, 1.4, z + r + 5, { 0.13, 0.12, 0.15, 1 })
  ring(v, x, z, 0, r + 3, 1.4, 4, STEEL_D)
  ring(v, x, z, r - 0.5, r + 1.8, 4, 6, STEEL)
  rivets(v, x, z, r + 2, 5, 12)
  ring(v, x, z, r - 0.5, r + 1.8, h + 6, h + 10, STEEL)
  rivets(v, x, z, r + 2, h + 8, 12)
  M.disc(v, x, z, r + 1.8, h + 10, 18, STEEL)
  M.cylinder(v, x, z, 2.5, h + 10, h + 14, 8, STEEL_D, true)
  -- two hoses from the cap down the back (the dosing returns)
  for s = -1, 1, 2 do M.tubeVerts(v, { { x + s * r * 0.6, h + 10, z - r * 0.5 }, { x + s * (r + 2.5), h + 4, z - r * 0.6 }, { x + s * (r + 2.5), 2, z - r * 0.6 } }, 0.8, 5, { 0.16, 0.15, 0.18, 1 }) end
end
-- the lip of a trench (a low steel frame round it)
function M.trenchLip(v, tr)
  local x0, z0, x1, z1 = tr.x0, tr.z0, tr.x1, tr.z1
  local w, hgt = 2.2, 1.2
  box(v, x0 - w, 0, z0 - w, x1 + w, hgt, z0, STEEL_D)
  box(v, x0 - w, 0, z1, x1 + w, hgt, z1 + w, STEEL_D)
  box(v, x0 - w, 0, z0, x0, hgt, z1, STEEL_D)
  box(v, x1, 0, z0, x1 + w, hgt, z1, STEEL_D)
end
-- the film's frame (two posts and a header with a seal plate)
function M.filmFrame(v, fm)
  local h = fm.h or 40
  box(v, fm.x0 - 4, 0, fm.z - 3, fm.x0, h + 4, fm.z + 3, STEEL_D)
  box(v, fm.x1, 0, fm.z - 3, fm.x1 + 4, h + 4, fm.z + 3, STEEL_D)
  box(v, fm.x0 - 4, h, fm.z - 3, fm.x1 + 4, h + 5, fm.z + 3, STEEL)
  box(v, (fm.x0 + fm.x1) / 2 - 5, h + 5, fm.z + 1, (fm.x0 + fm.x1) / 2 + 5, h + 11, fm.z + 3.5, BRASS)
end
-- umbral2: a tube's CLAMPS (short collars round it every ~36 u) and a JUNCTION BOX at every bend (a steel box with a
-- status lamp facing the camera: returned in `lamps`)
function M.tubeFittings(v, tb, lamps)
  local r = tb.r or 2.2
  local acc = 0
  for i = 1, #tb.pts - 1 do
    local a, b = tb.pts[i], tb.pts[i + 1]
    local ax, ay, az, bx, by, bz = a[1], a[2] or 0, a[3], b[1], b[2] or 0, b[3]
    local l = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2 + (bz - az) ^ 2)
    if l > 0.01 then
      local dx, dy, dz = (bx - ax) / l, (by - ay) / l, (bz - az) / l
      local s = 18
      while s < l - 6 do
        local cx, cy, cz = ax + dx * s, ay + dy * s, az + dz * s
        M.tubeVerts(v, { { cx - dx * 1.4, cy - dy * 1.4, cz - dz * 1.4 }, { cx + dx * 1.4, cy + dy * 1.4, cz + dz * 1.4 } }, r + 0.9, 10, STEEL_D)
        s = s + 36
      end
      acc = acc + l
    end
    if i > 1 and not tb.noBoxes then
      local q = 1.25 * r + 1.6
      box(v, a[1] - q, (a[2] or 0) - q, a[3] - q, a[1] + q, (a[2] or 0) + q, a[3] + q, { 0.2, 0.19, 0.23, 1 })
      if lamps then lamps[#lamps + 1] = { a[1], (a[2] or 0) + q * 0.3, a[3] + q + 0.4, tube = tb.id } end
    end
  end
end

local drawStream -- (defined with the drawing helpers below)

-- ---- state ---------------------------------------------------------------------------------------------------
local function lowGfx()
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end
function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local u = pr and pr.umbral
  return type(u) == "table" and u or nil
end
local function ctxOf(session, f)
  local store = session and session.store
  return {
    cond = function(c) local ok, r = pcall(function() return session.field:cond(c, f) end); return ok and r or false end,
    var = function(k) return store and store.var and store:var(k) end,
    -- umbral2: a GymMech14 receiver (crystal lens) lit right now
    lens = function(id)
      local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
      local st = HO and HO.state
      local o = st and st.byId and st.byId[id]
      return (o and o.lit) and true or false
    end,
  }
end
local function collOf(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.coll and st.coll.setDyn then return st.coll end
  if f and f.coll and f.coll.setDyn then return f.coll end
  return nil
end
local function setBlock(u, f, id, shape)
  local c = collOf(f)
  if c then c:setDyn("umb_" .. id, shape); u.dyn[id] = shape and true or nil end
end
local function partyOf(f)
  local shop = f and f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end
-- umbral2: the tier of the LEAD (the first able member) - the fog's light
function M.leadTier(f)
  local ok, Seam = pcall(require, "src.colosseum.plus.umbral.LightSeam")
  if not ok then return 0 end
  local pw = Seam.party(partyOf(f))
  return pw.lead or 0
end

-- the captive POKeMON's model (its disc battle model by reference: legends/LegendField's way)
local function podActor(f, p)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, p.species, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local ok, mdl = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  if not (ok and mdl and mdl.mesh) then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local a = A.new(mdl, nil, p.x, 6, p.z, p.f or 0)
  local info = d and d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = math.max(0.1, math.min(4, (p.mh or ((p.h or 26) * 0.7)) / mh))
  a.umbralScale = sc
  a.world = function(self)
    local r = math.rad(self.facing)
    local k = sc * (self.umbralPulse or 1)
    local c, sn = math.cos(r) * k, math.sin(r) * k
    return { c, 0, sn, self.x, 0, k, 0, self.y, -sn, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.umbralPod = 0, p.id
  return a
end

-- a flat quad on the floor (y), the vertex colour rgba
local function floorQuad(v, x0, z0, x1, z1, y, c)
  quad(v, { x0, y, z1, 0, 1, c[1], c[2], c[3], c[4] }, { x1, y, z1, 1, 1, c[1], c[2], c[3], c[4] },
    { x1, y, z0, 1, 0, c[1], c[2], c[3], c[4] }, { x0, y, z0, 0, 0, c[1], c[2], c[3], c[4] })
end

function M.build(session, f)
  local def = M.def(f)
  if not def or not (love and love.graphics) then return nil end
  local u = { def = def, rec = f.rec, t = 0, low = lowGfx(), dyn = {}, lit = {}, open = {}, flood = {}, clear = {}, pods = {}, puffs = {}, vent = {},
    freeAt = {}, bursts = {}, jlamps = {}, hurtT = 0 }
  local ctx = ctxOf(session, f)
  u.ctx = ctx
  -- umbral2: the hall's extents (the steel shade, the light shafts' ceiling)
  local gd = f.rec.plusRoom and f.rec.plusRoom.ground
  if type(gd) == "table" and gd.x0 then u.hall = { x0 = gd.x0, z0 = gd.z0, x1 = gd.x1, z1 = gd.z1, h = gd.wallH or 110 } end
  -- the static steel (tanks, pods, trench lips, film frames, tube clamps + junction boxes)
  local v = {}
  for _, t in ipairs(def.tanks or {}) do M.tankSteel(v, t) end
  for _, p in ipairs(def.pods or {}) do M.podSteel(v, p) end
  for _, tr in ipairs(def.trenches or {}) do M.trenchLip(v, tr) end
  for _, fm in ipairs(def.films or {}) do M.filmFrame(v, fm) end
  for _, tb in ipairs(def.tubes or {}) do M.tubeFittings(v, tb, u.jlamps) end
  u.steel = mesh(v)
  -- the fluid columns (one mesh per tank: its own level / light)
  u.fluid = {}
  for _, t in ipairs(def.tanks or {}) do
    local fv = {}
    local y = (t.y or 0) + M.PLINTH + 9
    local top = y + ((t.h or 60) - 15) * (t.level or 0.86)
    M.cylinder(fv, t.x, t.z, (t.r or 18) - 1.2, y, top, 24, { 1, 1, 1, 1 })
    M.disc(fv, t.x, t.z, (t.r or 18) - 1.2, top, 24, { 0.9, 0.9, 0.9, 1 })
    u.fluid[#u.fluid + 1] = { def = t, mesh = mesh(fv), top = top, bot = y }
  end
  -- the glass (tanks + pods)
  local gv = {}
  for _, t in ipairs(def.tanks or {}) do M.cylinder(gv, t.x, t.z, t.r or 18, (t.y or 0) + M.PLINTH + 9, (t.y or 0) + M.PLINTH + (t.h or 60) - 6, 24, { 1, 1, 1, 1 }) end
  for _, p in ipairs(def.pods or {}) do M.cylinder(gv, p.x, p.z, p.r or 10, 6, (p.h or 26) + 6, 18, { 1, 1, 1, 1 }) end
  u.glass = mesh(gv)
  -- one haze per pod (a pod whose line is cut turns gold on its own: `lit`)
  u.hazes = {}
  for i, p in ipairs(def.pods or {}) do
    local hv = {}
    M.cylinder(hv, p.x, p.z, (p.r or 10) - 0.6, 6, (p.h or 26) + 6, 18, { 1, 1, 1, 0.27 })
    u.hazes[i] = mesh(hv)
  end
  -- the tubes (one mesh each: its own flow)
  u.tubes = {}
  for _, tb in ipairs(def.tubes or {}) do
    local tv = {}
    local L = M.tubeVerts(tv, tb.pts, tb.r or 2.2, 8, { 1, 1, 1, 1 })
    u.tubes[#u.tubes + 1] = { def = tb, mesh = mesh(tv), len = L }
  end
  -- umbral2: HAZARD STRIPING on the floor (walkway edges, danger lines)
  if def.stripes and #def.stripes > 0 then
    local sv = {}
    for _, s in ipairs(def.stripes) do floorQuad(sv, s[1], s[2], s[3], s[4], s.y or 0.45, { 1, 1, 1, 1 }) end
    u.stripes = mesh(sv)
  end
  -- umbral2: the STEEL SHADE - a multiply over the hall's floor and its three standing walls (props, people and our own
  -- machinery are drawn in front of it and keep their light): the near-black steel the critique asked for
  if def.shade ~= false and u.hall then
    local H = u.hall
    local sv = {}
    local w = { 1, 1, 1, 1 }
    floorQuad(sv, H.x0, H.z0, H.x1, H.z1, 0.3, w)
    local i = 0.7
    quad(sv, { H.x0, 0, H.z0 + i, 0, 0, 1, 1, 1, 1 }, { H.x1, 0, H.z0 + i, 0, 0, 1, 1, 1, 1 }, { H.x1, H.h, H.z0 + i, 0, 0, 1, 1, 1, 1 }, { H.x0, H.h, H.z0 + i, 0, 0, 1, 1, 1, 1 })
    quad(sv, { H.x0 + i, 0, H.z0, 0, 0, 1, 1, 1, 1 }, { H.x0 + i, 0, H.z1, 0, 0, 1, 1, 1, 1 }, { H.x0 + i, H.h, H.z1, 0, 0, 1, 1, 1, 1 }, { H.x0 + i, H.h, H.z0, 0, 0, 1, 1, 1, 1 })
    quad(sv, { H.x1 - i, 0, H.z0, 0, 0, 1, 1, 1, 1 }, { H.x1 - i, 0, H.z1, 0, 0, 1, 1, 1, 1 }, { H.x1 - i, H.h, H.z1, 0, 0, 1, 1, 1, 1 }, { H.x1 - i, H.h, H.z0, 0, 0, 1, 1, 1, 1 })
    -- the room's own inner walls (maze channels, casings): their tops and faces get the same steel
    -- cpmap5: the walls as they are DRAWN (polish/PolishEdge.drawWalls: the camera's side cut low, sculpted rock left out). With the
    -- collision's full-height boxes the shade of walls nobody sees stood between the eye and Wes, one over another: the round labs of
    -- the Launch Base were black pools he vanished in
    local okW, dw = pcall(require("src.colosseum.plus.polish.PolishEdge").drawWalls, gd, true)
    for _, b in ipairs(M.FULL_SHADE ~= true and okW and dw or gd.walls or {}) do
      local x0, z0, x1, z1, h = b[1] - 0.6, b[2] - 0.6, b[3] + 0.6, b[4] + 0.6, (b[5] or 40) + 0.4
      if type(gd.camCut) == "table" and M.FULL_SHADE ~= true and h < (gd.camCut.h or 12) + 1 then x0, z0, x1, h = x0 - 0.4, z0 - 0.4, x1 + 0.4, h + 1.6 end -- (over the cut wall's coping)
      floorQuad(sv, x0, z0, x1, z1, h, w)
      quad(sv, { x0, 0, z1, 0, 0, 1, 1, 1, 1 }, { x1, 0, z1, 0, 0, 1, 1, 1, 1 }, { x1, h, z1, 0, 0, 1, 1, 1, 1 }, { x0, h, z1, 0, 0, 1, 1, 1, 1 })
    end
    u.shade = mesh(sv)
  end
  -- the trench pools, films, clouds: their state now (no animation on entry)
  for _, tr in ipairs(def.trenches or {}) do
    local on = M.test(tr.flood, ctx)
    u.flood[tr.id] = on and 1 or 0
    if tr.block ~= false then setBlock(u, f, tr.id, on and { tr.x0, tr.z0, tr.x1, tr.z1 } or nil) end
    local pv = {}
    floorQuad(pv, tr.x0, tr.z0, tr.x1, tr.z1, 0.6, { 1, 1, 1, 0.92 })
    u.pool = u.pool or {}
    u.pool[tr.id] = mesh(pv)
  end
  for _, fm in ipairs(def.films or {}) do
    local on = M.test(fm.open, ctx)
    u.open[fm.id] = on and 1.4 or 0
    setBlock(u, f, fm.id, (not on) and { fm.x0, fm.z - 4, fm.x1, fm.z + 4 } or nil)
    local h = fm.h or 40
    local pv = {}
    quad(pv, { fm.x0, 0, fm.z, 0, 1, 1, 1, 1, 0.86 }, { fm.x1, 0, fm.z, 1, 1, 1, 1, 1, 0.86 },
      { fm.x1, h, fm.z, 1, 0, 1, 1, 1, 0.86 }, { fm.x0, h, fm.z, 0, 0, 1, 1, 1, 0.86 })
    u.filmMesh = u.filmMesh or {}
    u.filmMesh[fm.id] = mesh(pv)
  end
  for _, cl in ipairs(def.clouds or {}) do
    local on = M.test(cl.clear, ctx)
    u.clear[cl.id] = on and 1 or 0
    setBlock(u, f, cl.id, (not on) and { cl.x0, cl.z0, cl.x1, cl.z1 } or nil)
    local n = floor(((cl.x1 - cl.x0) * (cl.z1 - cl.z0)) / (u.low and 600 or 230))
    cl._puffs = {}
    for k = 1, math.max(6, math.min(n, u.low and 60 or 180)) do
      cl._puffs[k] = { x = cl.x0 + (cl.x1 - cl.x0) * hash(k, 3, 1), z = cl.z0 + (cl.z1 - cl.z0) * hash(k, 7, 2),
        y = 2 + (cl.h or 40) * hash(k, 11, 3) * 0.7, s = 18 + 18 * hash(k, 5, 4), ph = hash(k, 9, 5) * 6 }
    end
  end
  -- the glows' light state
  u.secLit = M.test(def.section or false, ctx) and def.section ~= nil
  u.secAmt = u.secLit and 1 or 0
  for i, t in ipairs(def.tanks or {}) do u.lit["t" .. i] = (u.secLit or (t.lit and M.test(t.lit, ctx))) and 1 or 0 end
  for i, tb in ipairs(def.tubes or {}) do u.lit["b" .. i] = (u.secLit or (tb.lit and M.test(tb.lit, ctx))) and 1 or 0; u.lit["f" .. i] = M.test(tb.flow, ctx) and 1 or 0 end
  for i, gl in ipairs(def.glows or {}) do u.lit["g" .. i] = (u.secLit or (gl.lit and M.test(gl.lit, ctx))) and 1 or 0 end
  for i, p in ipairs(def.pods or {}) do u.lit["p" .. i] = (u.secLit or (p.lit and M.test(p.lit, ctx))) and 1 or 0 end
  -- the captives
  for _, p in ipairs(def.pods or {}) do
    if p.free == nil or not M.test(p.free, ctx) then
      local ok, a = pcall(podActor, f, p)
      if ok and a and f.npcs then f.npcs[#f.npcs + 1] = a; u.pods[p.id] = a; M.stats.pods = M.stats.pods + 1 end
    end
    setBlock(u, f, "pod_" .. p.id, { x = p.x, z = p.z, r = (p.r or 10) + 3 })
  end
  for _, t in ipairs(def.tanks or {}) do setBlock(u, f, "tank_" .. t.id, { x = t.x, z = t.z, r = (t.r or 18) + 4 }) end
  u.wheelAng = {}
  for _, w in ipairs(def.wheels or {}) do local st = tonumber(ctx.var(w.var) or w.default or 0) or 0; u.wheelAng[w.id] = st * pi / 2 end
  -- umbral2: the FOG (P5): its light radius now, its amount (0 once cleared)
  if def.fog then
    u.fogR = M.fogRadius(M.leadTier(f), def.fog.radius)
    u.fogA = M.test(def.fog.clear or false, ctx) and def.fog.clear ~= nil and 0 or 1
  end
  u.cooldown = 0
  u.roomObj = f.room
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  u.hoState = HO and HO.state or nil
  M.stats.builds = M.stats.builds + 1
  M.state = u
  return u
end

function M.release(f)
  local u = M.state
  if not u then return end
  for _, k in ipairs({ "steel", "glass", "stream", "stripes", "shade" }) do if u[k] and u[k].release then pcall(u[k].release, u[k]) end; u[k] = nil end
  for _, x in ipairs(u.fluid or {}) do if x.mesh then pcall(x.mesh.release, x.mesh) end end
  for _, x in ipairs(u.tubes or {}) do if x.mesh then pcall(x.mesh.release, x.mesh) end end
  for _, x in ipairs(u.hazes or {}) do if x and x.release then pcall(x.release, x) end end
  if f and f.npcs then
    local keep = {}
    for _, a in ipairs(f.npcs) do if not a.umbralPod then keep[#keep + 1] = a end end
    f.npcs = keep
  end
  M.state = nil
end

-- ---- per frame -------------------------------------------------------------------------------------------------
local function text(session, key)
  local ok, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, "e17", key, "en") end)
  if ok and s then return type(s) == "table" and s or { s } end
  return { key }
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

-- the vents' hurt on the party (+ the push back and a line); umbral2: a dark POOL hurts without the push (noPush)
local function hurt(session, f, u, vent, noPush)
  local party = partyOf(f)
  local total = 0
  for _, m in ipairs(party) do local d = M.hurtOf(m, vent.hurt or 0.08); if d > 0 then m.hp = m.hp - d; total = total + d end end
  M.stats.hurts = M.stats.hurts + 1
  sound(f, M.SOUND_HURT)
  local p = f.player
  if not noPush then
    local dx, dz = M.away(p.x, p.z, vent.x, vent.z)
    local nx, nz = p.x + dx * 16, p.z + dz * 16
    local c = collOf(f) or f.coll
    if c and c.pushWalls then local ok, px, pz = pcall(c.pushWalls, c, nx, p.y, nz, 4.5, 17); if ok and px then nx, nz = px, pz end end
    p.x, p.z = nx, nz
  end
  u.flash = 0.6
  local busy = f.events and (f.events.box or f.events.choiceBox)
  local seenKey = noPush and "poolSeen" or "hurtSeen"
  if not busy and f.events and (not noPush or not u[seenKey]) then
    local lines = text(session, noPush and "pool_hurt" or (u.hurtSeen and "vent_hurt_again" or "vent_hurt"))
    u[seenKey] = true
    local pages = require("src.colosseum.plus.PlusScript").pages(lines, { n = total })
    f.events.box = { pages = pages, page = 1, shown = 0, plus = true }
  end
end

function M.update(session, f, dt)
  local u = M.state
  if not u then return end
  u.t = u.t + dt
  local def = u.def
  u.poll = (u.poll or 0) - dt
  if u.poll <= 0 then
    u.poll = 0.25
    local ctx = u.ctx
    -- the section's takeover (a flip while Wes is here: the chime, the flare, the light shafts and the bloom)
    local sec = def.section ~= nil and M.test(def.section, ctx)
    if sec and not u.secLit then
      u.secLit = true
      u.flare = 1.6
      u.bloom = 3.2
      M.stats.takeovers = M.stats.takeovers + 1
      sound(f, M.SOUND_TAKEOVER)
    end
    u.secTarget = sec and 1 or 0
    u.targets = u.targets or {}
    for i, t in ipairs(def.tanks or {}) do
      local on = sec or (t.lit and M.test(t.lit, ctx))
      if on and (u.targets["t" .. i] or 0) == 0 and u.lit["t" .. i] < 0.5 and t.lit and not sec then u.flare = 1.2; u.bloom = 2.0; sound(f, M.SOUND_TAKEOVER); M.stats.flips = M.stats.flips + 1 end
      u.targets["t" .. i] = on and 1 or 0
    end
    for i, tb in ipairs(def.tubes or {}) do u.targets["b" .. i] = (sec or (tb.lit and M.test(tb.lit, ctx))) and 1 or 0; u.targets["f" .. i] = M.test(tb.flow, ctx) and 1 or 0 end
    for i, gl in ipairs(def.glows or {}) do u.targets["g" .. i] = (sec or (gl.lit and M.test(gl.lit, ctx))) and 1 or 0 end
    for i, p in ipairs(def.pods or {}) do
      local on = sec or (p.lit and M.test(p.lit, ctx))
      if on and (u.targets["p" .. i] or 0) == 0 and (u.lit["p" .. i] or 0) < 0.5 and not sec then u.bloom = math.max(u.bloom or 0, 1.4); sound(f, M.SOUND_OPEN) end
      u.targets["p" .. i] = on and 1 or 0
    end
    for _, tr in ipairs(def.trenches or {}) do
      local on = M.test(tr.flood, ctx)
      u.targets["tr_" .. tr.id] = on and 1 or 0
      -- the block follows at once when the pool rises; it lifts once the pool has sunk
      if tr.block ~= false and on and not u.dyn[tr.id] then setBlock(u, f, tr.id, { tr.x0, tr.z0, tr.x1, tr.z1 }) end
    end
    for _, fm in ipairs(def.films or {}) do
      if M.test(fm.open, ctx) and u.dyn[fm.id] then setBlock(u, f, fm.id, nil); sound(f, M.SOUND_OPEN); u.flare = 1.0 end
      u.targets["fm_" .. fm.id] = M.test(fm.open, ctx) and 1.4 or 0
    end
    for _, cl in ipairs(def.clouds or {}) do
      if M.test(cl.clear, ctx) and u.dyn[cl.id] then setBlock(u, f, cl.id, nil); u.bloom = math.max(u.bloom or 0, 1.5) end
      u.targets["cl_" .. cl.id] = M.test(cl.clear, ctx) and 1 or 0
    end
    -- the captives: once free, each POKeMON first REACTS to the light (it rises and pulses gold in its pod for a beat),
    -- then the pod empties in a burst of sparks
    for _, p in ipairs(def.pods or {}) do
      local a = u.pods[p.id]
      if p.free ~= nil and a and M.test(p.free, ctx) and not u.freeAt[p.id] then
        u.freeAt[p.id] = u.t + (p.freeDelay or def.freeDelay or 2.6)
        a.umbralT0 = u.t
      end
    end
    -- the fog's light follows the LEAD
    if def.fog then u.fogTo = M.fogRadius(M.leadTier(f), def.fog.radius); u.fogClear = def.fog.clear ~= nil and M.test(def.fog.clear, ctx) end
  end
  -- the reacting captives
  for _, p in ipairs(def.pods or {}) do
    local a = u.pods[p.id]
    local at = u.freeAt[p.id]
    if a and at then
      local k = u.t - (a.umbralT0 or u.t)
      a.y = 6 + math.min(1, k * 1.2) * 4 + sin(k * 7) * 1.2
      a.umbralPulse = 1 + 0.06 * sin(k * 9)
      if u.t >= at then
        local keep = {}
        for _, x in ipairs(f.npcs or {}) do if x.umbralPod ~= p.id then keep[#keep + 1] = x end end
        f.npcs = keep
        u.pods[p.id] = nil
        u.bursts[#u.bursts + 1] = { x = p.x, y = (p.h or 26) * 0.5 + 6, z = p.z, t0 = u.t }
        sound(f, M.SOUND_OPEN)
      end
    end
  end
  for i = #u.bursts, 1, -1 do if u.t - u.bursts[i].t0 > 1.6 then table.remove(u.bursts, i) end end
  local T = u.targets or {}
  for k, v in pairs(T) do
    local c1 = k:sub(1, 1)
    if c1 == "t" and k:sub(1, 3) ~= "tr_" then u.lit[k] = M.ease(u.lit[k] or 0, v, 0.6, dt)
    elseif c1 == "b" or c1 == "g" or c1 == "p" then u.lit[k] = M.ease(u.lit[k] or 0, v, 0.6, dt)
    elseif c1 == "f" and k:sub(1, 3) ~= "fm_" then u.lit[k] = M.ease(u.lit[k] or 0, v, 1.5, dt) end
  end
  u.secAmt = M.ease(u.secAmt or 0, u.secTarget or 0, 0.6, dt)
  for _, tr in ipairs(def.trenches or {}) do
    local to = T["tr_" .. tr.id]
    if to then
      u.flood[tr.id] = M.ease(u.flood[tr.id] or 0, to, 0.45, dt)
      if tr.block ~= false and to == 0 and u.flood[tr.id] < 0.05 and u.dyn[tr.id] then setBlock(u, f, tr.id, nil) end
    end
  end
  for _, fm in ipairs(def.films or {}) do local to = T["fm_" .. fm.id]; if to then u.open[fm.id] = M.ease(u.open[fm.id] or 0, to, 0.8, dt) end end
  for _, cl in ipairs(def.clouds or {}) do local to = T["cl_" .. cl.id]; if to then u.clear[cl.id] = M.ease(u.clear[cl.id] or 0, to, 0.4, dt) end end
  for _, w in ipairs(def.wheels or {}) do
    local st = tonumber(u.ctx.var(w.var) or w.default or 0) or 0
    u.wheelAng[w.id] = M.ease(u.wheelAng[w.id] or 0, st * pi / 2, pi, dt)
  end
  if def.fog then
    u.fogR = M.ease(u.fogR or 14, u.fogTo or u.fogR or 14, 60, dt)
    u.fogA = M.ease(u.fogA or 1, u.fogClear and 0 or 1, 0.5, dt)
  end
  if u.flare then u.flare = u.flare - dt; if u.flare <= 0 then u.flare = nil end end
  if u.bloom then u.bloom = u.bloom - dt; if u.bloom <= 0 then u.bloom = nil end end
  if u.flash then u.flash = u.flash - dt; if u.flash <= 0 then u.flash = nil end end
  -- the hazard vents and the dark pools (not while a box / battle / script holds Wes)
  u.cooldown = max(0, (u.cooldown or 0) - dt)
  local p = f.player
  local busy = f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase))
  for _, vt in ipairs(def.vents or {}) do
    local off = (vt.off and M.test(vt.off, u.ctx)) or (vt.on and not M.test(vt.on, u.ctx))
    local on, k = M.puffOn(vt, u.t)
    u.vent[vt.id] = (not off) and on and k or nil
    if (not off) and on and p and not busy and u.cooldown <= 0 then
      local r = vt.r or 12
      if (p.x - vt.x) ^ 2 + (p.z - vt.z) ^ 2 < r * r then hurt(session, f, u, vt); u.cooldown = 1.5 end
    end
  end
  for _, tr in ipairs(def.trenches or {}) do
    if tr.block == false and tr.hurt and p and not busy and u.cooldown <= 0 and (u.flood[tr.id] or 0) > 0.5 and M.inRect(p.x, p.z, tr) then
      hurt(session, f, u, { x = p.x, z = p.z, hurt = tr.hurt }, true)
      u.cooldown = tr.every or 1.6
    end
  end
end

-- ---- drawing -----------------------------------------------------------------------------------------------------
local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp1
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  a = (a or 1) * FX9.nearK(x, y, z, s) -- cpfxp1: never over the whole picture when the camera is close
  if a <= 0 then return end -- cpfxp1
  quad(v, { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, 0, 1, r, g, b, a },
    { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, 1, 1, r, g, b, a },
    { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, 1, 0, r, g, b, a },
    { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, 0, 0, r, g, b, a })
end
-- a flat glow on the floor (a puff texture lying down)
local function decal(v, x, z, s, y, r, g, b, a)
  quad(v, { x - s, y, z + s, 0, 1, r, g, b, a }, { x + s, y, z + s, 1, 1, r, g, b, a }, { x + s, y, z - s, 1, 0, r, g, b, a }, { x - s, y, z - s, 0, 0, r, g, b, a })
end
-- a vertical LIGHT SHAFT turned to the camera about the y axis: transparent at the ceiling, strong low down
local function shaft(v, x, z, w, y0, y1, rx, rz, r, g, b, a)
  local L = sqrt(rx * rx + rz * rz)
  if L < 0.001 then rx, rz = 1, 0 else rx, rz = rx / L, rz / L end
  local ym = y0 + (y1 - y0) * 0.35
  local function q(ya, yb, aa, ab, wa, wb)
    quad(v, { x - rx * wa, ya, z - rz * wa, 0, 1, r, g, b, aa }, { x + rx * wa, ya, z + rz * wa, 1, 1, r, g, b, aa },
      { x + rx * wb, yb, z + rz * wb, 1, 0, r, g, b, ab }, { x - rx * wb, yb, z - rz * wb, 0, 0, r, g, b, ab })
  end
  q(y0, ym, a * 0.55, a, w * 1.15, w)
  q(ym, y1, a, 0, w, w * 0.7)
end
drawStream = function(u, verts, tex)
  if #verts == 0 then return end
  local g = love.graphics
  local need = #verts
  if not u.stream or u.streamN < need then
    if u.stream then pcall(u.stream.release, u.stream) end
    u.streamN = max(need, 1536)
    u.stream = g.newMesh(FMT, u.streamN, "triangles", "stream")
  end
  u.stream:setVertices(verts, 1, need)
  u.stream:setDrawRange(1, need)
  u.stream:setTexture(tex)
  g.draw(u.stream)
end
local function lightOf(st)
  local light = st and st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.55 }, inf = { { 0.25, 0.85, 0.46, 0.7, 0.7, 0.75 } } }
  local sun = Ls.inf and Ls.inf[1] or { 0.25, 0.85, 0.46, 0.7, 0.7, 0.75 }
  return Ls.amb or { 0.5, 0.5, 0.55 }, sun
end
local function lerp3(a, b, k) return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k end
local DARK_GLOW, LIGHT_GLOW = { 0.62, 0.22, 0.95 }, { 1.0, 0.8, 0.38 }
M.SHADE_DARK = { 0.30, 0.28, 0.36 }   -- the steel shade before the takeover (multiply: near-black steel)
M.SHADE_LIGHT = { 0.82, 0.78, 0.70 }  -- after (warm, but still steel)

function M.draw3d(st, f, vp, view, vw, vh)
  local u = M.state
  if M.OFF or not u or u.rec ~= (f and f.rec) then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local def = u.def
  u.vp, u.vw, u.vh = vp, vw, vh
  local amb, sun = lightOf(st)
  local noise = noiseImage()
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  -- umbral2: the steel shade first (a multiply over the floor and walls only: what stands in front keeps its light)
  local shC = shader("col", SH_COL)
  if shC and u.shade then
    g.setShader(shC); sendVP(shC, vp)
    local sd = def.shadeDark or M.SHADE_DARK
    local r, gg, b = lerp3(sd, M.SHADE_LIGHT, u.secAmt or 0)
    g.setColor(r, gg, b, 1)
    g.setDepthMode("lequal", false)
    g.setBlendMode("multiply", "premultiplied")
    g.draw(u.shade)
    g.setBlendMode("alpha")
    g.setColor(1, 1, 1, 1)
  end
  -- hazard striping
  local shS0 = u.stripes and shader("stripe", SH_STRIPE)
  if shS0 then
    g.setShader(shS0); sendVP(shS0, vp)
    shS0:send("noiseTex", noise)
    shS0:send("lit", u.secAmt or 0)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    g.draw(u.stripes)
  end
  -- steel (opaque)
  local shL = shader("lit", SH_LIT)
  if shL then
    g.setShader(shL); sendVP(shL, vp)
    shL:send("noiseTex", noise)
    shL:send("tint", { min(1.3, amb[1] + sun[4] * 0.6 + 0.2), min(1.3, amb[2] + sun[5] * 0.6 + 0.2), min(1.35, amb[3] + sun[6] * 0.6 + 0.25) })
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    CUT.send(shL) -- townfit6
    if u.steel then g.draw(u.steel) end
    CUT.send(shL, true) -- townfit6: closed again for whatever else draws with it
    if def.wheels and #def.wheels > 0 then
      local wv = {}
      for _, w in ipairs(def.wheels) do M.wheelVerts(wv, w, u.wheelAng[w.id] or 0) end
      drawStream(u, wv, nil)
    end
  end
  -- the concentrate in the tanks
  local shF = shader("fluid", SH_FLUID)
  if shF then
    g.setShader(shF); sendVP(shF, vp)
    shF:send("noiseTex", noise)
    shF:send("t", u.t)
    shF:send("tint", 1.0 + (u.flare and 0.4 * u.flare or 0))
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    for i, x in ipairs(u.fluid) do
      if x.mesh then
        shF:send("lit", u.lit["t" .. i] or 0)
        shF:send("top", x.top or 60); shF:send("bot", x.bot or 0)
        g.draw(x.mesh)
      end
    end
  end
  -- the tubes
  local shT = shader("tube", SH_TUBE)
  if shT then
    g.setShader(shT); sendVP(shT, vp)
    shT:send("t", u.t)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    for i, x in ipairs(u.tubes) do
      if x.mesh then
        shT:send("lit", u.lit["b" .. i] or 0)
        shT:send("flow", u.lit["f" .. i] or 0)
        shT:send("speed", x.def.speed or 34)
        g.draw(x.mesh)
      end
    end
  end
  -- pools of flooded trenches and the films (translucent sheets)
  local shS = shader("sheet", SH_SHEET)
  if shS then
    g.setShader(shS); sendVP(shS, vp)
    shS:send("noiseTex", noise)
    shS:send("t", u.t)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    for _, tr in ipairs(def.trenches or {}) do
      local k = u.flood[tr.id] or 0
      local m = u.pool and u.pool[tr.id]
      if m and k > 0.02 then
        shS:send("open", 0); shS:send("lit", tr.lit and M.test(tr.lit, u.ctx) and 1 or 0)
        g.setColor(1, 1, 1, k)
        g.draw(m)
      end
    end
    g.setColor(1, 1, 1, 1)
    for _, fm in ipairs(def.films or {}) do
      local k = u.open[fm.id] or 0
      local m = u.filmMesh and u.filmMesh[fm.id]
      if m and k < 1.38 then shS:send("open", k); shS:send("lit", 0); g.draw(m) end
    end
  end
  -- the glass (tanks, pods) and the pods' haze, after the POKeMON inside (drawn with the actors)
  local shG = shader("glass", SH_GLASS)
  if shG then
    g.setShader(shG); sendVP(shG, vp)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    for i, hz in ipairs(u.hazes or {}) do
      local k = u.lit["p" .. i] or 0
      shG:send("lit", k)
      local r, gg, b = lerp3({ 0.6, 0.35, 0.9 }, { 1.0, 0.85, 0.5 }, k)
      g.setColor(r, gg, b, 1)
      g.draw(hz)
    end
    shG:send("lit", u.secAmt or 0)
    g.setColor(1, 1, 1, 1)
    if u.glass then g.draw(u.glass) end
  end
  -- puffs (clouds, vents) and glows
  local shX = shader("tex", SH_TEX)
  if shX then
    g.setShader(shX); sendVP(shX, vp)
    g.setDepthMode("lequal", false)
    shX:send("tint", { 1, 1, 1 })
    local v = {}
    for _, cl in ipairs(def.clouds or {}) do
      local k = 1 - (u.clear[cl.id] or 0)
      if k > 0.02 then
        for _, pf in ipairs(cl._puffs or {}) do
          local dx, dz = sin(u.t * 0.3 + pf.ph) * 6, cos(u.t * 0.23 + pf.ph) * 5
          local c = 0.06 + 0.05 * sin(u.t * 0.7 + pf.ph)
          bill(v, pf.x + dx, pf.y + sin(u.t * 0.5 + pf.ph) * 2, pf.z + dz, rx, ry, rz, ux, uy, uz, pf.s * (0.8 + 0.4 * k), c + 0.04, c * 0.4, c + 0.1, 0.92 * k)
        end
      end
    end
    for _, vt in ipairs(def.vents or {}) do
      local k = u.vent[vt.id]
      if k then
        local d = vt.dur or 1.2
        local life = k / d
        for j = 1, (u.low and 4 or 8) do
          local a = j / 8 * 2 * pi + vt.x
          local rr = (vt.r or 12) * (0.25 + life * 0.9)
          bill(v, vt.x + sin(a) * rr * 0.6, 3 + life * 26 + j, vt.z + cos(a) * rr * 0.6, rx, ry, rz, ux, uy, uz, 7 + life * 10, 0.16, 0.04, 0.24, 0.82 * (1 - life))
        end
      end
    end
    g.setBlendMode("alpha")
    drawStream(u, v, puffImage())
    -- additive light: floor glow pools, tank / pod / glow billboards, status lamps, bubbles, sparks
    v = {}
    local secK = u.secAmt or 0
    for i, gl in ipairs(def.glows or {}) do
      local k = u.lit["g" .. i] or 0
      local r, gg, b = lerp3(DARK_GLOW, LIGHT_GLOW, k)
      local pulse = 0.8 + 0.2 * sin(u.t * (gl.pulse or 1.6) + i)
      bill(v, gl[1], gl[2], gl[3], rx, ry, rz, ux, uy, uz, gl[4], r, gg, b, (gl.a or 0.45) * pulse)
      decal(v, gl[1], gl[3], gl[4] * 1.3, 0.5, r, gg, b, (gl.a or 0.45) * 0.55 * pulse)
    end
    for i, t in ipairs(def.tanks or {}) do
      local k = u.lit["t" .. i] or 0
      local r, gg, b = lerp3(DARK_GLOW, LIGHT_GLOW, k)
      local pulse = 0.75 + 0.25 * sin(u.t * 0.9 + i * 1.7)
      local a = (0.30 + 0.25 * k) * pulse + (u.flare and 0.35 * u.flare or 0)
      local by = (t.y or 0) + M.PLINTH
      bill(v, t.x, by + (t.h or 60) * 0.5, t.z + (t.r or 18) + 2, rx, ry, rz, ux, uy, uz, (t.r or 18) * 1.5, r, gg, b, min(1, a))
      -- the tank's light pooled on the floor round its plinth (the main light of the room)
      decal(v, t.x, t.z + (t.r or 18) * 0.4, (t.r or 18) * 2.6, 0.55, r, gg, b, min(0.85, 0.42 * pulse + 0.25 * k))
      -- bubbles rising through the concentrate
      local fl = u.fluid[i]
      if fl then
        local H = (fl.top or 60) - (fl.bot or 0)
        for j = 1, (u.low and 2 or 6) do
          local ph = hash(i, j, 7)
          local yy = (fl.bot or 0) + ((u.t * (6 + 5 * hash(i, j, 3)) + ph * H) % max(1, H))
          local ang = ph * 6.28 + u.t * 0.4
          local rr = (t.r or 18) * (0.25 + 0.5 * hash(j, i, 9))
          local bs = 0.9 + 1.1 * hash(i, j, 11)
          local br, bg, bb = lerp3({ 0.85, 0.6, 1.0 }, { 1.0, 0.95, 0.8 }, k)
          bill(v, t.x + sin(ang) * rr, yy, t.z + cos(ang) * rr, rx, ry, rz, ux, uy, uz, bs, br, bg, bb, 0.55)
        end
      end
    end
    for i, p in ipairs(def.pods or {}) do
      local k = max(secK, u.lit["p" .. i] or 0)
      local r, gg, b = lerp3(DARK_GLOW, LIGHT_GLOW, k)
      local a = 0.25 + 0.1 * sin(u.t * 2.1 + p.x)
      local pa = u.pods[p.id]
      if pa and pa.umbralT0 then a = a + 0.12 * (1 + sin((u.t - pa.umbralT0) * 9)) end -- the captive's pulse (it stays visible)
      bill(v, p.x, (p.h or 26) * 0.6, p.z + (p.r or 10), rx, ry, rz, ux, uy, uz, (p.r or 10) * 1.4, r, gg, b, a)
      decal(v, p.x, p.z, (p.r or 10) * 2.2, 0.5, r, gg, b, 0.35 + 0.2 * k)
    end
    -- status lamps: red, blinking, on the junction boxes and the room's own spots; green-gold once taken over
    local lamps = {}
    for _, l in ipairs(def.lamps or {}) do lamps[#lamps + 1] = l end
    for _, l in ipairs(u.jlamps or {}) do lamps[#lamps + 1] = l end
    for i, l in ipairs(lamps) do
      local on = (sin(u.t * (l.rate or 3.1) + i * 1.3) > -0.2) and 1 or 0.25
      local r, gg, b = lerp3({ 1.0, 0.12, 0.08 }, { 0.55, 1.0, 0.45 }, secK)
      bill(v, l[1], l[2], l[3], rx, ry, rz, ux, uy, uz, (l.s or 1.6), r, gg, b, 0.95 * on)
      bill(v, l[1], l[2], l[3], rx, ry, rz, ux, uy, uz, (l.s or 1.6) * 4, r, gg * 0.6, b * 0.6, 0.35 * on)
    end
    -- the sparks of a pod opening
    for _, bu in ipairs(u.bursts) do
      local k = (u.t - bu.t0) / 1.6
      for j = 1, 14 do
        local a = j / 14 * 6.28
        local rr = 4 + k * 26
        bill(v, bu.x + sin(a) * rr, bu.y + k * 18 + sin(j) * 4, bu.z + cos(a) * rr * 0.6, rx, ry, rz, ux, uy, uz, 2.2 * (1 - k) + 0.4, 1.0, 0.9, 0.55, 0.9 * (1 - k))
      end
    end
    g.setBlendMode("add")
    drawStream(u, v, puffImage())
  end
  -- umbral2: LIGHT SHAFTS from the ceiling into the tanks and pods - blazing during a takeover's flare, faint once lit
  if shC and u.hall then
    local v = {}
    local fk = u.flare and min(1, u.flare / 1.2) or 0
    local H = u.hall.h
    for i, t in ipairs(def.tanks or {}) do
      local k = u.lit["t" .. i] or 0
      local a = 0.55 * fk + 0.10 * k
      if a > 0.01 then shaft(v, t.x, t.z + 2, (t.r or 18) * 0.9, 0, H, rx, rz, 1.0, 0.86, 0.5, a) end
    end
    for i, p in ipairs(def.pods or {}) do
      local k = max(u.secAmt or 0, u.lit["p" .. i] or 0)
      local a = 0.3 * fk + 0.10 * k
      if a > 0.01 then shaft(v, p.x, p.z + 2, (p.r or 10) * 1.0, 0, H, rx, rz, 1.0, 0.9, 0.6, a) end
    end
    if #v > 0 then
      g.setShader(shC); sendVP(shC, vp)
      g.setDepthMode("lequal", false)
      g.setBlendMode("add")
      drawStream(u, v, nil)
    end
  end
  g.setShader()
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

local vignette
local function vignetteImage()
  if vignette then return vignette end
  local W, H = 64, 48
  local d = love.image.newImageData(W, H)
  d:mapPixel(function(x, y)
    local u, v = (x + 0.5) / W * 2 - 1, (y + 0.5) / H * 2 - 1
    local r = sqrt(u * u * 0.75 + v * v)
    local a = max(0, r - 0.45) / 0.8
    local top = max(0, -v - 0.4) * 0.8
    return 1, 1, 1, min(1, a * a + top * top)
  end)
  vignette = love.graphics.newImage(d)
  vignette:setFilter("linear", "linear")
  return vignette
end
local function project(u, x, y, z)
  local ok, Anim = pcall(require, "src.colosseum.plus.hm.HmAnim")
  if not (ok and Anim.project and u.vp) then return nil end
  return Anim.project(u.vp, x, y, z, u.vw, u.vh)
end
-- the RIM colour of Wes's light in the fog by the lead's tier
local RIM = { [0] = { 0.2, 0.1, 0.3 }, { 1.0, 0.85, 0.45 }, { 1.0, 0.95, 0.75 }, { 0.8, 0.95, 1.0 } }
-- after the post chain: the fog (P5), the violet grade + vignette (gold and faint once the section is taken over), the
-- takeover's BLOOM (soft gold blooms over every tank / pod / glow + a wash), a hurt flash
function M.drawScreen(st, f, vw, vh)
  local u = M.state
  if M.OFF or not u or u.rec ~= (f and f.rec) then return end
  local gr = u.def.grade
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  -- umbral2: the FOG of the settling galleries
  local def = u.def
  if def.fog and (u.fogA or 0) > 0.01 and u.vp then
    local sh = shader("fog", SH_FOG)
    local p = f.player
    local sx, sy = project(u, p.x, (p.y or 0) + 9, p.z)
    if sh and sx then
      local holes = {}
      local yaw = f.camYaw or 0
      local function hole(x, y, z, r)
        local qx, qy = project(u, x, y, z)
        local ex, ey = project(u, x + cos(yaw) * r, y, z - sin(yaw) * r)
        if qx and ex then holes[#holes + 1] = { qx, qy, math.max(3, sqrt((ex - qx) ^ 2 + (ey - qy) ^ 2)) } end
      end
      hole(p.x, (p.y or 0) + 9, p.z, u.fogR or 14)
      for _, q in ipairs(def.fog.spots or {}) do
        if #holes < 12 and (q.when == nil or M.test(q.when, u.ctx)) then hole(q[1], q.y or 4, q[2], q[3] or 24) end
      end
      local flat = {}
      for i = 1, 12 do local h = holes[i] or { -1e4, -1e4, 1 }; flat[i] = { h[1], h[2], h[3] } end
      local tier = M.leadTier(f)
      sh:send("holes", unpack(flat))
      sh:send("n", #holes)
      sh:send("rim", RIM[tier] or RIM[0])
      sh:send("t", u.t)
      g.setShader(sh)
      g.setColor(1, 1, 1, u.fogA or 1)
      g.rectangle("fill", 0, 0, vw, vh)
      g.setShader()
      u.fogHoles = #holes
    end
  end
  if gr then
    local k = u.secAmt or 0
    local r, gg, b = lerp3({ 0.22, 0.05, 0.32 }, { 1.0, 0.82, 0.45 }, k)
    g.setColor(r, gg, b, (gr.a or 0.12) * (1 - 0.6 * k))
    g.rectangle("fill", 0, 0, vw, vh)
    if (gr.vignette or 0) > 0 then
      local im = vignetteImage()
      g.setColor(0.04, 0.0, 0.07, gr.vignette * (1 - 0.5 * k))
      g.draw(im, 0, 0, 0, vw / im:getWidth(), vh / im:getHeight())
    end
  end
  -- umbral2: BLOOM - light flooding in (a takeover, a purge, a film, a cleared bank)
  if u.bloom and u.vp then
    local kb = min(1, u.bloom / 1.6)
    local im = puffImage()
    g.setBlendMode("add")
    local function bl(x, y, z, r, a)
      local qx, qy = project(u, x, y, z)
      local ex, ey = project(u, x + r, y, z)
      if qx and ex then
        local s = math.max(8, math.abs(ex - qx)) * 2.4
        g.setColor(1.0, 0.82, 0.45, a * kb)
        g.draw(im, qx - s, qy - s, 0, 2 * s / im:getWidth(), 2 * s / im:getHeight())
      end
    end
    for i, t in ipairs(def.tanks or {}) do if (u.lit["t" .. i] or 0) > 0.2 then bl(t.x, (t.y or 0) + M.PLINTH + (t.h or 60) * 0.5, t.z, (t.r or 18), 0.55) end end
    for i, p in ipairs(def.pods or {}) do if max(u.secAmt or 0, u.lit["p" .. i] or 0) > 0.2 then bl(p.x, (p.h or 26) * 0.6, p.z, (p.r or 10) * 1.2, u.pods[p.id] and 0.18 or 0.45) end end
    for i, gl in ipairs(def.glows or {}) do if (u.lit["g" .. i] or 0) > 0.2 then bl(gl[1], gl[2], gl[3], gl[4] * 0.6, 0.35) end end
    g.setColor(1.0, 0.86, 0.55, 0.11 * kb)
    g.rectangle("fill", 0, 0, vw, vh)
    g.setBlendMode("alpha")
  end
  if u.flare then
    g.setColor(1.0, 0.9, 0.6, 0.22 * min(1, u.flare))
    g.rectangle("fill", 0, 0, vw, vh)
  end
  if u.flash then
    g.setColor(0.25, 0.05, 0.35, 0.5 * min(1, u.flash / 0.6))
    g.rectangle("fill", 0, 0, vw, vh)
  end
  g.pop()
  g.setColor(1, 1, 1, 1)
end

-- HmGround's tick: build on entering a room with `umbral`, release on leaving, update
-- umbral3: RECOLOURED MATERIALS on a + person (`umbralTint = { r, g, b, parts = { ix ... }? }` on an npc): LISETTE's look
-- (a disc character by reference, its materials' diffuse multiplied while it draws - the shared model is put back after
-- every draw). Works in any + room or overlay; called from the tick below (one pass per new actor).
function M.tintActor(a, t)
  if type(a) ~= "table" or a.umbralTinted or type(t) ~= "table" then return false end
  local mesh = a.m and a.m.mesh
  if not (mesh and mesh.parts) then return false end
  local sel
  if type(t.parts) == "table" then sel = {}; for _, ix in ipairs(t.parts) do sel[ix] = true end end
  local draw = a.draw
  a.umbralTinted = true
  a.draw = function(self, vp, view, opts)
    local saved = {}
    for i, p in ipairs(mesh.parts) do
      if p.diffuse and (not sel or sel[i]) then
        saved[i] = p.diffuse
        p.diffuse = { p.diffuse[1] * t[1], p.diffuse[2] * t[2], p.diffuse[3] * t[3], p.diffuse[4] }
      end
    end
    local ok, n = pcall(draw, self, vp, view, opts)
    for i, d in pairs(saved) do mesh.parts[i].diffuse = d end
    return ok and n or 0
  end
  M.stats.tinted = (M.stats.tinted or 0) + 1
  return true
end
local function tintPass(f)
  for _, a in ipairs(f and f.npcs or {}) do
    if not a.umbralTinted and type(a.plus) == "table" and a.plus.umbralTint then pcall(M.tintActor, a, a.plus.umbralTint) end
  end
end

function M.tick(session, f, dt)
  tintPass(f) -- umbral3
  local u = M.state
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  -- a new room object (re-entry, a warp into the same room) or new obstacle colliders: build again
  if u and (not f or u.rec ~= f.rec or u.roomObj ~= f.room or (hs and u.hoState ~= hs)) then M.release(f); u = nil end
  if not u then
    if not M.def(f) or not (f and f.player) then return end
    local ok, made = pcall(M.build, session, f)
    if not ok then M.lastError = tostring(made); pcall(function() require("src.core.Logger").info("colosseum+ umbral: build failed %s", tostring(made)) end); f.rec.plusRoom.umbral = nil; return end
    u = made
  end
  if u then M.update(session, f, dt) end
end

pcall(function() require("src.colosseum.plus.modelsplus.MpUmbral").install(M) end) -- modelsplus1: the rebuilt pod / tube fittings / valve wheel / film frame (plus/modelsplus)
return M
