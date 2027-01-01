-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ocean1 (OCEAN-SURFACE, 2026-12-31; user: "revamp the oceans to be more detailed and fitting for the game"): THE SEA'S LOOK, one GLSL piece
-- for both of Heart of Orre's sea painters - water/SeaSurface (Saltwind Sea, the harbours) and the lake of ocean/OceanLook (the Isles, the
-- shoals, the atoll, the wreck, Hollowmere, the caves) - so the water is the same sea wherever Wes stands.
--   * colour by depth: clear turquoise over sand, lagoon green-blue, deep blue, near-black blue far out; slow broad patches in it;
--   * waves: one small ORIGINAL normal map (made here from noise, with mip levels: nothing flickers far away), three layers that run with
--     the wind, over slow swells; their size and the whitecaps follow the wind (M.wind);
--   * light bands on the sand in the shallows, a glittering sun (or moon) path, the sky in the water;
--   * foam in broken lines that run up the shore.
-- GLES: highp where the hardware has it (world positions run to 14,000 u: at 16 bit the pattern broke into 8 u blocks on phones - one of the
-- ways the sea "went missing"). LOW compiles with SEA_LOW: two wave layers, no light bands, no broad patches. M.OFF = true: the old shaders.

local M = {}
M.OFF = false
M.N = 128
local sin, cos, floor, min, max, sqrt, pi = math.sin, math.cos, math.floor, math.min, math.max, math.sqrt, math.pi

-- the first lines of a pixel shader's PIXEL part
M.PRECISION = [[
#if defined(GL_ES) && (__VERSION__ > 100 || defined(GL_FRAGMENT_PRECISION_HIGH))
precision highp float;
#endif
]]

