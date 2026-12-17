-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ROUND-7 LOOK OF THE NEXT-GEN MODE (graphics round 7).
--
-- Round 6 was "mostly subtle". This module is a text patch of the variant,
-- applied after GfxPbr6's (Gfx.variant), plus the per-frame / per-draw state:
--
--   * ATLAS KINDS (per texel): the room atlases mix materials (Phenac's brick
--     atlas also holds sand). Inside a stone / ground part each texel is
--     weighed as GROUND when its colour is sandy and the run-time height map
--     shows no grooves around it (the map's blurred mip): rough, no glint,
--     weaker groove normal. The rest of the atlas keeps its part's kind.
--   * RELIEF BOOST: the surface depth and the relief light's gain scaled
--     (stage floors and town ground show their relief at normal distance).
--   * WATER that reads as water: stronger ripple normals, Fresnel (the water
--     is more opaque and more reflective at grazing angles), DEPTH TINT from
--     the depth difference between the water and what lies under it (a copy
--     of the opaque depth taken at the first water draw of the frame: shallow
--     edges clear, deeper water darker and bluer), EDGE FOAM where that depth
--     difference is small (a moving cell pattern), a sun glint.
--   * ROOM PROBE reflections (GfxProbe7): metal, metal panels, glass, water
--     and glossy floors reflect a cube map of the room (the game's own
--     picture), looked up along the reflected view ray, parallax-corrected
--     against a sphere, blurred by roughness (mip). Screen-space reflections
--     still replace it where their ray hits something on screen.
--   * debug views ATLAS KIND, PROBE, WATER DEPTH.
--
-- Every anchor is optional (GfxLook7.status); nothing here reads the disc.
-- APPROXIMATIONS, plainly: kinds per texel are a colour + groove guess; the
-- water depth is a screen-space depth difference (only what is drawn before
-- the water); the probe is a static cube map (no people, refreshed on room
-- change / long walks); none of it is ray tracing.

local L7 = {}
L7.status = {}
L7.stats = { depthCopies = 0, probe = false }

L7.DECL = [[
// ---- graphics round 7 (GfxLook7): atlas kinds, water, room probe ----
uniform float ngLookOn;
uniform float ngAtlasOn;
uniform float ngWaterLook;
uniform Image ngWaterDepth;
uniform float ngWaterDepthOn;
uniform vec2 ngScreen;
uniform CubeImage ngProbe;
uniform float ngProbeOn;
uniform vec3 ngProbePos;
uniform float ngProbeR;
uniform mat4 ngViewToWorld;
uniform float ngProbeK;
uniform float ngGameCol; // round 8: GAME COLOURS (the game's own colour stays dominant)
float ngAtlasW = 0.0;
float ngWaterThick = -1.0;
vec3 ngProbeSeen = vec3(0.0);
vec3 ngProbeDir(vec3 d) { return vec3(d.x, -d.y, d.z); }

// the per-texel GROUND weight inside a stone / ground part: a sandy colour
// with no grooves nearby (the height map's blurred mip); returns the share of
// the groove normal kept
float ngLookAtlas(vec3 alb)
{
    ngAtlasW = 0.0;
    if (ngAtlasOn < 0.5 || ngMatOn < 0.5) { return 1.0; }
    if (ngKindIs(0.0) < 0.5 && ngKindIs(5.0) < 0.5) { return 1.0; }
    float mx = max(alb.r, max(alb.g, alb.b));
    float mn = min(alb.r, min(alb.g, alb.b));
    float d = mx - mn;
    float sat = mx > 0.001 ? d / mx : 0.0;
    float lum = dot(alb, vec3(0.299, 0.587, 0.114));
    float hue = 0.0;
    if (d > 1e-4) {
        if (mx == alb.r) { hue = 60.0 * mod((alb.g - alb.b) / d, 6.0); }
        else if (mx == alb.g) { hue = 60.0 * ((alb.b - alb.r) / d + 2.0); }
        else { hue = 60.0 * ((alb.r - alb.g) / d + 4.0); }
    }
    float sandy = smoothstep(14.0, 24.0, hue) * (1.0 - smoothstep(60.0, 72.0, hue))
        * smoothstep(0.10, 0.18, sat) * (1.0 - smoothstep(0.72, 0.85, sat))
        * smoothstep(0.30, 0.40, lum) * (1.0 - smoothstep(0.90, 0.97, lum));
    float dens = 0.5;
    if (ngSurfOn > 0.5) {
        float hb = Texel(ngSurfMap, ngSurfUV, 4.0).a;
        dens = clamp((1.0 - hb) * 7.0, 0.0, 1.0);
    }
    ngAtlasW = sandy * (1.0 - smoothstep(0.30, 0.65, dens));
    return 1.0 - 0.65 * ngAtlasW;
}

// the room probe along a view-space direction from view-space point P
vec3 ngProbeLook(vec3 P, vec3 R, float rough)
{
    vec3 Pw = (ngViewToWorld * vec4(P, 1.0)).xyz;
    vec3 Rw = normalize((ngViewToWorld * vec4(R, 0.0)).xyz);
    // parallax: where the ray leaves a sphere of radius ngProbeR around the probe
    vec3 o = Pw - ngProbePos;
    float b = dot(o, Rw);
    float c = dot(o, o) - ngProbeR * ngProbeR;
    float disc = b * b - c;
    vec3 dir = Rw;
    if (disc > 0.0) {
        float t = -b + sqrt(disc);
        if (t > 0.0) { dir = normalize(o + Rw * t); }
    }
    return Texel(ngProbe, ngProbeDir(dir), rough * 6.0).rgb;
}

// foam cells: a moving cellular pattern in texel space (no texture)
float ngFoamCells(vec2 p, float t)
{
    vec2 q = p * 0.18 + vec2(t * 0.11, -t * 0.07);
    vec2 i = floor(q);
    vec2 f = fract(q);
    float m = 1.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 g = vec2(float(x), float(y));
            vec2 h = fract(sin(vec2(dot(i + g, vec2(127.1, 311.7)), dot(i + g, vec2(269.5, 183.3)))) * 43758.5453);
            h = 0.5 + 0.4 * sin(t * 0.9 + 6.2831 * h);
            m = min(m, length(g + h - f));
        }
    }
    return m;
}

// the last word on a pixel: water (Fresnel, depth tint, foam), probe reflections, debug views
vec4 ngLookFinal(vec4 c, vec3 col, vec3 N, vec3 V, vec3 P, float gloss, float metal, float nearK)
{
    float alpha = c.a;
    if (ngLookOn < 0.5 || ngOn < 0.5) { return vec4(col, alpha); }
    // round 8: the pixel as lit before the round-7 look (the game's colour x the room's light) and
    // that light alone (lit / albedo): reflections are lit like the surface they are on (a dark
    // corner, the red alarm pulse), and the result keeps the game's hue
    vec3 col0 = col;
    float alpha0 = alpha;
    vec3 litK = clamp(col0 / max(c.rgb, vec3(0.04)), 0.0, 1.6);
    float gameK = ngGameCol;
    float ndv = clamp(dot(N, V), 0.0, 1.0);
    bool isWater = ngIsWater() > 0.5 && ngWaterLook > 0.5;
    float kRefl = 0.0;
    float rough = clamp(1.0 - gloss, 0.0, 1.0);
    if (ngMatOn > 0.5) {
        if (ngKindIs(1.0) > 0.5) { kRefl = 0.75; }
        else if (ngKindIs(8.0) > 0.5) { kRefl = mix(0.55, 0.3, gameK); }
        else if (ngKindIs(3.0) > 0.5) { kRefl = 0.6; }
        else if (ngKindIs(2.0) > 0.5) { kRefl = 1.0; }
        else if (ngKindIs(0.0) > 0.5 || ngKindIs(4.0) > 0.5) { kRefl = 0.25 * smoothstep(0.55, 0.9, gloss) * (1.0 - ngAtlasW); }
    } else {
        kRefl = 0.7 * metal;
    }
    float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
    // the depth below the water, measured along the surface normal (and how
    // fast it changes on screen: foam only where it runs out against an edge)
    float thick = -1.0;
    float thickW = 0.0;
    if (isWater && ngWaterLook > 1.5 && ngWaterDepthOn > 0.5) {
        float under = Texel(ngWaterDepth, love_PixelCoord / ngScreen).r;
        thick = max(under - (-P.z), 0.0) * max(dot(ngSurfNg, V), 0.15);
    }
    thickW = fwidth(thick);
    if (isWater) {
        ngWaterThick = thick;
        // falls and other steep water keep their painted look (no depth to measure)
        float hz = smoothstep(0.55, 0.85, dot(ngSurfNg, ngUpView));
        // Fresnel: more opaque at grazing angles
        float wf = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
        alpha = mix(alpha, 1.0, wf * 0.85 * hz);
        if (thick >= 0.0 && hz > 0.0) {
            // absorption (red goes first): shallow edges clear, depth dark blue-green
            vec3 absorb = exp(-thick * vec3(0.090, 0.040, 0.026));
            float deep = 1.0 - exp(-thick * 0.05);
            col = col * mix(vec3(1.0), absorb * 0.75 + 0.25, deep * hz * mix(1.0, 0.35, gameK));
            // GAME COLOURS: shallow water is never clearer than the game drew it (the bed showing
            // through washed the painted pattern out); depth only makes it more opaque
            float aShallow = mix(alpha * 0.45, alpha, gameK);
            alpha = mix(alpha, clamp(mix(aShallow, max(alpha, 0.92), deep), 0.0, 1.0), hz);
            // edge foam: where the water is shallow against a wall / rock / the rim
            if (ngWaterLook > 2.5) {
                float edge = (1.0 - smoothstep(0.0, 2.5, thick)) * smoothstep(0.12, 0.6, thickW) * hz;
                float cells = ngFoamCells(ngSurfUV * ngSurfSize, ngTime);
                float foam = edge * smoothstep(0.55, 0.15, cells - edge * 0.35);
                foam = clamp(foam, 0.0, 1.0) * nearK;
                col = mix(col, vec3(0.92, 0.96, 1.0) * (0.6 + 0.4 * ngKeyCol) * mix(vec3(1.0), min(litK, vec3(1.0)), gameK), foam * mix(0.85, 0.6, gameK));
                alpha = max(alpha, foam * 0.9);
            }
        }
        // a sharp sun glint on the ripples
        vec3 H = normalize(ngKeyDir + V);
        col += ngKeyCol * pow(max(dot(N, H), 0.0), 220.0) * 1.6 * nearK;
        kRefl = mix(0.35, 1.0, hz);
        fres = wf;
    }
    if (ngProbeOn > 0.5 && kRefl > 0.0) {
        vec3 R = reflect(-V, N);
        vec3 env = ngProbeLook(P, R, rough);
        ngProbeSeen = env;
        env = mix(env, env * litK, gameK);
        float k = kRefl * ngProbeK * nearK;
        if (isWater) {
            col = mix(col, env, clamp(fres * 0.9 * k, 0.0, mix(0.9, 0.35, gameK)));
        } else if (ngKindIs(1.0) > 0.5 || ngKindIs(8.0) > 0.5 || (ngMatOn < 0.5 && metal > 0.5)) {
            // metal (and the labs' metal panels, painted: a weaker share) reflects in
            // its own colour; dark grooves and seams stay dark
            vec3 f0 = clamp(c.rgb * 1.35, 0.0, 1.0);
            vec3 F = f0 + (1.0 - f0) * pow(1.0 - ndv, 5.0);
            float al = clamp(dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 1.8, 0.1, 1.0);
            col = mix(col, col * mix(0.45, 0.75, gameK) + env * F * mix(1.25, 0.8, gameK), clamp(k * al, 0.0, mix(0.85, 0.45, gameK)));
        } else {
            col += env * mix(0.04, 1.0, fres) * k;
        }
        // screen-space reflections still come on top: less of them here
        ngG.z *= 1.0 - 0.4 * clamp(k, 0.0, 1.0);
    }
    // GAME COLOURS: the game's hue and saturation come back on water and reflecting parts (the
    // new brightness stays): water keeps its painted blue, lit panels their light's colour
    if (gameK > 0.5 && (isWater || kRefl > 0.0)) {
        float l0 = dot(col0, vec3(0.299, 0.587, 0.114));
        float l1 = dot(col, vec3(0.299, 0.587, 0.114));
        vec3 hue0 = col0 * (l1 / max(l0, 0.02));
        col = mix(col, hue0, isWater ? 0.55 : 0.4);
    }
    if (ngSurfDbg > 13.5) {
        if (ngSurfDbg < 14.5) { col = mix(ngPbrDebugCol(N, col) * 0.6, vec3(1.0, 0.85, 0.2), ngAtlasW); }
        else if (ngSurfDbg < 15.5) { col = ngProbeOn > 0.5 ? ngProbeLook(P, reflect(-V, N), 0.0) : vec3(0.3, 0.0, 0.3); }
        else {
            float und = ngWaterDepthOn > 0.5 ? Texel(ngWaterDepth, love_PixelCoord / ngScreen).r : 0.0;
            col = isWater ? (ngWaterThick < 0.0 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, clamp(ngWaterThick / 16.0, 0.0, 1.0), 1.0 - clamp(ngWaterThick / 16.0, 0.0, 1.0)))
                : vec3(fract(und / 200.0), fract(-P.z / 200.0), 0.0);
        }
        alpha = max(alpha, 0.0);
    }
    return vec4(col, alpha);
}
]]

