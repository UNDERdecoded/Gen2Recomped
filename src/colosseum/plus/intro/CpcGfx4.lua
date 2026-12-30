-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Original code. -- cpworld4
--
-- THE MONTAGE'S REFLECTIVE LIT SHADER (CPLUS-WORLD-4, 2026-12-26). USER: "Some landscapes still loook low poly and ice and
-- other things that should have reflections don't". The post-credits montage's place meshes (CpcWorld) are drawn through this
-- shader instead of the shared CpiGfx LIT (which the intro keeps, unchanged). Same lighting as LIT (sun + sky ambient + 4
-- point lights + fog) plus a material model read from the vertex colour's alpha:
--   alpha >= 0         emissive (as in LIT; 0 = plain matte surface, exactly LIT's look)
--   alpha in (-0.5, 0) dielectric gloss = -2 * alpha  (ice, wet rock, obsidian, glass, crystals, snow sheen)
--   alpha in [-1, -0.5] metal, gloss = (-alpha - 0.5) * 2 (hulls, containers, vault gear: tinted reflections)
-- Glossy surfaces get Schlick Fresnel, a roughness-scaled sun highlight and an ENVIRONMENT REFLECTION from the shot's own sky
-- (zenith / horizon / ground gradient + the sun disc) - no textures, no extra passes. waterMode = 1 (the place's water sheet):
-- animated ripple normals, sun glints, Fresnel opacity. hq = 0 (the low / phone preset): the ripple octaves and the sharp lobe
-- drop out - a cheap env-gradient Fresnel only. CpcWorld.LAND4 = false (or a compile failure) -> the old CpiGfx LIT draw.
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local M = {}
M.ON = true
M.stats = { draws = 0, fails = 0, err = nil }

M.SRC = [[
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
uniform vec3 pPos[4]; uniform vec3 pCol[4]; uniform vec3 tint;
uniform vec3 zenith; uniform vec3 horizon; uniform float time; uniform float hq; uniform float waterMode; uniform float reflK; uniform float fallMode;
uniform Image reflTex; uniform float reflOn; uniform float reflY; uniform float reflBand; uniform float reflMin; uniform float reflFlipV; uniform float clipY; uniform float reflDbg; uniform float iceMode; // cpworld5
vec3 envAt(vec3 r, vec3 L) {
  vec3 sky = r.y > 0.0 ? mix(horizon, zenith, pow(clamp(r.y, 0.0, 1.0), 0.55)) : mix(horizon, ambBot * 0.7, clamp(-r.y * 2.5, 0.0, 1.0));
  return sky;
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  if (vW.y < clipY) discard; // cpworld5: (the reflection pass draws only what stands above the plane)
  vec3 n = normalize(vN);
  vec3 v = normalize(eye - vW);
  if (dot(n, v) < 0.0) n = -n;
  vec3 base = vC.rgb * tint;
  float em = max(vC.a, 0.0) * emitMul;
  float code = max(-vC.a, 0.0);
  float metal = step(0.5, code);
  float gloss = metal > 0.5 ? (code - 0.5) * 2.0 : code * 2.0;
  float dist = length(eye - vW);
  float fallA = 1.0;
  if (fallMode > 0.5) { // the grove waterfall: streaks scrolling down the sheet, foam where the vertex colour is white
    gloss = 0.55;
    float hx = vW.z * 0.9 + vW.x * 0.25;
    float s1 = sin(hx * 1.3 + sin(hx * 0.31) * 2.0) * 0.5 + 0.5;
    float s2 = sin(hx * 3.1 + 1.7) * 0.5 + 0.5;
    float mv = fract(vW.y * 0.035 + time * 1.5 + s1 * 0.6);
    float mv2 = fract(vW.y * 0.08 + time * 2.4 + s2 * 0.9);
    float st = smoothstep(0.0, 0.2, mv) * (1.0 - smoothstep(0.4, 1.0, mv));
    float st2 = smoothstep(0.0, 0.15, mv2) * (1.0 - smoothstep(0.3, 0.8, mv2));
    float foam = smoothstep(0.75, 0.95, base.r);
    // cpworld5: deeper water between brighter ropes of falling white water (it read as a pale slab)
    float rope = smoothstep(0.35, 0.9, s1) * st + 0.6 * smoothstep(0.5, 1.0, s2) * st2;
    base = mix(vec3(0.1, 0.24, 0.27), vec3(0.94, 0.98, 1.0), clamp(0.1 + 0.95 * rope + foam, 0.0, 1.0));
    em = max(em, 0.06 + 0.3 * rope + 0.2 * foam);
    fallA = clamp(0.3 + 0.65 * rope + foam, 0.0, 1.0);
  }
  if (waterMode > 0.5) {
    gloss = 0.94;
    vec2 p = vW.xz;
    float t = time;
    vec2 g = vec2(cos(p.x * 0.045 + p.y * 0.021 + t * 1.1), cos(p.y * 0.052 - p.x * 0.017 + t * 0.9)) * 0.11;
    g += vec2(cos(p.x * 0.13 - p.y * 0.07 - t * 1.7), cos(p.y * 0.11 + p.x * 0.09 + t * 1.5)) * 0.06;
    if (hq > 0.5) {
      g += vec2(cos(p.x * 0.31 + p.y * 0.23 + t * 2.6), cos(p.y * 0.37 - p.x * 0.19 - t * 2.3)) * 0.035;
      g += vec2(cos(p.x * 0.77 - p.y * 0.61 + t * 3.9), cos(p.y * 0.83 + p.x * 0.53 + t * 3.4)) * 0.018;
    }
    g *= clamp(160.0 / (dist + 40.0), 0.25, 1.0); // far water calms (no shimmer moire)
    n = normalize(vec3(-g.x, 1.0, -g.y));
  }
  vec3 L = -sunDir;
  float d = max(dot(n, L), 0.0);
  vec3 amb = mix(ambBot, ambTop, n.y * 0.5 + 0.5);
  vec3 h = normalize(v + L);
  vec3 pl = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec3 dl = pPos[i] - vW; float dd = dot(dl, dl);
    vec3 ln = dl * inversesqrt(max(dd, 0.0001));
    float att = 1.0 / (1.0 + dd * 0.00035);
    pl += pCol[i] * (max(dot(n, ln), 0.0) * att + pow(max(dot(n, normalize(v + ln)), 0.0), 32.0 + gloss * 96.0) * att * (0.5 + gloss));
  }
  float nv = max(dot(n, v), 0.0);
  float fr = pow(1.0 - nv, 3.0);
  // the matte path: exactly LIT's
  float sp = pow(max(dot(n, h), 0.0), 48.0) * 0.55;
  vec3 col = base * (amb + sunCol * d + pl) + sunCol * sp + ambTop * fr * 0.22;
  if (gloss > 0.001) {
    vec3 r = reflect(-v, n);
    vec3 env = envAt(r, L);
    float shin = mix(24.0, hq > 0.5 ? 1400.0 : 220.0, gloss);
    vec3 sunR = sunCol * pow(max(dot(r, L), 0.0), shin) * mix(1.5, hq > 0.5 ? 14.0 : 4.0, gloss);
    vec3 F0 = metal > 0.5 ? clamp(base * 1.6, 0.0, 1.0) : vec3(0.04);
    vec3 F = F0 + (max(vec3(gloss * gloss), F0) - F0) * pow(1.0 - nv, 5.0); // rough surfaces don't turn to mirrors at grazing angles
    float raG = 0.0;
    if (reflOn > 0.5) { // cpworld5: the PLANAR REFLECTION (the scene mirrored about the place's water / ice plane, low-res, blurred by roughness)
      vec2 suv = sc / love_ScreenSize.xy;
      if (reflFlipV > 0.5) suv.y = 1.0 - suv.y;
      float flatK = waterMode > 0.5 ? 1.0 : smoothstep(0.62, 0.95, n.y);
      float nearK = 1.0 - smoothstep(reflBand * 0.4, reflBand, abs(vW.y - reflY));
      float wR = flatK * nearK;
      if (wR > 0.002) {
        vec2 off = n.xz * (waterMode > 0.5 ? 0.05 : 0.015);
        float br = (1.0 - gloss) * 0.014 + 0.0012;
        vec4 rc = Texel(reflTex, suv + off) * 0.36;
        rc += Texel(reflTex, suv + off + vec2(br, 0.0)) * 0.16; rc += Texel(reflTex, suv + off - vec2(br, 0.0)) * 0.16;
        rc += Texel(reflTex, suv + off + vec2(0.0, br * 1.8)) * 0.16; rc += Texel(reflTex, suv + off - vec2(0.0, br * 1.8)) * 0.16;
        float ra = clamp(rc.a, 0.0, 1.0) * wR;
        raG = ra * reflMin;
        if (reflDbg > 0.5) return vec4(rc.rgb + vec3(0.0, 0.0, 0.3 * wR), 1.0);
        env = mix(env, rc.rgb / max(rc.a, 0.001), ra);
        F = max(F, vec3(reflMin * ra)); // (ice / obsidian: a visible mirror even looking down at it)
      }
    }
    float k = max(gloss * reflK, min(1.0, raG * 2.2)); // cpworld5: (a planar mirror reads even on a mid-gloss ice floor)
    vec3 diffK = metal > 0.5 ? vec3(0.35) : vec3(1.0) - F * k;
    col = base * (amb + sunCol * d + pl) * diffK + (env * F + sunR * (metal > 0.5 ? F : vec3(1.0))) * k + sunCol * sp * (1.0 - k) + ambTop * fr * 0.22 * (1.0 - k);
  }
  if (iceMode > 0.5 && gloss > 0.12 && metal < 0.5 && base.b > base.r * 1.08 && dist < 900.0) { // cpworld5: ICE - cracks, trapped bubbles, a blue subsurface glow
    vec3 p = vW * 0.11;
    float c1 = abs(sin(p.x * 1.7 + sin(p.z * 1.3 + p.y * 0.7) * 2.1));
    float c2 = abs(sin(p.z * 2.3 - sin(p.x * 0.9 - p.y * 1.1) * 1.7 + 1.3));
    float crack = (1.0 - smoothstep(0.0, 0.035, c1)) * 0.7 + (1.0 - smoothstep(0.0, 0.025, c2)) * 0.5;
    vec3 q = floor(vW * 0.9);
    float hsh = fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
    vec3 fp = fract(vW * 0.9) - 0.5;
    float bub = (hsh > 0.965 && n.y > 0.85) ? (1.0 - smoothstep(0.03, 0.09, length(fp))) * 0.6 : 0.0;
    float fade = 1.0 - smoothstep(250.0, 900.0, dist);
    col += vec3(0.75, 0.9, 1.0) * crack * 0.22 * fade * (0.6 + 0.4 * d) + vec3(0.85, 0.95, 1.0) * bub * 0.35 * fade;
    // cpworld8: COARSE trapped bubbles (the fine ones above are sub-pixel from the beat cameras): 0.3-0.9 u bubbles seen
    // a little under the surface (two depths, parallax along the view ray), a bright rim + a soft core, on flat ice only
    if (n.y > 0.8 && dist < 450.0) {
      float bub8 = 0.0;
      for (int L8 = 0; L8 < 2; L8++) {
        float dep8 = 0.6 + float(L8) * 1.4;
        vec3 pp8 = vW - v * (dep8 / max(nv, 0.35));
        vec2 cc8 = pp8.xz / 5.0 + vec2(float(L8) * 17.3);
        vec2 ci8 = floor(cc8);
        float h1 = fract(sin(dot(ci8, vec2(127.1, 311.7))) * 43758.5453);
        float h2 = fract(sin(dot(ci8, vec2(269.5, 183.3))) * 43758.5453);
        if (h1 > 0.86) { // (sparse: a polka-dot field read as a pattern, not ice)
          vec2 ctr8 = ci8 + vec2(0.2 + 0.6 * h2, 0.2 + 0.6 * fract(h1 * 7.13));
          float rr8 = 0.06 + 0.11 * fract(h2 * 3.7);
          float dd8 = length(cc8 - ctr8);
          float rim8 = smoothstep(rr8 - 0.05, rr8, dd8) * (1.0 - smoothstep(rr8, rr8 + 0.025, dd8));
          float core8 = 1.0 - smoothstep(0.0, rr8, dd8);
          bub8 += (rim8 * 0.9 + core8 * 0.25) * (L8 == 0 ? 1.0 : 0.6);
        }
      }
      col += vec3(0.88, 0.96, 1.0) * bub8 * 0.26 * (1.0 - smoothstep(120.0, 450.0, dist));
    }
    col += base * vec3(0.12, 0.38, 0.62) * (0.35 + 0.65 * pow(1.0 - nv, 2.0)) * 0.35; // (light scattered inside the ice)
  }
  col = mix(col, base * 2.4, clamp(em, 0.0, 1.0));
  float f = 1.0 - exp(-fogDen * dist);
  col = mix(col, fogCol, clamp(f, 0.0, 1.0));
  float a = alphaMul * (1.0 + fr * 0.6 * (1.0 - alphaMul));
  if (waterMode > 0.5) a = mix(alphaMul, 1.0, clamp(0.08 + pow(1.0 - nv, 4.0), 0.0, 1.0));
  if (fallMode > 0.5) a = alphaMul * fallA;
  return vec4(col, a);
}
#endif
]]

local sh
local function shader()
  if sh == nil then
    local CS = require("src.render.ClipSpaceCompat")
    local ok, s = pcall(love.graphics.newShader, CS.shader(M.SRC))
    if not ok then M.stats.fails = M.stats.fails + 1; M.stats.err = tostring(s); print("cpworld4 shader: " .. tostring(s)); s = false end
    sh = s
  end
  return sh or nil
end
M.shader = shader
local function send(s, k, ...) pcall(s.send, s, k, ...) end -- (a compiler may strip a uniform the path never reads)

-- draw a place mesh through the reflective shader; S = the shot state (S.env carries vp / eye / sun after CpIntro's begin,
-- S.sky the gradient); opts.water = the water sheet. Falls back to R:lit (the shared LIT) when off or unavailable.
function M.draw(R, S, mesh, model, alpha, emit, opts)
  if not mesh then return end
  local env = S and S.env
  local s = M.ON and env and env.vp and love and love.graphics and shader()
  if not s then return R:lit(mesh, model, alpha, emit) end
  local g = love.graphics
  if opts and opts.fall and M.AGATE and not M._inRefl and R and R.pf then -- cpworld6: Agate's own waterfall material (CpcAgate) on the sheet
    local okA, done = pcall(M.agateFall, R, S, mesh, model, alpha)
    if okA and done then
      M.stats.draws = M.stats.draws + 1
      if M.extras[mesh] then pcall(M.fallExtras, R, S, M.extras[mesh]) end
      return
    elseif not okA then M.stats.err = "agate: " .. tostring(done); M.AGATE = false end
  end
  if not opts and M.worldOf[mesh] and not M._inRefl then local okR, eR = pcall(M.reflect, R, S, M.worldOf[mesh]); if not okR then M.stats.err = "refl: " .. tostring(eR); M.REFL = false end end -- cpworld5
  local rf = (not M._inRefl) and S._refl and S._reflFor == env.vp and S._refl or nil -- cpworld5: this frame's mirror (ground + water)
  local ok, e = pcall(function()
    g.setShader(s)
    Gfx.sendMat(s, "viewProj", env.vp)
    send(s, "flipY", env.flipY or -1)
    send(s, "sunDir", env.sunDir or { 0, -1, 0 }); send(s, "sunCol", env.sunCol or { 1, 1, 1 })
    send(s, "ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); send(s, "ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
    send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "fogCol", env.fogCol or { 0, 0, 0 }); send(s, "fogDen", env.fogDen or 0)
    local pp, pc = {}, {}
    for i = 1, 4 do local p = env.points and env.points[i]; pp[i] = p and p[1] or { 0, -9999, 0 }; pc[i] = p and p[2] or { 0, 0, 0 } end
    send(s, "pPos", unpack(pp)); send(s, "pCol", unpack(pc))
    local sky = S.sky or {}
    local hz = sky.horizon or env.fogCol or { 0.6, 0.65, 0.7 }
    send(s, "zenith", sky.zenith or env.ambTop or { 0.3, 0.4, 0.6 }); send(s, "horizon", hz)
    send(s, "time", S.T or (love.timer and love.timer.getTime() % 1000) or 0)
    send(s, "hq", (R and R.low) and 0 or 1)
    send(s, "waterMode", (opts and opts.water) and 1 or 0)
    send(s, "fallMode", (opts and opts.fall) and 1 or 0)
    send(s, "reflK", (opts and opts.k) or 1)
    Gfx.sendMat(s, "model", model or Gfx.IDENT)
    send(s, "alphaMul", alpha or 1); send(s, "emitMul", emit or 1); send(s, "tint", { 1, 1, 1 })
    send(s, "clipY", env.clipY or -1e9) -- cpworld5
    local wo = M.worldOf[mesh]; send(s, "iceMode", (wo and wo.refl and M.ICE[wo.refl.id]) and 1 or 0) -- cpworld5; cpworld6: on low too (USER: "Ship the game with next gen on even for phones")
    if rf then send(s, "reflOn", 1); send(s, "reflTex", rf.tex); send(s, "reflY", rf.y); send(s, "reflBand", rf.band); send(s, "reflMin", rf.min); send(s, "reflFlipV", M.FLIPV and 1 or 0); send(s, "reflDbg", M.DBG and 1 or 0)
    else send(s, "reflOn", 0) end
    g.draw(mesh)
  end)
  if R and R.litSh then g.setShader(R.litSh) else g.setShader() end
  if not ok then M.stats.err = tostring(e); M.ON = false; return R:lit(mesh, model, alpha, emit) end
  M.stats.draws = M.stats.draws + 1
  if opts and opts.fall and M.extras[mesh] then pcall(M.fallExtras, R, S, M.extras[mesh]) end -- cpworld5: god rays + rainbow + the falls' sound
end

-- ==== cpworld6: AGATE'S WATERFALL MATERIAL ON THE GROVE FALL =======================================================
-- (USER 2026-12-27: "The waterfall needs work should look like the ones in agate"). Two passes over the fall sheet, as Agate Village's
-- room draws its falls (CpcAgate reads the material from the player's cache): 1. the translucent blue underlay (alpha blend);
-- 2. base map x extra layer of the disc's ripple texture, both scrolled by the room's own tracks at the room clock, ADDED at the
-- material's alpha. UVs come from the sheet's frame (across the lip / down from the top, CpcLand4.FALL), one tile = Agate's measured
-- tile x CpcAgate.SCALE. Lit by the shot's ambient + sun (the grove is darker than Agate's noon) and fogged; the white foam rows
-- (vertex colour) churn brighter. Without the cache (or M.AGATE = false) the procedural fallMode draw stays.
M.AGATE = true
M.AGATE_SRC = [[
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
uniform Image baseTex; uniform Image layTex;
uniform vec4 offs; uniform vec4 offs2; uniform vec2 tile; uniform vec2 fo; uniform vec2 fr; uniform float topY;
uniform vec4 under; uniform float addK; uniform float pass; uniform float foamK;
uniform vec3 sunDir; uniform vec3 sunCol; uniform vec3 ambTop; uniform vec3 ambBot; uniform vec3 eye; uniform vec3 fogCol; uniform float fogDen; uniform float alphaMul;
vec4 effect(vec4 colour, Image tex, vec2 uv0, vec2 sc) {
  vec3 n = normalize(vN); vec3 v = normalize(eye - vW); if (dot(n, v) < 0.0) n = -n;
  float d = max(dot(n, -sunDir), 0.0);
  vec3 lt = clamp(mix(ambBot, ambTop, 0.65) * 1.25 + sunCol * d * 0.6, vec3(0.5), vec3(1.25));
  float dist = length(eye - vW);
  float fog = clamp(1.0 - exp(-fogDen * dist), 0.0, 1.0);
  float foam = smoothstep(0.75, 0.95, vC.r);
  vec2 uv = vec2(dot(vW.xz - fo, fr) / tile.x, (topY - vW.y) / tile.y);
  if (pass < 0.5) {
    vec3 c = mix(under.rgb * lt, fogCol, fog);
    return vec4(c, clamp(under.a * alphaMul * (1.0 + foam * 0.8), 0.0, 1.0));
  }
  vec3 t0 = Texel(baseTex, uv - offs.xy).rgb;
  vec3 t1 = Texel(layTex, uv * offs2.zw - offs2.xy).rgb;
  vec3 c = t0 * t1 * lt;
  c += foam * foamK * (t0 + t1) * 0.5 * lt;
  c *= 1.0 - fog;
  return vec4(c, addK * alphaMul);
}
#endif
]]
local ash
local function agateShader()
  if ash == nil then
    local CS = require("src.render.ClipSpaceCompat")
    local ok, s = pcall(love.graphics.newShader, CS.shader(M.AGATE_SRC))
    if not ok then M.stats.err = "agate shader: " .. tostring(s); print("cpworld6 shader: " .. tostring(s)); s = false end
    ash = s
  end
  return ash or nil
end
M.agateStats = { draws = 0, why = nil }
function M.agateFall(R, S, mesh, model, alpha)
  local env = S and S.env
  if not (M.ON and env and env.vp and love and love.graphics) then return false end
  local A = require("src.colosseum.plus.intro.CpcAgate")
  local L, why = A.look(R.pf)
  if not L then M.agateStats.why = why; return false end
  local s = agateShader()
  if not s then return false end
  local L4 = require("src.colosseum.plus.intro.CpcLand4")
  local F, fs = L4.FALL, L4.stats and L4.stats.fall
  local g = love.graphics
  local k = A.SCALE
  local o0u, o0v, o1u, o1v = A.offsets(L, S.T or 0)
  g.push("all")
  g.setShader(s)
  Gfx.sendMat(s, "viewProj", env.vp)
  send(s, "flipY", env.flipY or -1)
  Gfx.sendMat(s, "model", model or Gfx.IDENT)
  send(s, "sunDir", env.sunDir or { 0, -1, 0 }); send(s, "sunCol", env.sunCol or { 1, 1, 1 })
  send(s, "ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); send(s, "ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
  send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "fogCol", env.fogCol or { 0, 0, 0 }); send(s, "fogDen", env.fogDen or 0)
  send(s, "baseTex", L.base); send(s, "layTex", L.lay)
  send(s, "offs", { o0u, o0v, 0, 0 }); send(s, "offs2", { o1u, o1v, L.layScale[1], L.layScale[2] })
  send(s, "tile", { L.tile[1] * k, L.tile[2] * k })
  local lx, lz = F.lip and F.lip[1] or F.x, F.lip and F.lip[2] or F.z
  send(s, "fo", { lx, lz }); send(s, "fr", { -F.dir[2], F.dir[1] })
  send(s, "topY", (fs and fs.top) or 74)
  send(s, "under", L.under); send(s, "addK", L.addA); send(s, "foamK", 0.55)
  send(s, "alphaMul", math.min(1, (alpha or 1) / 0.9))
  g.setBlendMode("alpha", "alphamultiply"); send(s, "pass", 0); g.draw(mesh)
  g.setBlendMode("add", "alphamultiply"); send(s, "pass", 1); g.draw(mesh)
  g.pop()
  M.agateStats.draws = M.agateStats.draws + 1
  return true
end -- cpworld6

-- cpworld7: AGATE'S STREAM MATERIAL ON THE GROVE BROOK'S CASCADES (CpcLand4.waterfall -> out.fallEx.casc). The same two passes as
-- the falls (blue underlay, then the texture added), with Agate's stream texture (mat 12/17/18) alone on the additive pass (a 1 x 1
-- white layer), scrolled by its own track; each cascade has its own sheet frame (lip point, across direction, lip height).
local white7
M.STREAM_SCALE = 0.2 -- grove units per Agate unit on the small cascades (their drops are 1-5 u: a tile ~3 u across x ~44 u down, ~12 u/s)
function M.agateStream(R, S, casc)
  local env = S and S.env
  if not (M.ON and M.AGATE and not M._inRefl and env and env.vp and casc and #casc > 0 and R and R.pf and love and love.graphics) then return false end
  local A = require("src.colosseum.plus.intro.CpcAgate")
  local L = A.look(R.pf)
  local st = L and L.stream
  if not st then M.agateStats.streamWhy = L and "no stream material" or "no look"; return false end
  local s = agateShader()
  if not s then return false end
  if not white7 then local okW, id = pcall(love.image.newImageData, 1, 1); if okW then id:setPixel(0, 0, 1, 1, 1, 1); white7 = love.graphics.newImage(id) end end
  if not white7 then return false end
  local g = love.graphics
  local k = M.STREAM_SCALE
  local su, sv = A.streamOffsets(L, S.T or 0)
  g.push("all")
  g.setShader(s)
  Gfx.sendMat(s, "viewProj", env.vp)
  send(s, "flipY", env.flipY or -1)
  Gfx.sendMat(s, "model", Gfx.IDENT)
  send(s, "sunDir", env.sunDir or { 0, -1, 0 }); send(s, "sunCol", env.sunCol or { 1, 1, 1 })
  send(s, "ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); send(s, "ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
  send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "fogCol", env.fogCol or { 0, 0, 0 }); send(s, "fogDen", env.fogDen or 0)
  send(s, "baseTex", st.tex); send(s, "layTex", white7)
  send(s, "offs", { su, sv, 0, 0 }); send(s, "offs2", { 0, 0, 1, 1 })
  send(s, "tile", { st.tile[1] * k, st.tile[2] * k })
  local un = L.under or { 0.5, 0.7, 0.9, 0.3 }
  send(s, "under", { un[1], un[2], un[3], un[4] * 0.8 }); send(s, "addK", st.addA); send(s, "foamK", 0.3)
  send(s, "alphaMul", 1)
  for _, c in ipairs(casc) do
    send(s, "fo", c.fo); send(s, "fr", c.fr); send(s, "topY", c.top)
    g.setBlendMode("alpha", "alphamultiply"); send(s, "pass", 0); g.draw(c.mesh)
    g.setBlendMode("add", "alphamultiply"); send(s, "pass", 1); g.draw(c.mesh)
  end
  g.pop()
  M.agateStats.stream = (M.agateStats.stream or 0) + 1
  return true
end -- cpworld7

-- ==== cpworld5: PLANAR REFLECTIONS ==================================================================================
-- (USER: "...ice and other things that should have reflections don't"). Once a frame, before a reflective place's ground is
-- drawn, the scene is rendered MIRRORED about the place's plane (the sea / lake / pool surface, or the ice / obsidian / wet
-- rock stage) into a low-res canvas: the ground (clipped at the plane), its glow pieces, the trees and props (high preset)
-- and the actors (high preset). The ground and water shaders then sample it in screen space - rippled on water, blurred by
-- roughness on ice / rock, weighted to the flat faces near the plane - and fall back to the sky gradient elsewhere.
-- Low preset: off (the env-gradient Fresnel only; M.REFL_LOW = true turns it on at quarter res, ground only).
M.REFL = true
M.REFL_LOW = true -- cpworld6 (was false): the low / phone preset gets the cheap mirror - quarter res, ground + glow only (no trees /
-- actors: CpcBeat keeps its old actor mirror there, planarOn(low) = false), re-rendered every LOW_EVERY frames (the frames between
-- reuse the last mirror while the camera stays put; a cut or a fast move re-renders at once)
M.LOW_EVERY = 2
M.LOW_MOVE = 4 -- u of eye movement that forces a fresh low mirror
M.RES, M.RES_LOW = 0.5, 0.25
M.FLIPV = false
-- per place: plane = "water" (y 0) | "pool" (the grove pool) | "stage" (the stage height); band = how far from the plane a
-- face still mirrors; min = the reflection floor (ice: visible even looking down)
M.PLACES = {
  isles = { plane = "water", band = 3, min = 0.3 }, shoals = { plane = "water", band = 3, min = 0.3 }, mirrorlake = { plane = "water", band = 3, min = 0.42 },
  grove = { plane = "pool", band = 1.5, min = 0.3 },
  rime = { plane = "stage", band = 14, min = 0.42 }, icevault = { plane = "stage", band = 10, min = 0.5 },
  thunder = { plane = "stage", band = 8, min = 0.22 }, emberrim = { plane = "stage", band = 8, min = 0.24 }, caldera = { plane = "stage", band = 6, min = 0.16 },
}
M.worldOf = setmetatable({}, { __mode = "k" }) -- ground mesh -> world (CpcWorld.build registers)
M.ICE = { rime = true, icevault = true } -- the ice look (cracks, bubbles, subsurface) on these places' glossy blue faces (high preset)
function M.register(world, id, planeY)
  local P = M.PLACES[id]
  if not (P and world and world.ground and planeY) then return end
  world.refl = { y = planeY, band = P.band, min = P.min, id = id, plane = P.plane }
  M.worldOf[world.ground] = world
