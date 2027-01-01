-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ SHORE GROUND, the painter's shaders (ground/ShorePaint). The noise is Hollowmere's (ground/GroundPaint's own source).
-- SAND and GRASS: tiles of 128 u that repeat (GRASS also by col.r: 0.6 weathered wood, 0.8 rock, 1 a blade of grass). GROUND: a place's own
-- 32 u block; it reads the two tiles, so it is EXACTLY the repeating sand / grass where nothing lies on it: no seam between them.
-- BITS: the small things pressed into or lying on it (boards, prints, shells, weed, nets), each a quad.
local M = {}

local HEAD = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
varying HP vec2 wp;
uniform HP Image rnd;
uniform vec3 cSand, cSand2, cWorn, cDamp, cGrass, cGrass2, cRock, cStone, cStone2, cShell, cWood, cMoss;
]]
local PER = [[const HP float PER = 128.0;
float NQ(HP vec2 p, float u, float s) { return gn(p / u, vec2(PER / u), s); }
// loose bits, repeating: x = covers, y = tone, z = shade, w = kind
vec4 bitsP(HP vec2 p, float n, float share, float r0, float r1, float s) {
  HP vec2 q = p * n / PER; HP vec2 i = floor(q); vec4 o = vec4(0.0);
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
    HP vec2 g = i + vec2(float(x), float(y)); vec4 r = RP(g, vec2(n), s), e = RP(g, vec2(n), s + 5.0);
    if (r.z < share) {
      vec2 d = q - (g + 0.15 + 0.7 * r.xy); float a = e.x * TAU;
      vec2 t = vec2(d.x * cos(a) - d.y * sin(a), (d.x * sin(a) + d.y * cos(a)) * (1.0 + 0.8 * e.y));
      float rad = mix(r0, r1, e.z * e.z), l = length(t) * (1.0 + 0.12 * sin(atan(t.y, t.x + 0.0001) * 3.0 + e.w * TAU));
      float m = 1.0 - smoothstep(rad - 0.08, rad + 0.05, l);
      if (m > o.x) { o.x = m; o.y = r.w - 0.5 * dot(d, vec2(0.6, 0.8)) / rad; o.w = e.w; }
      o.z = max(o.z, 1.0 - smoothstep(rad * 0.6, rad * 1.3, length(d - vec2(0.35, 0.45) * rad)));
    }
  }
  return o;
}
vec3 chip(float k) { return k < 0.45 ? vec3(0.96, 0.93, 0.86) : (k < 0.65 ? vec3(0.90, 0.74, 0.66) : (k < 0.85 ? vec3(0.70, 0.67, 0.64) : vec3(0.80, 0.68, 0.50))); }
]]
local ROCK = [[
vec3 rockF(HP vec2 p) { // coral stone: pale, pitted
  float a = NP(p, 16.0, 21.0), b = NP(p, 8.0, 22.0), c = NP(p, 4.0, 23.0), d = NP(p, 2.0, 24.0);
  float pit = smoothstep(0.42, 0.60, NP(p, 2.0, 25.0) + 0.3 * c), l = NP(p - vec2(0.7, 1.0), 8.0, 22.0) - NP(p + vec2(0.7, 1.0), 8.0, 22.0);
  return cRock * (0.96 + 0.12 * a + 0.07 * b + 0.07 * c + 0.06 * d + 0.16 * l) * (1.0 - 0.18 * pit);
}
]]
local function kit()
  local F = require("src.colosseum.plus.ground.GroundPaint").FRAG
  local a, b = F:find("const float TAU", 1, true), F:find("vec3 bed(", 1, true)
  return F:sub(a, b - 1), F:sub(a, F:find("// cells:", 1, true) - 1)
