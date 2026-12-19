-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEOXYS round 1: THE FALLEN STAR's space look and space rules (LQ14, COLOSSEUM_PLUS.md 8 / 22). Everything
-- here is ORIGINAL geometry and shaders built in code (the disc has no rockets, no starfields, no Earth); the rooms' walls,
-- floors, lab machines and props stay the disc's by reference. A + room's `space` record:
--
--   space = {
--     sky = { stars = n?, earth = { dir = { x, y, z }, size = <deg>, rot? }?, sun = { dir, size }? },  -- behind the room:
--                                          -- a starfield at infinity, EARTH (oceans, land, cloud bands, the terminator,
--                                          -- the blue rim) and a sun glare; the room's `clear` should be black
--     windows = { { x0, x1, z, y0, y1, earth? (0..1 across) } },  -- VIEWPORTS on a north wall: space inside the frame
--                                          -- (a steel frame + mullions); the room's `stage` (a number) or `stageVar` (a + var):
--                                          -- 0 GROUND (blue sky), 1 ASCENT, 2 ORBIT (Earth's curve), 3 DOCKING (the platform)
--     rocket = { x, z, h?, r?, gantry = true?, lift = <cond>?, hide = <cond>? },  -- THE ROCKET on its pad (white body,
--                                          -- black roll bands, fins, nose, engine bells) and the GANTRY tower; `lift`
--                                          -- starts the LIFTOFF (fire, smoke billows, the climb); `hide` = gone (flown)
--     breaches = { { x0, z0, x1, z1, sealed = <cond> } },   -- a HULL BREACH in the deck: stars through the hole, air
--                                          -- streaming into it while open
--     air = { secs = 40, zones = { { x0, z0, x1, z1, sealed = <cond> } }, home = { x, z, f } },  -- OXYGEN: inside an
--                                          -- unsealed zone the O2 meter drains; at 0 Wes is pulled back to `home` (the last
--                                          -- airlock) with a full tank - no damage, never a soft-lock; refills outside
--     drift = { { x0, z0, x1, z1 } },      -- ZERO-G bays: floating debris and dust; the drift itself is hm "ice" obstacles
--                                          -- (push off, float straight until a handhold or a crate stops Wes) - their ice
--                                          -- sheet is hidden here; `rails` = handhold bars drawn as stops
--     rails = { { x, z, w?, f? } },        -- grab bars (drawn; their collision is the room's props / walls)
--     screens = { { x0, x1, z, y0, y1 } }, screenLit = <cond>?,  -- TRACKING SCREENS on a north wall (the flight's arc to the
--                                          -- moon; violet glitches while the crew hold the range, green once `screenLit`)
--     count = <var>?, shake = <var>?, hidePlayer = <var>?,  -- the LAUNCH HUD: T-minus digits, the camera's rumble, Wes
--                                          -- hidden while he sits in the rocket (the yard's liftoff shot)
--     grade = { r, g, b, a }?               -- a light screen grade (cold blue in orbit)
--   }
-- <cond> = a PlusCond record or { var = "ns.x", eq?, ne? } (UmbralLook.test). Installed by four "-- deoxys1" lines in
-- hm/HmGround (tick, drawBack, draw3d, drawScreen); a room without `space` costs one table lookup.

local M = {}
M.stats = { builds = 0, lifts = 0, airOuts = 0, drawMs = 0, stars = 0 }
M.AIR_SECS = 40
M.REFILL = 8 -- O2 seconds regained per second outside a breach zone
local sqrt, sin, cos, floor, min, max, abs, pi = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi
local UL = require("src.colosseum.plus.umbral.UmbralLook")

-- ---- pure helpers (tests) -------------------------------------------------------------------------------------------
function M.inRect(x, z, r) return x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 end
-- one O2 step: o2 (seconds left), dt, in = inside an unsealed breach zone -> new o2, out (true when it ran dry)
function M.airStep(o2, dt, inside, secs)
  secs = secs or M.AIR_SECS
  if inside then
    o2 = o2 - dt
    if o2 <= 0 then return secs, true end
    return o2, false
  end
  return min(secs, o2 + M.REFILL * dt), false
end
-- the rocket's climb (units) t seconds after ignition: 2.2 s of hold-down on the pad, then a = 46 u/s^2
function M.climb(t)
  local hold = 2.2
  if t <= hold then return 0 end
  local k = t - hold
  return 0.5 * 46 * k * k
end
-- the eye of a row-major lookAt view matrix (ModelMesh.lookAt)
function M.eyeOf(view)
  return -(view[1] * view[4] + view[5] * view[8] + view[9] * view[12]),
    -(view[2] * view[4] + view[6] * view[8] + view[10] * view[12]),
    -(view[3] * view[4] + view[7] * view[8] + view[11] * view[12])
end
-- the starfield: n directions on the sky sphere (deterministic), brightness and size; below the horizon too (space)
function M.starDirs(n, seed)
  local out = {}
  local s = seed or 7
  local function rnd() s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 end
  for i = 1, n do
    local z = rnd() * 2 - 1
    local a = rnd() * 2 * pi
    local r = sqrt(1 - z * z)
    local b = rnd()
    out[i] = { r * cos(a), z, r * sin(a), 0.35 + 0.65 * b * b, 0.6 + rnd() * 1.4, rnd() }
  end
  return out
end
local function test(c, ctx) return UL.test(c, ctx) end
M.test = test

-- ---- shaders --------------------------------------------------------------------------------------------------------
local VS = [[
uniform mat4 viewProj;
uniform float flipY;
varying vec3 vWorld;
varying vec2 vUv;
#ifdef VERTEX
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
local SH_COL = VS .. [[
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) { return color; }
#endif
]]
local SH_TEX = VS .. [[
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) { return Texel(tex, vUv) * color; }
#endif
]]
-- painted metal: the vertex colour, a faint noise grain and the room's light
local SH_LIT = VS .. [[
#ifdef PIXEL
uniform vec3 tint;
uniform Image noiseTex;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float n = Texel(noiseTex, vWorld.xz / 21.0 + vWorld.y / 33.0).r;
    return vec4(color.rgb * tint * (0.9 + 0.2 * n), color.a);
}
#endif
]]
-- EARTH on a billboard (uv -1..1): oceans, continents and cloud bands from the noise texture turned with the longitude,
-- the terminator by the sun's direction (billboard space), the blue atmosphere rim
local SH_EARTH = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float t;
uniform vec3 sunDir;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 q = vUv * 2.0 - 1.0;
    float r = length(q);
    if (r > 1.09) discard;
    float rim = smoothstep(1.09, 1.0, r);
    if (r > 1.0) {
        float a = rim * 0.55 * max(0.15, dot(normalize(vec3(q, 0.0)), normalize(sunDir)) * 0.8 + 0.4);
        return vec4(0.35, 0.6, 1.0, a * color.a);
    }
    vec3 n = vec3(q.x, q.y, sqrt(max(0.0, 1.0 - r * r)));
    float lon = atan(n.x, n.z) / 6.2832 + t * 0.004;
    float lat = asin(n.y) / 3.1416 + 0.5;
    vec2 m = vec2(lon * 2.0, lat);
    float land = Texel(noiseTex, m * vec2(1.0, 1.4) + vec2(0.13, 0.2)).r * 0.65 + Texel(noiseTex, m * 3.1).r * 0.35;
    float cl = Texel(noiseTex, m * vec2(2.4, 5.0) + vec2(t * 0.003, 0.0)).r;
    float ice = smoothstep(0.86, 0.95, abs(lat - 0.5) * 2.0);
    vec3 ocean = mix(vec3(0.02, 0.10, 0.32), vec3(0.04, 0.22, 0.48), n.z);
    vec3 ground = mix(vec3(0.20, 0.34, 0.12), vec3(0.62, 0.50, 0.30), smoothstep(0.5, 0.7, Texel(noiseTex, m * 5.0).r));
    vec3 col = mix(ocean, ground, smoothstep(0.55, 0.6, land));
    col = mix(col, vec3(0.95), ice);
    col = mix(col, vec3(1.0), smoothstep(0.55, 0.8, cl) * 0.85);
    float lit = clamp(dot(n, normalize(sunDir)) * 1.4 + 0.15, 0.0, 1.0);
    col *= lit;
    col += vec3(0.25, 0.45, 0.9) * pow(1.0 - n.z, 3.0) * (0.3 + 0.7 * lit);
    // night side: a few city lights
    float city = step(0.62, land) * smoothstep(0.7, 0.75, Texel(noiseTex, m * 17.0).r) * (1.0 - smoothstep(0.0, 0.25, lit));
    col += vec3(1.0, 0.8, 0.4) * city * 0.6;
    return vec4(col, color.a);
}
#endif
]]
-- a VIEWPORT (uv 0..1 across the glass): the sky by `stage` - 0 GROUND's blue, 1 ASCENT (darkening, the first stars),
-- 2 ORBIT (black, stars, Earth's curved limb along the bottom), 3 DOCKING (+ the platform's lights growing)
local SH_WIN = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float t;
uniform float stage;
uniform float earthX;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vUv;
    float asc = clamp(stage, 0.0, 1.0);
    float orb = clamp(stage - 1.0, 0.0, 1.0);
    float dock = clamp(stage - 2.0, 0.0, 1.0);
    vec3 sky = mix(vec3(0.45, 0.66, 0.92), vec3(0.83, 0.88, 0.95), p.y);
    sky = mix(sky, mix(vec3(0.02, 0.03, 0.10), vec3(0.10, 0.22, 0.48), p.y * 0.6), asc);
    sky = mix(sky, vec3(0.004, 0.005, 0.014), orb);
    // stars (fade in on the ascent)
    vec2 g = floor(p * vec2(150.0, 70.0));
    float h = hash(g);
    float star = step(0.985, h) * (0.5 + 0.5 * sin(t * 2.0 + h * 40.0));
    sky += vec3(star) * smoothstep(0.55, 1.0, asc + orb);
    // Earth's limb in orbit: a great circle far below the glass
    vec2 c = vec2(earthX, -2.7);
    float d = length((p - c) * vec2(1.0, 1.0)) - 3.05;
    float lon = p.x * 0.6 + t * 0.003;
    float land = Texel(noiseTex, vec2(lon, p.y * 0.8 + 0.3)).r;
    float cl = Texel(noiseTex, vec2(lon * 2.3 + t * 0.002, p.y * 2.0)).r;
    vec3 ea = mix(vec3(0.03, 0.14, 0.40), vec3(0.30, 0.38, 0.18), smoothstep(0.56, 0.62, land));
    ea = mix(ea, vec3(0.95), smoothstep(0.55, 0.8, cl) * 0.8);
    float inE = step(d, 0.0) * orb;
    sky = mix(sky, ea, inE);
    sky += vec3(0.25, 0.5, 1.0) * exp(-abs(d) * 40.0) * orb * 0.9;
    // the platform on the docking approach: a cross of lit modules growing in the middle
    vec2 s = (p - vec2(0.5, 0.55)) / max(0.08, 0.1 + dock * 0.5);
    float body = step(abs(s.x), 0.9) * step(abs(s.y), 0.12) + step(abs(s.x), 0.12) * step(abs(s.y), 0.6);
    float lamps = step(0.93, hash(floor(s * 18.0))) * body;
    sky = mix(sky, vec3(0.55, 0.57, 0.62), clamp(body, 0.0, 1.0) * dock);
    sky += vec3(1.0, 0.85, 0.4) * lamps * dock * (0.6 + 0.4 * sin(t * 4.0));
    // the glass: a faint reflection band
    sky += vec3(0.06, 0.08, 0.1) * smoothstep(0.02, 0.0, abs(p.x - p.y * 0.4 - 0.25));
    return vec4(sky, color.a);
}
#endif
]]
-- a TRACKING SCREEN (uv 0..1): a dark grid, the world's outline, the flight's arc with a moving dot, the moon; `lit`
-- (the range taken back) turns its violet glitch to clean green
local SH_SCREEN = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform float t;
uniform float lit;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vUv;
    vec3 base = mix(vec3(0.05, 0.02, 0.08), vec3(0.01, 0.05, 0.05), lit);
    vec3 ink = mix(vec3(0.55, 0.25, 0.85), vec3(0.3, 1.0, 0.6), lit);
    vec2 g = abs(fract(p * vec2(16.0, 8.0)) - 0.5);
    float grid = step(0.47, max(g.x, g.y));
    vec3 col = base + ink * grid * 0.18;
    float land = Texel(noiseTex, p * vec2(1.6, 0.9) + vec2(0.1, 0.3)).r;
    col += ink * 0.35 * smoothstep(0.58, 0.6, land) * step(p.x, 0.62);
    // the arc from the range (left) to the moon (right)
    float x = p.x;
    float arcY = 0.25 + 0.55 * sin(clamp((x - 0.12) / 0.76, 0.0, 1.0) * 3.1416);
    float onArc = smoothstep(0.012, 0.0, abs(p.y - arcY)) * step(0.12, x) * step(x, 0.88) * step(0.5, fract(x * 40.0));
    col += ink * onArc * 0.9;
    float dotX = 0.12 + 0.76 * fract(t * 0.05);
    float dotY = 0.25 + 0.55 * sin(clamp((dotX - 0.12) / 0.76, 0.0, 1.0) * 3.1416);
    col += vec3(1.0, 0.9, 0.5) * smoothstep(0.02, 0.0, length((p - vec2(dotX, dotY)) * vec2(1.6, 1.0))) * (0.6 + 0.4 * sin(t * 8.0));
    // the moon
    float m = length((p - vec2(0.9, 0.25)) * vec2(1.6, 1.0));
    col += vec3(0.85) * smoothstep(0.075, 0.07, m) * (0.6 + 0.4 * Texel(noiseTex, p * 4.0).r);
    // scan line + the crew's glitch while the range is dark
    col += ink * 0.12 * smoothstep(0.01, 0.0, abs(fract(p.y - t * 0.07) - 0.5));
    float glitch = step(0.94, Texel(noiseTex, vec2(floor(p.y * 30.0) / 30.0, t * 0.2)).r) * (1.0 - lit);
    col = mix(col, vec3(0.4, 0.1, 0.6), glitch * 0.6);
    return vec4(col, color.a);
}
#endif
]]
-- the sky's stars: per-vertex colour, around the eye (eye + position)
local SH_STARS = [[
uniform mat4 viewProj;
uniform float flipY;
uniform vec3 eye;
varying vec2 vUv;
#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vUv = VertexTexCoord.xy;
    vec4 p = viewProj * vec4(eye + vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 q = vUv * 2.0 - 1.0;
    float a = max(0.0, 1.0 - dot(q, q));
    return vec4(color.rgb, color.a * a * a);
}
#endif
]]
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
local imgs = {}
local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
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
    local v = tile(x, y, 32, 21) * 0.5 + tile(x, y, 16, 23) * 0.3 + tile(x, y, 8, 29) * 0.2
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
    local a = max(0, 1 - sqrt(dx * dx + dy * dy)) ^ 1.6
    local n = hash(floor(x / 5), floor(y / 5), 9)
    return 1, 1, 1, a * (0.7 + 0.3 * n)
  end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end