local function esc(s) return (s:gsub("%%", "%%%%")) end
local function lit(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- the variant source (after GfxPbr6's patch) -> patched source, status
function L7.patch(src)
  local status = {}
  L7.status = status
  if type(src) ~= "string" then status.core = "no source"; return src, status end
  if src:find("ngLookOn", 1, true) then status.core = "already"; return src, status end
  if not src:find("uniform float ngMatOn;", 1, true) then status.core = "no GfxPbr6 patch"; return src, status end
  local p = src
  local function sub(name, pat, rep)
    local q, k = p:gsub(pat, rep, 1)
    if k == 1 then p = q; status[name] = "ok"; return true end
    status[name] = "missing"
    return false
  end
  local pDecl = lit("vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)")
  local pRet = "(\n%s*)return vec4%(col, c%.a%);(\n})"
  if not p:find(pDecl) then status.core = "missing ngShade"; return src, status end
  if not p:find(pRet) then status.core = "missing ngShade return"; return src, status end
  sub("decl", pDecl, esc(L7.DECL) .. "%0")
  -- stronger ripples (WATER LOOK)
  if sub("waves", lit("s += d * (cos(ph) * 0.08 * fade);"), "s += d * (cos(ph) * 0.08 * ngWaveAmp * fade);") then
    sub("waveDecl", lit("vec2 ngWaveSlope(vec2 p, float t, float ppt)"), "uniform float ngWaveAmp;\n%0")
  end
  -- atlas kinds: the groove normal's share per texel, then the gloss
  sub("atlasN", lit("vec3 sNm = normalize(N - ngSurfDt * ngSurfNrmK * ngSurfGate.z * (sg.x * stu + sg.y * stv));"),
    "vec3 sNm = normalize(N - ngSurfDt * ngSurfNrmK * ngSurfGate.z * ngLookAtlas(c.rgb) * (sg.x * stu + sg.y * stv));")
  sub("atlasG", lit("ngMatApply(gloss, metal, water);"), "ngMatApply(gloss, metal, water);\n    if (ngAtlasW > 0.0) { gloss = mix(gloss, 0.04, ngAtlasW); }")
  -- the final word (water, probe, debug)
  sub("final", pRet, "%1return ngLookFinal(c, col, N, V, P, gloss, metal, nearK);%2")
  status.core = "ok"
  return p, status
end

-- ---- settings -> per-frame state ------------------------------------------------------------------
L7.WATER = { off = 0, fresnel = 1, depth = 2, foam = 3 }

function L7.frameState(st, eff)
  local s = { on = st.ng and true or false }
  s.atlas = s.on and eff.ngAtlasKinds ~= false
  s.water = s.on and (L7.WATER[eff.ngWaterLook or "foam"] or 3) or 0
  if eff.ngWater == "off" then s.water = 0 end
  s.boost = s.on and (eff.ngReliefBoost or 1.5) or 1
  s.stage = s.on and eff.ngStageDetail ~= false and st.kind == "battle"
  s.probe = s.on and (eff.ngProbe or "high") or "off"
  s.gameCol = s.on and eff.ngLookBalance ~= "r7" -- round 8: GAME COLOURS (default)
  return s
end

-- the depth copy (linear view depth) the water reads; made at the frame's start
local copySh, copyCanvas, copyW, copyH, copyFmt
local COPY_SRC = [[
uniform mat4 invProj;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float d = Texel(tex, uv).r;
    vec4 p = invProj * vec4(0.0, 0.0, d * 2.0 - 1.0, 1.0);
    return vec4(-p.z / p.w, 0.0, 0.0, 1.0);
}
]]

local function fmtFor()
  if copyFmt ~= nil then return copyFmt end
  local ok, f = pcall(love.graphics.getCanvasFormats, true)
  copyFmt = (ok and f and f.r32f and "r32f") or (ok and f and f.r16f and "r16f") or (ok and f and f.rgba16f and "rgba16f") or false
  return copyFmt
end

-- per frame (Gfx._bind): the probe + the water depth target
function L7.frameStart(st)
  local s = st.look
  if not s or not s.on then return end
  s.copied = false
  if s.water >= 2 and st.depth then
    local w, h = st.scene:getDimensions()
    local fmt = fmtFor()
    if fmt and (not copyCanvas or copyW ~= w or copyH ~= h) then
      if copyCanvas then pcall(copyCanvas.release, copyCanvas) end
      local ok, c = pcall(love.graphics.newCanvas, w, h, { format = fmt, dpiscale = 1 })
      copyCanvas = ok and c or nil
      if copyCanvas then pcall(copyCanvas.setFilter, copyCanvas, "nearest", "nearest") end
      copyW, copyH = w, h
    end
    s.copy = copyCanvas
  end
  -- the room probe (one face per frame)
  if s.probe ~= "off" then
    local P7 = require("src.colosseum.render.gfx.GfxProbe7")
    local okL, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
    if okL and st.eff.roomLights ~= false then
      local okR, rec = pcall(GL.forOwner, st.owner, st.kind)
      if okR and rec then
        local okC, cl = pcall(GL.classic, rec)
        if okC then st.probeLights = cl end
      end
    end
    local ok, p = pcall(P7.update, st, s.probe)
    if ok then s.probeRec = p else P7.lastError = tostring(p) end
    L7.stats.probe = s.probeRec ~= nil
  end
end

-- the first water draw of a frame: the opaque depth so far -> linear depth
function L7.copyDepth(st)
  local s = st.look
  if not (s and s.copy and st.depth and st.invProj) or s.copied then return end
  s.copied = true
  local G = love.graphics
  if not copySh then
    local ok, sh = pcall(G.newShader, COPY_SRC)
    copySh = ok and sh or false
    if not ok then L7.lastError = tostring(sh) end
  end
  if not copySh then return end
  G.push("all")
  local ok, e = pcall(function()
    G.setCanvas(s.copy)
    G.setDepthMode("always", false)
    G.setBlendMode("replace", "premultiplied")
    G.setShader(copySh)
    local GM = require("src.colosseum.render.gfx.GfxMath")
    copySh:send("invProj", "row", GM.rows(st.invProj))
    G.origin()
    G.setColor(1, 1, 1, 1)
    G.draw(st.depth, 0, 0)
  end)
  G.pop()
  if not ok then L7.lastError = tostring(e); s.copy = nil return end
  L7.stats.depthCopies = L7.stats.depthCopies + 1
end

-- per frame, once per shader (GfxSurface.sendFrame)
function L7.sendFrame(sh, st)
  local s = st.look or {}
  local function send(name, ...) if sh:hasUniform(name) then sh:send(name, ...) end end
  send("ngLookOn", s.on and 1 or 0)
  send("ngAtlasOn", s.atlas and 1 or 0)
  send("ngWaterLook", s.water or 0)
  send("ngGameCol", s.gameCol and 1 or 0)
  send("ngWaveAmp", (s.water or 0) >= 1 and 2.6 or 1.0)
  send("ngWaterDepthOn", (s.copy and (s.water or 0) >= 2) and 1 or 0)
  if s.copy and sh:hasUniform("ngWaterDepth") then sh:send("ngWaterDepth", s.copy) end
  if st.scene then send("ngScreen", { st.scene:getDimensions() }) end
  local p = s.probeRec
  if p and p.cube and st.view then
    local GM = require("src.colosseum.render.gfx.GfxMath")
    local iv = GM.inverse(st.view)
    send("ngProbeOn", 1)
    if sh:hasUniform("ngProbe") then sh:send("ngProbe", p.cube) end
    send("ngProbePos", { p.x, p.y, p.z })
    local P7 = require("src.colosseum.render.gfx.GfxProbe7")
    send("ngProbeR", P7.RADIUS[st.kind] or 420)
    if iv then send("ngViewToWorld", "row", GM.rows(iv)) end
    send("ngProbeK", 1.0)
  else
    send("ngProbeOn", 0)
    local P7 = require("src.colosseum.render.gfx.GfxProbe7")
    local d = P7.dummyCube()
    if d and sh:hasUniform("ngProbe") then sh:send("ngProbe", d) end
  end
end

-- the relief boost on a draw's depth (GfxSurface's binder): kinds that carry relief
function L7.depthK(st, kind)
  local s = st and st.look
  if not (s and s.on) then return 1 end
  if kind == "stone" or kind == "ground" or kind == "panel" or kind == "wood" then return s.boost or 1 end
  return 1
end

-- the relief light's gain with the boost (sendFrame overrides ngRelMode)
function L7.relMode(base, st)
  local s = st and st.look
  if not (s and s.on) or not base then return base end
  local b = s.boost or 1
  if b <= 1.001 then return base end
  return { base[1], base[2] * (1 + 0.5 * (b - 1)), math.max(0.2, base[3] - 0.1 * (b - 1)), base[4] + 0.6 * (b - 1) }
end

return L7
