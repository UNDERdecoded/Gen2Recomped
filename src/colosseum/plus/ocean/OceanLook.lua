-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: THE DEEP OCEAN's moving parts, drawn (LQ05, COLOSSEUM_PLUS.md, LQ05 as built). The rooms'
-- rock and floors are disc atlas pictures by reference (plus/ocean/OceanRock), the kelp / coral / wrecks library and disc
-- pieces; hm/HmUnderwater does the water itself (hue, caustics, bubbles, Wes's swim). This module adds, as ORIGINAL
-- geometry and shaders:
--   * CURRENTS (ocean.currents): streaks of silt and bubbles running with a live jet; slow drift when it runs elsewhere;
--     undertows read as a darker churn;
--   * BIOLUMINESCENCE (ocean.glows = { { x, y, z, r, c, pulse? } }, ocean.jellies = { { x, z, y, r, c } }): soft additive
--     lights on anemones / coral / drifting jellies, pulsing; in a dark room each one is a hole in the dark;
--   * SONAR (ocean.sonar): the buoys' lamps, the ping's ring, the beacon line (bright for a while, then faint for good);
--   * VALVE WHEELS (ocean.wheels = { { id, x, z, f, var, y? } }) on the manifold's stands, a gauge flag by the outlet;
--   * THE SIPHON's flow motes and the AIR POCKETS' bubble columns (ocean.siphon);
--   * WATERFALLS (ocean.falls = { { x0, x1, z, y0, y1, foam? } }) down the crater city's cliffs (the open-air rooms);
--     kyogre2: `axis = "z"` hangs a fall on an east / west wall (x0 / x1 = its z span, z = the wall's x, `dir` = +1 / -1:
--     the way it falls out from the wall);
--   * kyogre2: THE LAKE (ocean.lake = { water = { <water obstacle ids> }, y?, cell? }): one animated water surface over
--     exactly the union of those pools (a lobed, natural shore instead of round discs; shore foam, depth tint, glints);
--     the pools' own flat disc pictures are hidden while it draws (their SURF / DIVE / encounters stay the obstacles');
--   * kyogre2: SKY SHAFTS (ocean.shafts = { { x, z, r, y0?, y1?, lean? } }): the light falling through the crater's opening;
--   * the screen: the DARK (ocean.dark: a circle round Wes by the lead, the glows' holes), the SIPHON gauge, a flash.
-- Hooked from hm/HmGround (draw3d / drawScreen, "-- kyogre1").

local Rules = require("src.colosseum.plus.ocean.OceanRules")

local M = {}
M.stats = { draws = 0, streaks = 0, glows = 0, beacons = 0, falls = 0, darkHoles = 0, hud = 0 }
local sin, cos, sqrt, min, max, abs, floor, pi = math.sin, math.cos, math.sqrt, math.min, math.max, math.abs, math.floor, math.pi

local function OF() return package.loaded["src.colosseum.plus.ocean.OceanField"] end

-- ---- pure geometry (tests) ---------------------------------------------------------------------------------------
local function quad(v, a, b, c, d)
  v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c
  v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d
end
M.quad = quad
local function hash(x, y, s) local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash
-- a solid box rotated by f (deg) about (cx, cz); colour c; alpha < 1 marks emissive
function M.boxVerts(v, b, c, f, cx, cz, a)
  local r = math.rad(f or 0)
  local ca, sa = cos(r), sin(r)
  local function P(x, y, z)
    local dx, dz = x - (cx or 0), z - (cz or 0)
    return (cx or 0) + dx * ca + dz * sa, y, (cz or 0) - dx * sa + dz * ca
  end
  local function face(p1, p2, p3, p4, k)
    local q = {}
    for i, pp in ipairs({ p1, p2, p3, p4 }) do local x, y, z = P(pp[1], pp[2], pp[3]); q[i] = { x, y, z, 0, 0, c[1] * k, c[2] * k, c[3] * k, a or 1 } end
    quad(v, q[1], q[2], q[3], q[4])
  end
  local x0, y0, z0, x1, y1, z1 = b[1], b[2], b[3], b[4], b[5], b[6]
  face({ x0, y1, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x0, y1, z1 }, 1.0)
  face({ x0, y1, z1 }, { x1, y1, z1 }, { x1, y0, z1 }, { x0, y0, z1 }, 0.8)
  face({ x1, y1, z0 }, { x0, y1, z0 }, { x0, y0, z0 }, { x1, y0, z0 }, 0.5)
  face({ x0, y1, z0 }, { x0, y1, z1 }, { x0, y0, z1 }, { x0, y0, z0 }, 0.65)
  face({ x1, y1, z1 }, { x1, y1, z0 }, { x1, y0, z0 }, { x1, y0, z1 }, 0.65)
  return v
end
-- a camera-facing sprite (view's right / up) at (x, y, z), size s, colour c (r, g, b, a)
local NG9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp3
function M.sprite(v, view, x, y, z, s, c)
  local near = NG9.nearK(x, y, z, s) -- cpfxp3: never over the whole picture when the camera is close
  if near <= 0 then return v end -- cpfxp3
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local function P(a, b) return { x + (rx * a + ux * b) * s, y + (ry * a + uy * b) * s, z + (rz * a + uz * b) * s, (a + 1) / 2, (1 - b) / 2, c[1], c[2], c[3], (c[4] or 1) * near } end -- cpfxp3 (near)
  quad(v, P(-1, 1), P(1, 1), P(1, -1), P(-1, -1))
  return v
end
-- points every `step` u along a polyline
function M.along(pts, step)
  local out = {}
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = sqrt(dx * dx + dz * dz)
    local n = max(1, floor(l / step))
    for k = 0, n - 1 do out[#out + 1] = { a[1] + dx * k / n, a[2] + dz * k / n } end
  end
  if #pts > 0 then out[#out + 1] = { pts[#pts][1], pts[#pts][2] } end
  return out
end

-- kyogre2: a fall's sheet point at (u across 0..1, t down 0..1): the plain fall spans x along a wall facing south; an
-- `axis = "z"` fall spans z along an east / west wall and falls out along x by `dir`
function M.fallPoint(fl, u, tt)
  local a0, a1, w = fl[1], fl[2], fl[3]
  local y = fl[4] + (fl[5] - fl[4]) * tt
  local out = (fl.reach or 6) * tt * tt
  if fl.axis == "z" then return w + (fl.dir or 1) * out, y, a0 + (a1 - a0) * u end
  return a0 + (a1 - a0) * u, y, w + out * (fl.dir or 1)
end
-- kyogre2: the lake's cells - the centres (cell c) inside the union of the circles, each with its distance in from the shore
-- (u; the union's own boundary) and in from the nearest circle's middle (0 at the shore .. 1 in the deepest middle)
function M.lakeCells(circles, c, pad)
  c = c or 8
  pad = pad or 0
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, q in ipairs(circles) do x0, z0, x1, z1 = min(x0, q.x - q.r), min(z0, q.z - q.r), max(x1, q.x + q.r), max(z1, q.z + q.r) end
  local out = {}
  if x0 > x1 then return out end
  local function inside(x, z, p2) p2 = p2 or 0; for _, q in ipairs(circles) do if (x - q.x) ^ 2 + (z - q.z) ^ 2 <= (q.r + p2) ^ 2 then return true end end return false end
  local function shoreDist(x, z)
    local best = 0
    for _, q in ipairs(circles) do local d = q.r - sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2); if d > best then best = d end end
    return best
  end
  for x = floor(x0 / c) * c, x1, c do
    for z = floor(z0 / c) * c, z1, c do
      local cx, cz = x + c / 2, z + c / 2
      if inside(cx, cz, pad) then out[#out + 1] = { cx, cz, shoreDist(cx, cz) } end
    end
  end
  return out, inside, shoreDist
end

-- kyogre3 (user bug 2026-12-19: "sometimes the water disappears in the town"): the lake's drawn height - its base plus the
-- tide - NEVER below its bed (lake.minY, default 0.4 over the bed at 0): round 2's tide (+-2.5 round 0.5) took the surface
-- to -2 at low water, under the floor - the depth test hid the whole lake for a quarter of every breath
function M.lakeY(oc, level)
  local lk = oc and oc.lake
  if not lk then return 0 end
  local y = (lk.y or 0.5) + ((oc.tide and level) and level * (oc.tide.amp or 2.5) or 0)
  return math.max(lk.minY or 0.4, y)
end

-- ---- shaders ------------------------------------------------------------------------------------------------------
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
local SH_SOLID = VS .. [[
#ifdef PIXEL
uniform vec3 amb;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 lit = color.rgb * (amb * 1.3 + vec3(0.18, 0.24, 0.30));
    vec3 c = mix(color.rgb, lit, step(0.999, color.a));
    return vec4(c, 1.0);
}
#endif
]]
-- kyogre14: the squall's translucent cloud (the solid shader writes alpha 1: its clear rims drew opaque)
local SH_VEIL = VS .. [[
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    return color;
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
-- the waterfall sheet: uv.y down the fall (0 top .. 1 foot), streaks scrolling down, foam toward the foot
local SH_FALL = VS .. [[
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform float axisZ; // falls2: 1 = a fall on an east / west wall (it streams across its z width)
uniform float src;   // falls2: 1 = the source basins are on (the lip's foam band)
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float acr = mix(vWorld.x, vWorld.z, axisZ);
    float fy = vWorld.y + max(0.0, -uv.y) * 160.0; // falls2: upstream of the lip (uv.y < 0: the source pool) the flow runs on across the pool to the brink
    float n1 = Texel(noiseTex, vec2(acr / 34.0, fy / 90.0 + t * 0.9)).r;
    float n2 = Texel(noiseTex, vec2(acr / 13.0 + 0.3, fy / 40.0 + t * 1.7)).r;
    float pool = 1.0 - smoothstep(-0.10, 0.0, uv.y);
    float streak = smoothstep(0.45, 0.85, n1 * 0.6 + n2 * 0.5) * (1.0 - 0.6 * pool);
    vec3 deep = mix(vec3(0.22, 0.42, 0.55), vec3(0.15, 0.34, 0.45), pool);
    vec3 white = vec3(0.86, 0.94, 1.0);
    float lip = src * (1.0 - smoothstep(0.0, 0.06, abs(uv.y - 0.02))) * (0.35 + 0.65 * n2);
    float foam = smoothstep(0.7, 1.0, uv.y) * (0.6 + 0.4 * n2) + lip * 0.55;
    vec3 c = mix(deep, white, clamp(streak * 0.8 + foam, 0.0, 1.0));
    float edge = mix(smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x), 1.0, pool);
    c += vec3(0.10, 0.14, 0.16) * pool * (n1 - 0.45); // falls2: the pool's own ripple (the source pool reads as water, not a sheet)
    return vec4(c * color.rgb, min(1.0, 0.72 + 0.25 * streak + 0.14 * pool) * edge * color.a);
}
#endif
]]
-- kyogre2: the lake: color.r = in from the shore (0 shore .. 1 at 40 u), the water's own ripple from the noise, glints from
-- the sky, foam in a band at the shore, deeper blue-green toward the middle
local SH_LAKE = [[
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
uniform float rise;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz + vec3(0.0, rise, 0.0);
    vec4 p = viewProj * vec4(vWorld, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform vec3 sky;
uniform vec3 pools[16];
uniform int np;
uniform vec4 edges[192]; // kyogre15: 128 -> 192 (the Isles' outline with the sea expansion: 175 edges)
uniform int ne;
uniform vec4 obox;     // kyogre15: the OPEN SEA's box (the lake outline's bounds): its sides are no shore (no foam, no shallows)
uniform float openSea; // kyogre15: 1 = the open-sea plane / the flat rim drawn by this shader (deep water everywhere, opaque)
uniform vec3 shoals[8]; // kyogre16: SHOALS { x, z, r } - water over a reef: shallow turquoise, coral showing through (no shore, no foam)
uniform int nsh;
bool onBox(vec4 e) {
    return (abs(e.x - obox.x) < 0.5 && abs(e.z - obox.x) < 0.5) || (abs(e.x - obox.z) < 0.5 && abs(e.z - obox.z) < 0.5)
        || (abs(e.y - obox.y) < 0.5 && abs(e.w - obox.y) < 0.5) || (abs(e.y - obox.w) < 0.5 && abs(e.w - obox.w) < 0.5);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
  if (openSea < 0.5) {
    // kyogre2: exactly the pools' union (a smooth round shore, not the 8 u cells): the distance in from the shore
    // a SMOOTH union (no seams where one pool meets the next), the line wobbled a little by the noise (a natural shore)
    float acc = 0.0;
    for (int i = 0; i < 16; i++) {
        if (i >= np) break;
        acc += exp((pools[i].z - distance(vWorld.xz / 1024.0, pools[i].xy / 1024.0) * 1024.0) / 10.0); // and2: fp16 overflow past 256 u
    }
    float inD = 10.0 * log(max(acc, 1e-6));
    if (ne > 0) {
        // kyogre2: an OUTLINE lake (bays, headlands, the island's inlet): inside by the crossings, in from the nearest edge
        bool inside = false;
        float dmin = 1e9;
        for (int i = 0; i < 192; i++) {
            if (i >= ne) break;
            vec4 e = edges[i];
            // and2: GLES mediump (fp16, max 65504): the crossing test divides first (the ratio is 0..1 there) and the
            // projection / distance work in 1/1024 units - edges and offsets of a few hundred u overflowed the products
            if (((e.y > vWorld.z) != (e.w > vWorld.z)) && (vWorld.x < (e.z - e.x) * ((vWorld.z - e.y) / (e.w - e.y + 1e-6)) + e.x)) inside = !inside;
            vec2 ab = (e.zw - e.xy) / 1024.0;
            vec2 qa = (vWorld.xz - e.xy) / 1024.0;
            float tt = clamp(dot(qa, ab) / max(dot(ab, ab), 1e-7), 0.0, 1.0);
            if (!onBox(e)) dmin = min(dmin, length(qa - ab * tt) * 1024.0);
        }
        inD = inside ? dmin : -dmin;
    }
    float wob = (Texel(noiseTex, vWorld.xz / 47.0).r - 0.5) * 7.0;
    inD = min(inD, inD + wob);
    if (inD < 0.0) discard;
    color.r = clamp(inD / 40.0, 0.0, 1.0);
  } else { color = vec4(1.0, 1.0, 1.0, 1.0); }
    float n1 = Texel(noiseTex, vWorld.xz / 70.0 + vec2(t * 0.020, t * 0.013)).r;
    float n2 = Texel(noiseTex, vWorld.xz / 23.0 - vec2(t * 0.045, -t * 0.03)).r;
    float rip = n1 * 0.6 + n2 * 0.4;
    float inK = clamp(color.r, 0.0, 1.0);
    float shoalK = 1.0; // kyogre16
    if (openSea < 0.5) {
        for (int i = 0; i < 8; i++) {
            if (i >= nsh) break;
            shoalK = min(shoalK, distance(vWorld.xz / 1024.0, shoals[i].xy / 1024.0) * 1024.0 / max(1.0, shoals[i].z)); // and2: fp16
        }
        inK = min(inK, mix(0.3, 1.0, smoothstep(0.35, 1.0, shoalK)));
    }
    vec3 shallow = vec3(0.22, 0.58, 0.60);
    vec3 deep = vec3(0.04, 0.20, 0.30);
    vec3 c = mix(shallow, deep, smoothstep(0.0, 1.0, inK));
    c += sky * 0.18 * smoothstep(0.55, 0.85, rip);
    float glint = smoothstep(0.80, 0.93, n2 * 0.55 + n1 * 0.55);
    c += vec3(0.9, 0.95, 1.0) * glint * 0.35;
    float foamBand = 1.0 - smoothstep(0.02, 0.16 + 0.05 * sin(t * 1.3 + vWorld.x * 0.05), inK);
    float foam = foamBand * smoothstep(0.35, 0.75, n2 + 0.25 * sin(t * 2.0 + vWorld.z * 0.08));
    c = mix(c, vec3(0.92, 0.97, 1.0), foam * 0.75);
    if (shoalK < 1.0) { // kyogre16: the reef under the shoal - coral and weed patches through the clear water
        float cp = smoothstep(0.52, 0.72, Texel(noiseTex, vWorld.xz / 11.0).r) * (1.0 - smoothstep(0.55, 1.0, shoalK));
        float wp = smoothstep(0.58, 0.78, Texel(noiseTex, vWorld.xz / 17.0 + vec2(0.37, 0.11)).r) * (1.0 - smoothstep(0.5, 1.0, shoalK));
        c = mix(c, vec3(0.78, 0.46, 0.44), cp * 0.32);
        c = mix(c, vec3(0.30, 0.42, 0.22), wp * 0.25);
    }
    float a = mix(0.82, 0.94, inK);
    if (openSea > 0.5) {
        // far out the sea darkens a little toward the horizon (the old plane's gradient); opaque
        vec2 ctr = (obox.xy + obox.zw) * 0.5;
        float far = smoothstep(1400.0, 6500.0, distance(vWorld.xz / 1024.0, ctr / 1024.0) * 1024.0); // and2: fp16
        return vec4(c * mix(1.0, 0.82, far), 1.0);
    }
    return vec4(c * color.g, a * color.a);
}
#endif
]]
-- ocean1: THE LAKE remade. (1) the way in from the shore is worked out ONCE per room (the same sums as SH_LAKE's, drawn into a small picture:
-- u in from the shore / 96 + 0.5) instead of up to 192 edges for every pixel of every frame - and an outline with more than 192 edges no longer
-- loses the rest (the lost ones opened wedge-shaped holes in the water); (2) the water is water/SeaGlsl1's, the same sea as SALTWIND SEA's.
local SG = require("src.colosseum.plus.water.SeaGlsl1")
local SH_LAKE2 = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
varying LOVE_HIGHP_OR_MEDIUMP vec2 vDim;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float rise;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz + vec3(0.0, rise, 0.0);
    vDim = vec2(VertexColor.g, 0.0);
    vec4 p = viewProj * vec4(vWorld, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
]] .. SG.PRECISION .. SG.GLSL .. [[
uniform vec3 eye;
uniform Image shoreTex; // r = u in from the shore / 96 + 0.5
uniform vec4 shoreRect; // x0 z0 1/w 1/h
uniform float openSea;  // 1 = the open sea past the room
uniform vec3 fogCol;
uniform vec3 fogK;      // start, 1 / length, on
uniform vec4 obox;
uniform vec3 shoals[8];
uniform int nsh;
uniform float lip;      // water2: u from the land's edge to the waterline on its sand slope (ocean/ShoreLip1); 0 = flat ground
uniform vec4 look;      // depth at the middle (u), clear 0..1, foam 0..1, how much of the sky shows in it
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vWorld.xz;
    vec3 toEye = eye - vWorld;
    float dist = length(toEye / 1024.0) * 1024.0;
    vec3 V = toEye / max(dist, 0.001);
    float inD = 400.0;
    float rim = 400.0;
    float fg = clamp((dist - fogK.x) * fogK.y, 0.0, 1.0) * fogK.z;
    if (openSea > 0.5 && fg >= 1.0) return vec4(mix(fogCol, horizon, 0.7), 1.0); // waterspeed: the fog hides it
    if (openSea < 0.5) {
        inD = (Texel(shoreTex, (p - shoreRect.xy) * shoreRect.zw).r - 0.5) * 96.0;
        // water2: the wash runs up and back; round it the ground is dark and wet (over the plate's own height only: a slope is wet by itself)
        float n1 = 0.0;
        if (inD < 47.9) n1 = Texel(waveTex, p / 61.0).b - 0.5; else inD = 400.0; // waterspeed: (out in the open it moves nothing, and no foam is worked out)
        float wash = 0.7 * sin(t * 0.8 + p.x * 0.031 + p.y * 0.024) + 3.4 * n1;
        if (look.w < 6.0 && inD < 0.0) discard; // a paved shore keeps its outline
        inD -= lip > 0.0 ? lip : 3.2;
        rim = inD + wash;
        if (lip <= 0.0) {
            if (rim < 0.0) {
                float w = smoothstep(-4.2, -0.4, rim + 1.6 * n1);
                if (w <= 0.0) discard;
                return vec4(vec3(0.07, 0.06, 0.05) * (amb + sunCol * 0.4), 0.42 * w);
            }
            inD = rim;
        }
        inD = max(inD, 0.0);
        if (look.w < 6.0) inD += max(0.0, 2.6 + 11.0 * n1 + 0.8 * sin(t * 0.8 + p.x * 0.031)); // (at a stone lip the foam comes and goes: no white line drawn round it)
        if (inD > 46.0) inD = 400.0;
    }
    float depth = look.x * smoothstep(-6.0, 48.0, inD);
    float shoalK = 1.0;
    if (openSea < 0.5) {
        for (int i = 0; i < 8; i++) {
            if (i >= nsh) break;
            shoalK = min(shoalK, distance(p / 1024.0, shoals[i].xy / 1024.0) * 1024.0 / max(1.0, shoals[i].z));
        }
        depth = min(depth, mix(5.0, look.x, smoothstep(0.35, 1.0, shoalK)));
    }
    vec4 c = seaLook(p, V, dist, depth, look.z > 0.0 ? inD / look.z : 400.0, look.y);
    if (shoalK < 1.0) { // the reef under the shoal: coral and weed through the clear water
        float cp = smoothstep(0.52, 0.72, Texel(waveTex, p / 21.0).a) * (1.0 - smoothstep(0.55, 1.0, shoalK));
        float wp = smoothstep(0.55, 0.75, Texel(waveTex, p / 33.0 + vec2(0.37, 0.11)).a) * (1.0 - smoothstep(0.5, 1.0, shoalK));
        c.rgb = mix(c.rgb, vec3(0.78, 0.46, 0.44) * (amb + sunCol * 0.5), cp * 0.36);
        c.rgb = mix(c.rgb, vec3(0.30, 0.42, 0.22) * (amb + sunCol * 0.5), wp * 0.28);
    }
    float a = clamp(max(c.a, look.w < 6.0 ? 0.88 : 0.86 * smoothstep(0.0, look.w, inD)), 0.0, 1.0); // water2: thin over the sand, no hard line
    if (look.w > 16.0 && openSea < 0.5 && rim >= 9.0) a = 0.97; // waterspeed: (no sand shows past there)
    else if (look.w > 16.0 && openSea < 0.5) { // the far sea's plane lies right under this water: the sand that shows through the shallows is painted
        vec3 wet = mix(vec3(0.80, 0.64, 0.38), vec3(0.55, 0.45, 0.28), smoothstep(-9.0, 0.5, rim + 9.0 * (Texel(waveTex, p / 170.0).b - 0.5))) * (amb + sunCol * 0.6); // (now broad, now narrow)
        c.rgb = mix(wet, c.rgb, 0.12 + 0.88 * smoothstep(-2.5, 9.0, rim));
        a = 0.97;
    } else if (look.w >= 6.0) a *= lip > 0.0 ? smoothstep(-1.5, 2.5, rim) * 0.65 + 0.35 : smoothstep(0.0, 2.6, inD); // (at a cliff in a sloping room the water must reach the rock)
    if (openSea > 0.5) a = 1.0;
    c.rgb = mix(c.rgb, mix(fogCol, horizon, 0.7), fg);
    return vec4(c.rgb * (openSea > 0.5 ? 1.0 : vDim.x), a);
}
#endif
]]
-- the bake: SH_LAKE's own way in from the shore, one flat picture (loc = world x z)
local SH_SHORE = [[
#ifdef PIXEL
]] .. SG.PRECISION .. [[
uniform vec4 rect; // x0 z0 w h
uniform vec3 pools[16];
uniform int np;
uniform vec4 edges[128];
uniform int ne;
uniform vec4 obox;
uniform float mode; // 0 pools, 1 crossings (added up), 2 nearest edge (darkest wins)
bool onBox(vec4 e) {
    return (abs(e.x - obox.x) < 0.5 && abs(e.z - obox.x) < 0.5) || (abs(e.x - obox.z) < 0.5 && abs(e.z - obox.z) < 0.5)
        || (abs(e.y - obox.y) < 0.5 && abs(e.w - obox.y) < 0.5) || (abs(e.y - obox.w) < 0.5 && abs(e.w - obox.w) < 0.5);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = rect.xy + uv * rect.zw;
    if (mode < 0.5) {
        float acc = 0.0;
        for (int i = 0; i < 16; i++) { if (i >= np) break; acc += exp((pools[i].z - distance(p, pools[i].xy)) / 10.0); }
        return vec4(clamp(10.0 * log(max(acc, 1e-6)) / 96.0 + 0.5, 0.0, 1.0), 0.0, 0.0, 1.0);
    }
    float cross = 0.0; float dmin = 48.0;
    for (int i = 0; i < 128; i++) {
        if (i >= ne) break;
        vec4 e = edges[i];
        if (((e.y > p.y) != (e.w > p.y)) && (p.x < (e.z - e.x) * ((p.y - e.y) / (e.w - e.y + 1e-6)) + e.x)) cross += 1.0;
        vec2 ab = e.zw - e.xy; vec2 qa = p - e.xy;
        float tt = clamp(dot(qa, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
        if (!onBox(e)) dmin = min(dmin, length(qa - ab * tt));
    }
    if (mode < 1.5) return vec4(cross / 255.0, 0.0, 0.0, 1.0);
    return vec4(dmin / 48.0, 0.0, 0.0, 1.0);
}
#endif
]]
local function LOWG() local ok, l = pcall(function() return require("src.colosseum.plus.road.RoadVista").low() end); return ok and l or false end
M.LAKE2 = true -- ocean1: false = SH_LAKE for every pixel, as before
M.SH_LAKE2, M.SH_SHORE = SH_LAKE2, SH_SHORE
-- the DARK of the deep: holes round Wes (by the lead) and every glow; a blue-black falloff (never a coloured ring)
local SH_DARK = [[
uniform vec3 holes[16];
uniform int n;
uniform float t;
uniform float strength;
vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) {
  float a = strength;
  for (int i = 0; i < 16; i++) {
    if (i >= n) break;
    float d = distance(sc, holes[i].xy) / max(1.0, holes[i].z);
    d += 0.03 * sin(atan(sc.y - holes[i].y, sc.x - holes[i].x) * 5.0 + t * 0.9);
    float k = smoothstep(0.45, 1.25, d);
    a = min(a, strength * k * k * (3.0 - 2.0 * k));
  }
  return vec4(0.004, 0.012, 0.03, a * c.a);
}
]]
M.SH_DARK_SRC = SH_DARK
local shaders = {}
-- kyogre5: THE RIM CAP (oc.rimCap = { h, rise?, crest?, out?, tint?, step? }): one smooth, rounded, pale crater rim over every
-- rock cell of the room's grid and a skirt past its bounds - instead of the sculpted walls' crowns, which from a high camera
-- read as folded flaps round the rim (coordinator, KYOGRE r5). Height by the distance d from the nearest walk: the wall's
-- top (h) at the walk's edge, rising `rise` to a ROUNDED crest at d = crest, then falling away outside the room's bounds over
-- `out` (the ring's outer flank). Colour baked: the tint, a soft light from the north-west on the slope, the crest lightest.
-- Pure (a test counts the cells and checks the profile); built once per room.
function M.rimProfile(rc, d, e, base)
  local h, rise, crest, out = rc.h or 170, rc.rise or 26, rc.crest or 70, rc.out or 160
  local top = rc.top or (h + rise)
  local y0 = (base or 0) + h
  local u = math.min(1, d / crest)
  local y = y0 + rise * math.sin(u * math.pi / 2)
  -- past the crest the rim settles to ONE ring height (one continuous crest all round, whatever the terrace below)
  local w = math.max(0, math.min(1, (d - crest) / (crest * 2)))
  y = y + (math.max(top, y) - y) * (w * w * (3 - 2 * w))
  if e and e > (rc.hold or 0) then local k = math.min(1, (e - (rc.hold or 0)) / out); y = y - (y - (rc.foot or 0)) * (k * k * (3 - 2 * k)) end
  return y
end
function M.rimVerts(oc)
  local rc, g = oc.rimCap, oc._grid
  if not (rc and g) then return {} end
  local c = rc.step or g.c
  local pad = math.ceil(((rc.out or 160) + (rc.hold or 0)) / c)
  local x0, z0 = g.x0 - pad * c, g.z0 - pad * c
  local nx, nz = math.ceil(g.nx * g.c / c) + 2 * pad, math.ceil(g.nz * g.c / c) + 2 * pad
  local function tierAt(x, z) local i, j = math.floor((x - g.x0) / g.c) + 1, math.floor((z - g.z0) / g.c) + 1; return g.H[i] and g.H[i][j] end
  -- distance to the nearest walk and that walk's tier (multi-source BFS over the cap grid, 8-neighbour, in u)
  local D, T = {}, {}
  local q, head = {}, 1
  for i = 0, nx do D[i] = {}; T[i] = {} for j = 0, nz do
    local h = tierAt(x0 + i * c, z0 + j * c)
    if h then D[i][j] = 0; T[i][j] = h; q[#q + 1] = { i, j } end
  end end
  while head <= #q do
    local i, j = q[head][1], q[head][2]; head = head + 1
    local d0 = D[i][j]
    for di = -1, 1 do for dj = -1, 1 do
      local a, b = i + di, j + dj
      if D[a] and (di ~= 0 or dj ~= 0) and b >= 0 and b <= nz then
        local nd = d0 + c * ((di ~= 0 and dj ~= 0) and 1.414 or 1)
        if D[a][b] == nil or D[a][b] > nd + 0.01 then D[a][b] = nd; T[a][b] = T[i][j]; q[#q + 1] = { a, b } end
      end
    end end
  end
  -- the ring's outline: an ellipse round the room's bounds (the outer flank falls away past it)
  local cx, cz = g.x0 + g.nx * g.c / 2, g.z0 + g.nz * g.c / 2
  local rx, rz = g.nx * g.c / 2 * (rc.ellipse or 1.08), g.nz * g.c / 2 * (rc.ellipse or 1.08)
  local function E(x, z) local q2 = math.sqrt(((x - cx) / rx) ^ 2 + ((z - cz) / rz) ^ 2); return (q2 - 1) * math.min(rx, rz) end
  -- the heights, then smoothed (a box blur, `smooth` passes): no steps where the nearest terrace changes - one rounded rim
  -- kyogre5 (r5b): RELIEF - ridges and gullies running down the ring (radial, wandering) and a rolling noise on the crest,
  -- faded in from the inner edge (the walls' tops stay where they are)
  local seed = rc.seed or 11
  local function vn(x, z, s)
    local xi, zi = math.floor(x / s), math.floor(z / s)
    local fx, fz = x / s - xi, z / s - zi
    local function h2(a, b) local n = math.sin(a * 127.1 + b * 311.7 + seed * 74.7) * 43758.5453; return n - math.floor(n) end
    local ux, uz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    local a = h2(xi, zi) + (h2(xi + 1, zi) - h2(xi, zi)) * ux
    local b = h2(xi, zi + 1) + (h2(xi + 1, zi + 1) - h2(xi, zi + 1)) * ux
    return a + (b - a) * uz
  end
  local ridges, gullies = rc.ridges or 0, rc.gullyN or 34
  local function relief(x, z, d)
    if ridges <= 0 then return 0 end
    local fade = math.max(0, math.min(1, (d - (rc.crest or 60) * 0.5) / ((rc.crest or 60) * 1.5)))
    if fade <= 0 then return 0 end
    local th = math.atan2(z - cz, x - cx)
    local wob = (vn(x, z, 160) - 0.5) * 2.2
    local g = math.abs(math.sin(th * gullies * 0.5 + wob))          -- 0 in a gully's bed, 1 on a ridge
    local roll = vn(x, z, 70) * 0.6 + vn(x, z, 28) * 0.25
    return fade * ridges * ((g ^ 0.6) * 0.7 + roll - 0.55)
  end
  local Y0 = {}
  for i = 0, nx do Y0[i] = {} for j = 0, nz do
    local x, z = x0 + i * c, z0 + j * c
    local d = D[i][j] or 999
    Y0[i][j] = M.rimProfile(rc, d, E(x, z), T[i][j] or 0) + relief(x, z, d)
  end end
  for _ = 1, rc.smooth or 3 do
    local Y1 = {}
    for i = 0, nx do Y1[i] = {} for j = 0, nz do
      if (D[i][j] or 999) <= c * 1.5 then Y1[i][j] = Y0[i][j] else
        local sum, n = 0, 0
        for di = -1, 1 do for dj = -1, 1 do local r = Y0[i + di]; local y = r and r[j + dj]; if y then sum = sum + y; n = n + 1 end end end
        Y1[i][j] = sum / n
      end
    end end
    Y0 = Y1
  end
  local function Y(i, j) return Y0[i][j] end
  local tint = rc.tint or { 0.93, 0.93, 0.95 }
  local v = {}
  local function V(i, j, ox, oz)
    local y = Y(i, j)
    local dx = Y(math.min(nx, i + 1), j) - Y(math.max(0, i - 1), j)
    local dz = Y(i, math.min(nz, j + 1)) - Y(i, math.max(0, j - 1))
    local lit = 0.86 + 0.14 * math.max(-1, math.min(1, (dx * 0.7 + dz * 0.7) / (2 * c)))  -- the light from the north-west
    local cr = 1 - 0.12 * math.max(0, 1 - (D[i][j] or 999) / 40)                           -- the inner lip a shade darker
    local k = lit * cr
    return { x0 + i * c + (ox or 0), y, z0 + j * c + (oz or 0), 0, 0, tint[1] * k, tint[2] * k, tint[3] * k, 1 }
  end
  local limit = (rc.out or 160) + (rc.hold or 0)
  for i = 0, nx - 1 do for j = 0, nz - 1 do
    local cs = { { i, j }, { i + 1, j }, { i + 1, j + 1 }, { i, j + 1 } }
    local rock, sx, sz = 0, 0, 0
    for _, q in ipairs(cs) do if (D[q[1]][q[2]] or 0) > 0 then rock = rock + 1; sx = sx + q[1]; sz = sz + q[2] end end
    if rock >= 2 and E(x0 + (i + 0.5) * c, z0 + (j + 0.5) * c) < limit then
      -- kyogre5 (r5b): a SOFT inner edge - where the cell touches the walk, its walk corners are pulled half a cell toward
      -- the rock (a chamfered, blended edge at the walls' tops instead of 8 u steps)
      sx, sz = sx / rock, sz / rock
      local vs = {}
      for k2, q in ipairs(cs) do
        if (D[q[1]][q[2]] or 0) > 0 then vs[k2] = V(q[1], q[2])
        else vs[k2] = V(q[1], q[2], (sx - q[1]) * c * 0.5, (sz - q[2]) * c * 0.5) end
      end
      quad(v, vs[1], vs[2], vs[3], vs[4])
    end
  end end
  return v
end

local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = name .. ": " .. tostring(sh) end
  end
  return shaders[name] or nil
end
local function sendVP(sh, vp)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end
local imgs = {}
local function puff()
  if imgs.puff then return imgs.puff end
  local d = love.image.newImageData(64, 64)
  d:mapPixel(function(x, y) local dx, dy = (x + 0.5) / 32 - 1, (y + 0.5) / 32 - 1; local r = sqrt(dx * dx + dy * dy); local a = max(0, 1 - r); return 1, 1, 1, a * a end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end
local function streakImg()
  if imgs.streak then return imgs.streak end
  local d = love.image.newImageData(64, 16)
  d:mapPixel(function(x, y)
    local u, w = (x + 0.5) / 64, (y + 0.5) / 16
    local a = max(0, 1 - abs(w - 0.5) * 2) ^ 2 * min(1, u * 4) * max(0, 1 - u) ^ 0.6
    return 1, 1, 1, a
  end)
  imgs.streak = love.graphics.newImage(d)
  imgs.streak:setFilter("linear", "linear")
  return imgs.streak
end
local function noiseImage()
  if imgs.noise then return imgs.noise end
  local N = 128
  local d = love.image.newImageData(N, N)
  local function vn(x, y, per)
    local x0, y0 = floor(x), floor(y)
    local fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    local function h(a, b) return hash(a % per, b % per, 9) end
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
local white
local function whiteImg()
  if white then return white end
  local d = love.image.newImageData(2, 2)
  d:mapPixel(function() return 1, 1, 1, 1 end)
  white = love.graphics.newImage(d)
  return white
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
-- cptrees3: the rim / lake / open-sea vertex lists are built ONCE per room (s.rim / s.lake, never changed after) but were re-uploaded
-- through the stream mesh EVERY frame (setVertices of thousands of Lua vertex tables: hollowmere's phone-proxy sampling profile,
-- run t6 - 57 % of all samples, ~half from s.rim.v). Here they get a static mesh once (weak-keyed on the list; same length kept).
M.STATIC = true
local staticMesh = setmetatable({}, { __mode = "k" })
local function drawStatic(v, tex)
  if not M.STATIC then return drawVerts(v, tex) end
  local n = #v
  if n == 0 then return end
  local e = staticMesh[v]
  if not e or e.n ~= n then
    local ok, mesh = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
    if not ok or not mesh then return drawVerts(v, tex) end
    if e and e.mesh then pcall(e.mesh.release, e.mesh) end
    e = { mesh = mesh, n = n }
    staticMesh[v] = e
    M.stats.staticBuilds = (M.stats.staticBuilds or 0) + 1
  end
  e.mesh:setTexture(tex)
  love.graphics.draw(e.mesh)
end
M._drawStatic = drawStatic -- cptrees3 (tests)
local function ambOf(st)
  local light = st and st.light or {}
  local Ls = light.lights or {}
  local a = Ls.amb or { 0.3, 0.36, 0.42 }
  return { a[1], a[2], a[3] }
end
local function storeOf() local L = OF(); local se = L and L.session; return se and se.store end
local function test(c) local st = storeOf(); if not st then return c == nil end; return Rules.test(c, st) end

-- kyogre10: the far storm's cloud wall: puffs of dark cloud stacked round an arc facing the room (pure; tests count)
-- kyogre14: a SQUALL (fs.squall = true): no opaque quad anywhere - layered translucent rain curtains whose alpha fades to
-- nothing at their sides and top (a 3-column strip per panel), and soft cloud domes (fans: dense middle, clear rim); drawn
-- without depth writes. (The opaque wall's flat underside and puff bodies read as a black slab from the shoals' mouth.)
function M.squallVerts(fs)
  local v = {}
  local cx, cz, R, H = fs.x, fs.z, fs.r or 380, fs.h or 260
  local cr, cg, cb = 0.2, 0.22, 0.27
  local function P(x, y, z, a, k) k = k or 1; return { x, y, z, 0, 0, cr * k, cg * k, cb * k, a } end
  -- the curtains: three rings, panels facing out from the middle
  for ring = 1, 3 do
    local rr = R * (0.55 + 0.2 * ring)
    local n = 14 + ring * 6
    for i = 1, n do
      local a = (i + 0.5 * ring) / n * 2 * pi
      local hx = hash(i * 7 + ring, 3, 11)
      local px, pz = cx + cos(a) * rr * (0.9 + 0.2 * hx), cz + sin(a) * rr * (0.9 + 0.2 * hash(i, ring, 5))
      local ux, uz = -sin(a), cos(a)
      local w = R * (0.18 + 0.12 * hash(i, ring, 9))
      local top = H * (0.55 + 0.35 * hash(i, ring, 13))
      local mid = top * 0.55
      local al = (0.3 - 0.05 * ring) * (0.8 + 0.4 * hx)
      local k = 0.8 + 0.25 * ring
      -- columns: left edge (clear), middle, right edge (clear); rows: sea (half), middle (full), top (clear)
      local xs = { -w, -w * 0.35, w * 0.35, w }
      local ca = { 0, 1, 1, 0 }
      local ys, ya = { 0, mid, top }, { 0.6, 1, 0 }
      for c = 1, 3 do
        for r = 1, 2 do
          local function V(ci, ri) return P(px + ux * xs[ci], ys[ri], pz + uz * xs[ci], al * ca[ci] * ya[ri], k * (ri == 1 and 0.8 or 1)) end
          quad(v, V(c, r), V(c + 1, r), V(c + 1, r + 1), V(c, r + 1))
        end
      end
    end
  end
  -- the cloud cap: soft domes (fans) - dense middle, clear rim
  for i = 1, fs.puffs or 44 do
    local a = (i / (fs.puffs or 44)) * 2 * pi
    local px, pz = cx + cos(a) * R * (0.3 + 0.6 * hash(i, 3, 17)), cz + sin(a) * R * (0.3 + 0.6 * hash(i, 5, 2))
    local w = R * (0.3 + 0.2 * hash(i, 7, 4))
    local cy = H * (0.6 + 0.3 * hash(i, 9, 6))
    for k2 = 0, 1 do
      local ang = a + k2 * pi / 2
      local ux, uz = cos(ang), sin(ang)
      local N = 12
      for j = 0, N - 1 do
        local a0, a1 = j / N * 2 * pi, (j + 1) / N * 2 * pi
        v[#v + 1] = P(px, cy, pz, 0.5, 1.15)
        v[#v + 1] = P(px + ux * cos(a0) * w, cy + sin(a0) * w * 0.45, pz + uz * cos(a0) * w, 0, 1.3)
        v[#v + 1] = P(px + ux * cos(a1) * w, cy + sin(a1) * w * 0.45, pz + uz * cos(a1) * w, 0, 1.3)
      end
    end
  end
  return v
end

function M.farStormVerts(fs)
  if fs and fs.squall then return M.squallVerts(fs) end
  local v = {}
  local cx, cz, R, H = fs.x, fs.z, fs.r or 380, fs.h or 260
  local n = fs.puffs or 46
  for i = 1, n do
    local a = (i / n) * 2 * pi
    local hr = hash(i, 3, 17)
    local px, pz = cx + cos(a) * R * (0.55 + 0.45 * hr), cz + sin(a) * R * (0.55 + 0.45 * hash(i, 5, 2))
    local w = R * (0.35 + 0.25 * hash(i, 7, 4))
    local top = H * (0.55 + 0.45 * hash(i, 9, 6))
    local base = H * 0.22
    -- a puff: a cross of two rounded billows (seen from anywhere): a body from the cloud's base, a domed top; dark under,
    -- a little lighter where the dome catches the light (dark enough to stay dark through the distance haze)
    local hh = (top - base) * 0.55
    local cy = base + hh
    for k = 0, 1 do
      local ang = a + k * pi / 2
      local ux, uz = cos(ang), sin(ang)
      local c0 = { 0.05, 0.06, 0.08 }
      local c1 = { 0.12, 0.13, 0.17 }
      local c2 = { 0.2, 0.21, 0.26 }
      quad(v, { px - ux * w, base, pz - uz * w, 0, 0, c0[1], c0[2], c0[3], 1 }, { px + ux * w, base, pz + uz * w, 0, 0, c0[1], c0[2], c0[3], 1 },
        { px + ux * w, cy, pz + uz * w, 0, 0, c1[1], c1[2], c1[3], 1 }, { px - ux * w, cy, pz - uz * w, 0, 0, c1[1], c1[2], c1[3], 1 })
      local N = 10
      for j = 0, N - 1 do
        local a0, a1 = j / N * pi, (j + 1) / N * pi
        local r0 = 1 + 0.18 * hash(i * 31 + j, k, 5)
        local r1 = 1 + 0.18 * hash(i * 31 + j + 1, k, 5)
        local x0, y0 = cos(a0) * w * r0, sin(a0) * hh * 1.5 * r0
        local x1, y1 = cos(a1) * w * r1, sin(a1) * hh * 1.5 * r1
        v[#v + 1] = { px, cy, pz, 0, 0, c1[1], c1[2], c1[3], 1 }
        v[#v + 1] = { px + ux * x0, cy + y0, pz + uz * x0, 0, 0, c2[1], c2[2], c2[3], 1 }
        v[#v + 1] = { px + ux * x1, cy + y1, pz + uz * x1, 0, 0, c2[1], c2[2], c2[3], 1 }
      end
    end
  end
  -- the cloud's flat dark underside (the sea's light cut off below it)
  for i = 0, 31 do
    local a0, a1 = i / 32 * 2 * pi, (i + 1) / 32 * 2 * pi
    local c = { 0.1, 0.11, 0.14, 1 }
    quad(v, { cx, H * 0.22, cz, 0, 0, c[1], c[2], c[3], 1 }, { cx + cos(a0) * R, H * 0.22, cz + sin(a0) * R, 0, 0, c[1], c[2], c[3], 1 },
      { cx + cos(a1) * R, H * 0.22, cz + sin(a1) * R, 0, 0, c[1], c[2], c[3], 1 }, { cx, H * 0.22, cz, 0, 0, c[1], c[2], c[3], 1 })
  end
  return v
end
-- its rain curtains (grey streaks under the cloud, sliding down) and its lightning (a bolt every few seconds) - per frame
function M.farStormFx(fs, t)
  local v = {}
  local cx, cz, R, H = fs.x, fs.z, fs.r or 380, fs.h or 260
  local base = H * 0.22
  if fs.squall then
    -- kyogre14: the squall's RAIN STREAKS (thin, slanted, falling) and the WHITECAPS at its foot (foam streaks on the water)
    base = H * 0.55
    local wy = (fs.seaY or 0.8) + 0.35
    for i = 1, fs.streaks or 160 do
      local a = hash(i, 1, 9) * 2 * pi
      local rr = R * (0.45 + 0.6 * hash(i, 2, 8))
      local x, z = cx + cos(a) * rr, cz + sin(a) * rr
      local len = 40 + 50 * hash(i, 4, 1)
      local y = base - ((t * (160 + 60 * hash(i, 5, 3)) + hash(i, 6, 7) * base) % base)
      local sl = 0.35 * len
      local k = 0.10 + 0.05 * hash(i, 8, 2)
      quad(v, { x - 0.7, y, z, 0, 0, k, k * 1.05, k * 1.15, 1 }, { x + 0.7, y, z, 0, 0, k, k * 1.05, k * 1.15, 1 },
        { x + 0.7 + sl, y - len, z, 0, 0, 0, 0, 0, 1 }, { x - 0.7 + sl, y - len, z, 0, 0, 0, 0, 0, 1 })
    end
    for i = 1, fs.caps or 140 do
      local a = hash(i, 11, 3) * 2 * pi
      local rr = R * (0.85 + 0.35 * hash(i, 12, 4))
      local x, z = cx + cos(a) * rr, cz + sin(a) * rr
      local life = 2 + 2 * hash(i, 13, 5)
      local ph = ((t + hash(i, 14, 6) * 9) / life) % 1
      local k = 0.32 * sin(ph * pi)
      local ux, uz = -sin(a), cos(a)
      local len = 8 + 10 * hash(i, 15, 7)
      local dx, dz = cos(a) * 1.6, sin(a) * 1.6
      quad(v, { x - ux * len, wy, z - uz * len, 0, 0, 0, 0, 0, 1 }, { x + ux * len, wy, z + uz * len, 0, 0, 0, 0, 0, 1 },
        { x + ux * len * 0.6 + dx, wy, z + uz * len * 0.6 + dz, 0, 0, k, k * 1.04, k * 1.08, 1 },
        { x - ux * len * 0.6 + dx, wy, z - uz * len * 0.6 + dz, 0, 0, k, k * 1.04, k * 1.08, 1 })
    end
  end
  for i = 1, fs.squall and 0 or (fs.curtains or 26) do
    local a = (i / (fs.curtains or 26)) * 2 * pi + hash(i, 1, 9)
    local rr = R * (0.3 + 0.6 * hash(i, 2, 8))
    local x, z = cx + cos(a) * rr, cz + sin(a) * rr
    local w = 30 + 40 * hash(i, 4, 1)
    local sl = (fs.slant or 0.25) * base
    local k = 0.13 + 0.05 * sin(t * 1.3 + i)
    quad(v, { x - w, base, z, 0, 0, k, k * 1.05, k * 1.15, 1 }, { x + w, base, z, 0, 0, k, k * 1.05, k * 1.15, 1 },
      { x + w + sl, 0, z, 0, 0, k * 0.4, k * 0.45, k * 0.5, 1 }, { x - w + sl, 0, z, 0, 0, k * 0.4, k * 0.45, k * 0.5, 1 })
  end
  -- lightning: one bolt alive ~0.25 s out of every `every` s, a zigzag of bright segments from the cloud to the sea
  local every = fs.every or 4
  local cyc = math.floor(t / every)
  local ph = t - cyc * every
  if ph < 0.25 then
    local a = hash(cyc, 1, 3) * 2 * pi
    local rr = R * (0.2 + 0.6 * hash(cyc, 2, 5))
    local x, z = cx + cos(a) * rr, cz + sin(a) * rr
    local y = base
    local k = (ph < 0.08 or (ph > 0.14 and ph < 0.2)) and 1.0 or 0.45
    local segs = 7
    for j = 1, segs do
      local nx = x + (hash(cyc * 13 + j, 4, 7) - 0.5) * 40
      local nz = z + (hash(cyc * 17 + j, 6, 9) - 0.5) * 40
      local ny = base * (1 - j / segs)
      local w = 4
      quad(v, { x - w, y, z, 0, 0, k, k, k, 1 }, { x + w, y, z, 0, 0, k, k, k, 1 }, { nx + w, ny, nz, 0, 0, k, k, k, 1 }, { nx - w, ny, nz, 0, 0, k, k, k, 1 })
      x, y, z = nx, ny, nz
    end
    -- the cloud lit from within
    local L = 0.35 * k
    for i = 0, 15 do
      local a0, a1 = i / 16 * 2 * pi, (i + 1) / 16 * 2 * pi
      quad(v, { cx, base + 2, cz, 0, 0, L, L, L * 1.1, 1 }, { cx + cos(a0) * R, base + 2, cz + sin(a0) * R, 0, 0, 0, 0, 0, 1 },
        { cx + cos(a1) * R, base + 2, cz + sin(a1) * R, 0, 0, 0, 0, 0, 1 }, { cx, base + 2, cz, 0, 0, L, L, L * 1.1, 1 })
    end
  end
  return v
end

-- ---- the 3D pass ----------------------------------------------------------------------------------------------------
-- kyogre16: the kelp's fronds at time t over water at height wy (pure: the tests count and bound them)
function M.kelpVerts(oc, t, wy)
  if not (oc and oc.kelpStyle == "twig") then return M.kelpCanopy(oc, t, wy) end -- cpol2: the canopy look (below); "twig" = kyogre16's fronds
  local v = {}
  for ci, k in ipairs((oc and oc.kelp) or {}) do
    local n = k.n or k[3] or 6
    local L = k.len or 34
    local seed = k.seed or ci * 17
    for i = 1, n do
      local h1, h2 = hash(i, seed, 3), hash(i, seed, 7)
      local bx, bz = k.x or k[1], k.z or k[2]
      bx, bz = bx + (h1 - 0.5) * 22, bz + (h2 - 0.5) * 22
      local a0 = h1 * 6.283 + sin(t * 0.35 + i) * 0.35
      local seg = 9
      local len = L * (0.65 + 0.6 * h2)
      local px, pz = bx, bz
      local prev
      local col0 = { 0.17, 0.21, 0.09 } -- (by eye r16: the first fronds read as yellow twigs)
      for sgi = 0, seg do
        local u = sgi / seg
        -- the frond bends with the swell: its heading waves along its length and in time
        local a = a0 + sin(t * 1.1 + u * 4.2 + i * 1.7) * 0.42 * u
        if sgi > 0 then px, pz = px + cos(a) * len / seg, pz + sin(a) * len / seg end
        local w = (3.4 - 2.2 * u) * (k.w or 1)
        local nx, nz = -sin(a) * w, cos(a) * w
        local y = wy + 0.12 + 0.25 * sin(t * 1.6 + u * 6 + i) * u
        local kk = 0.85 + 0.35 * u
        local c = { col0[1] * kk + 0.07 * u, col0[2] * kk + 0.09 * u, col0[3] * kk + 0.02 * u }
        local L1 = { px - nx, y, pz - nz, 0, 0, c[1], c[2], c[3], 1 }
        local R1 = { px + nx, y, pz + nz, 0, 0, c[1] * 0.85, c[2] * 0.85, c[3] * 0.85, 1 }
        if prev then quad(v, prev[1], prev[2], R1, L1) end
        prev = { L1, R1 }
        -- leaf blades off the frond and a gas bladder every other segment
        if sgi > 0 and sgi < seg and sgi % 2 == 0 then
          local side = (sgi % 4 == 0) and 1 or -1
          local la = a + side * 1.0
          local lx, lz = px + cos(la) * 7.5, pz + sin(la) * 7.5
          local cb = { c[1] * 1.1, c[2] * 1.15, c[3] }
          quad(v, { px, y + 0.02, pz, 0, 0, cb[1], cb[2], cb[3], 1 }, { px + cos(a) * 2, y + 0.02, pz + sin(a) * 2, 0, 0, cb[1], cb[2], cb[3], 1 },
            { lx + cos(a) * 1.5, y + 0.04, lz + sin(a) * 1.5, 0, 0, cb[1] * 0.9, cb[2] * 0.9, cb[3], 1 }, { lx, y + 0.04, lz, 0, 0, cb[1] * 0.9, cb[2] * 0.9, cb[3], 1 })
          local bc = { 0.34, 0.30, 0.12 }
          quad(v, { px - 0.9, y + 0.06, pz - 0.9, 0, 0, bc[1], bc[2], bc[3], 1 }, { px + 0.9, y + 0.06, pz - 0.9, 0, 0, bc[1], bc[2], bc[3], 1 },
            { px + 0.9, y + 0.06, pz + 0.9, 0, 0, bc[1] * 0.8, bc[2] * 0.8, bc[3] * 0.8, 1 }, { px - 0.9, y + 0.06, pz + 0.9, 0, 0, bc[1] * 0.8, bc[2] * 0.8, bc[3] * 0.8, 1 })
        end
      end
    end
  end
  return v
end

-- cpol2 (coordinator, by eye: "kelp reads as big dark branching twigs on water"): a KELP CANOPY as the sea shows it - a bed
-- is a soft olive-brown shadow under the surface (the forest below), and on it a mat of short, broad, golden-olive BLADES
-- lying on the water from the stipes' heads, each fading as it dips under at its tip, rocking with the swell; clusters of
-- amber FLOATS (the gas bladders) where the blades meet. Translucent: the water's colour comes through. Pure (tests).
M.KELP = { blades = 5, len = { 9, 17 }, w = { 1.2, 2.3 }, bed = 1.0, -- (by eye: shorter / oranger blades read as starfish splats)
  blade = { 0.40, 0.38, 0.15 }, blade2 = { 0.33, 0.33, 0.13 }, float = { 0.52, 0.44, 0.19 }, shadow = { 0.14, 0.16, 0.07 } }
function M.kelpCanopy(oc, t, wy)
  local v = {}
  local K = M.KELP
  for ci, k in ipairs((oc and oc.kelp) or {}) do
    local n = k.n or k[3] or 6
    local seed = k.seed or ci * 17
    local bx0, bz0 = k.x or k[1], k.z or k[2]
    local R = (12 + n * 3.2) * (k.r or K.bed)
    -- the bed's shadow: an irregular soft patch just over the water (the forest seen through it)
    local y0 = wy + 0.06
    local sc = K.shadow
    local NS = 14
    local rim = {}
    for i = 0, NS - 1 do
      local a = i / NS * 6.283
      local rr = R * (0.72 + 0.4 * hash(i, seed, 11))
      rim[i] = { bx0 + cos(a) * rr, bz0 + sin(a) * rr * 0.85 }
    end
    for i = 0, NS - 1 do
      local p, q = rim[i], rim[(i + 1) % NS]
      quad(v, { bx0, y0, bz0, 0, 0, sc[1], sc[2], sc[3], 0.34 }, { p[1], y0, p[2], 0, 0, sc[1], sc[2], sc[3], 0.0 },
        { q[1], y0, q[2], 0, 0, sc[1], sc[2], sc[3], 0.0 }, { bx0, y0, bz0, 0, 0, sc[1], sc[2], sc[3], 0.34 })
    end
    -- the stipes' heads: n points in the bed; from each, K.blades blades fanning out over the water
    for i = 1, n do
      local hx_, hz_ = hash(i, seed, 3), hash(i, seed, 7)
      local cx, cz = bx0 + (hx_ - 0.5) * R * 1.1, bz0 + (hz_ - 0.5) * R * 0.9
      local sway = sin(t * 0.9 + i * 1.3 + ci) * 0.28
      for b = 1, K.blades do
        local hb = hash(i * 7 + b, seed, 13)
        local a0 = (b - 1 + hb * 0.8) / K.blades * 6.283 + hx_ * 3 + sway
        local L = K.len[1] + (K.len[2] - K.len[1]) * hash(b, i + seed, 5)
        local W = K.w[1] + (K.w[2] - K.w[1]) * hash(b, i + seed, 9)
        local col = (b % 2 == 0) and K.blade or K.blade2
        local px, pz = cx, cz
        local prev
        local SEG = 4
        for s = 0, SEG do
          local u = s / SEG
          -- the blade curls with the swell along its length, and lifts / dips a little with the passing wave
          local a = a0 + sin(t * 1.3 + u * 3.2 + i + b) * 0.35 * u
          if s > 0 then px, pz = px + cos(a) * L / SEG, pz + sin(a) * L / SEG end
          local w = W * sin(math.pi * (0.18 + 0.72 * u)) * (1 - 0.35 * u)
          local nx, nz = -sin(a) * w, cos(a) * w
          local y = wy + 0.1 + 0.18 * sin(t * 1.7 + u * 5 + i * 0.7) * u
          local al = 0.92 - 0.55 * u -- (the tip dips under: fading into the water)
          local kk = 1.0 - 0.25 * u
          local L1 = { px - nx, y, pz - nz, 0, 0, col[1] * kk, col[2] * kk, col[3] * kk, al }
          local R1 = { px + nx, y, pz + nz, 0, 0, col[1] * kk * 0.86, col[2] * kk * 0.86, col[3] * kk * 0.86, al }
          if prev then quad(v, prev[1], prev[2], R1, L1) end
          prev = { L1, R1 }
        end
      end
      -- the floats: a small cluster of amber bladders on the head
      local fc = K.float
      for q = 1, 3 do
        local fx, fz = cx + (hash(q, i, seed) - 0.5) * 3.2, cz + (hash(q, i + 3, seed) - 0.5) * 3.2
        local s = 0.55 + 0.35 * hash(q, i, 21)
        local y = wy + 0.16 + 0.05 * sin(t * 2 + q + i)
        quad(v, { fx - s, y, fz, 0, 0, fc[1], fc[2], fc[3], 0.95 }, { fx, y, fz - s, 0, 0, fc[1] * 1.1, fc[2] * 1.1, fc[3], 0.95 },
          { fx + s, y, fz, 0, 0, fc[1] * 0.8, fc[2] * 0.8, fc[3] * 0.8, 0.95 }, { fx, y, fz + s, 0, 0, fc[1] * 0.9, fc[2] * 0.9, fc[3] * 0.9, 0.95 })
      end
    end
  end
  return v
end

-- kyogre15: the OPEN SEA's box - in a room whose rim opens on the sea (rimCap.sea), the bounds of the lake's outline
-- (its first water pool's poly): the outline's sides lying on it are open water, not shore. Elsewhere a box nothing lies on.
local NOBOX = { 1e7, 1e7, 1e7, 1e7 }
function M.openBoxOf(oc, room)
  if not (oc and oc.rimCap and oc.rimCap.sea and oc.lake) then return NOBOX end
  local want = {}
  for _, id in ipairs(oc.lake.water or {}) do want[id] = true end
  for _, o in ipairs((room and room.obstacles) or {}) do
    if o.kind == "water" and want[o.id] and o.poly then
      local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
      for _, q in ipairs(o.poly) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[2]), max(x1, q[1]), max(z1, q[2]) end
      -- only a sea that fills the room to its edges (a crater lake inside a rim keeps every shore)
      local g = room.ground
      if g and g.x0 == x0 and g.z0 == z0 and g.x1 == x1 and g.z1 == z1 then return { x0, z0, x1, z1 } end
      return NOBOX
    end
  end
  return NOBOX
end
function M.openBox(f, oc)
  local L = OF(); local s = L and L.state
  if s and s.obox and s.obox.rec == f.rec then return s.obox.b end
  local b = M.openBoxOf(oc, f.rec and f.rec.plusRoom)
  if s then s.obox = { rec = f.rec, b = b } end
  return b
end

-- ocean1: the shore picture of a lake (pools or edges) -> { img, x0, z0, w, h } or nil, why. Kept as an Image (a phone that loses its
-- graphics context gets an Image back, a Canvas would come back empty: no water)
function M.bakeShore(pools, edges, obox, land) -- water2: land = the edges are the LAND's (ocean/ShoreLip1.landEdges): inside them is dry
  local ok, sh = pcall(function() if shaders.shore == nil then shaders.shore = love.graphics.newShader(SH_SHORE) end return shaders.shore end)
  if not ok then shaders.shore = false; M.lastShaderError = "shore: " .. tostring(sh); return nil, sh end
  if not sh then return nil, "no shader" end
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, e in ipairs(edges) do x0, z0, x1, z1 = min(x0, e[1], e[3]), min(z0, e[2], e[4]), max(x1, e[1], e[3]), max(z1, e[2], e[4]) end
  for _, p in ipairs(pools) do if #edges == 0 then x0, z0, x1, z1 = min(x0, p[1] - p[3]), min(z0, p[2] - p[3]), max(x1, p[1] + p[3]), max(z1, p[2] + p[3]) end end
  if x1 <= x0 then return nil, "empty" end
  local pad = land and 64 or 24
  x0, z0, x1, z1 = x0 - pad, z0 - pad, x1 + pad, z1 + pad
  local w, h = x1 - x0, z1 - z0
  local c = max(2, w / 448, h / 448)
  local W, H = math.ceil(w / c), math.ceil(h / c)
  local g = love.graphics
  local white = love.image.newImageData(1, 1); white:setPixel(0, 0, 1, 1, 1, 1); local wi = g.newImage(white)
  local function run(mode, blend, a, n)
    local cv = g.newCanvas(W, H, { dpiscale = 1 })
    g.setCanvas(cv); g.clear(mode == 2 and 1 or 0, 0, 0, 1)
    g.setShader(sh)
    M.sendTo(sh, "rect", { x0, z0, w, h }); M.sendTo(sh, "mode", mode); M.sendTo(sh, "obox", obox or NOBOX)
    if mode == 0 then local pv = {}; for i = 1, min(16, #pools) do pv[i] = { pools[i][1], pools[i][2], pools[i][3] } end; if #pv > 0 then M.sendTo(sh, "pools", unpack(pv)) end; M.sendTo(sh, "np", #pv) end
    for first = 1, max(1, n or 1), 128 do
      if mode > 0 then local ev = {}; for i = first, min(#edges, first + 127) do ev[#ev + 1] = edges[i] end; M.sendTo(sh, "edges", unpack(ev)); M.sendTo(sh, "ne", #ev) end
      g.setBlendMode(blend, a)
      g.draw(wi, 0, 0, 0, W, H)
    end
    g.setShader(); g.setBlendMode("alpha"); g.setCanvas()
    local d = cv:newImageData(); cv:release()
    return d
  end
  g.push("all"); g.reset()
  local okB, d = pcall(function()
    if #edges == 0 then return run(0, "replace", "premultiplied") end
    local many = #edges > 128
    local cr = run(1, many and "add" or "replace", "premultiplied", #edges)
    local nr = run(2, many and "darken" or "replace", "premultiplied", #edges)
    -- along the open sea's box the water goes on: there a point counts as the one just inside the box does
    local bx0, bz0, bx1, bz1 = 0, 0, W - 1, H - 1
    if obox and obox[1] < 1e6 then
      bx0, bz0 = math.ceil((obox[1] - x0) / w * W + 1.5), math.ceil((obox[2] - z0) / h * H + 1.5)
      bx1, bz1 = floor((obox[3] - x0) / w * W - 2.5), floor((obox[4] - z0) / h * H - 2.5)
    end
    nr:mapPixel(function(x, y, r) local k = floor(cr:getPixel(max(bx0, min(bx1, x)), max(bz0, min(bz1, y))) * 255 + 0.5) % 2; if land then k = 1 - k end; return 0.5 + (k == 1 and 0.5 or -0.5) * r, 0, 0, 1 end)
    cr:release()
    return nr
  end)
  g.setCanvas(); g.pop()
  wi:release()
  if not okB then M.lastShaderError = "shore: " .. tostring(d); return nil, d end
  local img = g.newImage(d); img:setFilter("linear", "linear"); img:setWrap("clamp", "clamp")
  M.stats.shoreBakes = (M.stats.shoreBakes or 0) + 1
  return { img = img, x0 = x0, z0 = z0, w = w, h = h, d = d, W = W, H = H }
end
function M.sendTo(sh, name, ...) if sh:hasUniform(name) then sh:send(name, ...) end end
local NOFOG = { 0, 0, 0 }
-- the light an ocean room's water stands in: the room's own (st.light), its open sea with the road's fog of that hour
function M.lakeUniforms(sh, st, f, oc, t)
  local light = st and st.light or {}
  SG.sendLight(sh, light, oc, t, 0.3)
  local ex, ey, ez = SG.eyeOf(f)
  M.sendTo(sh, "eye", { ex or 0, ey or 300, ez or 0 })
  local open = oc.rimCap and oc.rimCap.sea
  local lk = oc.lake or {}
  M.sendTo(sh, "look", { lk.depth or (open and 60 or 34), lk.clear or (lk.dim and 0.35 or (open and 1 or 0.72)), lk.foam or (open and 1 or 0.55), (oc._lipIn and not (oc.shape and oc.shape.smoothTops)) and 5 or (oc._lipIn and open and 20 or 14) }) -- water2: w = u over which the water closes over its bed (a paved basin: quickly)
  local low = light.low
  if open and low then
    M.sendTo(sh, "fogCol", { low[1], low[2], low[3] }); M.sendTo(sh, "fogK", { 2600, 1 / 4800, 1 })
  else M.sendTo(sh, "fogCol", NOFOG); M.sendTo(sh, "fogK", NOFOG) end
end
function M.lakeShader(low) if not M.LAKE2 or SG.OFF then return nil end return shader(low and "lake2l" or "lake2", (low and "#define SEA_LOW 1\n" or "") .. SH_LAKE2) end

function M.draw3d(st, f, vp, view, vw, vh)
  if M.OFF then return end
  local L = OF()
  local s = L and L.state
  local oc = L and L.def(f)
  if not (oc and s and s.f == f) then return end
  s.vp, s.vw, s.vh = vp, vw, vh
  local g = love.graphics
  local t = s.t
  local amb = ambOf(st)
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  -- steel: wheels, sonar buoys
  local ss = shader("solid", SH_SOLID)
  if ss and (oc.wheels or (oc.sonar and oc.sonar.buoys)) then
    local v = {}
    local stv = storeOf()
    for _, w in ipairs(oc.wheels or {}) do
      local on = stv and (function() local ok, x = pcall(stv.var, stv, w.var); return ok and x or 0 end)() or 0
      s.wheelRot = s.wheelRot or {}
      local want = (on ~= 0) and pi / 2 or 0
      local cur = s.wheelRot[w.id] or want
      cur = cur + (want - cur) * 0.08
      s.wheelRot[w.id] = cur
      local x, z, y = w.x, w.z, w.y or 0
      local dark, steel = { 0.16, 0.2, 0.22 }, { 0.42, 0.46, 0.48 }
      M.boxVerts(v, { x - 3, y, z - 3, x + 3, y + 18, z + 3 }, dark, w.f, x, z)              -- the stand
      M.boxVerts(v, { x - 6, y + 14, z - 6, x + 6, y + 18, z + 6 }, steel, w.f, x, z)        -- the hub plate
      for k = 0, 11 do
        local a0 = k / 12 * 2 * pi + cur
        local r = 8
        local bx, by = x + cos(a0) * r, y + 26 + sin(a0) * r
        M.boxVerts(v, { bx - 1, by - 1, z + 2, bx + 1, by + 1, z + 4 }, { 0.8, 0.62, 0.12 }, w.f, x, z)
      end
      M.boxVerts(v, { x - 1, y + 18, z + 1.5, x + 1, y + 34, z + 3 }, { 0.8, 0.62, 0.12 }, w.f, x, z)
      M.boxVerts(v, { x - 9, y + 25, z + 1.5, x + 9, y + 27, z + 3 }, { 0.8, 0.62, 0.12 }, w.f, x, z)
      -- a lamp: green while this wheel sends the jet on the right way (its `good` outlet)
      local lit = w.good and s.outlet == w.good
      M.boxVerts(v, { x - 2, y + 36, z - 2, x + 2, y + 40, z + 2 }, lit and { 0.3, 1.0, 0.55 } or { 0.9, 0.35, 0.15 }, 0, x, z, 0.5)
    end
    for _, b in ipairs((oc.sonar and oc.sonar.buoys) or {}) do
      local bob = sin(t * 1.4 + b.x * 0.01) * 1.5
      local y = (b.y or 0) + bob
      M.boxVerts(v, { b.x - 1.2, 0, b.z - 1.2, b.x + 1.2, y + 20, b.z + 1.2 }, { 0.3, 0.32, 0.34 }, 0, b.x, b.z)   -- the tether
      M.boxVerts(v, { b.x - 6, y + 20, b.z - 6, b.x + 6, y + 30, b.z + 6 }, { 0.85, 0.5, 0.1 }, 45, b.x, b.z)    -- the float
      local since = s.ping[b.line] and (t - s.ping[b.line]) or nil
      local blink = (since and since < 9) and 1 or ((sin(t * 3 + b.x) > 0.6) and 0.8 or 0.15)
      M.boxVerts(v, { b.x - 2, y + 30, b.z - 2, b.x + 2, y + 35, b.z + 2 }, { 0.3 * blink, 0.9 * blink, 1.0 * blink }, 0, b.x, b.z, 0.5)
    end
    if #v > 0 then
      g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      drawVerts(v, whiteImg())
    end
  end
  -- kyogre5: the rim cap (one smooth pale crater rim)
  if ss and oc.rimCap then
    if not (s.rim and s.rim.rec == f.rec) then s.rim = { rec = f.rec, v = M.rimVerts(oc) }; M.stats.rimVerts = #s.rim.v end
    if #s.rim.v > 0 then
      if oc.rimCap.sea and not s.rim.sea then -- kyogre5 (r5b): the sea round the ring, out to the horizon
        local sv, sy, R, col = {}, oc.rimCap.sea.y or 0, oc.rimCap.sea.r or 6000, oc.rimCap.sea.c or { 0.18, 0.36, 0.62 }
        local gg = oc._grid
        local cx2, cz2 = gg.x0 + gg.nx * gg.c / 2, gg.z0 + gg.nz * gg.c / 2
        local N = 48
        -- kyogre15: the plane reaches 40 u inside the room's nearest edge (the wreck's small 1,040 u room left a sliver of sky
        -- between its box and the old fixed 560 u ring)
        -- (and by eye, r15: the lake's 6 % see-through showed the sand bed inside the ring and the plane outside it - a pale disc 560 u
        -- round the middle in the wide views; with the open sea drawn by the lake's shader the plane now runs under the whole room)
        local r0 = oc.lake and 0 or math.min(560, math.min(gg.nx, gg.nz) * gg.c / 2 - 40)
        for k = 0, N - 1 do
          local a0, a1 = k / N * 2 * pi, (k + 1) / N * 2 * pi
          quad(sv, { cx2 + cos(a0) * r0, sy, cz2 + sin(a0) * r0, 0, 0, col[1], col[2], col[3], 1 }, { cx2 + cos(a1) * r0, sy, cz2 + sin(a1) * r0, 0, 0, col[1], col[2], col[3], 1 },
            { cx2 + cos(a1) * R, sy, cz2 + sin(a1) * R, 0, 0, col[1] * 0.8, col[2] * 0.85, col[3] * 0.9, 1 }, { cx2 + cos(a0) * R, sy, cz2 + sin(a0) * R, 0, 0, col[1] * 0.8, col[2] * 0.85, col[3] * 0.9, 1 })
        end
        s.rim.sea = sv
      end
      -- kyogre15: THE SEAM - the open sea (the plane and the flat rim) drawn by the LAKE's own shader in its open mode: the
      -- same deep colour, ripple, glints and wave phase (world-space noise) as the room's water, which no longer foams or
      -- shallows along its outline's box (M.openBox) - so the room's water runs on into the sea without a line
      local ow = oc.rimCap.sea and shader("lake", SH_LAKE)
      local ow2 = ow and M.lakeShader(LOWG()) -- ocean1
      if ow2 then
        g.setShader(ow2); sendVP(ow2, vp); M.lakeUniforms(ow2, st, f, oc, t)
        M.sendTo(ow2, "rise", 0); M.sendTo(ow2, "openSea", 1); M.sendTo(ow2, "shoreTex", noiseImage()); M.sendTo(ow2, "nsh", 0)
        g.setDepthMode("lequal", true); g.setBlendMode("alpha")
        if s.rim.sea then drawStatic(s.rim.sea, noiseImage()) end
        drawStatic(s.rim.v, noiseImage())
        M.stats.openSea = (M.stats.openSea or 0) + 1
      elseif ow then
        local light = st and st.light or {}
        local sky = light.sky or { 0.5, 0.65, 0.8 }
        g.setShader(ow); sendVP(ow, vp); ow:send("t", t); ow:send("noiseTex", noiseImage()); ow:send("sky", { sky[1], sky[2], sky[3] })
        ow:send("rise", 0); ow:send("openSea", 1); ow:send("obox", M.openBox(f, oc))
        g.setDepthMode("lequal", true); g.setBlendMode("alpha")
        if s.rim.sea then drawStatic(s.rim.sea, noiseImage()) end -- cptrees3: static (built once per room)
        drawStatic(s.rim.v, noiseImage())
        M.stats.openSea = (M.stats.openSea or 0) + 1
      else
      g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
      if s.rim.sea then g.setDepthMode("lequal", true); drawStatic(s.rim.sea, whiteImg()) end -- cptrees3: static
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      drawStatic(s.rim.v, whiteImg())
      end
    end
  end
  -- kyogre9: a ship's hull over the walk (ocean/OceanHull: planked deck, sides, rails, the snapped mast, cargo, the wash)
  if ss and oc.hull then
    local OH = require("src.colosseum.plus.ocean.OceanHull")
    if not (s.hull and s.hull.rec == f.rec) then
      OH.ensure(oc.hull)
      local hv = OH.verts(oc.hull)
      -- (one static mesh, built once per room: re-sending ~12k vertices every frame cost the frame rate)
      local okM, mesh = pcall(love.graphics.newMesh, FMT, hv, "triangles", "static")
      s.hull = { rec = f.rec, v = hv, mesh = okM and #hv > 0 and mesh or nil }
      if s.hull.mesh then s.hull.mesh:setTexture(whiteImg()) end
    end
    g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    if s.hull.mesh then g.draw(s.hull.mesh) else drawVerts(s.hull.v, whiteImg()) end
    local ad = shader("add", SH_ADD)
    local wv = ad and OH.wash(oc.hull, t) or {}
    if #wv > 0 then
      g.setShader(ad); sendVP(ad, vp)
      g.setDepthMode("lequal", false); g.setBlendMode("add")
      drawVerts(wv, whiteImg())
      g.setBlendMode("alpha")
    end
  end
  -- kyogre2: the lake (one surface over the union of its pools; the pools' discs hidden)
  local lk = oc.lake and (oc.lake.when == nil or test(oc.lake.when)) and shader("lake", SH_LAKE) -- polishC: a lake with a condition (a sump that drains)
  if lk then
    local lkKey = ""; for _, x in ipairs(oc.lake.sheets or {}) do lkKey = lkKey .. ((x.when == nil or test(x.when)) and "1" or "0") end -- polishC2: each sheet its own `when` (a second water in one room)
    if not (s.lake and s.lake.f == f and s.lake.rec == f.rec and s.lake.key == lkKey) then -- polishC2: rebuilt when a sheet comes / goes
      local circles = {}
      local want = {}
      for _, id in ipairs(oc.lake.water or {}) do want[id] = true end
      local edges = {}
      local function addRing(P) for i = 1, #P do local a, b = P[i], P[i % #P + 1]; edges[#edges + 1] = { a[1], a[2], b[1], b[2] } end end
      for _, o in ipairs((f.rec.plusRoom and f.rec.plusRoom.obstacles) or {}) do
        if o.kind == "water" and want[o.id] then
          if o.poly then -- kyogre2: an outline pool (its bounding circle feeds the cells; the shader clips to the outline)
            addRing(o.poly); for _, h in ipairs(o.holes or {}) do addRing(h) end
            local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
            for _, q in ipairs(o.poly) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[2]), max(x1, q[1]), max(z1, q[2]) end
            circles[#circles + 1] = { x = (x0 + x1) / 2, z = (z0 + z1) / 2, r = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 2 }
          else circles[#circles + 1] = { x = o.x or 0, z = o.z or 0, r = o.r or 24 } end
        end
      end
      -- kyogre3: SHEETS - draw-only outlines the same surface covers (no obstacle, nothing blocks: a causeway the tide
      -- floods, its lock is OceanField's `tideBelow`); the depth test keeps the floor over the water when it stands higher
      for _, sh in ipairs((function() local t = {}; for _, x in ipairs(oc.lake.sheets or {}) do if x.when == nil or test(x.when) then t[#t + 1] = x end end; return t end)()) do -- polishC2: only the sheets whose `when` holds
        addRing(sh)
        local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
        for _, q in ipairs(sh) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[2]), max(x1, q[1]), max(z1, q[2]) end
        circles[#circles + 1] = { x = (x0 + x1) / 2, z = (z0 + z1) / 2, r = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 2 }
      end
      local c = oc.lake.cell or 8
      local cells = M.lakeCells(circles, c, c)
      local v = {}
      local y = 0 -- (kyogre3: the cells at 0; the shader's `rise` lifts them to M.lakeY)
      local h = c / 2
      for _, q in ipairs(cells) do
        -- each corner's shore distance (re-measured) so the foam band runs smooth across cells
        local function cn(x, z)
          local best = -1e9
          for _, ci in ipairs(circles) do local d = ci.r - sqrt((x - ci.x) ^ 2 + (z - ci.z) ^ 2); if d > best then best = d end end
          return { x, y, z, 0, 0, max(0, min(1, best / 40)), oc.lake.dim or 1, 1, 1 } -- polishC: `dim` (the shader's colour x g) for a dark cellar's black water
        end
        quad(v, cn(q[1] - h, q[2] - h), cn(q[1] + h, q[2] - h), cn(q[1] + h, q[2] + h), cn(q[1] - h, q[2] + h))
      end
      local pv = {}
      for i = 1, math.min(16, #circles) do pv[i] = { circles[i].x, circles[i].z, circles[i].r } end
      s.lake = { f = f, rec = f.rec, v = v, n = #cells, want = want, pools = pv, edges = edges, key = lkKey } -- polishC2: key
      M.stats.lakeEdges = #edges
      M.stats.lakeCells = #cells
    end
    -- the pools' own disc pictures off while the lake draws
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    for _, o in ipairs((HO and HO.state and HO.state.list) or {}) do
      if o.kind == "water" and o.def and s.lake.want[o.def.id] and o.actor then o.actor.hidden = true end
    end
    if #s.lake.v > 0 then
      local light = st and st.light or {}
      local sky = light.sky or { 0.5, 0.65, 0.8 }
      local l2 = s.lake.shore ~= false and M.lakeShader(LOWG()) or nil -- ocean1
      if l2 and oc._lipIn and not oc._stoneLip then local k = require("src.colosseum.plus.ocean.ShoreLip1").class(oc, M.lakeY(oc, s.tideLevel)); if s.lake.cls ~= k then s.lake.cls = k; if s.lake.shore and s.lake.shore.img then s.lake.shore.img:release() end; s.lake.shore = nil end end -- water2
      if l2 and not s.lake.shore then local why; local le = oc._lipIn and not oc._stoneLip and require("src.colosseum.plus.ocean.ShoreLip1").landEdges(oc, M.lakeY(oc, s.tideLevel)); s.lake.shore, why = M.bakeShore(s.lake.pools, le or s.lake.edges, M.openBox(f, oc), le ~= nil and le ~= false); if not s.lake.shore then s.lake.shore = false; M.stats.shoreWhy = tostring(why); l2 = nil end end
      if l2 then
        local S2 = s.lake.shore
        g.setShader(l2); sendVP(l2, vp); M.lakeUniforms(l2, st, f, oc, t)
        M.sendTo(l2, "rise", M.lakeY(oc, s.tideLevel)); M.sendTo(l2, "openSea", 0); M.sendTo(l2, "lip", oc._lipIn or 0) -- water2: lip
        M.sendTo(l2, "shoreTex", S2.img); M.sendTo(l2, "shoreRect", { S2.x0, S2.z0, 1 / S2.w, 1 / S2.h })
        local sv = {}; for i, q in ipairs(oc.shoals or {}) do if i <= 8 then sv[i] = { q[1], q[2], q[3] } end end
        if #sv > 0 then M.sendTo(l2, "shoals", unpack(sv)) end; M.sendTo(l2, "nsh", #sv)
        g.setDepthMode("lequal", false); g.setBlendMode("alpha")
        drawStatic(s.lake.v, noiseImage())
      else
      g.setShader(lk); sendVP(lk, vp); lk:send("t", t); lk:send("noiseTex", noiseImage()); lk:send("sky", { sky[1], sky[2], sky[3] })
      lk:send("rise", M.lakeY(oc, s.tideLevel)) -- kyogre2: the tide; kyogre3: never under the bed
      lk:send("openSea", 0); lk:send("obox", M.openBox(f, oc)) -- kyogre15: no shore along the open sea's box
      do local sv = {}; for i, q in ipairs(oc.shoals or {}) do if i <= 8 then sv[i] = { q[1], q[2], q[3] } end end; if #sv > 0 then lk:send("shoals", unpack(sv)) end; lk:send("nsh", #sv) end -- kyogre16: reef shoals
      lk:send("pools", unpack(s.lake.pools)); lk:send("np", #s.lake.pools)
      local ed = s.lake.edges
      if #ed > 0 then local n = math.min(192, #ed); M.stats.lakeEdgesCut = math.max(0, #ed - 192); local ev = {}; for i = 1, n do ev[i] = ed[i] end; lk:send("edges", unpack(ev)); lk:send("ne", n) else lk:send("ne", 0) end
      g.setDepthMode("lequal", false); g.setBlendMode("alpha")
      drawStatic(s.lake.v, noiseImage()) -- cptrees3: static (built once per room)
      end -- ocean1
    end
  end
  -- kyogre16: KELP (oc.kelp = { { x, z, n?, len?, seed? } }): fronds rising to the surface and lying along it, swaying
  -- with the swell (each a tapered ribbon with leaf blades and gas bladders; per frame, a few hundred vertices)
  if oc.kelp and #oc.kelp > 0 then
    local kv = M.kelpVerts(oc, t, M.lakeY(oc, s.tideLevel))
    if #kv > 0 then
      local vs = shader("veil", SH_VEIL)
      if vs then
        g.setShader(vs); sendVP(vs, vp)
        g.setDepthMode("lequal", oc.kelpStyle == "twig"); g.setBlendMode("alpha") -- cpol2: the translucent canopy writes no depth (its blades overlap)
        drawVerts(kv, whiteImg())
        M.stats.kelp = #kv
      end
    end
  end
  -- waterfalls
  local fs = oc.falls and shader("fall", SH_FALL)
  if fs then
    local v = {}
    local Src = require("src.colosseum.plus.ocean.OceanSource") -- falls2
    local vz = Src.ON and {} or v -- falls2: the east / west wall falls in their own batch (axisZ)
    for _, e in ipairs(Src.list(oc)) do -- falls2: each fall moved to its source basin's lip (e.fl), the pool's rows first
      local fl = e.fl -- falls2
      if fl.when == nil or test(fl.when) then -- kyogre3: a fall a sluice turns aside (its `when`)
      local v = fl.axis == "z" and vz or v -- falls2
      if e.B then Src.poolVerts(v, e.B, quad) end -- falls2: the source pool, its last row = the sheet's first
      local n = max(1, floor((fl[4] - fl[5]) / 12))
      for k = 0, n - 1 do
        local ta, tb = k / n, (k + 1) / n
        local ax, ay, az = M.fallPoint(fl, 0, ta)
        local bx, by, bz = M.fallPoint(fl, 1, ta)
        local cx, cy, cz = M.fallPoint(fl, 1, tb)
        local dx, dy, dz = M.fallPoint(fl, 0, tb)
        quad(v, { ax, ay, az, 0, ta, 1, 1, 1, 1 }, { bx, by, bz, 1, ta, 1, 1, 1, 1 }, { cx, cy, cz, 1, tb, 1, 1, 1, 1 }, { dx, dy, dz, 0, tb, 1, 1, 1, 1 })
      end
      end
    end
    g.setShader(fs); sendVP(fs, vp); fs:send("t", t); fs:send("noiseTex", noiseImage())
    pcall(fs.send, fs, "src", Src.ON and 1 or 0); pcall(fs.send, fs, "axisZ", 0) -- falls2
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    drawVerts(v, noiseImage())
    if vz ~= v and #vz > 0 then pcall(fs.send, fs, "axisZ", 1); drawVerts(vz, noiseImage()) end -- falls2
    M.stats.falls = #oc.falls
  end
  -- kyogre10: a STORM ON THE HORIZON (oc.farStorm = { x, z, r, h, when? }): a dark cloud wall far out at sea (opaque, ragged
  -- top, a static mesh), rain curtains hanging under it and lightning walking along its foot (additive, per frame)
  if ss and oc.farStorm and (oc.farStorm.when == nil or test(oc.farStorm.when)) then
    local fs = oc.farStorm
    if not (s.farStorm and s.farStorm.rec == f.rec) then
      local okM, mesh = pcall(love.graphics.newMesh, FMT, M.farStormVerts(fs), "triangles", "static")
      s.farStorm = { rec = f.rec, mesh = okM and mesh or nil }
      if s.farStorm.mesh then s.farStorm.mesh:setTexture(whiteImg()) end
    end
    M.stats.farStorm = (M.stats.farStorm or 0) + 1
    if s.farStorm.mesh then
      local vs = fs.squall and shader("veil", SH_VEIL) or nil
      if vs then g.setShader(vs); sendVP(vs, vp) else g.setShader(ss); sendVP(ss, vp); ss:send("amb", { 1, 1, 1 }) end
      g.setDepthMode("lequal", not fs.squall); g.setBlendMode("alpha") -- kyogre14: a squall is translucent (no depth writes)
      g.draw(s.farStorm.mesh)
      if fs.squall then g.setDepthMode("lequal", true) end
    end
    local ad = shader("add", SH_ADD)
    if ad then
      local v = M.farStormFx(fs, t)
      if #v > 0 then
        g.setShader(ad); sendVP(ad, vp)
        g.setDepthMode("lequal", false); g.setBlendMode("add")
        drawVerts(v, whiteImg())
        g.setBlendMode("alpha")
      end
    end
  end
  -- kyogre9: WHIRLPOOLS (ocean/OceanWhirl: the dark funnel, turning foam arms) and the storm's WHITECAPS (oc.swell)
  if ss and (oc.whirls or oc.swell) then
    local OW = require("src.colosseum.plus.ocean.OceanWhirl")
    local wy = (oc.lake and oc.lake.y) or 0.8
    local WL = require("src.colosseum.plus.ocean.WhirlLook1") -- ocean1: the sunk funnels
    local okW, done1 = pcall(WL.draw, st, f, oc, vp, t, wy, function(v) g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb); g.setDepthMode("lequal", true); g.setBlendMode("alpha"); drawVerts(v, whiteImg()) end)
    if not okW then WL.stats.err = tostring(done1); done1 = false end
    if done1 then -- only the whitecaps are left to draw
      local ad = shader("add", SH_ADD)
      local fv = ad and oc.swell and OW.swell(oc, t, wy) or {}
      if #fv > 0 then g.setShader(ad); sendVP(ad, vp); g.setDepthMode("lequal", false); g.setBlendMode("add"); drawVerts(fv, whiteImg()); g.setBlendMode("alpha") end
    else
    local sv, fv = OW.verts(oc, t, wy, s.whirlMesh and s.whirlMesh.rec == f.rec)
    if not (s.whirlMesh and s.whirlMesh.rec == f.rec) then
      local okM, mesh = pcall(love.graphics.newMesh, FMT, sv, "triangles", "static")
      s.whirlMesh = { rec = f.rec, mesh = okM and #sv > 0 and mesh or nil }
      if s.whirlMesh.mesh then s.whirlMesh.mesh:setTexture(whiteImg()) end
    end
    if s.whirlMesh.mesh then
      g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
      g.setDepthMode("lequal", true); g.setBlendMode("alpha")
      g.draw(s.whirlMesh.mesh)
    end
    local ad = shader("add", SH_ADD)
    if ad then
      fv = OW.swell(oc, t, wy, true) -- cpfxp3 (one list; it was copied over)
      if #fv > 0 then
        g.setShader(ad); sendVP(ad, vp)
        g.setDepthMode("lequal", false); g.setBlendMode("add")
        drawVerts(fv, whiteImg())
        g.setBlendMode("alpha")
      end
    end
    end -- ocean1
  end
  -- additive lights: glows, jellies, current streaks, sonar beacons, siphon motes, pocket bubbles, fall foam
  local as = shader("add", SH_ADD)
  if as then
    local v = {}
    local nG = 0
    for i, gl in ipairs(oc.glows or {}) do
      if gl.when == nil or test(gl.when) then
        local c = gl.c or { 0.3, 0.9, 1.0 }
        local pu = 0.7 + 0.3 * sin(t * (gl.pulse or 1.6) + i * 1.7)
        M.sprite(v, view, gl[1], gl[2] or 6, gl[3], (gl[4] or 10) * (0.9 + 0.1 * pu), { c[1] * pu, c[2] * pu, c[3] * pu, (gl.a or 0.6) })
        M.sprite(v, view, gl[1], gl[2] or 6, gl[3], (gl[4] or 10) * 0.3, { 1, 1, 1, 0.5 * pu })
        nG = nG + 1
      end
    end
    for i, j in ipairs(oc.jellies or {}) do
      local c = j.c or { 0.75, 0.5, 1.0 }
      local dx = sin(t * 0.3 + i) * 10
      local dz = cos(t * 0.23 + i * 2) * 8
      local y = (j[3] or 30) + sin(t * 0.8 + i * 1.3) * 6
      local pu = 0.65 + 0.35 * sin(t * 2.2 + i)
      M.sprite(v, view, j[1] + dx, y, j[2] + dz, (j[4] or 7), { c[1] * pu, c[2] * pu, c[3] * pu, 0.75 })
      for k = 1, 3 do M.sprite(v, view, j[1] + dx + (k - 2) * 2, y - 5 - k * 3 + sin(t * 3 + k) * 1.2, j[2] + dz, 1.6, { c[1], c[2], c[3], 0.4 * pu }) end
      nG = nG + 1
    end
    M.stats.glows = nG
    -- current streaks: deterministic particles cycling along each band
    local nS = 0
    for ci, cur in ipairs(oc.currents or {}) do
      local live = s.liveSet and s.liveSet[cur.id]
      local r = Rules.rect(cur)
      local d = cur.dir
      local l = sqrt(d[1] * d[1] + d[2] * d[2])
      local ux, uz = d[1] / l, d[2] / l
      local w, dpt = abs(r[3] - r[1]), abs(r[4] - r[2])
      local len = abs(ux) * w + abs(uz) * dpt
      local count = min(40, floor((w * dpt) / 500) + 6)
      local spd = (live and (cur.speed or 110) or 12) * (cur.back and 0.6 or 1)
      local col = cur.back and { 0.25, 0.35, 0.5 } or { 0.7, 0.9, 1.0 }
      for k = 1, count do
        local h1, h2, h3 = hash(k, ci, 1), hash(k, ci, 2), hash(k, ci, 3)
        local along = ((h1 * len + t * spd) % len)
        local across = h2
        local x = min(r[1], r[3]) + (abs(uz) > 0.5 and across * w or ((ux > 0) and along or (w - along)))
        local z = min(r[2], r[4]) + (abs(ux) > 0.5 and across * dpt or ((uz > 0) and along or (dpt - along)))
        local y = (cur.y or 0) + 4 + h3 * 22
        local fade = min(1, along / 20) * min(1, (len - along) / 20)
        local a = (live and 0.55 or 0.12) * fade
        local sl = live and 9 or 4
        -- a short ribbon along the flow
        quad(v, { x - ux * sl, y + 0.8, z - uz * sl, 0, 0, col[1], col[2], col[3], a }, { x + ux * sl, y + 0.8, z + uz * sl, 1, 0, col[1], col[2], col[3], a },
          { x + ux * sl, y - 0.8, z + uz * sl, 1, 1, col[1], col[2], col[3], a }, { x - ux * sl, y - 0.8, z - uz * sl, 0, 1, col[1], col[2], col[3], a })
        nS = nS + 1
      end
    end
    M.stats.streaks = nS
    -- sonar beacon lines
    local nB = 0
    for name, ln in pairs((oc.sonar and oc.sonar.lines) or {}) do
      local since = s.ping[name] and (t - s.ping[name]) or nil
      local k = Rules.sonar(since, ln.show)
      if k > 0 then
        for i2, pt in ipairs(M.along(ln.pts, 16)) do
          local tw = 0.75 + 0.25 * sin(t * 4 - i2 * 0.6)
          M.sprite(v, view, pt[1], (ln.y or 2) + 1.5, pt[2], 3.2, { 0.25 * k * tw, 0.95 * k * tw, 1.0 * k * tw, 0.9 })
          nB = nB + 1
        end
      end
    end
    for _, b in ipairs((oc.sonar and oc.sonar.buoys) or {}) do
      local since = s.ping[b.line] and (t - s.ping[b.line]) or nil
      if since and since >= 0 and since < 3 then
        local R = 20 + since * 120
        local a = 0.5 * (1 - since / 3)
        local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: the ping = one thin ring of light with a fainter one behind it (24 separate dots)
        for q = 0, K9.on() and 47 or -1 do -- cpfxp2
          local a0, a1 = q / 48 * 2 * pi, (q + 1) / 48 * 2 * pi -- cpfxp2
          for w = 0, 1 do -- cpfxp2
            local R2 = R - w * (9 + since * 6) -- cpfxp2
            local x0, z0, x1, z1 = b.x + cos(a0) * R2, b.z + sin(a0) * R2, b.x + cos(a1) * R2, b.z + sin(a1) * R2 -- cpfxp2
            if R2 > 6 then K9.sprite("seg", (x0 + x1) / 2, 10, (z0 + z1) / 2, 2.2 + since, 0.3, 0.35, 0.92, 1, a * (w == 0 and 1.6 or 0.7), q, (x1 - x0) / 2, 0, (z1 - z0) / 2) end -- cpfxp2
          end -- cpfxp2
        end -- cpfxp2
        for q = 0, K9.on() and -1 or 23 do -- cpfxp2 (was 0, 23)
          local a0 = q / 24 * 2 * pi
          M.sprite(v, view, b.x + cos(a0) * R, 10, b.z + sin(a0) * R, 5, { 0.3 * a, 0.9 * a, 1.0 * a, 0.9 })
        end
      end
    end
    M.stats.beacons = nB
    -- the siphon: motes with the flow (toward the mouth in the pull), pockets' bubble columns
    local sp = oc.siphon
    if sp then
      local d = sp.dir or { 0, 1 }
      local l = sqrt(d[1] * d[1] + d[2] * d[2])
      local ux, uz = d[1] / l, d[2] / l
      local pull = s.siphonPhase == "pull"
      for ri, rr in ipairs(sp.rects or {}) do
        local r = Rules.rect(rr)
        for k = 1, 18 do
          local h1, h2, h3 = hash(k, ri, 7), hash(k, ri, 8), hash(k, ri, 9)
          local w, dp = abs(r[3] - r[1]), abs(r[4] - r[2])
          local ph = (h1 + t * (pull and -0.6 or 0.08)) % 1
          local x = min(r[1], r[3]) + (abs(uz) > 0.5 and h2 * w or ph * w)
          local z = min(r[2], r[4]) + (abs(ux) > 0.5 and h2 * dp or ph * dp)
          local a = pull and 0.45 or 0.15
          M.sprite(v, view, x, 4 + h3 * 20, z, pull and 2.2 or 1.4, { 0.6 * a, 0.75 * a, 0.85 * a, 0.9 })
        end
      end
      for pi2, pk in ipairs(sp.pockets or {}) do
        for k = 1, 10 do
          local ph = (hash(k, pi2, 4) + t * 0.35) % 1
          local x = pk[1] + (hash(k, pi2, 5) - 0.5) * (pk[3] or 18) * 0.8 + sin(t * 2 + k) * 1.5
          local z = pk[2] + (hash(k, pi2, 6) - 0.5) * (pk[3] or 18) * 0.8
          local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: real bubbles, swelling, winding up (soft dots)
          if K9.on() then -- cpfxp2
            local h = hash(k, pi2, 14) -- cpfxp2
            K9.sprite("bubble", x + sin(ph * 21 + k) * 1.4, 2 + ph * 60, z + cos(ph * 18 + k * 2) * 1.4, (0.5 + h * h * 1.5) * (0.7 + 0.6 * ph), ph, 1, 1, 1, 0.95, k) -- cpfxp2
            if k % 2 == 0 then K9.sprite("bubble", x + (h - 0.5) * 6 + sin(ph * 26 + k) * 0.8, 2 + ((ph + 0.45) % 1) * 54, z + (0.5 - h) * 5, 0.35 + h * 0.4, (ph + 0.45) % 1, 1, 1, 1, 0.8, k + 40) end -- cpfxp2
          else -- cpfxp2
          M.sprite(v, view, x, 2 + ph * 60, z, 1.6 + ph * 1.4, { 0.55, 0.85, 1.0, 0.55 * (1 - ph) })
          end -- cpfxp2
        end
        M.sprite(v, view, pk[1], 3, pk[2], (pk[3] or 18) * 0.9, { 0.25, 0.55, 0.7, 0.35 })
      end
    end
    -- the falls' foam at the foot
    for fi, e in ipairs(require("src.colosseum.plus.ocean.OceanSource").list(oc)) do -- falls2: the foot of the fall as drawn
      local fl = e.fl -- falls2
      for k = 1, (fl.when == nil or test(fl.when)) and 10 or 0 do
        local ph = (hash(k, fi, 11) + t * 0.6) % 1
        local fx, fy, fz = M.fallPoint(fl, hash(k, fi, 12), 1)
        local ox, oz = 0, 3
        if fl.axis == "z" then ox, oz = 3 * (fl.dir or 1), 0 else oz = 3 * (fl.dir or 1) end
        local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: billows of spray that break up, drops thrown off the foot (round balls)
        if K9.on() then -- cpfxp2
          local h, n9 = hash(k, fi, 13), floor(hash(k, fi, 11) + t * 0.6) -- cpfxp2
          K9.sprite("mist", fx + ox * (1 + ph), fy + 1.5 + ph * 9, fz + oz * (1 + ph), 6.5 + 3.5 * h, ph, 0.93, 0.97, 1, 1, k + n9 * 10, 0, 0, 0, ph) -- cpfxp2
          local dx = (h - 0.5) * 16 -- cpfxp2
          K9.sprite("water", fx + ox * (1 + 2 * ph) + dx * ph, fy + 1 + 15 * ph * (1.15 - ph) * 2, fz + oz * (1 + 2 * ph), 0.55 + 0.4 * h, ph, 0.9, 0.96, 1, 0.9, k + n9 * 10, dx, 40 * (0.57 - ph), oz) -- cpfxp2
        else -- cpfxp2
        M.sprite(v, view, fx + ox, fy + ph * 10, fz + oz, 5 + ph * 7, { 0.9, 0.95, 1.0, 0.45 * (1 - ph) })
        end -- cpfxp2
      end
    end
    -- kyogre2: the sky shafts (the crater's opening): soft vertical columns of light, brighter high, gone at the floor
    for si, sh in ipairs(oc.shafts or {}) do
      local y0, y1 = sh.y0 or 4, sh.y1 or 320
      local r = sh.r or 40
      local lean = sh.lean or 0.18
      local pu = 0.85 + 0.15 * sin(t * 0.35 + si * 2.1)
      for k = 0, 2 do
        local a0 = k / 3 * pi
        local ca, sa = cos(a0) * r, sin(a0) * r
        local topX, topZ = sh.x + lean * (y1 - y0), sh.z - lean * 0.5 * (y1 - y0)
        local cb, ct = { 1.0, 0.96, 0.82, 0.0 }, { 1.0, 0.97, 0.86, 0.10 * pu * (sh.a or 1) }
        quad(v, { topX - ca * 1.25, y1, topZ - sa * 1.25, 0, 0, ct[1], ct[2], ct[3], ct[4] }, { topX + ca * 1.25, y1, topZ + sa * 1.25, 1, 0, ct[1], ct[2], ct[3], ct[4] },
          { sh.x + ca, y0, sh.z + sa, 1, 1, cb[1], cb[2], cb[3], cb[4] }, { sh.x - ca, y0, sh.z - sa, 0, 1, cb[1], cb[2], cb[3], cb[4] })
      end
      -- the lit spot where it lands
      -- ocean1: lying on the ground / the water (it stood up as a sprite: its lower half was cut off by them in a straight line)
      do local q, wy = r * 0.95, y0 + 1.5
        if oc.lake then wy = max(wy, M.lakeY(oc, s.tideLevel) + 0.6) end
        local c1 = { 0.22 * pu, 0.21 * pu, 0.17 * pu, 0.9 }
        quad(v, { sh.x - q, wy, sh.z - q, 0, 0, c1[1], c1[2], c1[3], c1[4] }, { sh.x + q, wy, sh.z - q, 1, 0, c1[1], c1[2], c1[3], c1[4] }, { sh.x + q, wy, sh.z + q, 1, 1, c1[1], c1[2], c1[3], c1[4] }, { sh.x - q, wy, sh.z + q, 0, 1, c1[1], c1[2], c1[3], c1[4] })
      end
    end
    if #v > 0 then
      g.setShader(as); sendVP(as, vp)
      g.setDepthMode("lequal", false); g.setBlendMode("add")
      drawVerts(v, puff())
    end
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

-- ---- the screen pass: the dark, the siphon gauge, a flash ------------------------------------------------------------
local function project(s, x, y, z)
  local ok, Anim = pcall(require, "src.colosseum.plus.hm.HmAnim")
  if not (ok and Anim.project and s.vp) then return nil end
  return Anim.project(s.vp, x, y, z, s.vw, s.vh)
end
function M.drawScreen(st, f, vw, vh)
  if M.OFF then return end
  local L = OF()
  local s = L and L.state
  local oc = L and L.def(f)
  if not (oc and s and s.f == f) then return end
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  if oc.dark and s.vp and not f.battle then
    local sh = shader("dark", SH_DARK)
    local p = f.player
    if sh then
      local holes = {}
      local yaw = f.camYaw or 0
      local function hole(x, y, z, r)
        local qx, qy = project(s, x, y, z)
        local ex, ey = project(s, x + cos(yaw) * r, y, z - sin(yaw) * r)
        if qx and ex then holes[#holes + 1] = { qx, qy, max(3, sqrt((ex - qx) ^ 2 + (ey - qy) ^ 2)) } end
      end
      hole(p.x, (p.y or 0) + 9, p.z, s.darkR or 18)
      do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; local q = SC and SC.sceneLight and SC.sceneLight(f); if q then hole(q[1], q[2], q[3], q[4]) end end -- scenes2: a scene shot's subject is lit in the dark (plus/scene/SceneCam.sceneLight)
      local cand = {}
      for _, gl in ipairs(oc.glows or {}) do if gl.when == nil or test(gl.when) then cand[#cand + 1] = { gl[1], gl[2] or 6, gl[3], (gl[4] or 10) * 2.4 } end end
      for _, q in ipairs(oc.dark.spots or {}) do cand[#cand + 1] = { q[1], q.y or 4, q[2], q[3] or 24 } end
      for _, b in ipairs((oc.sonar and oc.sonar.buoys) or {}) do cand[#cand + 1] = { b.x, 30, b.z, 22 } end
      table.sort(cand, function(a, b) return (a[1] - p.x) ^ 2 + (a[3] - p.z) ^ 2 < (b[1] - p.x) ^ 2 + (b[3] - p.z) ^ 2 end)
      for _, c in ipairs(cand) do if #holes < 16 then hole(c[1], c[2], c[3], c[4]) end end
      local flat = {}
      for i = 1, 16 do local h = holes[i] or { -1e4, -1e4, 1 }; flat[i] = { h[1], h[2], h[3] } end
      sh:send("holes", unpack(flat))
      sh:send("n", #holes)
      sh:send("t", s.t)
      sh:send("strength", oc.dark.strength or 0.94)
      g.setShader(sh)
      g.setColor(1, 1, 1, 1)
      g.rectangle("fill", 0, 0, vw, vh)
      g.setShader()
      M.stats.darkHoles = #holes
    end
    -- the sonar's beacons read THROUGH the dark (they are the answer to the ping): drawn over it, small and cyan
    if oc.sonar and oc.sonar.lines then
      g.setBlendMode("add")
      for _, b in ipairs(NG9.OFF and {} or oc.sonar.buoys or {}) do -- cpfxp3: the ping's ring runs out through the dark too (the dark painted over it: nobody ever saw it)
        local since = s.ping[b.line] and (s.t - s.ping[b.line]) or nil
        if since and since >= 0 and since < 3 then
          local a = (1 - since / 3) ^ 1.5
          for w = 0, 1 do
            local R = 20 + since * 120 - w * (9 + since * 6)
            local px, py
            for q = 0, R > 6 and 48 or -1 do
              local an = q / 48 * 2 * pi
              local qx, qy = project(s, b.x + cos(an) * R, 10, b.z + sin(an) * R)
              if qx and px then
                g.setLineWidth(max(2, vh / 110)); g.setColor(0.06 * a, 0.3 * a, 0.4 * a, w == 0 and 0.8 or 0.35); g.line(px, py, qx, qy)
                g.setLineWidth(max(1, vh / 420)); g.setColor(0.4 * a, 0.95 * a, a, w == 0 and 0.9 or 0.35); g.line(px, py, qx, qy)
              end
              px, py = qx, qy
            end
          end
        end
      end -- cpfxp3
      local nb = 0
      for name, ln in pairs(oc.sonar.lines) do
        local since = s.ping[name] and (s.t - s.ping[name]) or nil
        local k = Rules.sonar(since, ln.show)
        if k > 0 then
          for i2, pt in ipairs(M.along(ln.pts, 16)) do
            local qx, qy = project(s, pt[1], (ln.y or 2) + 1.5, pt[2])
            if qx then
              local tw = 0.75 + 0.25 * sin(s.t * 4 - i2 * 0.6)
              g.setColor(0.25 * k * tw, 0.9 * k * tw, 1.0 * k * tw, 0.9)
              g.circle("fill", qx, qy, math.max(2, vh / 260))
              g.setColor(0.1 * k, 0.35 * k, 0.45 * k, 0.6)
              g.circle("fill", qx, qy, math.max(4, vh / 110))
              nb = nb + 1
            end
          end
        end
      end
      g.setBlendMode("alpha")
      M.stats.beaconsScreen = nb
    end
  end
  if (s.flash or 0) > 0 then
    g.setColor(0.6, 0.85, 1.0, 0.4 * s.flash)
    g.rectangle("fill", 0, 0, vw, vh)
  end
  -- the HUD: the siphon's breath, the lead's sight in the dark
  if not f.battle and (oc.siphon or oc.dark) then
    local sc = max(1, min(vw, vh) / 480)
    local x, y = floor(16 * sc), floor(16 * sc)
    local font = g.getFont()
    local label, sub, k, col
    if oc.siphon and s.inSiphon then
      local sp = oc.siphon
      if s.siphonPhase == "pull" then
        label = s.inPocket and "UNDERTOW - HOLDING IN AN AIR POCKET" or "UNDERTOW - PULLING BACK"
        k = (s.siphonLeft or 0) / (sp.pull or 3)
        col = { 0.95, 0.5, 0.3 }
      else
        label = "SLACK WATER - SWIM ON"
        k = (s.siphonLeft or 0) / ((sp.period or 7) - (sp.pull or 3))
        col = { 0.45, 0.9, 1.0 }
      end
    elseif oc.dark then
      label = "SIGHT " .. floor((s.darkR or 18) + 0.5)
      local tags = {}
      if (s.leadTier or 0) >= 3 then tags[#tags + 1] = "IRIDESCENT" elseif (s.leadTier or 0) >= 2 then tags[#tags + 1] = "RADIANT" elseif (s.leadTier or 0) >= 1 then tags[#tags + 1] = "LIGHT" end
      if s.leadWater then tags[#tags + 1] = "WATER" end
      sub = "LEAD " .. (#tags > 0 and table.concat(tags, " ") or "- DARK")
      k = min(1, (s.darkR or 18) / 96)
      col = { 0.4, 0.85, 1.0 }
    end
    if label then
      local bw, bh = floor(170 * sc), floor(8 * sc)
      g.setColor(0.02, 0.05, 0.08, 0.78)
      g.rectangle("fill", x - 4 * sc, y - 4 * sc, bw + 8 * sc, bh + (sub and 38 or 24) * sc, 4 * sc, 4 * sc)
      g.setColor(0.6, 0.85, 1.0, 0.9)
      g.setLineWidth(max(1, sc))
      g.rectangle("line", x - 4 * sc, y - 4 * sc, bw + 8 * sc, bh + (sub and 38 or 24) * sc, 4 * sc, 4 * sc)
      g.setColor(0.08, 0.12, 0.16, 1)
      g.rectangle("fill", x, y, bw, bh)
      g.setColor(col[1], col[2], col[3], 1)
      g.rectangle("fill", x, y, bw * max(0, min(1, k or 0)), bh)
      g.setColor(0.9, 0.97, 1.0, 1)
      g.print(label, x, y + bh + 3 * sc, 0, sc * 0.85, sc * 0.85)
      if sub then g.print(sub, x, y + bh + 18 * sc, 0, sc * 0.85, sc * 0.85) end
      M.stats.hud = M.stats.hud + 1
    end
  end
  g.pop()
end

pcall(function() require("src.colosseum.plus.modelsplus.MpOcean2").install(M) end) -- modelsplus2

return M