end
-- (three small painters, not one: a big one takes seconds to compile where the driver goes through Direct3D)
function M.sand()
  local _, k = kit()
  return HEAD .. "uniform vec4 mood; // ripples, grit, scatter of shells\n" .. k .. PER .. [[
// the plain SAND: swept by the wind, ripples in places, grit and broken shell
vec3 sandF(HP vec2 p, float calm) {
  float a = NQ(p, 32.0, 1.0), b = NQ(p, 16.0, 2.0), c = NQ(p, 8.0, 3.0), d = NQ(p, 4.0, 4.0), e = NQ(p, 2.0, 5.0);
  vec3 s = mix(cSand2, cSand, smoothstep(-0.55, 0.40, a + 0.45 * b));
  HP float ph = TAU * (p.x * 6.0 + p.y * 20.0) / PER + 2.6 * a + 1.7 * b + 0.5 * c;
  float w = sin(ph), rm = smoothstep(-0.05, 0.45, NQ(p + 40.0, 32.0, 6.0) + 0.4 * b) * mood.x * (1.0 - calm);
  s *= 1.0 + rm * (0.075 * w + 0.045 * smoothstep(0.55, 1.0, w)) + 0.05 * c + 0.035 * d + 0.03 * e;
  // soft hollows with a lit and a shaded side
  float h = NQ(p - vec2(0.8, 1.0), 8.0, 7.0) - NQ(p + vec2(0.8, 1.0), 8.0, 7.0);
  s *= 1.0 + 0.11 * h * (1.0 - 0.5 * calm);
  float gd = smoothstep(-0.05, 0.5, NQ(p, 16.0, 8.0) + 0.5 * c);
  vec4 g1 = bitsP(p, 80.0, 0.50, 0.14, 0.32, 9.0);
  float gk = gd * mood.y;
  s *= 1.0 - 0.13 * g1.z * gk; s = mix(s, chip(g1.w) * (0.72 + 0.28 * g1.y) * mix(vec3(1.0), cSand, 0.35), g1.x * gk * 0.75);
  vec4 g2 = bitsP(p, 24.0, 0.20 * mood.z, 0.07, 0.17, 10.0);
  s *= 1.0 - 0.22 * g2.z; s = mix(s, chip(g2.w) * (0.78 + 0.30 * g2.y), g2.x * 0.92);
  return s;
}
vec4 effect(vec4 col, Image t, vec2 u, vec2 s) { return vec4(clamp(sandF(wp, 0.0), 0.0, 1.0), 1.0); }
]]
end
function M.grass()
  local _, k = kit()
  return HEAD .. k .. PER .. ROCK .. [[
// short coast GRASS
vec3 grassF(HP vec2 p) {
  float a = NQ(p, 32.0, 11.0), b = NQ(p, 16.0, 12.0), c = NQ(p, 8.0, 13.0), d = NQ(p, 4.0, 14.0);
  float bl = gn(p / vec2(0.8, 2.0), vec2(160.0, 64.0), 15.0), b2 = gn(p / vec2(1.0, 4.0), vec2(128.0, 32.0), 16.0);
  vec3 g = mix(cGrass, cGrass2, smoothstep(-0.45, 0.5, a + 0.6 * b + 0.3 * c));
  g *= 0.97 + 0.20 * bl + 0.13 * b2 + 0.09 * d + 0.07 * c;
  // clumps: a lit top, a dark side
  float h = NQ(p - vec2(0.7, 1.1), 8.0, 17.0) - NQ(p + vec2(0.7, 1.1), 8.0, 17.0);
  g *= 1.0 + 0.20 * h;
  vec4 f = bitsP(p, 24.0, 0.05, 0.05, 0.10, 18.0);
  return mix(g, f.w < 0.5 ? vec3(0.96, 0.95, 0.88) : vec3(0.95, 0.80, 0.35), f.x * 0.9);
}
vec3 woodF(HP vec2 p) { // four boards along x, 8 u each, 64 u round
  float r = floor(p.y / 8.0), y = p.y - r * 8.0; vec4 k = R(vec2(mod(r, 4.0), 3.0), 61.0);
  float gr = gn(vec2(p.x / 8.0, p.y * 2.0), vec2(8.0, 64.0), 62.0), g2 = gn(vec2(p.x / 4.0, p.y * 4.0), vec2(16.0, 128.0), 63.0);
  return cWood * (0.88 + 0.22 * k.x + 0.16 * gr + 0.12 * g2) * (1.0 - 0.55 * (1.0 - smoothstep(0.1, 0.6, min(y, 8.0 - y))));
}
vec4 effect(vec4 col, Image t, vec2 u, vec2 s) {
  vec3 c;
  if (col.r < 0.5) c = grassF(wp);
  else if (col.r < 0.7) c = woodF(wp);
  else if (col.r < 0.9) c = rockF(wp);
  else c = mix(cGrass * 0.62, cGrass2 * 1.12, clamp(wp.y / 32.0, 0.0, 1.0)) * (0.94 + 0.12 * step(0.5, fract(wp.x / 16.0)));
  return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]
end
function M.ground()
  return HEAD .. [[
uniform Image fa;                   // worn way, stone way, shell way (signed, 14 u = 0.5), grass
uniform Image fb;                   // damp, rock, shade
uniform Image tSand, tGrass;        // the repeating sand and grass (128 u)
uniform HP vec4 box;
]] .. (kit()) .. PER .. ROCK .. [[
vec3 ground(HP vec2 p) {
  HP vec2 uv = (p - box.xy) * box.zw;
  float n9 = N(p, 9.0, 71.0), n3 = N(p, 3.0, 73.0), big = N(p, 60.0, 74.0), mid = N(p, 26.0, 75.0), sm = N(p, 11.0, 76.0), fine = N(p, 3.6, 77.0), tiny = N(p, 1.3, 78.0);
  HP vec2 w = p + vec2(n9, N(p, 9.0, 72.0)) * 3.0 + vec2(n3, N(p, 3.0, 79.0)) * 0.9;
  HP vec2 wu = (w - box.xy) * box.zw;
  vec4 A = Texel(fa, wu), B = Texel(fb, wu);
  float worn = A.r * 28.0 - 14.0, shell = A.b * 28.0 - 14.0, gr = A.a;
  float tr = 1.0 - smoothstep(-5.0, 3.5, worn);
  float shl = 1.0 - smoothstep(-2.0, 2.6, shell + 2.0 * sm);
  float calm = max(tr, max(shl, B.r));
  vec3 c = Texel(tSand, fract(p / PER)).rgb;
  c = mix(c, mix(cSand2, cSand, 0.62) * (1.0 + 0.04 * sm + 0.03 * fine), 0.6 * calm);
  // bare ROCK through the sand
  if (B.g > 0.01) {
    float rk = B.g + 0.45 * N(p, 14.0, 80.0) * step(0.02, B.g) + 0.12 * fine;
    float rm = smoothstep(0.42, 0.60, rk);
    vec3 rc = rockF(p) * (1.0 + 0.25 * (N(p - vec2(1.4, 1.8), 11.0, 81.0) - N(p + vec2(1.4, 1.8), 11.0, 81.0)));
    c *= 1.0 - 0.25 * smoothstep(0.30, 0.45, rk) * (1.0 - rm);
    c = mix(c, rc, rm * 0.95);
  }
  // GRASS: from a few blades to a turf, its rim ragged and a little dark
  if (gr > 0.004) {
    float gv = gr * 1.5 - 0.25 + (0.55 * sm + 0.35 * mid + 0.22 * fine) * smoothstep(1.0, 0.8, gr) - 1.3 * max(tr * 0.75, max(shl, B.g));
    float ga = gr > 0.996 && max(tr, max(shl, B.g)) < 0.003 ? 1.0 : smoothstep(0.30, 0.55, gv + 0.16 * tiny);
    c *= 1.0 - 0.20 * smoothstep(0.05, 0.40, gv) * (1.0 - ga);
    c = mix(c, Texel(tGrass, fract(p / PER)).rgb, ga);
  }
  // a WORN WAY: the sand pressed flat by feet, a little darker, a loose pale rim, dimples
  if (worn < 12.0) {
    float dm = N(p, 3.2, 82.0);
    vec3 wc = cWorn * (0.98 + 0.05 * sm + 0.05 * fine + 0.03 * tiny + 0.06 * (N(p - 0.6, 3.2, 82.0) - N(p + 0.6, 3.2, 82.0)));
    c = mix(c, wc, tr * (0.80 + 0.15 * dm));
    c *= 1.0 + 0.07 * smoothstep(6.5, 3.5, worn) * smoothstep(-0.5, 2.5, worn);
  }
  // a SHELL WAY: crushed shell, dense in the middle, single pieces out in the sand
  if (shell < 13.0) {
    vec4 s1 = bitsP(p, 104.0, 0.93, 0.26, 0.48, 83.0), s2 = bitsP(p, 44.0, 0.30, 0.14, 0.32, 84.0);
    vec3 sc = mix(cShell * 0.93, cSand, 0.20) * (0.98 + 0.06 * sm + 0.05 * fine);
    sc *= 1.0 - 0.20 * s1.z; sc = mix(sc, mix(chip(s1.w * 0.93), vec3(1.0, 0.97, 0.91), 0.45) * cShell * (0.86 + 0.28 * s1.y), s1.x * 0.80);
    c = mix(c, sc, shl * 0.92);
    float far = smoothstep(9.0, -4.0, shell + 3.0 * n9);
    float on = step(fract(s2.w * 7.31), far * 0.9);
    c *= 1.0 - 0.24 * s2.z * on; c = mix(c, chip(s2.w) * (0.80 + 0.30 * s2.y), s2.x * on * 0.95);
    c *= 1.0 - 0.08 * smoothstep(-3.0, 0.5, shell) * smoothstep(4.0, 0.5, shell);
  }
  // STONES: slabs of coral stone laid as steps in the sand, room between them
  {
    HP vec2 sz = vec2(8.6, 6.8); HP vec2 cw; vec4 id;
    HP vec2 q = p + vec2(N(p, 12.0, 85.0), N(p, 12.0, 86.0)) * 1.5; q = vec2(q.x * 0.924 + q.y * 0.383, q.y * 0.924 - q.x * 0.383) / sz;
    vec3 bd = cells(q, 0.78, 87.0, cw, id);
    HP vec2 cp = cw * sz; cp = vec2(cp.x * 0.924 - cp.y * 0.383, cp.y * 0.924 + cp.x * 0.383);
    float pd = Texel(fa, (cp - box.xy) * box.zw).g * 28.0 - 14.0;
    float here = pd + (id.x - 0.5) * 5.0 < 0.5 ? 1.0 : (pd < 9.0 && id.y < 0.13 ? 1.0 : 0.0);
    if (id.z > 0.90) here = 0.0;
    if (here > 0.5) {
      float e = bd.z * 6.8 + 0.30 * fine + 0.20 * tiny, jw = 0.75 + 0.55 * id.w;
      float st = smoothstep(jw, jw + 0.45, e);
      vec3 sc = mix(cStone, cStone2, smoothstep(0.35, 0.95, id.y)) * (0.88 + 0.20 * id.w);
      float pit = smoothstep(0.20, 0.42, N(p, 1.7, 88.0) + 0.3 * fine);
      sc *= (1.0 + 0.08 * sm + 0.06 * fine + 0.04 * tiny) * (1.0 - 0.20 * pit);
      float tilt = dot(bd.xy, vec2(-0.55, -0.83));
      sc *= 1.0 + 0.17 * tilt * (1.0 - smoothstep(jw + 0.2, jw + 1.5, e));
      sc = mix(sc, cMoss, 0.45 * smoothstep(0.1, 0.6, N(p, 8.0, 89.0) + 0.5 * gr) * (1.0 - smoothstep(jw + 0.4, jw + 2.4, e)));
      float drift = smoothstep(0.12, 0.45, N(p, 13.0, 90.0) + 0.3 * fine);
      c *= 1.0 - 0.38 * (1.0 - smoothstep(0.0, 0.9, abs(e - jw)));
      c = mix(c, mix(sc, c, drift * 0.55), st);
    }
  }
  // DAMP: firm dark sand; SHADE at the foot of things
  c = mix(c, c * cDamp, smoothstep(0.10, 0.75, B.r + 0.22 * sm * step(0.02, B.r)));
  c *= 1.0 - 0.34 * B.b;
  return c;
}
vec4 effect(vec4 col, Image t, vec2 u, vec2 s) {
  vec4 g = R(mod(floor(wp * 4.0), 512.0), 50.0);
  return vec4(clamp(ground(wp) * (1.0 + 0.03 * (g.x - 0.5)), 0.0, 1.0), 1.0);
}
]]
end

-- the small things: aL = the place inside it (u), its half sizes; aK = kind, seed 0 .. 1, the place in the world
M.BITS_V = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
varying HP vec4 vL; varying HP vec4 vK;
attribute vec4 aL; attribute vec4 aK;
vec4 position(mat4 tp, vec4 vp) { vL = aL; vK = aK; return tp * vp; }
]]
function M.bits()
  local F = require("src.colosseum.plus.ground.GroundPaint").FRAG
  local a, b = F:find("const float TAU", 1, true), F:find("// cells:", 1, true)
  return [[
#define HP LOVE_HIGHP_OR_MEDIUMP
varying HP vec4 vL; varying HP vec4 vK;
uniform HP Image rnd;
uniform vec3 cWood, cSand, cWeed;
]] .. F:sub(a, b - 1) .. [[
vec4 over(vec4 a, vec3 c, float k) { float o = k + a.a * (1.0 - k); return vec4((c * k + a.rgb * a.a * (1.0 - k)) / max(o, 0.001), o); }
vec4 effect(vec4 col, Image t, vec2 u, vec2 s) {
  HP vec2 p = vL.xy, h = vL.zw, w = vK.zw; float k = vK.x, sd = vK.y;
  vec4 o = vec4(0.0);
  vec2 lit = vec2(0.35, 0.45);
  if (k < 0.5) { // a BOARD, grey with weather; sand has blown over its ends
    vec2 d = abs(p) - h; float in0 = smoothstep(0.0, 0.22, -max(d.x, d.y));
    float sh = 1.0 - smoothstep(-0.4, 0.8, max(d.x, d.y));
    o = over(o, vec3(0.16, 0.12, 0.09), sh * 0.55);
    float g1 = gn(vec2(p.x * 0.20, p.y * 2.4) + 90.0 + sd * 77.0, vec2(0.0), 42.0), g2 = gn(vec2(p.x * 0.45, p.y * 5.0) + 60.0 + sd * 91.0, vec2(0.0), 43.0);
    vec3 c = cWood * (0.80 + 0.36 * fract(sd * 7.7) + 0.17 * g1 + 0.10 * g2);
    c *= mix(vec3(1.0), vec3(1.07, 0.98, 0.86), fract(sd * 13.3));
    c *= 1.0 - 0.22 * smoothstep(0.38, 0.55, g1 + 0.3 * g2);                      // splits
    float ey = h.y - abs(p.y); c *= 1.0 + 0.14 * (1.0 - smoothstep(0.1, 0.7, p.y + h.y)) - 0.40 * (1.0 - smoothstep(0.0, 0.35, ey));
    float na = length(vec2(abs(p.x) - h.x * 0.80, abs(p.y) - h.y * 0.45)); c *= 1.0 - 0.65 * (1.0 - smoothstep(0.16, 0.32, na));
    o = over(o, c, in0);
    float dr = smoothstep(0.10, 0.42, N(w, 13.0, 44.0) + 0.35 * N(w, 4.0, 45.0) + 0.42 * smoothstep(h.x - 4.0, h.x, abs(p.x)) - 0.30);
    o.a *= 1.0 - 0.92 * dr * col.a; o.a = min(o.a, 1.0);
  } else if (k < 1.5) { // a PRINT
    float a = length((p - vec2(-0.05, 0.0)) / vec2(1.1, 0.62)), b2 = length((p - vec2(0.12, 0.16)) / vec2(1.45, 0.85));
    o = over(o, cSand * 1.12, (1.0 - smoothstep(0.75, 1.0, b2)) * 0.28);
    o = over(o, cSand * vec3(0.55, 0.50, 0.45), (1.0 - smoothstep(0.55, 1.0, a)) * 0.42);
    o.a *= col.a;
  } else if (k < 2.5) { // a SHELL: a fan with ribs, or a coil
    float r = h.x * 0.8; float an = atan(p.y, p.x + 0.0001), l = length(p);
    float rim = r * (0.92 + 0.08 * cos(an * 9.0)) * (p.x < 0.0 ? 1.0 - 0.45 * smoothstep(0.3, 1.0, abs(p.y) / r) : 1.0);
    float m = 1.0 - smoothstep(rim - 0.25, rim, l);
    o = over(o, vec3(0.25, 0.18, 0.12), (1.0 - smoothstep(r * 0.7, r * 1.15, length(p - lit * r * 0.5))) * 0.45);
    float rib = 0.5 + 0.5 * cos(atan(p.y, p.x + r) * 16.0);
    vec3 c = mix(vec3(0.97, 0.93, 0.86), sd < 0.4 ? vec3(0.93, 0.68, 0.58) : (sd < 0.7 ? vec3(0.78, 0.66, 0.74) : vec3(0.90, 0.76, 0.50)), 0.35 + 0.4 * smoothstep(0.3, 1.0, l / r));
    o = over(o, c * (0.82 + 0.24 * rib - 0.12 * dot(p, lit) / r), m);
  } else if (k < 3.5) { // a STARFISH
    float r = h.x * 0.9, l = length(p), an = atan(p.y, p.x + 0.0001) + sd * TAU;
    float sp = abs(mod(an / TAU * 5.0, 1.0) - 0.5) * 2.0; float rim = r * mix(0.34, 1.0, pow(sp, 2.4));
    o = over(o, vec3(0.25, 0.18, 0.12), (1.0 - smoothstep(rim * 0.8, rim * 1.25, length(p - lit * 0.6))) * 0.45);
    float dots = 0.5 + 0.5 * cos(l * 5.0);
    o = over(o, mix(vec3(0.86, 0.42, 0.24), vec3(0.95, 0.66, 0.40), 0.6 * sp * dots) * (1.0 - 0.10 * dot(p, lit) / r), 1.0 - smoothstep(rim - 0.3, rim, l));
  } else if (k < 4.5) { // WEED the tide left: ragged strands and clumps in a band
    float e = 1.0 - smoothstep(0.55, 1.0, length(p / h));
    float n = N(w, 5.5, 46.0) + 0.5 * N(w, 2.2, 47.0);
    float str = 1.0 - smoothstep(0.05, 0.16, abs(gn(vec2(p.x * 0.30, p.y * 1.1) + 40.0 + sd * 50.0, vec2(0.0), 48.0) + 0.25 * N(w, 2.0, 49.0)));
    float m = smoothstep(0.60, 0.80, e * 0.70 + 0.65 * n), ss = str * smoothstep(0.10, 0.5, e + 0.4 * n);
    float mm = max(m, ss * 0.85);
    o = over(o, vec3(0.20, 0.15, 0.10), smoothstep(0.30, 0.65, e * 0.75 + 0.50 * n) * 0.22);
    o = over(o, cWeed * (0.70 + 0.75 * smoothstep(-0.4, 0.5, N(w, 1.6, 51.0)) + 0.30 * str), mm * 0.88);
  } else if (k < 5.5) { // a NET spread on the sand
    float e = 1.0 - smoothstep(0.72, 0.90, length(p / h) + 0.16 * N(w, 9.0, 52.0));
    vec2 q = p + vec2(N(w, 8.0, 53.0), N(w, 8.0, 54.0)) * 1.8; q = vec2(q.x + q.y, q.x - q.y) / 3.4;
    vec2 f = abs(fract(q) - 0.5); float ln = min(0.5 - f.x, 0.5 - f.y) * 3.4; // to the nearest cord
    float cd = 1.0 - smoothstep(0.14, 0.36, ln), kn = 1.0 - smoothstep(0.25, 0.55, length(0.5 - f) * 3.4);
    vec2 q2 = p + lit * 1.0 + vec2(N(w, 8.0, 53.0), N(w, 8.0, 54.0)) * 1.8;
    o = over(o, vec3(0.22, 0.17, 0.12), e * 0.16);
    o = over(o, mix(vec3(0.33, 0.44, 0.42), vec3(0.62, 0.60, 0.48), fract(sd * 3.0)) * (0.85 + 0.3 * kn), max(cd, kn) * e * 0.85);
    float rl = length(p / h) + 0.16 * N(w, 9.0, 52.0); // the head rope and its corks
    float rp = 1.0 - smoothstep(0.012, 0.035, abs(rl - 0.82));
    o = over(o, vec3(0.62, 0.52, 0.36), rp);
    float cr = step(0.62, fract(atan(p.y / h.y, p.x / h.x) / TAU * 18.0)) * (1.0 - smoothstep(0.04, 0.065, abs(rl - 0.82)));
    o = over(o, vec3(0.78, 0.44, 0.26), cr);
  } else if (k < 6.5) { // a washed-up STICK
    float y = p.y - 0.35 * h.y * sin(p.x / h.x * 2.4 + sd * 6.0); float th = h.y * 0.42 * (1.0 - 0.55 * abs(p.x) / h.x);
    float en = 1.0 - smoothstep(h.x - 0.6, h.x, abs(p.x));
    o = over(o, vec3(0.20, 0.15, 0.10), (1.0 - smoothstep(th * 0.5, th + 0.7, abs(y - 0.45))) * en * 0.5);
    o = over(o, cWood * (1.12 - 0.30 * y / max(th, 0.1) + 0.22 * gn(vec2(p.x * 0.3, p.y * 3.0) + 30.0 + sd * 40.0, vec2(0.0), 55.0)), (1.0 - smoothstep(th - 0.2, th, abs(y))) * en);
  } else if (k < 7.5) { // the groove a KEEL left: two pushed-up ridges, a trough
    float en = 1.0 - smoothstep(h.x * 0.55, h.x, abs(p.x)), y = p.y + 0.8 * N(w, 14.0, 56.0), q = y / h.y;
    float d = 1.0 - smoothstep(0.10, 0.55, abs(q)), r1 = 1.0 - smoothstep(0.0, 0.26, abs(abs(q) - 0.70));
    o = over(o, cSand * vec3(0.72, 0.68, 0.62), d * 0.62 * en); o = over(o, cSand * 1.10, r1 * 0.50 * en);
  } else { // a soft pool of light or dark (dunes' lee, trampled spots): sd < 0.5 dark
    float e = 1.0 - smoothstep(0.2, 1.0, length(p / h) + 0.25 * N(w, 12.0, 57.0));
    o = vec4(sd < 0.5 ? cSand * vec3(0.62, 0.57, 0.50) : cSand * 1.15, e * 0.5 * col.a);
  }
  return o;
}
]]
end

return M
