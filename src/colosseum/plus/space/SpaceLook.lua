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
--     crates = { { x0, z0, x1, z1, h } },  -- CARGO CRATES (strapped steel boxes; their collision = the room's ground.blocks)
--     consoles = { { x0, z0, x1, z1, h?, screens?, y? } },  (y: standing on a raised level; ptanks too)
--      -- CONSOLE DESKS (operators sit south, the screens face them; the
--                                          -- screens violet-glitched until `screenLit`, then green)
--     ptanks = { { x, z, r, h, band = "fuel" | "lox" } },  -- PROPELLANT TANKS: tall white tanks on legs, a coloured band,
--                                          -- domed caps, frost at the foot (LOX)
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
-- the rocket's climb (units) t seconds after ignition: 2.2 s of hold-down on the pad, then a = 26 u/s^2 (the camera keeps it ~4 s)
function M.climb(t)
  local hold = 2.2
  if t <= hold then return 0 end
  local k = t - hold
  return 0.5 * 26 * k * k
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
local CUT = require("src.colosseum.plus.polish.CutAway1") -- townfit6: the hole round Wes goes through this module's own steel too
local SH_LIT = VS .. [[
#ifdef PIXEL
]] .. CUT.DECL .. [[
uniform vec3 tint;
uniform Image noiseTex;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
]] .. CUT.HIT .. [[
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
    float moonA = clamp(stage - 3.0, 0.0, 1.0);   // deoxys2: 4 = THE MOON APPROACH (the moon grows, cratered)
    float moonB = clamp(stage - 4.0, 0.0, 1.0);   // 5 = THE DESCENT (the surface rises, dust at touchdown)
    float dock = clamp(stage - 2.0, 0.0, 1.0) * (1.0 - moonA);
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
    float inE = step(d, 0.0) * orb * (1.0 - moonA);
    sky = mix(sky, ea, inE);
    sky += vec3(0.25, 0.5, 1.0) * exp(-abs(d) * 40.0) * orb * 0.9 * (1.0 - moonA);
    // the moon: a grey disc growing (approach), then the surface's horizon rising (descent)
    if (moonA > 0.0) {
        float R = mix(0.06, 0.9, moonA * moonA);
        vec2 mc = vec2(0.5, mix(0.55, -0.35, moonA * moonA));
        vec2 q = (p - mc) * vec2(1.6, 1.0);
        float md = length(q) / R;
        float tex = Texel(noiseTex, q * 1.3 + vec2(0.3, 0.1)).r * 0.6 + Texel(noiseTex, q * 4.0).r * 0.4;
        float crat = smoothstep(0.62, 0.66, Texel(noiseTex, q * 2.2 + 0.5).r) * 0.35;
        vec3 mcol = vec3(0.62, 0.61, 0.6) * (0.65 + 0.5 * tex) - crat * 0.25;
        mcol *= clamp(0.35 + dot(normalize(vec3(q / R, sqrt(max(0.0, 1.0 - md * md)))), normalize(vec3(-0.6, 0.4, 0.7))), 0.08, 1.1);
        sky = mix(sky, mcol, step(md, 1.0) * (1.0 - moonB));
    }
    if (moonB > 0.0) {
        float hz = mix(-0.1, 0.62, moonB);
        float gnd = step(p.y, hz + 0.02 * sin(p.x * 9.0) * (1.0 - moonB));
        float tx = Texel(noiseTex, vec2(p.x * 2.0, (hz - p.y) * 6.0 + t * 0.02 * (1.0 - moonB))).r;
        vec3 reg = vec3(0.55, 0.54, 0.53) * (0.55 + 0.6 * tx) * smoothstep(-0.3, hz, p.y * 0.6 + 0.2);
        sky = mix(sky, reg, gnd);
        float dust = smoothstep(0.75, 1.0, moonB) * smoothstep(hz + 0.15, hz - 0.05, p.y) * Texel(noiseTex, p * 3.0 + vec2(t * 0.3, 0.0)).r;
        sky = mix(sky, vec3(0.7, 0.68, 0.65), dust * 0.6);
    }
    // the platform on the docking approach: a cross of lit modules growing in the middle
    vec2 s = (p - vec2(0.5, 0.6)) / max(0.05, 0.06 + dock * 0.26);
    float truss = step(abs(s.x), 1.0) * step(abs(s.y), 0.05);
    float mods = step(abs(s.x), 0.14) * step(abs(s.y), 0.5) + step(abs(abs(s.x) - 0.6), 0.1) * step(abs(s.y), 0.22);
    float panels = step(abs(abs(s.x) - 0.85), 0.13) * step(abs(s.y), 0.35) * step(0.5, fract(s.y * 9.0));
    float body = clamp(truss + mods, 0.0, 1.0);
    sky = mix(sky, vec3(0.12, 0.18, 0.42), panels * dock);
    float lamps = step(0.985, hash(floor(s * 60.0))) * body;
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
varying vec2 vUv;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
uniform vec3 eye;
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
-- THE ROCKET (original): a two-stage launcher on its own local y (0 = the pad's deck). deoxys2 (coordinator: "simple
-- primitives"): flared NOZZLE BELLS (five rings each, a hot throat), a thrust frame, PANEL LINES (dark rings every few
-- metres + vertical seams), stringer strips, raised conduit fairings up both sides, four swept FINS with a leading edge,
-- RCS boxes, the interstage's vent grille, the cabin's windows, the escape tower's lattice, the ORRE band and lettering
local PANEL = { 0.62, 0.63, 0.64 }
function M.rocketVerts(v, x, z, h, r, y)
  y = y or 0
  local s1 = h * 0.52
  -- the thrust frame + four nozzle bells (bell = rings that flare toward the exit)
  frustum(v, x, z, r * 0.7, r * 0.95, y - h * 0.012, y + h * 0.012, 20, { 0.2, 0.2, 0.22 })
  for _, o in ipairs({ { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } }) do
    local bx, bz = x + o[1] * r, z + o[2] * r
    local prof = { { 0.16, 0.0 }, { 0.2, -0.012 }, { 0.27, -0.025 }, { 0.34, -0.04 }, { 0.4, -0.055 }, { 0.44, -0.068 } }
    for i = 1, #prof - 1 do
      local a0, a1 = prof[i], prof[i + 1]
      local c = i <= 2 and { 0.42, 0.36, 0.3 } or { 0.12, 0.12, 0.13 }
      frustum(v, bx, bz, r * a1[1], r * a0[1], y + h * a1[2], y + h * a0[2], 14, c)
    end
    frustum(v, bx, bz, r * 0.445, r * 0.445, y - h * 0.07, y - h * 0.068, 14, { 0.55, 0.45, 0.32 }) -- the bell's lip
  end
  frustum(v, x, z, r * 0.95, r, y + h * 0.012, y + h * 0.03, 20, GREY)
  -- first stage: roll bands + white panels
  local bands = { { 0.03, 0.1, WHITE }, { 0.1, 0.16, BLACK }, { 0.16, 0.3, WHITE }, { 0.3, 0.34, BLACK }, { 0.34, s1 / h, WHITE } }
  for _, b in ipairs(bands) do frustum(v, x, z, r, r, y + h * b[1], y + h * b[2], 24, b[3]) end
  -- PANEL LINES: thin dark rings + vertical seams (a hair proud of the skin)
  for k = 0.07, s1 / h - 0.02, 0.055 do frustum(v, x, z, r * 1.006, r * 1.006, y + h * k, y + h * (k + 0.004), 24, PANEL) end
  for k = 0.56, 0.77, 0.05 do frustum(v, x, z, r * 0.826, r * 0.826, y + h * k, y + h * (k + 0.004), 24, PANEL) end
  for i = 0, 7 do
    local a = i * pi / 4 + pi / 8
    local sx, sz = sin(a), cos(a)
    box(v, x + sx * r - 0.25, y + h * 0.04, z + sz * r - 0.25, x + sx * r + 0.25, y + s1, z + sz * r + 0.25, PANEL)
  end
  -- conduit fairings (raceways) up both sides, the RCS boxes near the top of each stage
  for _, a in ipairs({ pi / 2, -pi / 2 }) do
    local cx, cz = x + sin(a) * (r + 0.6), z + cos(a) * (r + 0.6)
    box(v, cx - 1.0, y + h * 0.05, cz - 1.0, cx + 1.0, y + s1, cz + 1.0, { 0.78, 0.78, 0.76 })
    local ux, uz = x + sin(a) * (r * 0.82 + 0.6), z + cos(a) * (r * 0.82 + 0.6)
    box(v, ux - 0.8, y + s1 + h * 0.05, uz - 0.8, ux + 0.8, y + h * 0.76, uz + 0.8, { 0.78, 0.78, 0.76 })
    box(v, ux - 1.6, y + h * 0.74, uz - 1.6, ux + 1.6, y + h * 0.765, uz + 1.6, { 0.25, 0.25, 0.27 })
  end
  -- fins: swept, with a darker leading edge and a root fairing
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local cx, cz = sin(a), cos(a)
    local px, pz = cos(a), -sin(a)
    local t = r * 0.07
    local root0, root1, tip = y + h * 0.02, y + h * 0.2, r * 1.0
    local o = { x + cx * r, z + cz * r }
    local function finSide(sgn, k)
      local R, G, B = RED[1] * k, RED[2] * k, RED[3] * k
      quad(v, { o[1] + px * t * sgn, root0, o[2] + pz * t * sgn, 0, 0, R, G, B, 1 }, { o[1] + px * t * sgn + cx * tip, root0 - h * 0.025, o[2] + pz * t * sgn + cz * tip, 1, 0, R, G, B, 1 },
        { o[1] + px * t * sgn + cx * tip * 0.75, root0 + h * 0.03, o[2] + pz * t * sgn + cz * tip * 0.75, 1, 1, R, G, B, 1 }, { o[1] + px * t * sgn, root1, o[2] + pz * t * sgn, 0, 1, R, G, B, 1 })
    end
    finSide(1, 0.85); finSide(-1, 0.65)
    beam(v, o[1] + cx * tip * 0.75, root0 + h * 0.03, o[2] + cz * tip * 0.75, o[1], root1, o[2], 0.5, { 0.35, 0.08, 0.06 }) -- leading edge
    box(v, o[1] - px * t * 2 - cx * 0.5, root0, o[2] - pz * t * 2 - cz * 0.5, o[1] + px * t * 2 + cx * 1.2, root1 * 0.6 + root0 * 0.4, o[2] + pz * t * 2 + cz * 1.2, { 0.7, 0.7, 0.68 })
  end
  -- interstage (+ its vent grille) + upper stage
  frustum(v, x, z, r, r * 0.82, y + s1, y + s1 + h * 0.05, 24, GREY)
  for i = 0, 11 do
    local a = i * pi / 6
    box(v, x + sin(a) * r * 0.9 - 0.4, y + s1 + h * 0.012, z + cos(a) * r * 0.9 - 0.4, x + sin(a) * r * 0.9 + 0.4, y + s1 + h * 0.038, z + cos(a) * r * 0.9 + 0.4, { 0.15, 0.15, 0.16 })
  end
  frustum(v, x, z, r * 0.82, r * 0.82, y + s1 + h * 0.05, y + h * 0.78, 24, WHITE)
  frustum(v, x, z, r * 0.83, r * 0.83, y + h * 0.7, y + h * 0.72, 24, BLACK)
  -- the crew cabin: a cone with a row of dark windows facing south (the camera), a hatch
  frustum(v, x, z, r * 0.82, r * 0.4, y + h * 0.78, y + h * 0.9, 24, WHITE)
  for i = -1, 1 do
    local a = i * 0.32
    local wx, wz = x + sin(a) * r * 0.72, z + cos(a) * r * 0.72
    box(v, wx - r * 0.1, y + h * 0.81, wz - 0.3, wx + r * 0.1, y + h * 0.845, wz + 0.6, { 0.12, 0.2, 0.3 })
  end
  box(v, x - r * 0.9, y + h * 0.795, z - r * 0.16, x - r * 0.62, y + h * 0.835, z + r * 0.16, { 0.68, 0.68, 0.66 }) -- the hatch (gantry side)
  frustum(v, x, z, r * 0.4, r * 0.16, y + h * 0.9, y + h * 0.95, 16, GREY)
  -- the escape tower: a lattice cone + the motor + the spike
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    beam(v, x + sin(a) * r * 0.16, y + h * 0.95, z + cos(a) * r * 0.16, x + sin(a) * r * 0.05, y + h * 1.0, z + cos(a) * r * 0.05, 0.35, RED)
  end
  frustum(v, x, z, r * 0.09, r * 0.06, y + h * 1.0, y + h * 1.04, 8, RED)
  frustum(v, x, z, r * 0.06, 0, y + h * 1.04, y + h * 1.08, 8, GREY)
  -- the ORRE flag stripe + lettering blocks (dark) down the south face of the first stage
  frustum(v, x, z, r * 0.825, r * 0.825, y + h * 0.6, y + h * 0.63, 24, ORANGE)
  for k = 0, 3 do
    local yy = y + h * (0.38 + k * 0.025)
    box(v, x - r * 0.18, yy, z + r - 0.2, x + r * 0.18, yy + h * 0.016, z + r + 0.35, { 0.14, 0.14, 0.16 })
  end
end
-- the GANTRY (original): a square lattice tower west of the rocket. deoxys2: X-braced bays, a ZIGZAG STAIR with landings
-- up its south face, SERVICE ARMS with railed walkways and an UMBILICAL hose bundle to each stage, a crew-access arm
-- with the white room at the cabin, a lightning mast, a water tank on the deck, deck lights; the pad deck with its
-- flame trench and blast deflector
function M.gantryVerts(v, x, z, h, r)
  local gx, gz, w = x - r - 30, z, 14
  local top = h * 1.1
  local col = { 0.66, 0.22, 0.12 }
  for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do beam(v, gx + c[1] * w, 0, gz + c[2] * w, gx + c[1] * w, top, gz + c[2] * w, 1.4, col) end
  local step = 18
  for yy = 0, top - 1, step do
    for i, c in ipairs({ { -1, -1, 1, -1 }, { 1, -1, 1, 1 }, { 1, 1, -1, 1 }, { -1, 1, -1, -1 } }) do
      beam(v, gx + c[1] * w, yy, gz + c[2] * w, gx + c[3] * w, yy, gz + c[4] * w, 0.8, col)
      beam(v, gx + c[1] * w, yy, gz + c[2] * w, gx + c[3] * w, yy + step, gz + c[4] * w, 0.5, col)
      beam(v, gx + c[3] * w, yy, gz + c[4] * w, gx + c[1] * w, yy + step, gz + c[2] * w, 0.5, col)
    end
    -- a grated floor every other bay
    if (yy / step) % 2 == 0 and yy > 0 then box(v, gx - w, yy - 0.4, gz - w, gx + w, yy + 0.2, gz + w, { 0.32, 0.3, 0.3 }) end
  end
  -- the zigzag stair on the south face (outside the tower), landings at each bay
  local sz = gz + w + 5
  for yy = 0, top - step, step do
    local fl = (yy / step) % 2 == 0
    local x0, x1 = fl and gx - w or gx + w, fl and gx + w or gx - w
    beam(v, x0, yy, sz, x1, yy + step, sz, 1.6, { 0.4, 0.38, 0.36 })
    beam(v, x0, yy + 6, sz + 2.2, x1, yy + step + 6, sz + 2.2, 0.35, { 0.9, 0.75, 0.15 })
    box(v, x1 - 3, yy + step - 0.5, sz - 3, x1 + 3, yy + step + 0.2, sz + 3, { 0.36, 0.34, 0.33 })
  end
  -- service arms: walkway + rails + an umbilical bundle sagging to the rocket
  local function arm(y, toX, wide)
    box(v, gx + w, y - 0.6, gz - wide, toX, y + 0.4, gz + wide, { 0.42, 0.42, 0.44 })
    beam(v, gx + w, y + 6, gz - wide, toX, y + 6, gz - wide, 0.35, { 0.9, 0.75, 0.15 })
    beam(v, gx + w, y + 6, gz + wide, toX, y + 6, gz + wide, 0.35, { 0.9, 0.75, 0.15 })
    beam(v, gx + w, y - 0.6, gz, (gx + w + toX) / 2, y - 7, gz, 0.6, { 0.15, 0.15, 0.16 })
    beam(v, (gx + w + toX) / 2, y - 7, gz, toX + 2, y - 2, gz, 0.6, { 0.15, 0.15, 0.16 })
    beam(v, gx + w, y - 1.6, gz + 1.5, (gx + w + toX) / 2, y - 8.5, gz + 1.5, 0.45, { 0.75, 0.62, 0.15 })
    beam(v, (gx + w + toX) / 2, y - 8.5, gz + 1.5, toX + 2, y - 3.2, gz + 1.5, 0.45, { 0.75, 0.62, 0.15 })
  end
  arm(h * 0.4, x - r - 1, 2.5)
  arm(h * 0.66, x - r * 0.82 - 1, 2.5)
  -- the crew-access arm + the white room at the cabin hatch
  box(v, gx + w, h * 0.8, gz - 4, x - r * 0.95, h * 0.81, gz + 4, { 0.42, 0.42, 0.44 })
  box(v, x - r * 1.55, h * 0.81, gz - 5, x - r * 0.9, h * 0.81 + 11, gz + 5, { 0.9, 0.9, 0.88 })
  box(v, x - r * 1.4, h * 0.81 + 3, gz + 5, x - r * 1.05, h * 0.81 + 8, gz + 5.4, { 0.15, 0.25, 0.35 })
  -- the lightning mast + its top lamp housing
  beam(v, gx, top, gz, gx, top + 34, gz, 0.7, { 0.75, 0.75, 0.78 })
  box(v, gx - 2, top - 1, gz - 2, gx + 2, top + 3, gz + 2, { 0.2, 0.2, 0.22 })
  -- the pad deck, the flame trench's lip, the blast deflector (a dark wedge north of the engines)
  box(v, x - r * 2.6, -0.5, z - r * 2.6, x + r * 2.6, 2, z + r * 2.6, { 0.52, 0.5, 0.47 })
  box(v, x - r * 1.2, 2, z - r * 1.2, x + r * 1.2, 3.2, z + r * 1.2, { 0.25, 0.25, 0.27 })
  box(v, x - r * 1.5, 2, z - r * 2.4, x + r * 1.5, 6, z - r * 1.3, { 0.3, 0.29, 0.28 })
  for _, sx in ipairs({ -1, 1 }) do box(v, x + sx * r * 2.2 - 2, 2, z - r * 2.2 - 2, x + sx * r * 2.2 + 2, 14, z - r * 2.2 + 2, { 0.45, 0.44, 0.4 }) end -- hold-down posts
  box(v, gx - w - 4, -0.5, gz - w - 4, gx + w + 4, 3, gz + w + 4, { 0.45, 0.44, 0.42 })
  -- the water tank (sound suppression) on legs, north-west of the tower
  local tx, tz = gx - 26, gz - 24
  for _, o in ipairs({ { -6, -6 }, { 6, -6 }, { 6, 6 }, { -6, 6 } }) do beam(v, tx + o[1], 0, tz + o[2], tx + o[1] * 0.7, 30, tz + o[2] * 0.7, 0.8, { 0.5, 0.5, 0.52 }) end
  frustum(v, tx, tz, 10, 10, 30, 46, 16, { 0.82, 0.82, 0.8 })
  frustum(v, tx, tz, 10, 2, 46, 50, 16, { 0.7, 0.7, 0.68 })
end
-- the gantry's lamps (glow points: drawn additive each frame)
function M.gantryLamps(x, z, h, r)
  local gx, gz, w = x - r - 30, z, 14
  local top = h * 1.1
  local out = { { gx, top + 35, gz, 4.5, 1.0, 0.2, 0.15, blink = 1.2 } }
  for yy = 18, top - 1, 36 do
    out[#out + 1] = { gx + w + 1, yy, gz + w + 1, 3, 1.0, 0.85, 0.55 }
    out[#out + 1] = { gx - w - 1, yy + 18, gz + w + 1, 3, 1.0, 0.85, 0.55 }
  end
  out[#out + 1] = { x - r * 1.2, h * 0.81 + 12, gz, 3.5, 1.0, 0.95, 0.85 }
  return out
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

-- a CARGO CRATE: a steel box (one of three paints), two dark straps round it, a stencil band and corner posts
function M.crateVerts(v, c, i)
  local paints = { { 0.52, 0.56, 0.6 }, { 0.62, 0.5, 0.28 }, { 0.36, 0.46, 0.52 } }
  local col = paints[(i or 1) % 3 + 1]
  local h = c.h or 22
  local x0, z0, x1, z1 = c[1] or c.x0, c[2] or c.z0, c[3] or c.x1, c[4] or c.z1
  h = c[5] or h
  local e = 0.6
  box(v, x0 + e, 0, z0 + e, x1 - e, h, z1 - e, col)
  local dark = { 0.16, 0.16, 0.18 }
  local mx = (x0 + x1) / 2
  box(v, mx - 6, -0.1, z0, mx - 3, h + 0.3, z1, dark)
  box(v, mx + 3, -0.1, z0, mx + 6, h + 0.3, z1, dark)
  box(v, x0 + 0.2, h * 0.55, z1 - 0.4, x1 - 0.2, h * 0.7, z1 + 0.2, { 0.85, 0.66, 0.12 })
  for _, q in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
    box(v, q[1] - 1.2, 0, q[2] - 1.2, q[1] + 1.2, h + 0.6, q[2] + 1.2, { 0.3, 0.32, 0.34 })
  end
end

-- raise the vertices made after index n0 by dy (a console / tank standing on a raised level)
function M.shiftY(v, n0, dy)
  if not dy or dy == 0 then return end
  local seen = {}
  for i = n0 + 1, #v do local q = v[i]; if not seen[q] then seen[q] = true; q[2] = q[2] + dy end end -- (quads share corner tables)
end
-- a CONSOLE DESK: a dark body, a sloped top, a back riser (its screens are drawn lit, see M.consoleScreens)
function M.consoleVerts(v, c)
  local x0, z0, x1, z1, h = c[1] or c.x0, c[2] or c.z0, c[3] or c.x1, c[4] or c.z1, c.h or c[5] or 12
  local body = { 0.2, 0.21, 0.25 }
  box(v, x0, 0, z0 + 4, x1, h, z1, body)
  box(v, x0 - 0.5, h, z0 + 4, x1 + 0.5, h + 1.2, z1 + 0.6, { 0.34, 0.35, 0.4 })
  box(v, x0, h, z0, x1, h + 11, z0 + 4, { 0.16, 0.17, 0.2 })
  box(v, x0, -0.1, z1 - 0.6, x1, 2, z1 + 0.4, { 0.62, 0.5, 0.16 })
end
function M.consoleScreens(v, c, lit, t)
  local x0, z0, x1, z1, h = c[1] or c.x0, c[2] or c.z0, c[3] or c.x1, c[4] or c.z1, c.h or c[5] or 12
  local n = c.screens or math.max(1, floor((x1 - x0) / 22))
  local w = (x1 - x0) / n
  for i = 0, n - 1 do
    local a, b2 = x0 + i * w + 2, x0 + (i + 1) * w - 2
    local fl = 0.75 + 0.25 * sin(t * 3 + i * 1.7)
    local r, g, bl = 0.45 * fl, 0.15 * fl, 0.7 * fl
    if lit then r, g, bl = 0.25 * fl, 0.9 * fl, 0.5 * fl end
    quad(v, { a, h + 2, z0 + 4.2, 0, 0, r, g, bl, 1 }, { b2, h + 2, z0 + 4.2, 1, 0, r, g, bl, 1 }, { b2, h + 10, z0 + 4.2, 1, 1, r, g, bl, 1 }, { a, h + 10, z0 + 4.2, 0, 1, r, g, bl, 1 })
  end
end
-- a PROPELLANT TANK: legs, a white body with a coloured band and a dark seam, domed caps, a ladder strip
function M.ptankVerts(v, k)
  local x, z, r, h = k.x, k.z, k.r or 18, k.h or 90
  local leg = { 0.3, 0.31, 0.34 }
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    beam(v, x + sin(a) * r * 0.8, 0, z + cos(a) * r * 0.8, x + sin(a) * r * 0.7, 14, z + cos(a) * r * 0.7, 1.4, leg)
  end
  local W = { 0.9, 0.9, 0.88 }
  local band = k.band == "lox" and { 0.25, 0.45, 0.85 } or { 0.9, 0.45, 0.12 }
  frustum(v, x, z, r * 0.55, r, 10, 16, 18, W)
  frustum(v, x, z, r, r, 16, 16 + h * 0.35, 18, W)
  frustum(v, x, z, r * 1.01, r * 1.01, 16 + h * 0.35, 16 + h * 0.45, 18, band)
  frustum(v, x, z, r, r, 16 + h * 0.45, 16 + h * 0.9, 18, W)
  frustum(v, x, z, r * 1.01, r * 1.01, 16 + h * 0.62, 16 + h * 0.64, 18, { 0.2, 0.2, 0.22 })
  frustum(v, x, z, r, r * 0.55, 16 + h * 0.9, 16 + h, 18, W)
  frustum(v, x, z, r * 0.55, r * 0.12, 16 + h, 16 + h * 1.05, 12, W)
  box(v, x - 2, 14, z + r - 0.5, x + 2, 16 + h * 0.95, z + r + 1.2, { 0.45, 0.46, 0.5 })
end

-- deoxys2: THE SURVEY LANDER (original): an octagonal descent stage in gold foil on four splayed legs with footpads, its
-- engine bell, the ascent cabin (two triangular windows facing south), the docking hatch, antennae, a ladder down the
-- south leg. Local y 0 = the pad / regolith; s = scale (1 = 40 u across)
function M.landerVerts(v, x, z, sc, y)
  y = y or 0
  sc = sc or 1
  local GOLD, FOIL, SIL, DK = { 0.82, 0.66, 0.22 }, { 0.62, 0.5, 0.18 }, { 0.78, 0.79, 0.82 }, { 0.16, 0.16, 0.18 }
  local R = 14 * sc
  -- legs + pads
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local ox, oz = sin(a), cos(a)
    beam(v, x + ox * R * 0.8, y + 14 * sc, z + oz * R * 0.8, x + ox * R * 1.9, y + 1.2 * sc, z + oz * R * 1.9, 0.9 * sc, SIL)
    beam(v, x + ox * R * 0.9, y + 8 * sc, z + oz * R * 0.9, x + ox * R * 1.6, y + 4 * sc, z + oz * R * 1.6, 0.5 * sc, SIL)
    frustum(v, x + ox * R * 1.9, z + oz * R * 1.9, 3.4 * sc, 2.6 * sc, y, y + 1.4 * sc, 10, SIL)
  end
  -- the descent stage: an octagon box (8-sided frustum), foil panels
  frustum(v, x, z, R, R, y + 10 * sc, y + 22 * sc, 8, GOLD)
  frustum(v, x, z, R * 1.01, R * 1.01, y + 15 * sc, y + 16 * sc, 8, FOIL)
  frustum(v, x, z, R * 0.4, R * 0.62, y + 4 * sc, y + 10 * sc, 12, DK) -- the descent engine's bell
  -- the ascent stage: a faceted cabin, windows, hatch, antennae, RCS quads
  box(v, x - R * 0.8, y + 22 * sc, z - R * 0.6, x + R * 0.8, y + 34 * sc, z + R * 0.55, SIL)
  frustum(v, x, z - R * 0.1, R * 0.55, R * 0.35, y + 34 * sc, y + 39 * sc, 8, SIL)
  for _, sx in ipairs({ -1, 1 }) do
    box(v, x + sx * R * 0.35 - 3 * sc, y + 28 * sc, z + R * 0.55, x + sx * R * 0.35 + 3 * sc, y + 32 * sc, z + R * 0.6, { 0.1, 0.16, 0.24 })
    box(v, x + sx * R * 0.9, y + 30 * sc, z - 1.5 * sc, x + sx * R * 1.05, y + 33 * sc, z + 1.5 * sc, DK)
  end
  box(v, x - 3 * sc, y + 22 * sc, z + R * 0.55, x + 3 * sc, y + 28 * sc, z + R * 0.62, { 0.5, 0.5, 0.52 })
  beam(v, x + R * 0.5, y + 34 * sc, z - R * 0.3, x + R * 0.7, y + 46 * sc, z - R * 0.4, 0.3 * sc, SIL)
  frustum(v, x + R * 0.7, z - R * 0.4, 3.2 * sc, 0.2 * sc, y + 46 * sc, y + 48 * sc, 10, { 0.9, 0.9, 0.9 })
  beam(v, x - R * 0.6, y + 34 * sc, z, x - R * 0.6, y + 44 * sc, z, 0.25 * sc, SIL)
  -- the ladder down the south leg + the porch
  local lx, lz = x, z + R
  box(v, lx - 3 * sc, y + 20 * sc, lz - 1, lx + 3 * sc, y + 21 * sc, lz + 4 * sc, SIL)
  for k = 0, 4 do box(v, lx - 2.4 * sc, y + (3 + k * 4) * sc, lz + 3.5 * sc, lx + 2.4 * sc, y + (3.6 + k * 4) * sc, lz + 4.2 * sc, SIL) end
end
-- deoxys2: THE SURVEY DOME (original): a ribbed hemisphere on a ring wall, its airlock tunnel toward `f` (deg, 0 = +z),
-- the hatch, beacon posts; the regolith banked against its foot
function M.domeVerts(v, d)
  local x, z, r, h = d.x, d.z, d.r or 60, d.h or 44
  local W, RIB, DK = { 0.8, 0.8, 0.78 }, { 0.55, 0.56, 0.6 }, { 0.2, 0.2, 0.23 }
  frustum(v, x, z, r * 1.05, r, 0, 8, 28, { 0.5, 0.49, 0.48 })
  local rings = 7
  for i = 0, rings - 1 do
    local a0, a1 = i / rings * pi / 2, (i + 1) / rings * pi / 2
    frustum(v, x, z, r * cos(a0), r * cos(a1), 8 + h * sin(a0), 8 + h * sin(a1), 28, i % 2 == 0 and W or { 0.74, 0.75, 0.74 })
  end
  for i = 0, 11 do
    local a = i / 12 * 2 * pi
    local px, pz = 0, 0
    for k = 0, 6 do
      local e0, e1 = k / 7 * pi / 2, (k + 1) / 7 * pi / 2
      beam(v, x + sin(a) * r * cos(e0) * 1.01, 8 + h * sin(e0), z + cos(a) * r * cos(e0) * 1.01, x + sin(a) * r * cos(e1) * 1.01, 8 + h * sin(e1), z + cos(a) * r * cos(e1) * 1.01, 0.8, RIB)
    end
  end
  local f = math.rad(d.f or 0)
  local fx, fz = sin(f), cos(f)
  local tx, tz = x + fx * (r + 14), z + fz * (r + 14)
  -- the airlock tunnel (a box along f) + hatch
  local px, pz = cos(f), -sin(f)
  local function P(a, b) return x + fx * a + px * b, z + fz * a + pz * b end
  local ax0, az0 = P(r - 6, -14); local ax1, az1 = P(r + 22, 14)
  box(v, min(ax0, ax1), 0, min(az0, az1), max(ax0, ax1), 24, max(az0, az1), { 0.7, 0.7, 0.7 })
  local hx0, hz0 = P(r + 22, -8); local hx1, hz1 = P(r + 23.5, 8)
  box(v, min(hx0, hx1), 2, min(hz0, hz1), max(hx0, hx1), 20, max(hz0, hz1), DK)
  for _, b in ipairs({ -22, 22 }) do local bx, bz = P(r + 26, b); beam(v, bx, 0, bz, bx, 30, bz, 0.9, RIB) end
end
-- deoxys2: a CABLE RUN: a bundle of 2-3 rubber cables along a polyline of { x, y, z } points (sagging between points
-- when `sag`), yellow clamps at every point; `pipe = true` = one steel conduit with collars instead
function M.cableVerts(v, cb)
  local pts = cb.pts or {}
  local n = cb.pipe and 1 or (cb.n or 3)
  local r = cb.r or (cb.pipe and 1.6 or 0.55)
  local col = cb.pipe and { 0.5, 0.52, 0.56 } or { 0.1, 0.1, 0.12 }
  for k = 1, n do
    local o = (k - (n + 1) / 2) * r * 2.4
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local sag = cb.sag or 0
      local steps = sag > 0 and 4 or 1
      for j = 0, steps - 1 do
        local t0, t1 = j / steps, (j + 1) / steps
        local function P(t) return a[1] + (b[1] - a[1]) * t + o, a[2] + (b[2] - a[2]) * t - sag * 4 * t * (1 - t), a[3] + (b[3] - a[3]) * t + o * 0.3 end
        local x0, y0, z0 = P(t0); local x1, y1, z1 = P(t1)
        beam(v, x0, y0, z0, x1, y1, z1, r, k == 2 and not cb.pipe and { 0.45, 0.12, 0.1 } or col)
      end
    end
  end
  for _, q in ipairs(pts) do box(v, q[1] - r * 3, q[2] - r * 2.2, q[3] - r * 2, q[1] + r * 3, q[2] + r * 2.2, q[3] + r * 2, cb.pipe and { 0.36, 0.37, 0.4 } or { 0.85, 0.7, 0.15 }) end
end
-- deoxys2: a CATWALK's railings (both long sides: posts, a top rail, a mid rail, a kick plate) - its deck is the floor
function M.catwalkVerts(v, cw)
  local x0, z0, x1, z1 = cw[1], cw[2], cw[3], cw[4]
  local alongZ = (z1 - z0) >= (x1 - x0)
  local Y, P = { 0.85, 0.7, 0.15 }, { 0.4, 0.42, 0.46 }
  local sides = alongZ and { { x0, z0, x0, z1 }, { x1, z0, x1, z1 } } or { { x0, z0, x1, z0 }, { x0, z1, x1, z1 } }
  for _, sd in ipairs(sides) do
    local ax, az, bx, bz = sd[1], sd[2], sd[3], sd[4]
    local L = math.max(math.abs(bx - ax), math.abs(bz - az))
    local n = math.max(1, floor(L / 16))
    for k = 0, n do
      local t = k / n
      local px, pz = ax + (bx - ax) * t, az + (bz - az) * t
      beam(v, px, 0, pz, px, 11, pz, 0.45, P)
    end
    beam(v, ax, 11, az, bx, 11, bz, 0.5, Y)
    beam(v, ax, 6, az, bx, 6, bz, 0.3, P)
    beam(v, ax, -2, az, bx, -2, bz, 0.9, { 0.25, 0.25, 0.28 })
  end
end
-- deoxys2: THE RETURN CAPSULE (original): a blunt cone with a scorched heat shield, its windows, and the PARACHUTE above
-- (eight red / white gores, the shroud lines) - local origin = the shield's base
function M.capsuleVerts(v)
  frustum(v, 0, 0, 13, 14, 0, 3, 18, { 0.35, 0.22, 0.12 })
  frustum(v, 0, 0, 14, 6, 3, 22, 18, { 0.86, 0.86, 0.84 })
  frustum(v, 0, 0, 6, 4, 22, 26, 12, { 0.7, 0.7, 0.7 })
  for _, a in ipairs({ -0.4, 0.4 }) do box(v, sin(a) * 10 - 2, 11, cos(a) * 10 - 0.5, sin(a) * 10 + 2, 15, cos(a) * 10 + 1.5, { 0.12, 0.18, 0.26 }) end
  local cy, R = 92, 46
  for i = 0, 15 do
    local a0, a1 = i / 16 * 2 * pi, (i + 1) / 16 * 2 * pi
    local c = (floor(i / 2) % 2 == 0) and { 0.86, 0.2, 0.14 } or { 0.95, 0.95, 0.93 }
    quad(v, { sin(a0) * R, cy, cos(a0) * R, 0, 0, c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1 }, { sin(a1) * R, cy, cos(a1) * R, 0, 0, c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1 },
      { sin(a1) * R * 0.45, cy + 20, cos(a1) * R * 0.45, 0, 0, c[1], c[2], c[3], 1 }, { sin(a0) * R * 0.45, cy + 20, cos(a0) * R * 0.45, 0, 0, c[1], c[2], c[3], 1 })
    tri(v, { sin(a0) * R * 0.45, cy + 20, cos(a0) * R * 0.45, 0, 0, c[1], c[2], c[3], 1 }, { sin(a1) * R * 0.45, cy + 20, cos(a1) * R * 0.45, 0, 0, c[1], c[2], c[3], 1 }, { 0, cy + 24, 0, 0, 0, c[1], c[2], c[3], 1 })
    if i % 2 == 0 then beam(v, 0, 26, 0, sin(a0) * R, cy, cos(a0) * R, 0.15, { 0.8, 0.8, 0.78 }) end
  end
end
-- pure: a flyer's height t s after its var went to 1: "down" from `from` to 0, "up" from 0 to `from`, eased (secs)
function M.flyY(fly, t)
  local k = max(0, min(1, t / (fly.secs or 7)))
  k = k * k * (3 - 2 * k)
  if fly.mode == "up" then return (fly.from or 300) * k * k end
  return (fly.from or 300) * (1 - k)
end
-- deoxys2: a SPIN SECTION is open (aligned, crossable) for `open` s of every `period` s (pure; tests)
function M.spinOpen(sp, t)
  local per = sp.period or 4
  local ph = ((t + (sp.phase or 0)) % per + per) % per
  return ph < (sp.open or 1.6), ph
end
-- deoxys2: an O2 cache in reach? (pure)
function M.nearCache(air, x, z)
  for _, c in ipairs(air and air.caches or {}) do
    local dx, dz = x - c[1], z - c[2]
    if dx * dx + dz * dz <= (c[3] or 26) ^ 2 then return true, c end
  end
  return false
end
-- deoxys2: an O2 CACHE (a squat canister on a sled with a green lamp) / a supply crate
function M.cacheVerts(v, c)
  local x, z = c[1], c[2]
  box(v, x - 9, 0, z - 6, x + 9, 2, z + 6, { 0.35, 0.35, 0.38 })
  frustum(v, x - 4, z, 4, 4, 2, 15, 12, { 0.85, 0.85, 0.82 })
  frustum(v, x + 4, z, 4, 4, 2, 15, 12, { 0.85, 0.85, 0.82 })
  frustum(v, x - 4, z, 4, 1.5, 15, 17, 12, { 0.75, 0.75, 0.72 })
  frustum(v, x + 4, z, 4, 1.5, 15, 17, 12, { 0.75, 0.75, 0.72 })
  box(v, x - 8.5, 6, z - 4.4, x + 8.5, 8, z + 4.4, { 0.2, 0.5, 0.25 })
end

-- deoxys2: small exports for plus/space/SpaceMoon (coloured faces / alpha quads / the shaders / the stream)
local function vtx(p, c, a) return { p[1], p[2], p[3], 0, 0, c[1], c[2], c[3], a or c[4] or 1 } end
function M.quadC(v, a, b, c, d, col) quad(v, vtx(a, col), vtx(b, col), vtx(c, col), vtx(d, col)) end
function M.triC(v, a, b, c, col) tri(v, vtx(a, col), vtx(b, col), vtx(c, col)) end
function M.quadA(v, a, b, c, d, ca, cb) quad(v, vtx(a, ca), vtx(b, ca), vtx(c, cb), vtx(d, cb)) end
function M.quadRaw(v, a, b, c, d, r, g, bl, al) local col = { r, g, bl, al }; quad(v, vtx(a, col), vtx(b, col), vtx(c, col), vtx(d, col)) end
function M.meshOf(v) return mesh(v) end
M.tri, M.quad = tri, quad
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
    if rk.gantry ~= false then s.lamps = M.gantryLamps(rk.x, rk.z, rk.h, rk.r) end -- deoxys2
  end
  for _, w in ipairs(def.windows or {}) do windowFrame(v, w) end
  for _, rl in ipairs(def.rails or {}) do railVerts(v, rl) end
  for _, cw in ipairs(def.catwalks or {}) do M.catwalkVerts(v, cw) end -- deoxys2
  for _, cb in ipairs(def.cables or {}) do M.cableVerts(v, cb) end -- deoxys2: cable runs / conduits
  for i, c in ipairs(def.crates or {}) do M.crateVerts(v, c, i) end
  for _, c in ipairs(def.consoles or {}) do local n0 = #v; M.consoleVerts(v, c); M.shiftY(v, n0, c.y) end
  for _, k in ipairs(def.ptanks or {}) do local n0 = #v; M.ptankVerts(v, k); M.shiftY(v, n0, k.y) end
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
  -- deoxys2: the lander, the dome, the O2 caches, the moon's dressing (plus/space/SpaceMoon), the spin sections
  do
    local v2 = {}
    s.flyers = {}
    for _, l in ipairs(def.landers or {}) do
      if l.fly then -- a lander that flies (the descent / the climb out): its own mesh at the origin, drawn moved
        local lv = {}; M.landerVerts(lv, 0, 0, l.s, 0)
        s.flyers[#s.flyers + 1] = { def = l, mesh = mesh(lv), kind = "lander" }
      else local n0 = #v2; M.landerVerts(v2, l.x, l.z, l.s, 0); M.shiftY(v2, n0, l.y) end
    end
    if def.capsule then local cv = {}; M.capsuleVerts(cv); s.flyers[#s.flyers + 1] = { def = def.capsule, mesh = mesh(cv), kind = "capsule" } end
    for _, d in ipairs(def.domes or {}) do M.domeVerts(v2, d) end
    for _, c in ipairs(def.air and def.air.caches or {}) do if c.draw ~= false then M.cacheVerts(v2, c) end end
    if def.moon then pcall(function() require("src.colosseum.plus.space.SpaceMoon").build(s, def.moon, v2, f) end) end
    s.steel2 = mesh(v2)
    s.spin = {}
    for i, sp in ipairs(def.spin or {}) do s.spin[i] = { def = sp, ang = 0 } end
  end
  M.stats.builds = M.stats.builds + 1
  M.state = s
  return s
end
function M.release(f)
  local s = M.state
  if not s then return end
  if s.moon then pcall(function() require("src.colosseum.plus.space.SpaceMoon").release(s, f) end) end -- deoxys2
  for _, fl in ipairs(s.flyers or {}) do if fl.mesh then pcall(fl.mesh.release, fl.mesh) end end
  for _, k in ipairs({ "steel", "steel2", "glass", "screen", "stars", "rocketMesh", "stream", "shaftMouth" }) do if s[k] then pcall(s[k].release, s[k]) end end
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
      local every = s.low and 0.06 or 0.02
      while s.smokeT > every do
        s.smokeT = s.smokeT - every
        local a = math.random() * 2 * pi
        local y = M.climb(s.liftT)
        local onPad = y < 30
        s.smoke[#s.smoke + 1] = { x = rk.x + (onPad and cos(a) * 8 or (math.random() - 0.5) * 6), y = onPad and 2 or y - 6, z = rk.z + (onPad and sin(a) * 8 or (math.random() - 0.5) * 6),
          vx = onPad and cos(a) * (40 + math.random() * 50) or (math.random() - 0.5) * 6, vz = onPad and sin(a) * (40 + math.random() * 50) or (math.random() - 0.5) * 6,
          vy = onPad and 4 + math.random() * 8 or -2, age = 0, life = 4 + math.random() * 3, s = 12 + math.random() * 14 }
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
  if #s.smoke > 600 then for _ = 1, #s.smoke - 600 do table.remove(s.smoke, 1) end end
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
    if inside and M.nearCache(air, p.x, p.z) then inside = false; s.atCache = true else s.atCache = false end -- deoxys2: an O2 cache refills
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
  -- deoxys2: THE SPIN SECTIONS (the spine): a ring turns, then stops aligned for `open` s; caught inside while it turns =
  -- thrown back to its `home` (a line, a flash, no damage) - cross on the beat
  for _, sp in ipairs(s.spin or {}) do
    local d = sp.def
    local stopped = d.stop and test(d.stop, s.ctx) or false
    local open = stopped or M.spinOpen(d, s.t)
    sp.open = open
    if not open then sp.ang = sp.ang + dt * (d.speed or 2.4) end
    if open and sp.ang % (pi / 2) > 0.02 then sp.ang = sp.ang + min(dt * 3, (pi / 2) - sp.ang % (pi / 2)) end
    if sp.wasOpen ~= nil and sp.wasOpen ~= open then sound(f, open and 0x44 or 0x47) end
    sp.wasOpen = open
    local busy = f.events and (f.events.box or f.events.choiceBox) or (f.battle ~= nil)
    if p and not open and not busy and M.inRect(p.x, p.z, d) and d.home then
      M.stats.spins = (M.stats.spins or 0) + 1
      p.x, p.z = d.home[1], d.home[2]
      if d.home[3] then p.facing = d.home[3] end
      if f.partner then f.partner.x, f.partner.z = p.x, p.z + 8 end
      if f.camTarget then f.camTarget = { p.x, (p.y or 0) + 20, p.z } end
      f.autoMove = nil
      s.flash = 0.7
      if f.events and not f.events.box then
        local pages = require("src.colosseum.plus.PlusScript").pages(line(session, d.line or "spin_thrown"), {})
        f.events.box = { pages = pages, page = 1, shown = 0, plus = true }
      end
    end
  end
  if s.moon then pcall(function() require("src.colosseum.plus.space.SpaceMoon").update(s, session, f, dt) end) end -- deoxys2
  -- deoxys2: STEAM / vent plumes (def.steam = { { x, y, z, rate?, dx?, dz?, c? } }): soft puffs that rise and spread
  if def.steam then
    s.steamP = s.steamP or {}
    for i, e in ipairs(def.steam) do
      s.steamT = s.steamT or {}
      if e.when and not test(e.when, s.ctx) then s.steamT[i] = -1e9 elseif (s.steamT[i] or 0) < -1 then s.steamT[i] = 0 end
      s.steamT[i] = (s.steamT[i] or 0) + dt * (e.rate or 3) * (s.low and 0.4 or 1)
      while s.steamT[i] > 1 do
        s.steamT[i] = s.steamT[i] - 1
        s.steamP[#s.steamP + 1] = { x = e[1], y = e[2], z = e[3], vx = (e.dx or 0) + (math.random() - 0.5) * 4, vy = e.vy or 12, vz = (e.dz or 0) + (math.random() - 0.5) * 4, age = 0, life = e.life or 2.2, c = e.c }
      end
    end
    for i = #s.steamP, 1, -1 do
      local q = s.steamP[i]
      q.age = q.age + dt
      q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
      q.vy = q.vy * (1 - 0.6 * dt)
      if q.age > q.life then table.remove(s.steamP, i) end
    end
  end
  for _, fl in ipairs(s.flyers or {}) do
    local fd = fl.def.fly or fl.def
    if fl.def.fly2 and varOf(s, fl.def.fly2.var) == 1 then fd = fl.def.fly2 end -- (the climb out after the descent)
    if fl.fd ~= fd then fl.fd = fd; fl.t = nil end
    local on = varOf(s, fd.var)
    if on == 1 then if not fl.t then fl.t = 0; sound(f, 0x47) end; fl.t = fl.t + dt else fl.t = nil end
    fl.y = fl.t and M.flyY(fd, fl.t) or ((fd.mode == "up" or fl.kind == "capsule") and (fd.hideIdle and -9999 or 0) or 0)
    if fl.kind == "capsule" and not fl.t then fl.y = (fd.stay and test(fd.stay, s.ctx)) and 0 or -9999 end
  end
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
  elseif not want and s.playerHid then f.playerHidden = s.playerWasHidden; s.playerHid = nil; if f.partner then f.partner.hidden = s.partnerWasHidden end end
  if s.playerHid and f.partner then if s.partnerWasHidden == nil then s.partnerWasHidden = f.partner.hidden or false end; f.partner.hidden = true end -- (RUI is in the cabin too)
  s.stage = tonumber(varOf(s, def.stageVar)) or (def.stage or 2)
  s.screenLit = def.screenLit and test(def.screenLit, s.ctx) and 1 or 0
  -- zero-g bays: the ice sheets are the drift, not drawn
  if s.hideIce then
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local st = HO and HO.state
    for _, o in ipairs(st and st.list or {}) do if o.kind == "ice" and o.actor then o.actor.hidden = true end end
  end
end

-- deoxys2: a SPIN SECTION's three rings round the corridor (axis z): segment boxes on a circle in the x-y plane,
-- turned by ang; hazard stripes on the turning rings, a steel collar at each end
function M.spinVerts(v, d, ang)
  local cx = (d.x0 + d.x1) / 2
  local R = (d.x1 - d.x0) / 2 + 6
  local cy = R * 0.55
  local n = 14
  for k = 0, 2 do
    local zc = d.z0 + (d.z1 - d.z0) * (k + 0.5) / 3
    for i = 0, n - 1 do
      local a0, a1 = ang + i / n * 2 * pi, ang + (i + 1) / n * 2 * pi
      local x0, y0 = cx + cos(a0) * R, cy + sin(a0) * R
      local x1, y1 = cx + cos(a1) * R, cy + sin(a1) * R
      if y0 > 0.5 or y1 > 0.5 then
        local c = (i % 2 == 0) and { 0.85, 0.66, 0.12 } or { 0.2, 0.2, 0.22 }
        beam(v, x0, max(0.3, y0), zc, x1, max(0.3, y1), zc, 2.2, c)
      end
    end
  end
  for _, zz in ipairs({ d.z0, d.z1 }) do
    box(v, d.x0 - 8, 0, zz - 2, d.x0 - 2, R * 1.4, zz + 2, { 0.4, 0.42, 0.46 })
    box(v, d.x1 + 2, 0, zz - 2, d.x1 + 8, R * 1.4, zz + 2, { 0.4, 0.42, 0.46 })
    box(v, d.x0 - 8, R * 1.4, zz - 2, d.x1 + 8, R * 1.4 + 5, zz + 2, { 0.4, 0.42, 0.46 })
  end
end
-- deoxys2: THE CORE SHAFT (lab B2): a pit whose floor reads far deeper than the room - drawn on the shaft's MOUTH (the
-- disc on the floor, less the catwalks crossing it) by a ray-cast shader: each pixel follows the eye's ray down past the
-- floor to the shaft's ribbed wall (lamp rings, panel seams, darkening with depth) or to the glowing CORE at the bottom
-- (violet while dosed, gold once `lit`). Plain depth test: the catwalks / rails / Wes stay in front (no stencil - the
-- field's canvas has none).
local SH_SHAFT = VS .. [[
#ifdef PIXEL
uniform vec3 eye;
uniform vec2 centre;
uniform float radius;
uniform float depth;
uniform vec3 core;
uniform float t;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 P = vWorld;
    vec3 d = P - eye; // and2: scaled by its largest component first (GLES mediump normalize() overflow past ~256 u)
    d = normalize(d / max(max(abs(d.x), abs(d.y)), max(abs(d.z), 1e-3)));
    if (d.y > -0.02) return vec4(0.02, 0.02, 0.03, 1.0);
    vec2 o = P.xz - centre;
    vec2 dd = d.xz;
    float a = max(1e-5, dot(dd, dd));
    float b = 2.0 * dot(o, dd);
    float c = dot(o, o) - radius * radius;
    float tt = (-b + sqrt(max(0.0, b * b - 4.0 * a * c))) / (2.0 * a);
    float y = P.y + d.y * tt;
    if (y < -depth) {
        // the bottom: the core's glow (a bright centre, pulsing)
        float tb = (-depth - P.y) / d.y;
        vec2 q = P.xz + d.xz * tb - centre;
        float k = 1.0 - clamp(length(q) / radius, 0.0, 1.0);
        float pulse = 0.85 + 0.15 * sin(t * 2.4);
        return vec4(core * (0.5 + 1.3 * k * k) * pulse + vec3(0.25) * k * k * k, 1.0);
    }
    vec2 hit = P.xz + d.xz * tt - centre;
    float ang = atan(hit.y, hit.x);
    float k = clamp(-y / depth, 0.0, 1.0);
    vec3 steel = vec3(0.16, 0.17, 0.2) * (1.0 - 0.75 * k);
    float seam = step(0.94, fract(ang * 12.0 / 6.2832));
    float rib = step(0.86, fract(-y / 28.0)) * (1.0 - k);
    float lamp = step(0.97, fract(-y / 56.0)) * step(0.5, fract(ang * 6.0 / 6.2832 + 0.25));
    vec3 col = steel * (1.0 - 0.5 * seam) + vec3(0.07) * rib;
    col += core * 0.55 * k * k * k * k;   // the core's light climbing the lowest wall
    col += core * lamp * (1.2 - 0.8 * k);  // lamp rings
    return vec4(col, 1.0);
}
#endif
]]
function M.drawShaft(s, sh, vp, rx, ry, rz, ux, uy, uz)
  local g = love.graphics
  local x, z, r, y0 = sh.x, sh.z, sh.r or 50, sh.y or 0
  local depth = sh.depth or 320
  local lit = sh.lit and test(sh.lit, s.ctx) or false
  local cr, cg, cb = 0.55, 0.2, 0.9
  if lit then cr, cg, cb = 1.0, 0.8, 0.35 end
  local mouth = s.shaftMouth
  if not mouth then
    -- the mouth: 4 u cells inside the circle, less the catwalks / platforms crossing it (`cuts`)
    mouth = {}
    local C = 4
    for zz = z - r, z + r - C, C do
      for xx = x - r, x + r - C, C do
        local mx, mz = xx + C / 2, zz + C / 2
        local inside = (mx - x) ^ 2 + (mz - z) ^ 2 <= r * r
        for _, c in ipairs(sh.cuts or {}) do if mx >= c[1] and mx <= c[3] and mz >= c[2] and mz <= c[4] then inside = false end end
        if inside then quad(mouth, { xx, y0 + 0.3, zz, 0, 0, 1, 1, 1, 1 }, { xx + C, y0 + 0.3, zz, 1, 0, 1, 1, 1, 1 }, { xx + C, y0 + 0.3, zz + C, 1, 1, 1, 1, 1, 1 }, { xx, y0 + 0.3, zz + C, 0, 1, 1, 1, 1, 1 }) end
      end
    end
    s.shaftMouth = mesh(mouth) or false
    mouth = s.shaftMouth
  end
  local shS = shader("shaft", SH_SHAFT)
  if shS and mouth then
    local ex, ey, ez = M.eyeOf(s.view or { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 })
    g.setShader(shS); sendVP(shS, vp)
    shS:send("eye", { ex, ey, ez }); shS:send("centre", { x, z }); shS:send("radius", r); shS:send("depth", depth)
    shS:send("core", { cr, cg, cb }); shS:send("t", s.t)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
    g.draw(mouth)
  end
  -- the core's light up the shaft + rising motes
  local shT = shader("tex", SH_TEX)
  if not shT then return end
  local v = {}
  for k = 1, 14 do
    local ph = (s.t * 0.12 + k / 14) % 1
    local a = k * 2.4
    M.billOf(v, x + sin(a) * r * 0.6, y0 - 30 + ph * 90, z + cos(a) * r * 0.6, rx, ry, rz, ux, uy, uz, 2.2, cr, cg, cb, 0.7 * (1 - ph))
  end
  M.billOf(v, x, y0 + 14, z, rx, ry, rz, ux, uy, uz, r * 1.1, cr, cg, cb, 0.14)
  g.setShader(shT); sendVP(shT, vp); g.setDepthMode("lequal", false); g.setBlendMode("add")
  M.stream(s, v, puffImage())
  g.setBlendMode("alpha")
end

-- ---- drawing ----------------------------------------------------------------------------------------------------------
local NG9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp3
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  a = (a or 1) * NG9.nearK(x, y, z, s) -- cpfxp3: never over the whole picture when the camera is close
  if a <= 0 then return end -- cpfxp3
  quad(v, { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, 0, 1, r, g, b, a },
    { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, 1, 1, r, g, b, a },
    { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, 1, 0, r, g, b, a },
    { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, 0, 0, r, g, b, a })
end
-- a STREAK: a quad from a to b, w wide across the camera's right vector (rx, rz) - flames, plumes, splashes (uv: the
-- puff texture's blob stretched along the length)
function M.streak(v, ax, ay, az, bx, by, bz, w, rx, rz, r, g, b, a)
  local L = sqrt(rx * rx + rz * rz); if L < 1e-4 then rx, rz, L = 1, 0, 1 end
  local hx, hz = rx / L * w / 2, rz / L * w / 2
  quad(v, { ax - hx, ay, az - hz, 0, 0.5, r, g, b, a }, { ax + hx, ay, az + hz, 1, 0.5, r, g, b, a },
    { bx + hx, by, bz + hz, 1, 1, r, g, b, a * 0.6 }, { bx - hx, by, bz - hz, 0, 1, r, g, b, a * 0.6 })
end
local drawStream
drawStream = function(s, verts, tex)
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
M.stream = function(s, v, tex) return drawStream(s, v, tex) end
M.billOf = function(...) return bill(...) end
M.shaderOf = function(name) local src = ({ col = SH_COL, tex = SH_TEX, lit = SH_LIT })[name]; return src and shader(name, src) end
M.sendVPOf = function(sh, vp) return sendVP(sh, vp) end
M.puff = function() return puffImage() end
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
      local seen = {} -- deoxys2: quads share corner tables - remap each corner ONCE (round 1 remapped two corners twice: Earth drew as stripes)
      for i = 1, #v do local q = v[i]; if not seen[q] then seen[q] = true; q[4] = (q[4] - 0.5) * 1.09 + 0.5; q[5] = (1 - q[5] - 0.5) * 1.09 + 0.5 end end
      drawStream(s, v, nil)
    end
  end
  g.pop()
end

function M.launchSmoke(list) -- cpfxp3
  local K8 = require("src.colosseum.plus.fx.FieldFx")
  for i = 1, #list do
    local q = list[i]
    local k = q.age / q.life
    local sz = q.s * (1 + k * 2.2)
    q.fxId = q.fxId or K8.id()
    local hot = max(0, 1 - q.age * 1.7)
    local gr = 0.88 - k * 0.2 - (q.fxId % 5) * 0.025
    K8.emit("billow", q.x, q.y + sz * 0.42, q.z, sz, k, min(1, gr + 0.2 * hot), gr * 0.98 - 0.1 * hot, gr * 0.95 - 0.42 * hot, 0.8, q.fxId, 0, 0, 0, q.age, nil, 3)
  end
end
function M.draw3d(st, f, vp, view, vw, vh)
  local s = M.state
  if M.OFF or not s or s.rec ~= (f and f.rec) then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local def = s.def
  s.vp, s.vw, s.vh, s.view = vp, vw, vh, view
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
    CUT.send(shL) -- townfit6
    if s.steel then g.draw(s.steel) end
    if s.steel2 then g.draw(s.steel2) end -- deoxys2
    CUT.send(shL, true) -- townfit6: closed again for whatever else draws with it
    -- deoxys2: the spin sections' rings (turning / aligned), per frame
    if s.spin and #s.spin > 0 then
      local v = {}
      for _, sp in ipairs(s.spin) do M.spinVerts(v, sp.def, sp.ang) end
      drawStream(s, v, nil)
    end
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
  -- deoxys2: the flyers (the lander's descent / climb, the return capsule under its parachute)
  if shL then
    local MM = require("src.colosseum.render.ModelMesh")
    for _, fl in ipairs(s.flyers or {}) do
      if fl.mesh and fl.y and fl.y > -9000 then
        local d = fl.def
        local T = { 1, 0, 0, d.x, 0, 1, 0, fl.y, 0, 0, 1, d.z, 0, 0, 0, 1 }
        g.setShader(shL); sendVP(shL, MM.mul4(vp, T)); g.setDepthMode("lequal", true); g.setBlendMode("alpha")
        g.draw(fl.mesh)
      end
    end
    sendVP(shL, vp)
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
    -- the gantry's lamps (additive pin lights; the top one blinks)
    if rk and rk.gantry ~= false and s.lamps then
      for _, l in ipairs(s.lamps) do
        local a = l.blink and (0.5 + 0.5 * (sin(s.t * 2 * pi / l.blink) > 0 and 1 or 0)) or 1
        bill(v, l[1], l[2], l[3], rx, ry, rz, ux, uy, uz, l[4], l[5], l[6], l[7], 0.9 * a)
      end
      g.setBlendMode("add")
      drawStream(s, v, puffImage())
      v = {}
    end
    for _, fl in ipairs(s.flyers or {}) do
      if fl.t and fl.kind == "lander" and fl.y and fl.y > 0.5 then
        local d = fl.def
        local sc = d.s or 1
        local fy = fl.y + 4 * sc
        M.streak(v, d.x, fy, d.z + 1, d.x, fy - 26 * sc, d.z + 1, 10 * sc, rx, rz, 1.0, 0.85, 0.55, 0.85)
        M.streak(v, d.x, fy, d.z + 1, d.x, fy - 12 * sc, d.z + 1, 5 * sc, rx, rz, 1.0, 1.0, 0.9, 1.0)
        g.setBlendMode("add"); drawStream(s, v, puffImage()); v = {}
        if fl.y < 60 then -- the regolith blown out under it
          s.dustT = (s.dustT or 0) + 0.016
          for k = 1, 10 do
            local a = k / 10 * 2 * pi + s.t
            local rr = 20 + (60 - fl.y) * 1.4
            local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: regolith thrown flat along the ground in sheets
            if K9.on() then -- cpfxp2
              local c = s.t * 1.6 + k / 10; local n9 = floor(c); local u = c - n9 -- cpfxp2
              local a2 = (k + (n9 * 0.618) % 1) / 10 * 2 * pi -- cpfxp2
              K9.sprite("dust", d.x + sin(a2) * (12 + 70 * u), 3 + 3 * u, d.z + cos(a2) * (12 + 70 * u), 7, u, 0.76, 0.75, 0.74, 1 - fl.y / 60, k + n9 * 10, 0, 0, 0, u) -- cpfxp2
            else bill(v, d.x + sin(a) * rr, 4 + (k % 3) * 3, d.z + cos(a) * rr, rx, ry, rz, ux, uy, uz, 14 + (60 - fl.y) * 0.3, 0.72, 0.71, 0.7, 0.35 * (1 - fl.y / 60)) end -- cpfxp2 (the guard)
          end
        end
      end
    end
    for _, q in ipairs(s.steamP or {}) do
      local k = q.age / q.life
      local c = q.c or { 0.9, 0.92, 0.96 }
      local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: steam that billows and breaks up (soft balls)
      if K9.on() then q.fxId = q.fxId or K9.id(); K9.sprite("steam", q.x, q.y, q.z, 4.2 + k * 4.5, k, c[1], c[2], c[3], 0.95, q.fxId, 0, 0, 0, q.age) -- cpfxp2
      else bill(v, q.x, q.y, q.z, rx, ry, rz, ux, uy, uz, 3 + k * 9, c[1], c[2], c[3], 0.32 * (1 - k) * min(1, q.age * 5)) end -- cpfxp2 (the guard)
    end
    local K8 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp3: the launch cloud billows, breaks up, and is lit by the fire it comes from (soft balls); under the flames
    if #s.smoke > 0 and K8.on() then K8.paint(vp, view, 1, M.launchSmoke, s.smoke) end -- cpfxp3
    for _, q in ipairs(K8.on() and K8.NONE or s.smoke) do -- cpfxp3 (was s.smoke)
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
    v = {}
    -- (deoxys2: the fire is drawn AFTER the smoke - in play the smoke column hid it)
    -- the engines' fire (additive) once lit. deoxys2 (coordinator: "the flame faint against the bright sky"): per bell a
    -- white-hot CORE streak, a yellow / orange body and a long plume, MACH DIAMONDS down the core, a ground splash
    -- flattened into the trench while the rocket is low, an orange GLOW pool on the pad, HEAT SHIMMER over the fire
    if rk and s.liftT and not s.gone then
      local y = M.climb(s.liftT) + 3.2
      local ign = min(1, s.liftT / 0.6)
      local fl = 0.88 + 0.12 * sin(s.t * 47) * sin(s.t * 31)
      local exitY = y - rk.h * 0.07
      local L = (rk.h * (0.32 + 0.25 * min(1, s.liftT / 3))) * ign * fl
      for _, o in ipairs({ { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } }) do
        local bx, bz = rk.x + o[1] * rk.r, rk.z + o[2] * rk.r + 1
        M.streak(v, bx, exitY, bz, bx, exitY - L * 1.35, bz, rk.r * 0.75, rx, rz, 1.0, 0.45, 0.12, 0.55 * ign)   -- the plume
        M.streak(v, bx, exitY, bz, bx, exitY - L, bz, rk.r * 0.5, rx, rz, 1.0, 0.75, 0.3, 0.9 * ign)            -- the body
        M.streak(v, bx, exitY + 0.5, bz, bx, exitY - L * 0.55, bz, rk.r * 0.24, rx, rz, 1.0, 1.0, 0.92, 1.0 * ign) -- the core
        for k = 1, 4 do
          local dy = L * (0.1 + 0.11 * k)
          bill(v, bx, exitY - dy, bz + 0.5, rx, ry, rz, ux, uy, uz, rk.r * (0.2 - k * 0.025), 1.0, 0.95, 0.8, (0.85 - k * 0.15) * ign)
        end
      end
      bill(v, rk.x, exitY - 2, rk.z + 2, rx, ry, rz, ux, uy, uz, rk.r * 2.6 * fl, 1.0, 0.7, 0.3, 0.7 * ign)
      -- the trench splash while low: fire thrown sideways along the deck
      local low = max(0, 1 - (y - 3.2) / 40)
      if low > 0 then
        for _, sd in ipairs({ -1, 1 }) do
          M.streak(v, rk.x, 6, rk.z - 4, rk.x + sd * rk.r * 5 * fl, 9, rk.z - 10, 12, 0, 1, 1.0, 0.6, 0.2, 0.75 * low * ign)
        end
        M.streak(v, rk.x, 6, rk.z - 6, rk.x, 14, rk.z - rk.r * 5, 14, 1, 0, 1.0, 0.55, 0.18, 0.7 * low * ign)
      end
      -- the pad's glow pool (flat, on the deck) - brightest while the rocket is low
      local gl = max(0.25, low) * ign
      local R = rk.r * 7
      quad(v, { rk.x - R, 3.6, rk.z + R, 0, 1, 1.0, 0.55, 0.2, 0.55 * gl }, { rk.x + R, 3.6, rk.z + R, 1, 1, 1.0, 0.55, 0.2, 0.55 * gl },
        { rk.x + R, 3.6, rk.z - R, 1, 0, 1.0, 0.55, 0.2, 0.55 * gl }, { rk.x - R, 3.6, rk.z - R, 0, 0, 1.0, 0.55, 0.2, 0.55 * gl })
      if low > 0 then bill(v, rk.x, 10, rk.z + 4, rx, ry, rz, ux, uy, uz, rk.r * 2.2 * fl, 1.0, 0.8, 0.45, 0.9 * low * ign) end -- the fire boiling out of the trench
      g.setBlendMode("add")
      drawStream(s, v, puffImage())
      v = {}
      -- heat shimmer: faint wavering sheets above the exhaust (alpha, never bright)
      for k = 1, 6 do
        local ph = s.t * 6 + k * 1.3
        local sx = rk.x + sin(ph) * 3
        bill(v, sx, exitY - L * 0.2 + k * 6, rk.z + 4, rx, ry, rz, ux, uy, uz, rk.r * (1.2 + 0.2 * sin(ph * 1.7)), 0.95, 0.9, 0.85, 0.06)
      end
      g.setBlendMode("alpha")
      drawStream(s, v, puffImage())
      v = {}
    end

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
  -- deoxys2: the spin sections' beat lamps, the CORE SHAFT, the moon's footprints / dust / shadows
  if shT and s.spin and #s.spin > 0 then
    local v = {}
    for _, sp in ipairs(s.spin) do
      local d = sp.def
      local r, gg, b = 1, 0.2, 0.15
      if sp.open then r, gg, b = 0.3, 1, 0.45 end
      for _, zz in ipairs({ d.z0 - 2, d.z1 + 2 }) do
        bill(v, d.x0 - 3, 40, zz, rx, ry, rz, ux, uy, uz, 4, r, gg, b, 0.95)
        bill(v, d.x1 + 3, 40, zz, rx, ry, rz, ux, uy, uz, 4, r, gg, b, 0.95)
      end
    end
    g.setShader(shT); sendVP(shT, vp); g.setDepthMode("lequal", false); g.setBlendMode("add")
    drawStream(s, v, puffImage())
  end
  if def.shaft then pcall(M.drawShaft, s, def.shaft, vp, rx, ry, rz, ux, uy, uz) end
  if s.moon then pcall(function() require("src.colosseum.plus.space.SpaceMoon").draw3d(s, vp, view, rx, ry, rz, ux, uy, uz) end) end
  if shC and def.consoles and #def.consoles > 0 then
    local v = {}
    for _, c in ipairs(def.consoles) do local n0 = #v; M.consoleScreens(v, c, (s.screenLit or 0) > 0, s.t); M.shiftY(v, n0, c.y) end
    g.setShader(shC); sendVP(shC, vp)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    drawStream(s, v, nil)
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
    local SSc = package.loaded["src.colosseum.plus.space.SpaceScene"]
    if (s.inBreach or k < 0.999) and not (SSc and SSc.bars) then
      local w, h = vw * 0.26, max(8, vh * 0.018)
      local x, y = vw * 0.5 - w / 2, vh * 0.06
      g.setColor(0, 0, 0, 0.55); g.rectangle("fill", x - 4, y - 4, w + 8, h + 8, 4, 4)
      local r, gg, b = 0.3, 0.8, 1.0
      if k < 0.35 then local pulse = 0.5 + 0.5 * sin(s.t * 10); r, gg, b = 1.0, 0.3 + 0.2 * pulse, 0.25 end
      g.setColor(r, gg, b, 0.95); g.rectangle("fill", x, y, w * k, h, 3, 3)
      g.setColor(1, 1, 1, 0.8); g.rectangle("line", x, y, w, h, 3, 3)
      local font = g.getFont()
      local label = s.inBreach and ("O2  -  " .. (air.label or "HULL BREACH")) or (s.atCache and "O2  -  REFILLING" or "O2") -- deoxys2: the moon's suit label
      g.setColor(1, 1, 1, 0.95)
      g.print(label, x, y + h + 6, 0, max(1, vh / 540))
    end
  end
  if s.count and type(s.count) == "number" and s.count >= 0 then
    local txt = s.count > 0 and ("T - " .. s.count) or "LIFTOFF"
    local okCT, later = pcall(function() return require("src.colosseum.plus.ux.CineText").countdownLater(txt) end); if okCT and later then txt = nil end -- cinetext1: drawn in screen space, smooth (plus/ux/CineText)
    if txt then
    local sc = max(2, vh / 160)
    local font = g.getFont()
    local w = font:getWidth(txt) * sc
    g.setColor(0, 0, 0, 0.6); g.rectangle("fill", vw / 2 - w / 2 - 16, vh * 0.12 - 8, w + 32, font:getHeight() * sc + 16, 8, 8)
    g.setColor(1, 0.86, 0.35, 1)
    g.print(txt, vw / 2 - w / 2, vh * 0.12, 0, sc)
    end -- cinetext1
  end
  if s.flash then g.setColor(0.85, 0.95, 1, s.flash * 0.6); g.rectangle("fill", 0, 0, vw, vh) end
  if s.liftT and not s.gone then -- deoxys2: the ignition's warm light over the whole frame (peaks as the rocket clears the tower)
    local k = max(0, 1 - abs(s.liftT - 2.6) / 3.2) * 0.16
    if k > 0 then g.setBlendMode("add"); g.setColor(1, 0.6, 0.25, k); g.rectangle("fill", 0, 0, vw, vh); g.setBlendMode("alpha") end
  end
  pcall(function() require("src.colosseum.plus.space.SpaceScene").drawScreen(s, f, vw, vh) end) -- deoxys2: scene bars / titles
  g.pop()
end

function M.tick(session, f, dt)
  pcall(function() require("src.colosseum.plus.space.SpaceScene").tick(f, dt) end) -- deoxys2: the scene camera (every room)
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

pcall(function() require("src.colosseum.plus.modelsplus.MpSpace").install(M) end) -- modelsplus1: the rebuilt crate / console / tank / lander / dome / capsule / O2 cache (plus/modelsplus)
return M