end
local rc, rd
function M.reflect(R, S, world)
  local env = S.env
  if S._reflFor == env.vp then return end
  S._reflFor, S._refl = env.vp, nil
  local W = world.refl
  if not (M.REFL and W and R and R.main) then return end
  if R.low and not M.REFL_LOW then return end
  if R.low and (M.LOW_EVERY or 1) > 1 then -- cpworld6: every other frame on low (reuse while the eye stays put)
    M._lowN = (M._lowN or 0) + 1
    local last, e = M._lowLast, env.eye
    if last and last.world == world and last.refl and e and M._lowN % M.LOW_EVERY ~= 0
      and (e[1] - last.eye[1]) ^ 2 + (e[2] - last.eye[2]) ^ 2 + (e[3] - last.eye[3]) ^ 2 < M.LOW_MOVE * M.LOW_MOVE then
      S._refl = last.refl
      M.stats.reflSkip = (M.stats.reflSkip or 0) + 1
      return
    end
  end
  local g = love.graphics
  local cw, ch = R.main:getDimensions()
  local res = R.low and M.RES_LOW or M.RES
  local rw, rh = math.max(32, math.floor(cw * res)), math.max(32, math.floor(ch * res))
  if not (rc and rc:getWidth() == rw and rc:getHeight() == rh) then
    if rc then pcall(rc.release, rc); pcall(rd.release, rd) end
    local fm = g.getCanvasFormats and g.getCanvasFormats() or {}
    rc = g.newCanvas(rw, rh); rc:setFilter("linear", "linear")
    rd = g.newCanvas(rw, rh, { format = fm.depth24 and "depth24" or "depth16" })
  end
  local Cam = require("src.colosseum.plus.intro.CpiCam")
  local h = (W.plane == "stage" and env.reflY) or W.y
  local Rm = { 1, 0, 0, 0, 0, -1, 0, 2 * h, 0, 0, 1, 0, 0, 0, 0, 1 }
  local vp0, eye0, clip0 = env.vp, env.eye, env.clipY
  local vpM = Cam.mul4(vp0, Rm)
  local eyeM = { eye0[1], 2 * h - eye0[2], eye0[3] }
  M._inRefl = true
  local t0 = love.timer.getTime()
  local okP, eP = pcall(function()
    g.push("all")
    g.setCanvas({ rc, depthstencil = rd })
    g.clear(0, 0, 0, 0, false, 1)
    g.setDepthMode("lequal", true); g.setMeshCullMode("none"); g.setBlendMode("alpha")
    env.vp, env.eye, env.clipY = vpM, eyeM, h - 0.4
    M.draw(R, S, world.ground)
    local lit = Gfx.beginLit(env)
    R.litSh = lit
    if world.glow then R:lit(world.glow, nil, 1, 0.9) end
    if not R.low then
      pcall(require("src.colosseum.plus.intro.CpcWorld").drawInst, R, world, S.T)
      local cam = S.cam
      if R.drawActor and cam and cam.eye and cam.at then
        local view = Cam.lookAt(cam.eye, cam.at, cam.roll)
        local viewM = Cam.mul4(view, Rm)
        for _, spec in ipairs(S.actors or {}) do
          if not spec.reflection and spec.pos and spec.pos[2] > h - 3 then
            local c = {}; for k2, v2 in pairs(spec) do c[k2] = v2 end
            c.reflection = true
            g.setShader(); pcall(R.drawActor, R, c, vpM, viewM)
          end
        end
      end
    end
    g.pop()
  end)
  env.vp, env.eye, env.clipY = vp0, eye0, clip0
  M._inRefl = false
  R.litSh = Gfx.beginLit(env)
  pcall(function() require("src.colosseum.plus.intro.CpcFoliage").resetFrame() end)
  M.stats.reflMs = (love.timer.getTime() - t0) * 1000
  if not okP then M.stats.err = "reflect: " .. tostring(eP); return end
  S._refl = { tex = rc, y = h, band = W.band, min = W.min }
  if R.low then M._lowLast = { world = world, refl = S._refl, eye = { eye0[1], eye0[2], eye0[3] } } end -- cpworld6
  M.lastTex = rc -- (harness: the mirror canvas)
  M.stats.refl = (M.stats.refl or 0) + 1