-- ---- geometry -------------------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
local function quad(v, a, b, c, d) tri(v, a, b, c); tri(v, a, c, d) end
local function mesh(verts, usage)
  if #verts == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, FMT, verts, "triangles", usage or "static")
  return ok and m or nil
end
local KEY = { 0.3, 0.85, 0.42 }
local function shadeK(nx, ny, nz, ambK)
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L == 0 then return 1 end
  local d = (nx * KEY[1] + ny * KEY[2] + nz * KEY[3]) / L
  return (ambK or 0.5) + (1 - (ambK or 0.5)) * max(0, d)
end
-- a cylinder / cone frustum about a vertical axis (r0 at y0, r1 at y1)
local function frustum(v, x, z, r0, r1, y0, y1, seg, c, bands)
  seg = seg or 20
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    local k = shadeK(sin((a0 + a1) / 2), (r0 - r1) / max(1, y1 - y0), cos((a0 + a1) / 2), 0.42)
    local cr, cg, cb = c[1] * k, c[2] * k, c[3] * k
    quad(v, { x + sin(a0) * r0, y0, z + cos(a0) * r0, i / seg, y0, cr, cg, cb, c[4] or 1 }, { x + sin(a1) * r0, y0, z + cos(a1) * r0, (i + 1) / seg, y0, cr, cg, cb, c[4] or 1 },
      { x + sin(a1) * r1, y1, z + cos(a1) * r1, (i + 1) / seg, y1, cr, cg, cb, c[4] or 1 }, { x + sin(a0) * r1, y1, z + cos(a0) * r1, i / seg, y1, cr, cg, cb, c[4] or 1 })
  end