M.GLSL = "#ifdef SEA_FLOW\n#define BANDS (1.0 - 0.72 * gRiver)\n#else\n#define BANDS 1.0\n#endif\n#ifdef SEA_LOW\n#define FAR 700.0\n#else\n#define FAR 1500.0\n#endif\n#define WAKE_HIGH " .. ("%.2f"):format(require("src.colosseum.plus.water.WakeMap1").HIGH) .. "\n" .. [[
uniform Image waveTex;  // rg = slope, b = height, a = fine foam grain
uniform float t;
uniform vec3 skyTop;
uniform vec3 horizon;
uniform vec3 amb;
uniform vec3 sunDir;
uniform vec3 sunCol;
uniform vec3 wind;      // xy = the way it blows, z = strength 0 .. 1.4
uniform Image wakeTex;  // water2: the moved water round Wes (water/WakeMap1): r = height, g = foam, b = churned
uniform vec4 wakeRect;  // x0 z0 1/size, u a texel (z 0 = none)

uniform Image mirTex;   // water2: the near figures turned over at the water (water/ReflectMap1), the screen's shape
uniform float mirK;     // 0 = there are none, else how much light the hour gives them
uniform Image cloudTex; // water2: road/RoadSky's own noise: the clouds over the road stand in its water
uniform vec4 skyK;      // night 0..1, warm (dawn / dusk) 0..1, storm 0..1, clouds on
uniform vec3 skyW;      // the clouds' drift (x, z), the sky's clock
uniform vec3 glintDir;  // the light that glitters: the sun, at night the moon
uniform vec3 glintCol;

// the sky (road/RoadSky's, the same sums) as it looks along d, d.y >= 0
vec3 skyAt(vec3 d)
{
    float h = d.y;
    vec3 c = mix(horizon, skyTop, smoothstep(-0.02, 0.42, h));
#ifndef SEA_LOW // (LOW: the two colours, the light's glitter comes with seaLook)
    float md = max(dot(d, glintDir), 0.0);
    c += glintCol * (0.10 + 0.12 * skyK.y) * md * md * md * md * md * md;
    if (skyK.w > 0.5) {
        vec2 q = d.xz / (h + 0.08) * 0.55;
        vec2 w = skyW.xy * skyW.z * 0.004;
        float n = Texel(cloudTex, q * 0.35 + w).r * 0.65 + Texel(cloudTex, q * 0.9 - w * 1.7 + vec2(0.31, 0.17)).r * 0.35;
        if (skyK.x > 0.01) { // stars: small lights that dance on the waves
            vec2 sq = d.xz / (h + 0.35) * 110.0;
            float s = fract(sin(dot(floor(sq), vec2(127.1, 311.7))) * 43758.5453);
            c += vec3(0.75, 0.82, 1.0) * step(0.975, s) * smoothstep(0.5, 0.1, length(fract(sq) - 0.5)) * skyK.x * smoothstep(0.06, 0.3, h) * (1.0 - skyK.z);
        }
        float cover = 0.56 - 0.18 * skyK.z;
        float a = smoothstep(cover, cover + 0.22, n) * smoothstep(0.0, 0.18, h);
        vec3 cc = mix(vec3(1.0), vec3(1.0, 0.78, 0.6), skyK.y) * (0.35 + 0.65 * (1.0 - skyK.x)) + vec3(0.04, 0.05, 0.09) * skyK.x;
        cc = mix(cc, vec3(0.78, 0.66, 0.5), skyK.z * 0.7);
        c = mix(c, cc, a * (0.85 - 0.25 * skyK.x));
    }
#endif
    return c;
}

// p = world x z, V = to the eye, dist = u to the eye, depth = u of water, run = u in from the shore (big = none near), clear = 0 murky .. 1
vec4 seaLook(vec2 p, vec3 V, float dist, float depth, float run, float clear)
{
    vec2 w = wind.xy;
    vec2 cw = vec2(-w.y, w.x);
    vec2 q = vec2(dot(p, w), dot(p, cw));               // along / across the wind: crests lie across it
#ifdef SEA_FLOW
    if (gFlow > 0.0) { w = gW; cw = vec2(-w.y, w.x); q = gQ; q.x -= t * gFlow; } // water2: running water: laid out along the river, moving with it
#endif
    float near = 1.0 / (1.0 + dist / 620.0);
    vec4 a = Texel(waveTex, q / vec2(118.0, 196.0) - vec2(t * 0.050, t * 0.004));
    vec4 b = dist < FAR ? Texel(waveTex, q / vec2(41.0, 57.0) + vec2(-t * 0.085, t * 0.021)) : a.gbra; // (far off the small waves are less than a pixel)
    vec2 s = (a.rg - 0.5) * 1.15 + (b.rg - 0.5) * 0.75;
    float hgt = a.b * 0.62 + b.b * 0.38;
#ifndef SEA_LOW
    vec4 c0 = Texel(waveTex, q / vec2(420.0, 760.0) - vec2(t * 0.016, 0.0));
    s += (c0.rg - 0.5) * 0.9;
    hgt = hgt * 0.8 + c0.b * 0.2;
    float broad = c0.a - 0.5;
#else
    float broad = 0.0;
#endif
    // the old slow swells keep the far water moving
    float ph1 = dot(q, vec2(0.0165, 0.0)) - t * 0.75;
    float ph2 = dot(q, vec2(0.0230, 0.0190)) - t * 1.05;
    s.x += 0.055 * cos(ph1) + 0.04 * cos(ph2);
    float str = (0.34 + 0.62 * wind.z) * (0.035 + 0.965 * near * sqrt(near)); // (far off the slopes go flat: seen edge-on they turned into dense white stripes)
    s *= str;
    vec2 sw = w * s.x + cw * s.y;
    vec3 wk = vec3(0.0);
    vec2 wq = (p - wakeRect.xy) * wakeRect.z;
    if (wakeRect.z > 0.0 && wq.x > 0.002 && wq.y > 0.002 && wq.x < 0.996 && wq.y < 0.996) {
        float tx = wakeRect.w * wakeRect.z;
        wk = Texel(wakeTex, wq).rgb;
        vec2 grad = vec2(0.0);
        if (wk.r > 0.0 || wk.b > 0.0) grad = vec2(Texel(wakeTex, wq + vec2(tx, 0.0)).r - wk.r, Texel(wakeTex, wq + vec2(0.0, tx)).r - wk.r) * (WAKE_HIGH / wakeRect.w); // waterspeed: two reads less where nothing moved the water
        vec2 off = abs(wq - 0.5);
        float inK = 1.0 - smoothstep(0.42, 0.495, max(off.x, off.y));
        wk *= inK;
        // the churned lane lies smoother under the waves' own chop, and is full of small bubbles
        grad *= 0.30 + 1.25 * smoothstep(0.25, 0.75, b.b * 0.6 + a.b * 0.4); // (never one even stripe: the sea's own waves break it up)
        sw = sw * (1.0 - 0.45 * wk.b) + grad * inK;
        hgt = min(1.0, hgt + wk.r * 0.35);
    }
    vec3 N = normalize(vec3(-sw.x, 1.0, -sw.y));

    // the body of the water
    vec3 sand = vec3(0.56, 0.90, 0.80);
    vec3 shal = vec3(0.22, 0.74, 0.72);
    vec3 mid = vec3(0.05, 0.43, 0.56);
    vec3 deep = vec3(0.025, 0.21, 0.40);
    float d1 = depth + (hgt - 0.5) * 2.0;
    vec3 body = mix(sand, shal, smoothstep(0.0, 6.0, d1));
    body = mix(body, mid, smoothstep(5.0, 22.0, d1));
    body = mix(body, deep, smoothstep(18.0, 52.0, d1));
#ifdef SEA_FLOW
    if (gRiver > 0.5) { // a river: brown over its bed, green in the middle, by the land it runs through
        vec3 r0 = mix(vec3(0.30, 0.40, 0.26), vec3(0.47, 0.41, 0.28), gLand);
        vec3 r1 = mix(vec3(0.12, 0.32, 0.25), vec3(0.20, 0.33, 0.26), gLand);
        vec3 r2 = mix(vec3(0.06, 0.29, 0.23), vec3(0.10, 0.30, 0.24), gLand);
        body = mix(mix(r0, r1, smoothstep(0.0, 5.0, d1)), r2, smoothstep(4.0, 13.0, d1));
    }
#endif
    body *= 1.0 + broad * 0.34;
    body = mix(vec3(0.08, 0.17, 0.17), body, clear);
    float sunK = max(0.0, dot(N, sunDir));
    vec3 lit = amb + sunCol * sunK * 0.7;
    // light through the thin top of a wave
    body += vec3(0.02, 0.15, 0.13) * smoothstep(0.52, 0.86, hgt) * (0.35 + 0.65 * clear);
    vec3 col = body * lit;
#ifndef SEA_LOW
    // light bands on the sand
    if (d1 < 20.0 && dist < 900.0) {
        float k1 = Texel(waveTex, p / 47.0 + vec2(t * 0.031, -t * 0.023)).b;
        float k2 = Texel(waveTex, p / 39.0 - vec2(t * 0.027, t * 0.035)).b;
        float band = 1.0 - abs(k1 - k2) * 9.0;
        col += lit * vec3(0.30, 0.34, 0.26) * clamp(band, 0.0, 1.0) * (1.0 - smoothstep(3.0, 20.0, d1)) * (1.0 - dist / 900.0) * clear * BANDS;
    }
#endif
    float alpha = mix(0.50, 0.97, smoothstep(1.0, 30.0, depth));

    // the sky in it, the sun's path
    vec3 R = reflect(-V, N);
    R.y = abs(R.y);
    vec3 sky = skyAt(R);
    float cosT = clamp(dot(N, V), 0.0, 1.0);
    float F1 = 1.0 - cosT;
    float F = 0.04 + 0.80 * F1 * F1 * F1 * F1;
#ifndef SEA_LOW
    if (mirK > 0.01 && dist < 560.0) { // Wes and what is near him, bent by the waves the more the nearer the eye
        vec2 sp = vec2(gl_FragCoord.x, gl_FragCoord.y * love_ScreenSize.z + love_ScreenSize.w) / love_ScreenSize.xy;
        vec2 fw = -V.xz / max(length(V.xz), 0.001);
        vec2 nb = vec2(dot(N.xz, vec2(-fw.y, fw.x)), dot(N.xz, fw)) * vec2(0.09, 0.16) * (70.0 / (70.0 + dist));
        vec4 m = Texel(mirTex, sp + nb);
        sky = mix(sky, m.rgb / max(m.a, 0.01) * mirK, m.a);
        F = max(F, m.a * (0.30 + 0.35 * F1));
    }
#endif
    col = mix(col, sky, F);
    alpha = max(alpha, F);
    float rs = max(dot(R, glintDir), 0.0);
    float spark = smoothstep(0.50, 0.78, b.a + (hgt - 0.5) * 0.5);
    float r2 = rs * rs; float r8 = r2 * r2; r8 *= r8; float r32 = r8 * r8; r32 *= r32; // (powers by hand: 46 and 300 were two pow() a pixel)
    float r256 = r32 * r32; r256 *= r256; r256 *= r256;
    float glit = (r32 * r8 * r2 * r2 * r2 * (0.16 + 1.5 * spark) + r256 * 0.9) * (1.0 - 0.75 * min(1.0, wk.b + wk.r * 0.5));
    col += glintCol * glit;
    alpha = max(alpha, min(1.0, glit));

    // whitecaps: short broken lines on the crests, more of them the harder it blows
    float cap = smoothstep(0.86 - 0.20 * wind.z, 0.98 - 0.12 * wind.z, a.b * 0.72 + b.b * 0.36) * smoothstep(0.22, 0.60, b.a);
    cap *= smoothstep(4.0, 14.0, depth) * near;
    // foam: a line at the waterline and one or two that roll in and break up
    float foam = cap * 0.85;
    if (run < 46.0) {
        float g = b.a * 0.65 + a.a * 0.55;
        float edge = 1.0 - smoothstep(0.0, 4.5 + 3.0 * a.b, run);
        float roll = fract(run / 21.0 + t * 0.105 + a.b * 0.9);
        float line2 = smoothstep(0.80, 0.93, roll) * (1.0 - smoothstep(0.955, 1.0, roll)) * (1.0 - smoothstep(14.0, 44.0, run));
        foam = max(foam, edge * smoothstep(0.22, 0.62, g + edge * 0.35));
        foam = max(foam, line2 * smoothstep(0.42, 0.72, g) * 0.9);
    }
    if (wk.g + wk.b > 0.01) {
        float gr = b.a * 0.30 + a.a * 0.10 + Texel(waveTex, p / 13.0 + vec2(t * 0.03, -t * 0.02)).a * 0.70;
        // foam in patches that break up as it thins; the bubbles of the lane: a lighter, greener water
        foam = max(foam, smoothstep(0.86 - 0.66 * wk.g, 1.10 - 0.58 * wk.g, gr) * min(1.0, wk.g * 2.2));
        col += lit * vec3(0.05, 0.16, 0.16) * min(1.0, wk.b) * (0.45 + 0.75 * gr);
    }
    foam = clamp(foam, 0.0, 0.94);
    col = mix(col, vec3(0.95, 0.98, 0.99) * (amb * 1.05 + sunCol * 0.75), foam);
    alpha = max(alpha, foam);
    return vec4(col, alpha);
}
]]