end
-- the actor mirror CpcBeat adds under water (spec.reflection) is not needed while the planar mirror runs
function M.planarOn(low) return M.ON and M.REFL and not low end -- cpworld6: (the low mirror is ground-only: the actors keep CpcBeat's mirror)

-- ==== cpworld5: the waterfall's extras (god rays, the mist rainbow, the sound) ====================================
M.extras = setmetatable({}, { __mode = "k" }) -- fall mesh -> { rays, bow, foot, bowC } (CpcWorld.build registers)
M.GLOW = [[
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
uniform float alphaMul; uniform vec3 eye; uniform float time; uniform float shimmer;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec3 v = normalize(eye - vW);
  float f = smoothstep(0.05, 0.55, abs(dot(normalize(vN), v))); // (a strip seen edge-on fades: no hard card lines)
  float s = 1.0 + shimmer * (0.25 * sin(vW.y * 0.08 + time * 0.7) + 0.15 * sin(vW.x * 0.11 - time * 0.43)); // dust drifting through the shafts
  return vec4(vC.rgb * alphaMul * f * s, 1.0);
}
#endif
]]
local glowSh
local function glowShader()
  if glowSh == nil then
    local ok, s = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(M.GLOW))
    if not ok then M.stats.err = "glow: " .. tostring(s); s = false end
    glowSh = s
  end
  return glowSh or nil