end
M.frustum = frustum
local function box(v, x0, y0, z0, x1, y1, z1, c)
  local function face(a, b, cc, d, nx, ny, nz)
    local k = shadeK(nx, ny, nz, 0.45)
    local r, g, bb = c[1] * k, c[2] * k, c[3] * k
    quad(v, { a[1], a[2], a[3], 0, 0, r, g, bb, c[4] or 1 }, { b[1], b[2], b[3], 1, 0, r, g, bb, c[4] or 1 },
      { cc[1], cc[2], cc[3], 1, 1, r, g, bb, c[4] or 1 }, { d[1], d[2], d[3], 0, 1, r, g, bb, c[4] or 1 })
  end
  face({ x0, y1, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x0, y1, z1 }, 0, 1, 0)
  face({ x0, y0, z1 }, { x1, y0, z1 }, { x1, y1, z1 }, { x0, y1, z1 }, 0, 0, 1)
  face({ x1, y0, z0 }, { x0, y0, z0 }, { x0, y1, z0 }, { x1, y1, z0 }, 0, 0, -1)
  face({ x0, y0, z0 }, { x0, y0, z1 }, { x0, y1, z1 }, { x0, y1, z0 }, -1, 0, 0)
  face({ x1, y0, z1 }, { x1, y0, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, 1, 0, 0)
end
M.box = box
-- a beam between two points (a thin square tube), for the gantry's lattice
local function beam(v, ax, ay, az, bx, by, bz, w, c)
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  if L < 0.01 then return end
  dx, dy, dz = dx / L, dy / L, dz / L
  local ux, uy, uz = 0, 1, 0
  if abs(dy) > 0.9 then ux, uy, uz = 1, 0, 0 end
  local sx, sy, sz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
  local sl = sqrt(sx * sx + sy * sy + sz * sz); sx, sy, sz = sx / sl * w, sy / sl * w, sz / sl * w
  local tx, ty, tz = dy * sz - dz * sy, dz * sx - dx * sz, dx * sy - dy * sx
  local tl = sqrt(tx * tx + ty * ty + tz * tz); tx, ty, tz = tx / tl * w, ty / tl * w, tz / tl * w
  local corners = { { sx + tx, sy + ty, sz + tz }, { -sx + tx, -sy + ty, -sz + tz }, { -sx - tx, -sy - ty, -sz - tz }, { sx - tx, sy - ty, sz - tz } }
  for i = 1, 4 do
    local p, q = corners[i], corners[i % 4 + 1]
    local nx, ny, nz = (p[1] + q[1]) * 0.5, (p[2] + q[2]) * 0.5, (p[3] + q[3]) * 0.5
    local k = shadeK(nx, ny, nz, 0.4)
    local r, g, b = c[1] * k, c[2] * k, c[3] * k
    quad(v, { ax + p[1], ay + p[2], az + p[3], 0, 0, r, g, b, 1 }, { ax + q[1], ay + q[2], az + q[3], 1, 0, r, g, b, 1 },
      { bx + q[1], by + q[2], bz + q[3], 1, 1, r, g, b, 1 }, { bx + p[1], by + p[2], bz + p[3], 0, 1, r, g, b, 1 })
  end
end
M.beam = beam

local WHITE, BLACK, GREY, STEEL, RED, ORANGE = { 0.93, 0.93, 0.9 }, { 0.09, 0.09, 0.1 }, { 0.55, 0.56, 0.6 }, { 0.36, 0.38, 0.42 }, { 0.72, 0.14, 0.1 }, { 0.86, 0.42, 0.1 }
-- THE ROCKET (original): a two-stage launcher on its own local y (0 = the pad's deck) - engine bells, the first stage with
-- black roll bands and four fins, an interstage, the upper stage with the crew cabin's windows and the nose / escape tower
function M.rocketVerts(v, x, z, h, r, y)
  y = y or 0
  local s1 = h * 0.52
  -- engine bells (dark, flaring)
  for _, o in ipairs({ { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } }) do
    frustum(v, x + o[1] * r, z + o[2] * r, r * 0.42, r * 0.2, y - h * 0.06, y + h * 0.01, 12, BLACK)
  end
  frustum(v, x, z, r * 0.95, r, y + h * 0.01, y + h * 0.03, 20, GREY)
  -- first stage with roll bands
  local bands = { { 0.03, 0.1, WHITE }, { 0.1, 0.16, BLACK }, { 0.16, 0.3, WHITE }, { 0.3, 0.34, BLACK }, { 0.34, s1 / h, WHITE } }
  for _, b in ipairs(bands) do frustum(v, x, z, r, r, y + h * b[1], y + h * b[2], 20, b[3]) end
  -- fins
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local cx, cz = sin(a), cos(a)
    local px, pz = cos(a), -sin(a)
    local t = r * 0.06
    local root0, root1, tip = y + h * 0.02, y + h * 0.18, r * 0.9
    local o = { x + cx * r, z + cz * r }
    quad(v, { o[1] + px * t, root0, o[2] + pz * t, 0, 0, RED[1], RED[2], RED[3], 1 }, { o[1] + px * t + cx * tip, root0 - h * 0.02, o[2] + pz * t + cz * tip, 1, 0, RED[1], RED[2], RED[3], 1 },
      { o[1] + px * t + cx * tip * 0.6, root1 - h * 0.06, o[2] + pz * t + cz * tip * 0.6, 1, 1, RED[1] * 0.8, RED[2] * 0.8, RED[3] * 0.8, 1 }, { o[1] + px * t, root1, o[2] + pz * t, 0, 1, RED[1] * 0.8, RED[2] * 0.8, RED[3] * 0.8, 1 })
    quad(v, { o[1] - px * t, root1, o[2] - pz * t, 0, 1, RED[1] * 0.6, RED[2] * 0.6, RED[3] * 0.6, 1 }, { o[1] - px * t + cx * tip * 0.6, root1 - h * 0.06, o[2] - pz * t + cz * tip * 0.6, 1, 1, RED[1] * 0.6, RED[2] * 0.6, RED[3] * 0.6, 1 },
      { o[1] - px * t + cx * tip, root0 - h * 0.02, o[2] - pz * t + cz * tip, 1, 0, RED[1] * 0.7, RED[2] * 0.7, RED[3] * 0.7, 1 }, { o[1] - px * t, root0, o[2] - pz * t, 0, 0, RED[1] * 0.7, RED[2] * 0.7, RED[3] * 0.7, 1 })
  end
  -- interstage + upper stage
  frustum(v, x, z, r, r * 0.82, y + s1, y + s1 + h * 0.05, 20, GREY)
  frustum(v, x, z, r * 0.82, r * 0.82, y + s1 + h * 0.05, y + h * 0.78, 20, WHITE)
  frustum(v, x, z, r * 0.83, r * 0.83, y + h * 0.7, y + h * 0.72, 20, BLACK)
  -- the crew cabin: a cone with a row of dark windows facing south (the camera)
  frustum(v, x, z, r * 0.82, r * 0.4, y + h * 0.78, y + h * 0.9, 20, WHITE)
  for i = -1, 1 do
    local a = i * 0.32
    local wx, wz = x + sin(a) * r * 0.72, z + cos(a) * r * 0.72
    box(v, wx - r * 0.1, y + h * 0.81, wz - 0.3, wx + r * 0.1, y + h * 0.845, wz + 0.6, { 0.12, 0.2, 0.3 })
  end
  frustum(v, x, z, r * 0.4, r * 0.16, y + h * 0.9, y + h * 0.95, 16, GREY)
  -- the escape tower
  frustum(v, x, z, r * 0.08, r * 0.05, y + h * 0.95, y + h * 1.03, 8, RED)
  frustum(v, x, z, r * 0.05, 0, y + h * 1.03, y + h * 1.06, 8, GREY)
  -- the ORRE flag stripe: an orange band on the upper stage
  frustum(v, x, z, r * 0.825, r * 0.825, y + h * 0.6, y + h * 0.63, 20, ORANGE)
end
-- the GANTRY (original): a square lattice tower west of the rocket, swing arms to the cabin, a lamp at the top; the pad
-- deck with its flame trench under the engines
function M.gantryVerts(v, x, z, h, r)
  local gx, gz, w = x - r - 30, z, 14
  local top = h * 1.1
  local col = { 0.62, 0.22, 0.12 }
  for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do beam(v, gx + c[1] * w, 0, gz + c[2] * w, gx + c[1] * w, top, gz + c[2] * w, 1.3, col) end
  local step = 22
  for yy = 0, top - 1, step do
    for i, c in ipairs({ { -1, -1, 1, -1 }, { 1, -1, 1, 1 }, { 1, 1, -1, 1 }, { -1, 1, -1, -1 } }) do
      beam(v, gx + c[1] * w, yy, gz + c[2] * w, gx + c[3] * w, yy, gz + c[4] * w, 0.8, col)
      beam(v, gx + c[1] * w, yy, gz + c[2] * w, gx + c[3] * w, yy + step, gz + c[4] * w, 0.6, col)
    end
  end
  -- swing arms (to the cabin and the first stage)
  box(v, gx + w, h * 0.82, gz - 3, x - r * 0.8, h * 0.85, gz + 3, STEEL)
  box(v, gx + w, h * 0.4, gz - 2, x - r, h * 0.42, gz + 2, STEEL)
  -- the pad deck + the flame trench's lip (south of the pad is open: the camera)
  box(v, x - r * 2.6, -0.5, z - r * 2.6, x + r * 2.6, 2, z + r * 2.6, { 0.52, 0.5, 0.47 })
  box(v, x - r * 1.2, 2, z - r * 1.2, x + r * 1.2, 3.2, z + r * 1.2, { 0.25, 0.25, 0.27 })
  box(v, gx - w - 4, -0.5, gz - w - 4, gx + w + 4, 3, gz + w + 4, { 0.45, 0.44, 0.42 })
end
-- a window's steel frame and mullions (north wall: the glass faces south / +z)
local function windowFrame(v, w)
  local c = { 0.3, 0.32, 0.36 }
  local d = 2.5
  box(v, w.x0 - 4, w.y0 - 4, w.z - 0.5, w.x1 + 4, w.y0, w.z + d, c)
  box(v, w.x0 - 4, w.y1, w.z - 0.5, w.x1 + 4, w.y1 + 4, w.z + d, c)
  box(v, w.x0 - 4, w.y0, w.z - 0.5, w.x0, w.y1, w.z + d, c)
  box(v, w.x1, w.y0, w.z - 0.5, w.x1 + 4, w.y1, w.z + d, c)
  local n = max(1, floor((w.x1 - w.x0) / 46))
  for i = 1, n - 1 do
    local mx = w.x0 + (w.x1 - w.x0) * i / n
    box(v, mx - 1.2, w.y0, w.z, mx + 1.2, w.y1, w.z + 1.6, c)
  end
end
M.windowFrame = windowFrame
-- a grab bar (a rail on two posts) facing south
local function railVerts(v, rl)
  local w = (rl.w or 30) / 2
  local c = { 0.85, 0.72, 0.18 }
  local f = math.rad(rl.f or 0)
  local cx, cz = cos(f), -sin(f)
  local ax, az, bx, bz = rl.x - cx * w, rl.z - cz * w, rl.x + cx * w, rl.z + cz * w
  beam(v, ax, 0, az, ax, 16, az, 1.1, c)
  beam(v, bx, 0, bz, bx, 16, bz, 1.1, c)
  beam(v, ax, 16, az, bx, 16, bz, 1.0, c)
  beam(v, ax, 9, az, bx, 9, bz, 0.8, { 0.2, 0.2, 0.22 })
end

-- ---- state ------------------------------------------------------------------------------------------------------------
local function lowGfx()
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end
function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local s = pr and pr.space
  return type(s) == "table" and s or nil
end
local function ctxOf(session, f)
  local store = session and session.store
  return {
    cond = function(c) local ok, r = pcall(function() return session.field:cond(c, f) end); return ok and r or false end,
    var = function(k) return store and store.var and store:var(k) end,
  }
end
local function varOf(s, k)
  if not k then return nil end
  local store = s.session and s.session.store
  local v = store and store.var and store:var(k)
  return v
end

function M.build(session, f)
  local def = M.def(f)
  if not def or not (love and love.graphics) then return nil end
  local s = { def = def, rec = f.rec, roomObj = f.room, t = 0, low = lowGfx(), session = session, ctx = ctxOf(session, f), smoke = {}, wisps = {}, motes = {},
    o2 = (def.air and def.air.secs) or M.AIR_SECS, liftT = nil }
  -- the static steel: the rocket's gantry + pad, window frames, grab bars
  local v = {}
  local rk = def.rocket
  if rk then
    rk.h, rk.r = rk.h or 150, rk.r or 12
    if rk.gantry ~= false then M.gantryVerts(v, rk.x, rk.z, rk.h, rk.r) end
    local rv = {}
    M.rocketVerts(rv, 0, 0, rk.h, rk.r, 0)
    s.rocketMesh = mesh(rv)
  end
  for _, w in ipairs(def.windows or {}) do windowFrame(v, w) end
  for _, rl in ipairs(def.rails or {}) do railVerts(v, rl) end
  -- the glass of every window (uv 0..1)
  local wv = {}
  for _, w in ipairs(def.windows or {}) do
    quad(wv, { w.x0, w.y0, w.z + 0.3, 0, 0, 1, 1, 1, 1 }, { w.x1, w.y0, w.z + 0.3, 1, 0, 1, 1, 1, 1 },
      { w.x1, w.y1, w.z + 0.3, 1, 1, 1, 1, 1, 1 }, { w.x0, w.y1, w.z + 0.3, 0, 1, 1, 1, 1, 1 })
  end
  s.glass = mesh(wv)
  local scv = {}
  for _, w in ipairs(def.screens or {}) do
    windowFrame(v, w)
    quad(scv, { w.x0, w.y0, w.z + 0.3, 0, 0, 1, 1, 1, 1 }, { w.x1, w.y0, w.z + 0.3, 1, 0, 1, 1, 1, 1 },
      { w.x1, w.y1, w.z + 0.3, 1, 1, 1, 1, 1, 1 }, { w.x0, w.y1, w.z + 0.3, 0, 1, 1, 1, 1, 1 })
  end
  s.screen = mesh(scv)
  s.steel = mesh(v)
  -- the breaches' holes (stars under the deck)
  -- the drift bays' debris (fixed set, turned in update)
  local n = s.low and 10 or 26
  for i, d in ipairs(def.drift or {}) do
    for k = 1, n do
      s.motes[#s.motes + 1] = { x = d.x0 + hash(i, k, 1) * (d.x1 - d.x0), z = d.z0 + hash(i, k, 2) * (d.z1 - d.z0), y = 8 + hash(i, k, 3) * 40,
        s = 0.8 + hash(i, k, 4) * 2.4, ph = hash(i, k, 5) * 6.28, sp = 0.3 + hash(i, k, 6) * 0.6, c = hash(i, k, 7) }
    end
  end
  -- the sky's stars
  if def.sky then
    local N = def.sky.stars or (s.low and 500 or 1400)
    local R = 30000
    local sv = {}
    for _, d in ipairs(M.starDirs(N, def.sky.seed)) do
      local x, y, z = d[1] * R, d[2] * R, d[3] * R
      local sz = d[5] * 22
      -- a quad facing the centre: two tangent vectors
      local tx, ty, tz = -d[3], 0, d[1]
      local tl = sqrt(tx * tx + tz * tz); if tl < 0.01 then tx, ty, tz, tl = 1, 0, 0, 1 end
      tx, tz = tx / tl * sz, tz / tl * sz
      local bx, by, bz = d[2] * d[1], -(d[1] * d[1] + d[3] * d[3]), d[2] * d[3]
      local bl = sqrt(bx * bx + by * by + bz * bz); if bl < 0.01 then bx, by, bz, bl = 0, 0, 1, 1 end
      bx, by, bz = bx / bl * sz, by / bl * sz, bz / bl * sz
      local b = d[4]
      local cr, cg, cb = b, b, b
      if d[6] < 0.15 then cr, cg, cb = b, b * 0.85, b * 0.7 elseif d[6] > 0.85 then cr, cg, cb = b * 0.8, b * 0.88, b end
      quad(sv, { x - tx - bx, y - ty - by, z - tz - bz, 0, 0, cr, cg, cb, 1 }, { x + tx - bx, y + ty - by, z + tz - bz, 1, 0, cr, cg, cb, 1 },
        { x + tx + bx, y + ty + by, z + tz + bz, 1, 1, cr, cg, cb, 1 }, { x - tx + bx, y - ty + by, z - tz + bz, 0, 1, cr, cg, cb, 1 })
    end
    s.stars = mesh(sv)
    M.stats.stars = N
  end
  -- hide the hm ice sheets of a zero-g bay (the drift is the mechanic; the deck is not ice)
  s.hideIce = def.drift and #def.drift > 0
  M.stats.builds = M.stats.builds + 1
  M.state = s
  return s
end
function M.release(f)
  local s = M.state
  if not s then return end
  for _, k in ipairs({ "steel", "glass", "screen", "stars", "rocketMesh", "stream" }) do if s[k] then pcall(s[k].release, s[k]) end end
  if s.playerHid and f then f.playerHidden = s.playerWasHidden end
  M.state = nil
end

local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function line(session, key)
  local ok, t = pcall(function() return require("src.colosseum.plus.PlusContent").text(session.watcher.content, "lq14", key, "en") end)
  if ok and t then return type(t) == "table" and t or { t } end
  return { key }
end

function M.update(session, f, dt)
  local s = M.state
  if not s then return end
  local def = s.def
  s.t = s.t + dt
  local p = f.player
  -- the rocket's liftoff
  local rk = def.rocket
  if rk then
    s.gone = rk.hide and test(rk.hide, s.ctx) or false
    local lifting = rk.lift and test(rk.lift, s.ctx) or false
    if lifting and not s.liftT and not s.gone then s.liftT = 0; M.stats.lifts = M.stats.lifts + 1; sound(f, 0x47) end
    if s.liftT then
      s.liftT = s.liftT + dt
      -- smoke billows from the trench, a column that follows the climb
      s.smokeT = (s.smokeT or 0) + dt
      local every = s.low and 0.09 or 0.035
      while s.smokeT > every do
        s.smokeT = s.smokeT - every
        local a = math.random() * 2 * pi
        local y = M.climb(s.liftT)
        local onPad = y < 30
        s.smoke[#s.smoke + 1] = { x = rk.x + (onPad and cos(a) * 8 or (math.random() - 0.5) * 6), y = onPad and 2 or y - 6, z = rk.z + (onPad and sin(a) * 8 or (math.random() - 0.5) * 6),
          vx = onPad and cos(a) * (40 + math.random() * 50) or (math.random() - 0.5) * 6, vz = onPad and sin(a) * (40 + math.random() * 50) or (math.random() - 0.5) * 6,
          vy = onPad and 4 + math.random() * 6 or -2, age = 0, life = 3.5 + math.random() * 2.5, s = 10 + math.random() * 10 }
      end
    end
  end
  for i = #s.smoke, 1, -1 do
    local q = s.smoke[i]
    q.age = q.age + dt
    q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
    q.vx, q.vz = q.vx * (1 - 0.9 * dt), q.vz * (1 - 0.9 * dt)
    if q.age > q.life then table.remove(s.smoke, i) end
  end
  if #s.smoke > 420 then for _ = 1, #s.smoke - 420 do table.remove(s.smoke, 1) end end
  -- the breaches: air streaming into each open hole
  s.openBreach = {}
  for i, b in ipairs(def.breaches or {}) do
    local open = not (b.sealed and test(b.sealed, s.ctx))
    s.openBreach[i] = open
    if open then
      s.wispT = (s.wispT or 0) + dt
      if s.wispT > (s.low and 0.12 or 0.05) then
        s.wispT = 0
        local cx, cz = (b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2
        local a = math.random() * 2 * pi
        local R = 40 + math.random() * 30
        s.wisps[#s.wisps + 1] = { x = cx + cos(a) * R, z = cz + sin(a) * R, y = 4 + math.random() * 14, tx = cx, tz = cz, age = 0, life = 1.2 }
      end
    end
  end
  for i = #s.wisps, 1, -1 do
    local w = s.wisps[i]
    w.age = w.age + dt
    local k = min(1, dt * 2.2)
    w.x, w.z, w.y = w.x + (w.tx - w.x) * k, w.z + (w.tz - w.z) * k, w.y * (1 - k * 0.5)
    if w.age > w.life then table.remove(s.wisps, i) end
  end
  -- OXYGEN in the breach zones: drain inside an unsealed zone, refill outside; dry -> back to the airlock (no damage)
  local air = def.air
  if air and p then
    local inside = false
    for _, zr in ipairs(air.zones or {}) do
      if M.inRect(p.x, p.z, zr) and not (zr.sealed and test(zr.sealed, s.ctx)) then inside = true end
    end
    local busy = f.events and (f.events.box or f.events.choiceBox) or (f.battle ~= nil)
    if busy then inside = false end
    s.inBreach = inside
    local out
    s.o2, out = M.airStep(s.o2, dt, inside, air.secs)
    if out and air.home then
      M.stats.airOuts = M.stats.airOuts + 1
      p.x, p.z = air.home.x, air.home.z
      if air.home.f then p.facing = air.home.f end
      if f.camTarget then f.camTarget = { p.x, (p.y or 0) + 20, p.z } end
      f.autoMove = nil
      s.flash = 1
      sound(f, 0x44)
      if f.events and not f.events.box then
        local pages = require("src.colosseum.plus.PlusScript").pages(line(session, "air_out"), {})
        f.events.box = { pages = pages, page = 1, shown = 0, plus = true }
      end
    end
  end
  if s.flash then s.flash = s.flash - dt * 1.5; if s.flash <= 0 then s.flash = nil end end
  -- the launch HUD vars
  s.count = varOf(s, def.count)
  local sh = varOf(s, def.shake)
  s.shakeAmt = (type(sh) == "number") and sh or 0
  if s.shakeAmt > 0 and f.camTarget then
    local a = s.shakeAmt
    f.camTarget[1] = f.camTarget[1] + (math.random() - 0.5) * a * 2.4
    f.camTarget[2] = f.camTarget[2] + (math.random() - 0.5) * a * 2.4
  end
  local hp = varOf(s, def.hidePlayer)
  local want = (hp == 1 or hp == true)
  if want and not s.playerHid then s.playerWasHidden = f.playerHidden; f.playerHidden = true; s.playerHid = true
  elseif not want and s.playerHid then f.playerHidden = s.playerWasHidden; s.playerHid = nil end
  s.stage = tonumber(varOf(s, def.stageVar)) or (def.stage or 2)
  s.screenLit = def.screenLit and test(def.screenLit, s.ctx) and 1 or 0
  -- zero-g bays: the ice sheets are the drift, not drawn
  if s.hideIce then
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local st = HO and HO.state
    for _, o in ipairs(st and st.list or {}) do if o.kind == "ice" and o.actor then o.actor.hidden = true end end
  end
end

-- ---- drawing ----------------------------------------------------------------------------------------------------------
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  quad(v, { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, 0, 1, r, g, b, a },
    { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, 1, 1, r, g, b, a },
    { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, 1, 0, r, g, b, a },
    { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, 0, 0, r, g, b, a })
end
local function drawStream(s, verts, tex)
  if #verts == 0 then return end
  local g = love.graphics
  local need = #verts
  if not s.stream or s.streamN < need then
    if s.stream then pcall(s.stream.release, s.stream) end
    s.streamN = max(need, 1536)
    s.stream = g.newMesh(FMT, s.streamN, "triangles", "stream")
  end
  s.stream:setVertices(verts, 1, need)
  s.stream:setDrawRange(1, need)
  s.stream:setTexture(tex)
  g.draw(s.stream)
end
local function lightOf(st)
  local Ls = st and st.light and st.light.lights
  local amb = Ls and Ls.amb or { 0.5, 0.5, 0.5 }
  local sun = Ls and Ls.inf and Ls.inf[1] or { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 }
  return amb, sun
end

-- behind the room: the stars, Earth and the sun (own far projection, no depth)
function M.drawBack(st, f, view, vw, vh)
  local s = M.state
  if M.OFF or not s or s.rec ~= (f and f.rec) or not s.def.sky then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local vpFar = MM.mul4(MM.perspective(math.rad(45), vw / vh, 20, 80000), view)
  local ex, ey, ez = M.eyeOf(view)
  g.push("all")
  g.setDepthMode("always", false)
  g.setMeshCullMode("none")
  local shS = shader("stars", SH_STARS)
  if shS and s.stars then
    g.setShader(shS); sendVP(shS, vpFar)
    shS:send("eye", { ex, ey, ez })
    g.setBlendMode("add")
    g.setColor(1, 1, 1, 1)
    g.draw(s.stars)
  end
  local sky = s.def.sky
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local sun = sky.sun
  if sun then
    local d = sun.dir
    local L = sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
    local R = 26000
    local v = {}
    bill(v, ex + d[1] / L * R, ey + d[2] / L * R, ez + d[3] / L * R, rx, ry, rz, ux, uy, uz, R * math.tan(math.rad(sun.size or 3)), 1, 0.97, 0.88, 1)
    local shT = shader("tex", SH_TEX)
    if shT then g.setShader(shT); sendVP(shT, vpFar); g.setBlendMode("add"); drawStream(s, v, puffImage()) end
  end
  local e = sky.earth
  if e then
    local d = e.dir
    local L = sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
    local R = 24000
    local cx, cy, cz = ex + d[1] / L * R, ey + d[2] / L * R, ez + d[3] / L * R
    local size = R * math.tan(math.rad(e.size or 6))
    local v = {}
    bill(v, cx, cy, cz, rx, ry, rz, ux, uy, uz, size * 1.09, 1, 1, 1, 1)
    -- 0..1 uvs are flipped by bill (v from 1 at the bottom) - the shader reads (uv * 2 - 1): north up either way
    local shE = shader("earth", SH_EARTH)
    if shE then
      g.setShader(shE); sendVP(shE, vpFar)
      shE:send("noiseTex", noiseImage())
      shE:send("t", s.t + (e.rot or 0))
      local sd = e.sun or { 0.7, 0.35, 0.6 }
      shE:send("sunDir", sd)
      g.setBlendMode("alpha")
      g.setColor(1, 1, 1, 1)
      -- bill's uv runs 0..1 over the quad; widen to the rim (1.09)
      for i = 1, #v do v[i][4] = (v[i][4] - 0.5) * 1.09 + 0.5; v[i][5] = (1 - v[i][5] - 0.5) * 1.09 + 0.5 end
      drawStream(s, v, nil)
    end
  end
  g.pop()
end

function M.draw3d(st, f, vp, view, vw, vh)
  local s = M.state
  if M.OFF or not s or s.rec ~= (f and f.rec) then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local def = s.def
  s.vp, s.vw, s.vh = vp, vw, vh
  local amb, sun = lightOf(st)
  local noise = noiseImage()
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local tint = { min(1.25, amb[1] + sun[4] * 0.7 + 0.12), min(1.25, amb[2] + sun[5] * 0.7 + 0.12), min(1.3, amb[3] + sun[6] * 0.7 + 0.14) }
  local shL = shader("lit", SH_LIT)
  if shL then
    g.setShader(shL); sendVP(shL, vp)
    shL:send("noiseTex", noise)
    shL:send("tint", tint)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    if s.steel then g.draw(s.steel) end
  end
  -- (the rocket mesh is built at the origin: draw it through a translated copy of the vp)
  local rk = def.rocket
  if rk and s.rocketMesh and not s.gone and shL then
    local y = s.liftT and M.climb(s.liftT) or 0
    if y < 4000 then
      local MM = require("src.colosseum.render.ModelMesh")
      local T = { 1, 0, 0, rk.x, 0, 1, 0, y + 3.2, 0, 0, 1, rk.z, 0, 0, 0, 1 }
      sendVP(shL, MM.mul4(vp, T))
      g.draw(s.rocketMesh)
      sendVP(shL, vp)
    end
  end
  -- the windows' glass
  local shW = s.glass and shader("win", SH_WIN)
  if shW then
    g.setShader(shW); sendVP(shW, vp)
    shW:send("noiseTex", noise)
    shW:send("t", s.t)
    shW:send("stage", s.stage or 2)
    shW:send("earthX", (def.windows[1] and def.windows[1].earth) or 0.5)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    g.draw(s.glass)
  end
  local shSc = s.screen and shader("screen", SH_SCREEN)
  if shSc then
    g.setShader(shSc); sendVP(shSc, vp)
    shSc:send("noiseTex", noise)
    shSc:send("t", s.t)
    shSc:send("lit", s.screenLit or 0)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    g.draw(s.screen)
  end
  -- translucent: fire, smoke, wisps, motes, breach stars
  local shT = shader("tex", SH_TEX)
  local shC = shader("col", SH_COL)
  if shT then
    g.setShader(shT); sendVP(shT, vp)
    g.setDepthMode("lequal", false)
    local v = {}
    -- the engines' fire (additive) once lit
    if rk and s.liftT and not s.gone then
      local y = M.climb(s.liftT) + 3.2
      local fl = 0.85 + 0.15 * sin(s.t * 40)
      for k = 0, 5 do
        local yy = y - rk.h * 0.06 - k * 7
        bill(v, rk.x, yy, rk.z + 2, rx, ry, rz, ux, uy, uz, (rk.r * 0.9 + k * 2.2) * fl, 1.0, 0.85 - k * 0.08, 0.45 - k * 0.06, 1 - k * 0.14)
      end
      bill(v, rk.x, y - rk.h * 0.06, rk.z + 2, rx, ry, rz, ux, uy, uz, rk.r * 3.2, 1.0, 0.6, 0.2, 0.5)
      g.setBlendMode("add")
      drawStream(s, v, puffImage())
      v = {}
    end
    for _, q in ipairs(s.smoke) do
      local k = q.age / q.life
      local sz = q.s * (1 + k * 2.2)
      local a = min(1, q.age * 3) * (1 - k) * 0.7
      local gr = 0.86 - k * 0.18
      bill(v, q.x, q.y + sz * 0.4, q.z, rx, ry, rz, ux, uy, uz, sz, gr, gr * 0.98, gr * 0.95, a)
    end
    for _, w in ipairs(s.wisps) do
      local k = w.age / w.life
      bill(v, w.x, w.y, w.z, rx, ry, rz, ux, uy, uz, 3 + 2 * (1 - k), 0.85, 0.9, 1.0, 0.35 * (1 - k))
    end
    for _, m in ipairs(s.motes) do
      local yy = m.y + sin(s.t * m.sp + m.ph) * 6
      local c = 0.45 + m.c * 0.4
      bill(v, m.x + sin(s.t * 0.2 + m.ph) * 5, yy, m.z + cos(s.t * 0.17 + m.ph) * 5, rx, ry, rz, ux, uy, uz, m.s, c, c, c * 1.05, 0.75)
    end
    g.setBlendMode("alpha")
    drawStream(s, v, puffImage())
  end
  -- the breaches: a black hole in the deck with stars (sealed: nothing - the plate covers it)
  if shC then
    local v = {}
    for i, b in ipairs(def.breaches or {}) do
      if s.openBreach and s.openBreach[i] then
        quad(v, { b.x0, 0.35, b.z1, 0, 1, 0.01, 0.01, 0.03, 1 }, { b.x1, 0.35, b.z1, 1, 1, 0.01, 0.01, 0.03, 1 },
          { b.x1, 0.35, b.z0, 1, 0, 0.01, 0.01, 0.03, 1 }, { b.x0, 0.35, b.z0, 0, 0, 0.01, 0.01, 0.03, 1 })
        for k = 1, 40 do
          local sx, sz = b.x0 + hash(i, k, 11) * (b.x1 - b.x0), b.z0 + hash(i, k, 12) * (b.z1 - b.z0)
          local br = 0.4 + 0.6 * hash(i, k, 13) * (0.7 + 0.3 * sin(s.t * 3 + k))
          local r = 0.35 + hash(i, k, 14) * 0.5
          quad(v, { sx - r, 0.4, sz + r, 0, 1, br, br, br, 1 }, { sx + r, 0.4, sz + r, 1, 1, br, br, br, 1 },
            { sx + r, 0.4, sz - r, 1, 0, br, br, br, 1 }, { sx - r, 0.4, sz - r, 0, 0, br, br, br, 1 })
        end
        -- a hazard rim of torn plating
        local e = 2.5
        local rc = { 0.55, 0.3, 0.1, 1 }
        quad(v, { b.x0 - e, 0.38, b.z0, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x1 + e, 0.38, b.z0, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x1 + e, 0.38, b.z0 - e, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x0 - e, 0.38, b.z0 - e, 0, 0, rc[1], rc[2], rc[3], 1 })
        quad(v, { b.x0 - e, 0.38, b.z1 + e, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x1 + e, 0.38, b.z1 + e, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x1 + e, 0.38, b.z1, 0, 0, rc[1], rc[2], rc[3], 1 }, { b.x0 - e, 0.38, b.z1, 0, 0, rc[1], rc[2], rc[3], 1 })
      end
    end
    if #v > 0 then
      g.setShader(shC); sendVP(shC, vp)
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      drawStream(s, v, nil)
    end
  end
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- the screen: the O2 meter (in a breach zone or refilling), the T-minus digits, the out-of-air flash, the grade
function M.drawScreen(st, f, vw, vh)
  local s = M.state
  if M.OFF or not s or s.rec ~= (f and f.rec) then return end
  local def = s.def
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  local gr = def.grade
  if gr then g.setColor(gr[1], gr[2], gr[3], gr[4] or 0.06); g.rectangle("fill", 0, 0, vw, vh) end
  local air = def.air
  if air then
    local secs = air.secs or M.AIR_SECS
    local k = max(0, min(1, s.o2 / secs))
    if s.inBreach or k < 0.999 then
      local w, h = vw * 0.26, max(8, vh * 0.018)
      local x, y = vw * 0.5 - w / 2, vh * 0.06
      g.setColor(0, 0, 0, 0.55); g.rectangle("fill", x - 4, y - 4, w + 8, h + 8, 4, 4)
      local r, gg, b = 0.3, 0.8, 1.0
      if k < 0.35 then local pulse = 0.5 + 0.5 * sin(s.t * 10); r, gg, b = 1.0, 0.3 + 0.2 * pulse, 0.25 end
      g.setColor(r, gg, b, 0.95); g.rectangle("fill", x, y, w * k, h, 3, 3)
      g.setColor(1, 1, 1, 0.8); g.rectangle("line", x, y, w, h, 3, 3)
      local font = g.getFont()
      local label = s.inBreach and "O2  -  HULL BREACH" or "O2"
      g.setColor(1, 1, 1, 0.95)
      g.print(label, x, y + h + 6, 0, max(1, vh / 540))
    end
  end
  if s.count and type(s.count) == "number" and s.count >= 0 then
    local txt = s.count > 0 and ("T - " .. s.count) or "LIFTOFF"
    local sc = max(2, vh / 160)
    local font = g.getFont()
    local w = font:getWidth(txt) * sc
    g.setColor(0, 0, 0, 0.6); g.rectangle("fill", vw / 2 - w / 2 - 16, vh * 0.12 - 8, w + 32, font:getHeight() * sc + 16, 8, 8)
    g.setColor(1, 0.86, 0.35, 1)
    g.print(txt, vw / 2 - w / 2, vh * 0.12, 0, sc)
  end
  if s.flash then g.setColor(0.85, 0.95, 1, s.flash * 0.6); g.rectangle("fill", 0, 0, vw, vh) end
  g.pop()
end

function M.tick(session, f, dt)
  local s = M.state
  if s and (not f or s.rec ~= f.rec or s.roomObj ~= f.room) then M.release(f); s = nil end
  if not s then
    if not M.def(f) or not (f and f.player) then return end
    local ok, made = pcall(M.build, session, f)
    if not ok then M.lastError = tostring(made); pcall(function() require("src.core.Logger").info("colosseum+ space: build failed %s", tostring(made)) end); return end
    s = made
  end
  if s then local ok, err = pcall(M.update, session, f, dt); if not ok then M.lastError = tostring(err) end end
end

return M