-- the wave map: tileable noise -> slope, height, a sharper grain; mip levels keep the far water quiet
local img
function M.waveImage()
  if img then return img end
  if not (love and love.image and love.graphics and love.graphics.newImage) then return nil end
  local N = M.N
  local H, G = {}, {}
  local function hash(x, y, s) local n = sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return n - floor(n) end
  local function octave(per, s)
    local L, c = {}, N / per
    for j = 0, per - 1 do for i = 0, per - 1 do L[j * per + i] = hash(i, j, s) end end
    return function(x, y)
      local u, v = x / c, y / c
      local i, j = floor(u), floor(v)
      local fx, fy = u - i, v - j
      fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
      local i1, j1 = (i + 1) % per, (j + 1) % per
      i, j = i % per, j % per
      local a, b, d, e = L[j * per + i], L[j * per + i1], L[j1 * per + i], L[j1 * per + i1]
      return a + (b - a) * fx + (d - a) * fy + (a - b - d + e) * fx * fy
    end
  end
  local o1, o2, o3, o4, o5 = octave(4, 3), octave(8, 5), octave(16, 9), octave(32, 11), octave(64, 13)
  for y = 0, N - 1 do for x = 0, N - 1 do
    local k = y * N + x
    local v = o1(x, y) * 0.42 + o2(x, y) * 0.31 + o3(x, y) * 0.18 + o4(x, y) * 0.09
    -- sharper crests, rounder troughs
    H[k] = v + 0.10 * (1 - math.abs(o2(x, y) * 2 - 1)) - 0.05
    G[k] = o3(x, y) * 0.40 + o4(x, y) * 0.38 + o5(x, y) * 0.22
  end end
  local d = love.image.newImageData(N, N)
  for y = 0, N - 1 do for x = 0, N - 1 do
    local k = y * N + x
    local gx = H[y * N + (x + 1) % N] - H[y * N + (x - 1) % N]
    local gy = H[((y + 1) % N) * N + x] - H[((y - 1) % N) * N + x]
    d:setPixel(x, y, max(0, min(1, 0.5 + gx * 4)), max(0, min(1, 0.5 + gy * 4)), max(0, min(1, (H[k] - 0.5) * 1.5 + 0.5)), max(0, min(1, (G[k] - 0.5) * 1.6 + 0.5)))
  end end
  img = love.graphics.newImage(d, { mipmaps = true })
  img:setWrap("repeat", "repeat")
  img:setFilter("linear", "linear", 4)
  d:release()
  return img