end
-- an additive glow mesh (vertex colour = brightness; black = nothing), depth-tested, no depth write
function M.drawGlow(R, S, mesh, alpha, shimmer)
  local env = S and S.env
  local s = env and env.vp and mesh and glowShader()
  if not s or (alpha or 0) <= 0.002 then return end
  local g = love.graphics
  g.push("all")
  g.setShader(s); g.setBlendMode("add"); g.setDepthMode("lequal", false)
  Gfx.sendMat(s, "viewProj", env.vp); send(s, "flipY", env.flipY or -1); Gfx.sendMat(s, "model", Gfx.IDENT)
  send(s, "alphaMul", alpha); send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "time", S.T or 0); send(s, "shimmer", shimmer or 0)
  g.draw(mesh)
  g.pop()
end
M.BOW_MAX = 0.9
function M.fallExtras(R, S, ex)
  local env = S.env or {}
  if ex.casc then local okC, eC = pcall(M.agateStream, R, S, ex.casc); if not okC then M.stats.err = "stream: " .. tostring(eC) end end -- cpworld7: the brook cascades
  if ex.rays then M.drawGlow(R, S, ex.rays, (R and R.low) and 0.7 or 1.0, 1) end
  if ex.bow and ex.bowC and env.eye then -- a real bow sits opposite the sun: bright when the light comes from behind the lens
    local sd = env.sunDir or { 0, -1, 0 }
    local dx, dy, dz = ex.bowC[1] - env.eye[1], ex.bowC[2] - env.eye[2], ex.bowC[3] - env.eye[3]
    local l = math.sqrt(dx * dx + dy * dy + dz * dz); if l < 1e-6 then l = 1 end
    local sl = math.sqrt(sd[1] ^ 2 + sd[3] ^ 2); if sl < 1e-6 then sl = 1 end
    local k = (dx * sd[1] + dz * sd[3]) / (l * sl) -- (horizontal: the sun's elevation alone would hide every bow at dusk)
    local a = math.max(0, math.min(1, (k + 0.2) / 0.6)) * M.BOW_MAX
    M.stats.bow = a
    if a > 0.01 then M.drawGlow(R, S, ex.bow, a, 0) end
  end
  if ex.foot and env.eye then pcall(function() require("src.colosseum.plus.intro.CpcSound").fall(ex.foot, env.eye) end) end
end

return M