end

-- the wind over the water: a room's own (the storm of the shoals: oc.wind / oc.swell), else a breeze that rises and falls with
-- the clock; a storm of plus/weather blows harder. -> dx, dz, strength
function M.wind(oc, now)
  now = now or (love and love.timer and love.timer.getTime() or 0)
  local dir = oc and ((oc.swell and oc.swell.dir) or oc.wind)
  if dir then
    local l = sqrt(dir[1] ^ 2 + dir[2] ^ 2); if l < 1e-6 then l = 1 end
    return dir[1] / l, dir[2] / l, oc.swell and 1.25 or 0.7
  end
  local a = 0.62 -- (never turns: the waves are laid out along it, 14,000 u from the middle a turning wind would sweep them sideways)
  local s = 0.42 + 0.16 * sin(now / 67) + 0.10 * sin(now / 23 + 1.7)
  local W = package.loaded["src.colosseum.plus.weather.Weather"]
  local st = W and W.state
  if st and type(st.s) == "number" then s = s + 0.7 * st.s end
  return cos(a), sin(a), s
end

function M.send(sh, name, ...) if sh:hasUniform(name) then sh:send(name, ...) end end

-- water2: everything about the light is worked out once a frame for each light set (several waters a frame share it) into tables that stay:
-- no garbage. M.frame is counted by water/WakeMap1.prepare.
-- What the water mirrors is road/RoadSky's own; at night the light that glitters is the MOON where that sky draws it.
M.frame = 0
local L0 = { sky = { 0.5, 0.65, 0.8 }, low = { 0.62, 0.70, 0.76 }, amb = { 0.42, 0.46, 0.50 }, sun = { 0.35, 0.8, 0.45, 0.6, 0.6, 0.55 } }
local U = { skyTop = {}, horizon = {}, amb = {}, sunDir = {}, sunCol = {}, glintDir = {}, glintCol = {}, skyK = {}, skyW = {}, wind = {} }
M._U = U
local lastLight, lastFrame, lastHk
local function set3(t, a, b, c) t[1], t[2], t[3] = a, b, c end
function M.work(light, hk)
  if lastLight == light and lastFrame == M.frame and lastHk == hk and M.frame > 0 then return U end
  lastLight, lastFrame, lastHk = light, M.frame, hk
  local sky, low = light and light.sky or L0.sky, light and light.low or L0.low
  local Ls = light and light.lights
  local am = Ls and Ls.amb or L0.amb
  local sun = Ls and Ls.inf and Ls.inf[1] or L0.sun
  local l = sqrt(sun[1] ^ 2 + sun[2] ^ 2 + sun[3] ^ 2); if l < 1e-6 then l = 1 end
  set3(U.skyTop, sky[1], sky[2], sky[3])
  set3(U.horizon, sky[1] + (low[1] - sky[1]) * hk, sky[2] + (low[2] - sky[2]) * hk, sky[3] + (low[3] - sky[3]) * hk)
  set3(U.amb, min(1, am[1] + 0.15), min(1, am[2] + 0.15), min(1, am[3] + 0.15))
  local x, y, z = sun[1] / l, sun[2] / l, sun[3] / l
  set3(U.sunDir, x, y, z)
  set3(U.sunCol, sun[4] or 0.6, sun[5] or 0.6, sun[6] or 0.55)
  local ph = light and light.phase or "day"
  local night, warm = ph == "night" and 1 or 0, (ph == "dawn" or ph == "dusk") and 1 or 0
  if night > 0 then
    x, y, z = -x, math.abs(y) + 0.25, -z
    local m = sqrt(x * x + y * y + z * z)
    set3(U.glintDir, x / m, y / m, z / m); set3(U.glintCol, 0.62, 0.68, 0.80)
  else set3(U.glintDir, x, y, z); set3(U.glintCol, sun[4] or 0.6, sun[5] or 0.6, sun[6] or 0.55) end
  local RP, RS = package.loaded["src.colosseum.plus.road.RoadPatch"], require("src.colosseum.plus.road.RoadSky")
  local st = RP and RP.state
  local open = st and st.isSegment and st.light == light and not RS.OFF -- (only a road draws that sky; an hm room has its gradient)
  U.noise = open and require("src.colosseum.plus.road.RoadBiomeFx").fxKit().noise() or nil
  U.skyK[1], U.skyK[2], U.skyK[3], U.skyK[4] = night, warm, max(0, min(1, light and light.storm or 0)), U.noise and 1 or 0
  local WX = package.loaded["src.colosseum.plus.weather.Weather"]
  local w = WX and WX.state and WX.state.wind
  if w then local k = w.strength or 10; set3(U.skyW, w.x * k, w.z * k, RS.t or 0) else set3(U.skyW, 6, 3, RS.t or 0) end
  return U
end

-- the uniforms of M.GLSL from a light set (road/RoadPatch.lightAt's shape; missing parts filled in)
function M.sendLight(sh, light, oc, now, horizonK)
  local send = M.send
  local u = M.work(light, horizonK or 0.3)
  local wi = M.waveImage()
  if wi then send(sh, "waveTex", wi); send(sh, "cloudTex", u.noise or wi) end
  send(sh, "t", now or 0)
  send(sh, "skyTop", u.skyTop); send(sh, "horizon", u.horizon); send(sh, "amb", u.amb)
  send(sh, "sunDir", u.sunDir); send(sh, "sunCol", u.sunCol)
  send(sh, "glintDir", u.glintDir); send(sh, "glintCol", u.glintCol)
  send(sh, "skyK", u.skyK); send(sh, "skyW", u.skyW)
  set3(u.wind, M.wind(oc))
  send(sh, "wind", u.wind)
  require("src.colosseum.plus.water.WakeMap1").send(sh) -- water2
  require("src.colosseum.plus.water.ReflectMap1").send(sh, u) -- water2
end

-- the eye of the frame, from its view matrix (a scene's or a mode's own camera, not only the orbit); nil without one
function M.eyeOf(f)
  local m = f and f.viewMat
  if not (m and m[12]) then return nil end
  local x, y, z = m[4], m[8], m[12]
  return -(m[1] * x + m[5] * y + m[9] * z), -(m[2] * x + m[6] * y + m[10] * z), -(m[3] * x + m[7] * y + m[11] * z)
end

return M
