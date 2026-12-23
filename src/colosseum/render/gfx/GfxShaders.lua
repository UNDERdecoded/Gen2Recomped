-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SHADER SOURCES FOR THE COLOSSEUM GRAPHICS SETTINGS (graphics round 1).
--
-- 1. The scene VARIANT: the round-2 uber-shader (render/CmdlMesh CM.VERTEX /
--    CM.PIXEL, render/CmdlSkin's skinned vertex stage) patched by text, so
--    whatever the story rounds change in it keeps working:
--      * the vertex stage also hands the clip position over (vClip);
--      * the final `return vec4(c.rgb * l, c.a);` goes through ngShade():
--        per-pixel key light, a bump worked out from the texture's own
--        brightness (screen-space derivatives), Blinn-Phong specular with a
--        gloss guessed from the texel colour, the shadow map (PCF);
--      * a second render target gets the view-space normal + a reflectivity
--        for SSAO / SSR (love_Canvases[1]).
--    If a patch site is not found the variant is not built and the original
--    shader is used (variant() returns nil, why).
-- 2. The post passes (full-screen, drawn canvas -> canvas): SSAO + blur,
--    SSR, composite, bloom (bright pass + dual-filter down/up), depth of
--    field, tone map + grade, FXAA, sharpen / copy, blob shadow.
--
-- Everything here is shader code and constants: no game data.

local M = {}

-- ---- the scene variant ----------------------------------------------------------------

M.NG_UNIFORMS = [[
uniform float ngOn;
uniform float ngLight;
uniform float ngBump;
uniform float ngBackdrop; // round 8: a sky / backdrop model keeps the game's colour (no per-pixel light on its facets)
uniform float ngSpec;
uniform float ngShadowOn;
uniform float ngRefl;
uniform vec3 ngKeyDir;
uniform vec3 ngKeyCol;
uniform vec3 ngUpView;
uniform mat4 ngInvProj;
// shadows (graphics round 2): one or two cascades side by side in one map
uniform mat4 ngToLight0;
uniform mat4 ngToLight1;
uniform float ngCascades;
uniform vec2 ngShadowTexel;
uniform float ngShadowBias;
uniform float ngPcf;
// the room's own lights (graphics round 2), view space; ngRoomLit = this
// draw is the room / stage / a prop (no light set of its own)
uniform float ngRoomLit;
uniform vec3 ngAmb;
uniform vec3 ngInfDir[3];
uniform vec3 ngInfCol[3];
uniform float ngInfCount;
uniform vec4 ngLocPos[NG_NLOCAL];
uniform vec3 ngLocCol[NG_NLOCAL];
uniform vec3 ngLocK[NG_NLOCAL];
uniform vec3 ngLocA[NG_NLOCAL];
uniform vec3 ngLocDir[NG_NLOCAL];
uniform float ngLocCount;
// GX fog (perspective linear): start, end, on
uniform vec3 ngFog;
uniform vec3 ngFogCol;
// graphics round 3: specular per room light (the LObj's 0x08 flag), the
// spot light's shadow map, contact-hardening (PCSS) shadows, the optional
// character shading, motion vectors
uniform vec3 ngInfSpec;
uniform float ngLocSpec[NG_NLOCAL];
uniform float ngRoomSpec;
uniform vec2 ngPcssK;
uniform float ngSpotIdx;
uniform mat4 ngToSpot;
uniform Image ngSpotMap;
uniform vec2 ngSpotTexel;
uniform float ngSpotBias;
uniform float ngCharShade;
// graphics round 4: the specular model (0 = round 3's guessed strength,
// 1 = energy-normalised Blinn-Phong x Schlick Fresnel, F0 0.04 for
// non-metals) and the soft cap on the summed highlight (HDR units)
uniform float ngSpecModel;
uniform float ngHiCap;
#ifdef NG_MOTION
uniform vec2 ngJitter;
uniform float ngHasVel;
vec4 ngVel = vec4(0.0);
#endif
vec3 ngSpecAcc = vec3(0.0);
// graphics round 5: the material AO for the aux target (GfxSurface writes it)
vec4 ngAux = vec4(1.0);
#ifdef NG_HWPCF
uniform sampler2DShadow ngShadowMap;
#if __VERSION__ >= 130
float ngTap(vec2 uv, float d) { return texture(ngShadowMap, vec3(uv, d)); }
#else
float ngTap(vec2 uv, float d) { return shadow2D(ngShadowMap, vec3(uv, d)).r; }
#endif
#else
uniform Image ngShadowMap;
float ngTap(vec2 uv, float d) { return d <= Texel(ngShadowMap, uv).r ? 1.0 : 0.0; }
#endif
vec4 ngG = vec4(0.5, 0.5, 0.0, 1.0);

// one cascade: -1 when the point is outside it, else the lit fraction
float ngCascade(mat4 m, float idx, float slope)
{
    vec4 lc = m * vClip;
    vec3 nd = lc.xyz / lc.w;
    vec2 suv = vec2(nd.x * 0.5 + 0.5, 0.5 - nd.y * 0.5);
    if (suv.x <= 0.02 || suv.y <= 0.02 || suv.x >= 0.98 || suv.y >= 0.98 || nd.z >= 1.0) { return -1.0; }
    float n = max(ngCascades, 1.0);
    vec2 t = vec2(ngShadowTexel.x / n, ngShadowTexel.y);
    float lo = idx / n + t.x;
    float hi = (idx + 1.0) / n - t.x;
    vec2 auv = vec2((idx + suv.x) / n, suv.y);
    float d = nd.z * 0.5 + 0.5 - ngShadowBias * (1.0 + idx) * (1.0 + 3.0 * slope);
    float lit = 0.0;
    float cnt = 0.0;
#ifdef NG_HWPCF
    // hardware PCF: each tap is a 2x2 bilinear comparison
    float r = ngPcf > 1.5 ? 1.0 : 0.5;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            if (ngPcf > 1.5 || (x != 0 && y != 0)) {
                vec2 o = vec2(float(x), float(y)) * r;
                vec2 q = auv + o * t;
                q.x = clamp(q.x, lo, hi);
                lit += ngTap(q, d);
                cnt += 1.0;
            }
        }
    }
#else
#ifdef NG_PCSS
    // contact-hardening (PCSS-style): the blockers' average depth around the
    // point sets the filter width - sharp where the caster touches, softer
    // further away (an orthographic light: the width grows linearly)
    float rot = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) * 6.2832;
    float bsum = 0.0;
    float bn = 0.0;
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 2.39996 + rot;
        float rr = sqrt((float(i) + 0.5) / 12.0) * 7.0;
        vec2 q = auv + vec2(cos(a), sin(a)) * rr * t;
        q.x = clamp(q.x, lo, hi);
        float z = Texel(ngShadowMap, q).r;
        if (z < d) { bsum += z; bn += 1.0; }
    }
    if (bn < 0.5) { return 1.0; }
    float pen = clamp((d - bsum / bn) * (idx > 0.5 ? ngPcssK.y : ngPcssK.x), 0.75, 10.0);
    for (int i = 0; i < 16; i++) {
        float a = float(i) * 2.39996 + rot;
        float rr = sqrt((float(i) + 0.5) / 16.0) * pen;
        vec2 q = auv + vec2(cos(a), sin(a)) * rr * t;
        q.x = clamp(q.x, lo, hi);
        lit += ngTap(q, d);
        cnt += 1.0;
    }
#else
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            if (abs(float(x)) <= ngPcf && abs(float(y)) <= ngPcf) {
                vec2 q = auv + vec2(float(x), float(y)) * t;
                q.x = clamp(q.x, lo, hi);
                lit += ngTap(q, d);
                cnt += 1.0;
            }
        }
    }
#endif
#endif
    return lit / max(cnt, 1.0);
}

float ngShadow(vec3 N)
{
    float slope = 1.0 - clamp(abs(dot(N, ngKeyDir)), 0.0, 1.0);
    float s = ngCascade(ngToLight0, 0.0, slope);
    if (s >= 0.0) { return s; }
    if (ngCascades > 1.5) {
        s = ngCascade(ngToLight1, 1.0, slope);
        if (s >= 0.0) { return s; }
    }
    return 1.0;
}

// the GameCube's light sum for a lit surface (GX: ambient + diffuse x
// attenuation, clamped), worked out per pixel; the first infinite light is
// the key, darkened by the shadow map
// the spot light's own shadow map (graphics round 3): 3x3 PCF, 1 outside it
float ngSpotShadow()
{
    vec4 lc = ngToSpot * vClip;
    if (lc.w <= 0.0) { return 1.0; }
    vec3 nd = lc.xyz / lc.w;
    vec2 suv = vec2(nd.x * 0.5 + 0.5, 0.5 - nd.y * 0.5);
    if (suv.x <= 0.0 || suv.y <= 0.0 || suv.x >= 1.0 || suv.y >= 1.0 || nd.z >= 1.0) { return 1.0; }
    float d = nd.z * 0.5 + 0.5 - ngSpotBias;
    float lit = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            lit += d <= Texel(ngSpotMap, suv + vec2(float(x), float(y)) * ngSpotTexel).r ? 1.0 : 0.0;
        }
    }
    return lit / 9.0;
}

// round 4: one highlight lobe. Model 1: energy-normalised Blinn-Phong
// ((n + 8) / 8 pi) x N.L - the Fresnel factor is applied by the caller (it
// needs the material); model 0: round 3's raw lobe
float ngLobe(vec3 N, vec3 L, vec3 V, float spow)
{
    vec3 H = normalize(L + V);
    float nl = dot(N, L);
    if (nl <= 0.0) { return 0.0; }
    float d = pow(max(dot(N, H), 0.0), spow);
    return ngSpecModel > 0.5 ? d * (spow + 8.0) * 0.0397887 * nl : d;
}
// Schlick's Fresnel at the half vector; rough surfaces do not reach 1 at
// grazing angles (the reflectance is capped by the gloss)
vec3 ngFresnel(vec3 f0, float gloss, vec3 N, vec3 L, vec3 V)
{
    float vh = clamp(dot(V, normalize(L + V)), 0.0, 1.0);
    float k = pow(1.0 - vh, 5.0);
    return f0 + (max(vec3(gloss), f0) - f0) * k;
}
// a soft limit on a summed highlight: s / (1 + s / cap), per channel
vec3 ngSoftCap(vec3 s, float cap)
{
    return cap > 0.0 ? s / (1.0 + s / cap) : s;
}

// specular of one room light (Blinn-Phong) into ngSpecAcc
void ngSpecOf(vec3 col, vec3 N, vec3 L, vec3 V, float spow, float flag)
{
    if (flag < 0.5 || ngRoomSpec <= 0.0) { return; }
    ngSpecAcc += col * ngLobe(N, L, V, spow);
}

vec3 ngRoomLight(vec3 P, vec3 N, float sh, vec3 V, float spow)
{
    vec3 li = ngAmb;
    for (int i = 0; i < 3; i++) {
        if (float(i) >= ngInfCount) { break; }
        float k = i == 0 ? sh : 1.0;
        li += ngInfCol[i] * max(dot(N, ngInfDir[i]), 0.0) * k;
        ngSpecOf(ngInfCol[i] * k, N, ngInfDir[i], V, spow, i == 0 ? ngInfSpec.x : (i == 1 ? ngInfSpec.y : ngInfSpec.z));
    }
    float spotSh = ngSpotIdx > -0.5 ? ngSpotShadow() : 1.0;
    for (int i = 0; i < NG_NLOCAL; i++) {
        if (float(i) >= ngLocCount) { break; }
        vec3 L = ngLocPos[i].xyz - P;
        float d = length(L);
        L /= max(d, 1e-4);
        float ca = 1.0;
        vec3 A = ngLocA[i];
        if (ngLocPos[i].w > 1.5) { ca = dot(-L, ngLocDir[i]); }
        float ang = max(A.x + A.y * ca + A.z * ca * ca, 0.0);
        vec3 K = ngLocK[i];
        float att = ang / max(K.x + K.y * d + K.z * d * d, 1e-4);
        if (abs(float(i) - ngSpotIdx) < 0.5) { att *= spotSh; }
        li += ngLocCol[i] * max(dot(N, L), 0.0) * min(att, 4.0);
        ngSpecOf(ngLocCol[i] * min(att, 4.0), N, L, V, spow, ngLocSpec[i]);
    }
    return li;
}

vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)
{
    if (ngBackdrop > 0.5) {
#ifdef NG_MOTION
        ngVel = vec4((vClip.xy / vClip.w - ngJitter - vPrevClip.xy / max(vPrevClip.w, 1e-4)) * vec2(0.5, -0.5), 0.0, ngHasVel * step(0.5, c.a)); // xd23 sky: the backdrop's own screen motion (TAA kept the sky still while the camera turned: smears)
#endif
        return vec4(l * c.rgb, c.a); } // (not "c.rgb * l": the variant's final-return anchor)
    vec4 vp = ngInvProj * vClip;
    vec3 P = vp.xyz / vp.w;
    vec3 V = normalize(-P);
    vec3 N = vn;
    float nl = length(N);
    N = nl > 0.001 ? N / nl : vec3(0.0, 0.0, 1.0);
    float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    // far away (sky domes, distant hills) the derivatives of P are float
    // noise: the vertex normal is kept there
    float nearK = 1.0 - smoothstep(1500.0, 2500.0, -P.z);
    if (ngOn > 0.5 && nearK > 0.0) {
        vec3 dpx = dFdx(P);
        vec3 dpy = dFdy(P);
        vec3 Ng = normalize(cross(dpx, dpy));
        if (dot(Ng, V) < 0.0) { Ng = -Ng; }
        if (nl <= 0.001 || dot(N, Ng) < 0.15) { N = normalize(mix(N, Ng, nearK)); }
        // surface detail: the texel brightness as a height field (surface gradient)
        if (ngBump > 0.0) {
            float hx = dFdx(lum);
            float hy = dFdy(lum);
            vec3 r1 = cross(dpy, N);
            vec3 r2 = cross(N, dpx);
            float det = dot(dpx, r1);
            vec3 grad = sign(det) * (hx * r1 + hy * r2);
            vec3 Nb = abs(det) * N - ngBump * nearK * grad;
            float bl = length(Nb);
            if (bl > 1e-6) { N = Nb / bl; }
        }
    }
    float sh = ngShadowOn > 0.5 ? ngShadow(N) : 1.0;
    float ndl = max(dot(N, ngKeyDir), 0.0);
    vec3 col;
    bool roomLit = isLit > 0.5 && ngRoomLit > 0.5;
    // gloss guessed from the texel (see below), needed by the room's specular
    float mx0 = max(c.r, max(c.g, c.b));
    float sat0 = mx0 > 0.001 ? (mx0 - min(c.r, min(c.g, c.b))) / mx0 : 0.0;
    float gloss0 = smoothstep(0.25, 0.8, lum) * (1.0 - sat0) * (1.0 - sat0);
    float metal0 = (envOp > 0.5 || sphereBase > 0.5) ? 1.0 : 0.0;
    if (metal0 > 0.5) { gloss0 = max(gloss0, 0.85); }
#ifdef NG_TEXPBR
    // round 4: the texture agent's baked maps (roughness g, metal b) replace
    // the guess when this texture has them (texORM is read above)
    if (texMapOn > 0.5) {
        metal0 = max(metal0, texORM.b);
        gloss0 = mix(gloss0, max(1.0 - texORM.g, 0.85 * metal0), 0.85);
    }
#endif
    // round 4: the reflectance at normal incidence (non-metals 4 %, metals
    // their own colour) - a white painted wall no longer shines like chrome
    vec3 f0 = mix(vec3(0.04), c.rgb, metal0);
    vec3 hiSum = vec3(0.0);
    if (roomLit) {
        // the room's own lights on a surface the game lights
        col = c.rgb * min(ngRoomLight(P, N, mix(1.0, 0.45 + 0.55 * sh, ngShadowOn), V, mix(12.0, 80.0, gloss0)), vec3(1.0));
        // round 3: each light the game marks specular adds its highlight
        hiSum += ngSpecAcc * mix(vec3(0.08 + 0.32 * gloss0), f0 * (0.5 + 0.5 * gloss0), ngSpecModel) * ngRoomSpec;
    } else {
        col = c.rgb * l;
        // re-light the game's baked colour around 1.0 (ambient part + key part)
        float lt;
        if (ngLight < 0.5) { lt = 0.6 + 0.4 * sh; }
        else if (isLit > 0.5) { lt = mix(1.0, 0.62 + 0.38 * sh, ngShadowOn); }
        else { lt = min(0.66 + 0.5 * ndl * sh, 1.1); }
        col *= mix(1.0, lt, max(ngLight, ngShadowOn)) * mix(vec3(1.0), ngKeyCol, 0.35 * ndl * sh * ngLight);
    }
    // gloss guessed from the texel: bright, unsaturated surfaces shine;
    // sphere / environment-mapped materials are metal, see-through ones water
    float mx = max(c.r, max(c.g, c.b));
    float mn = min(c.r, min(c.g, c.b));
    float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
    float gloss = smoothstep(0.25, 0.8, lum) * (1.0 - sat) * (1.0 - sat);
    float metal = (envOp > 0.5 || sphereBase > 0.5) ? 1.0 : 0.0;
    float water = c.a < 0.9 ? 1.0 : 0.0;
    gloss = max(gloss, 0.85 * metal);
#ifdef NG_TEXPBR
    if (texMapOn > 0.5) { metal = max(metal, texORM.b); }
#endif
    if (ngOn > 0.5) {
        float spow = mix(12.0, 80.0, gloss);
        float lobe = ngLobe(N, ngKeyDir, V, spow) * ngSpec * sh;
        vec3 spec;
        if (ngSpecModel > 0.5) {
            // round 4: Fresnel-weighted (dielectric 4 %, metal = its colour);
            // ngSpec (0.55) is the SPECULAR row's strength, x1.8 back to ~1
            vec3 fr = ngFresnel(mix(vec3(0.04), c.rgb, metal), gloss, N, ngKeyDir, V);
            spec = vec3(lobe * 1.8) * fr;
            // a room the game lights already has its own highlights (above)
            if (roomLit && ngRoomSpec > 0.0) { spec *= 0.5; }
        } else {
            spec = vec3(lobe * (0.25 + gloss));
            // the baked room surfaces already carry the game's light: a softer highlight there
            if (isLit < 0.5) { spec *= 0.45 + 0.55 * metal; }
        }
        hiSum += ngKeyCol * spec;
    }
    // round 4: the highlights summed, then softly limited (a large flat
    // surface can no longer turn white); model 0 keeps round 3's sum
    col += ngSpecModel > 0.5 ? ngSoftCap(hiSum, ngHiCap) : hiSum;
    // round 3: CHARACTER SHADING (next-gen, optional) on people and POKeMON
    // (draws with their own light set): a rim light, and a per-pixel
    // material class from the texel - warm, softly saturated = skin (a soft
    // sheen), dark / saturated = cloth (a grazing sheen), metal keeps its own
    if (ngCharShade > 0.5 && ngRoomLit < 0.5) {
        float ndv = max(dot(N, V), 0.0);
        float rim = pow(1.0 - ndv, 3.0);
        float skin = smoothstep(0.04, 0.18, c.r - c.b) * smoothstep(0.25, 0.55, lum) * (1.0 - smoothstep(0.55, 0.85, sat));
        float cloth = (1.0 - skin) * (1.0 - metal);
        vec3 Hk = normalize(ngKeyDir + V);
        float skinSpec = pow(max(dot(N, Hk), 0.0), 24.0) * 0.18 * skin * sh;
        float sheen = rim * 0.22 * cloth;
        // round 4: the rim is a reflection (Fresnel), not paint: scaled by
        // how much headroom the lit colour has left, so it never clips
        vec3 add = ngKeyCol * (skinSpec + rim * 0.28 * (0.35 + 0.65 * sh)) + c.rgb * sheen;
        if (ngSpecModel > 0.5) { add *= clamp(1.15 - max(col.r, max(col.g, col.b)), 0.15, 1.0); }
        col += add;
    }
    float up = clamp((dot(N, ngUpView) - 0.75) * 4.0, 0.0, 1.0);
    // floors reflect when they are glossy (squared: dull ground barely), water and metal more
    float refl = ngRefl * max(up * max(gloss * gloss, 0.9 * water), 0.7 * metal) * nearK;
    // GX fog: perspective linear on the eye distance
    if (ngFog.z > 0.5) {
        float f = clamp((-P.z - ngFog.x) / max(ngFog.y - ngFog.x, 1e-3), 0.0, 1.0);
        col = mix(col, ngFogCol, f);
        refl *= 1.0 - f;
    }
    ngG = vec4(N.xy * 0.5 + 0.5, refl, c.a);
#ifdef NG_MOTION
    // round 3: this draw's own screen motion (characters: last frame's pose
    // and camera), the jitter taken out; a = 1 where it is known
    vec2 cn = vClip.xy / vClip.w - ngJitter;
    vec2 pn = vPrevClip.xy / max(vPrevClip.w, 1e-4);
    ngVel = vec4((cn - pn) * vec2(0.5, -0.5), 0.0, ngHasVel * step(0.5, c.a));
#endif
    return vec4(col, c.a);
}
]]

-- vertexSrc: CM.VERTEX or CmdlSkin's VERTEX (NBONES already replaced);
-- pixelSrc: CM.PIXEL. opts: mrt (two targets: colour + normal / reflectivity),
-- hwPcf (sampler2DShadow: the depth map compared in hardware), nlocal (point /
-- spot lights per pixel, default 8). Returns the source or nil, why.
function M.variant(vertexSrc, pixelSrc, opts)
  opts = opts or { mrt = true }
  if type(vertexSrc) ~= "string" or type(pixelSrc) ~= "string" then return nil, "no source" end
  -- round 3: the game's material colour rules (GfxMaterial) and motion vectors
  if opts.rules then
    local px, why = require("src.colosseum.render.gfx.GfxMaterial").patchPixel(pixelSrc)
    if not px then return nil, why end
    pixelSrc = px
  end
  if opts.motion then
    local vx, why = M.motionVertex(vertexSrc)
    if not vx then return nil, why end
    vertexSrc = vx
  end
  local v, n1 = vertexSrc:gsub("varying vec3 vNormal;", "varying vec3 vNormal;\nvarying vec4 vClip;", 1)
  if n1 ~= 1 then return nil, "vertex: no vNormal varying" end
  local n2
  v, n2 = v:gsub("(\n%s*)(%a+)%.y %*= flipY;", "%1vClip = %2;%1%2.y *= flipY;", 1)
  if n2 ~= 1 then return nil, "vertex: no flipY line" end
  local p, n3 = pixelSrc:gsub("vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 screen%)",
    M.NG_UNIFORMS:gsub("%%", "%%%%") .. "\nvec4 baseEffect(vec4 colour, Image tex, vec2 uv, vec2 screen)", 1)
  if n3 ~= 1 then return nil, "pixel: no effect()" end
  local n4
  p, n4 = p:gsub("return vec4%(c%.rgb %* l, c%.a%);", "return ngShade(c, vn, l, lit);", 1)
  if n4 ~= 1 then return nil, "pixel: no final return" end
  -- the classic light sum is left to ngRoomLight on the room's own surfaces
  local n5
  p, n5 = p:gsub("if %(lit > 0%.5%) {", "if (lit > 0.5 && ngRoomLit < 0.5) {", 1)
  if n5 ~= 1 then return nil, "pixel: no lit branch" end
  local entry
  if opts.mrt ~= false and opts.aux then
    -- round 5: the material AO target after the others (GfxSurface)
    entry = [[
uniform Image MainTex;
void effect()
{
    vec4 c = baseEffect(VaryingColor, MainTex, VaryingTexCoord.xy, love_PixelCoord);
    love_Canvases[0] = c;
    love_Canvases[1] = ngG;
]] .. (opts.motion and "    love_Canvases[2] = ngVel;\n    love_Canvases[3] = ngAux;\n" or "    love_Canvases[2] = ngAux;\n") .. "}\n"
  elseif opts.mrt ~= false and opts.motion then
    entry = [[
uniform Image MainTex;
void effect()
{
    vec4 c = baseEffect(VaryingColor, MainTex, VaryingTexCoord.xy, love_PixelCoord);
    love_Canvases[0] = c;
    love_Canvases[1] = ngG;
    love_Canvases[2] = ngVel;
}
]]
  elseif opts.mrt ~= false then
    entry = [[
uniform Image MainTex;
void effect()
{
    vec4 c = baseEffect(VaryingColor, MainTex, VaryingTexCoord.xy, love_PixelCoord);
    love_Canvases[0] = c;
    love_Canvases[1] = ngG;
}
]]
  else
    entry = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return baseEffect(colour, tex, uv, screen);
}
]]
  end
  local last
  local from = 1
  while true do
    local s = p:find("#endif", from, true)
    if not s then break end
    last = s
    from = s + 1
  end
  if not last then return nil, "pixel: no #endif" end
  p = p:sub(1, last - 1) .. entry .. p:sub(last)
  local defs = ("#define NG_NLOCAL %d\n"):format(math.max(1, math.floor(opts.nlocal or 8)))
  if opts.hwPcf and not opts.pcss then defs = defs .. "#define NG_HWPCF 1\n" end
  if opts.pcss then defs = defs .. "#define NG_PCSS 1\n" end
  if opts.motion then defs = defs .. "#define NG_MOTION 1\n" end
  -- the vertex stage needs the same declarations the pixel stage reads
  return defs .. v .. p
end

-- round 3: the vertex stage also hands over last frame's clip position
-- (vPrevClip): static = ngPrevVP x the vertex; skinned = last frame's bone
-- palette (ngPrevBones) x the vertex, then ngPrevVP. Returns the source or
-- nil, why.
function M.motionVertex(v)
  local out, n1 = v:gsub("varying vec4 vClip;", "varying vec4 vClip;\nvarying vec4 vPrevClip;", 1)
  if n1 ~= 1 then
    out, n1 = v:gsub("varying vec3 vNormal;", "varying vec3 vNormal;\nvarying vec4 vPrevClip;", 1)
    if n1 ~= 1 then return nil, "motion: no vNormal varying" end
  end
  local bones = out:match("uniform vec4 bones%[(%d+)%];")
  local n2
  if bones then
    out, n2 = out:gsub("uniform vec4 bones%[%d+%];", "%0\nuniform vec4 ngPrevBones[" .. bones .. "];\nuniform mat4 ngPrevVP;\n"
      .. "vec3 ngPrevSkin(float j, float w, vec4 p) { int b = int(j); return w * vec3(dot(ngPrevBones[b], p), dot(ngPrevBones[b + 1], p), dot(ngPrevBones[b + 2], p)); }", 1)
    if n2 ~= 1 then return nil, "motion: no bones" end
    local n3
    out, n3 = out:gsub("(\n%s*)vNormal = sn;", "%1vNormal = sn;%1vPrevClip = ngPrevVP * vec4(ngPrevSkin(J.x, W.x, p) + ngPrevSkin(J.y, W.y, p) + ngPrevSkin(J.z, W.z, p) + ngPrevSkin(J.w, W.w, p), 1.0);", 1)
    if n3 ~= 1 then return nil, "motion: no skinned normal line" end
  else
    out, n2 = out:gsub("uniform mat4 viewProj;", "uniform mat4 viewProj;\nuniform mat4 ngPrevVP;", 1)
    if n2 ~= 1 then return nil, "motion: no viewProj" end
    local n3
    out, n3 = out:gsub("(\n%s*)vec4 p = viewProj %* vec4%(vertex_position%.xyz, 1%.0%);", "%1vPrevClip = ngPrevVP * vec4(vertex_position.xyz, 1.0);%0", 1)
    if n3 ~= 1 then return nil, "motion: no static position line" end
  end
  return out
end

-- ---- post passes ---------------------------------------------------------------------
-- All are pixel shaders drawn over a canvas (love.graphics.draw(src, ...)).
-- uv (0,0) is the top-left of a canvas; a scene point's pre-flip NDC is
-- (2u - 1, 1 - 2v, 2d - 1) (the scene is drawn with flipY -1).

M.COMMON = [[
uniform mat4 invProj;
uniform mat4 proj;
vec3 viewPos(Image depthTex, vec2 uv)
{
    float d = Texel(depthTex, uv).r;
    vec4 p = invProj * vec4(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, d * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}
vec2 toUv(vec3 P)
{
    vec4 c = proj * vec4(P, 1.0);
    vec2 n = c.xy / c.w;
    return vec2(n.x * 0.5 + 0.5, 0.5 - n.y * 0.5);
}
vec3 gNormal(Image nTex, vec2 uv)
{
    vec2 e = Texel(nTex, uv).xy * 2.0 - 1.0;
    return vec3(e, sqrt(max(0.0, 1.0 - dot(e, e))));
}
float hash12(vec2 p)
{
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
]]

M.SSAO = M.COMMON .. [[
uniform Image depthTex;
uniform Image normalTex;
uniform vec3 kernel[16];
uniform float count;
uniform float radius;
uniform float intensity;
uniform vec2 fullSize;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 P = viewPos(depthTex, uv);
    if (P.z < -3000.0) { return vec4(1.0); }
    vec3 g23 = Texel(normalTex, uv).xyz; if (abs(g23.x - 0.5) < 0.003 && abs(g23.y - 0.5) < 0.003 && g23.z < 0.003) { return vec4(1.0); } // xd23 sky: no surface written (a sky / backdrop: ngShade's backdrop branch) -> no AO
    vec3 N = gNormal(normalTex, uv);
    float a = hash12(uv * fullSize) * 6.2831853;
    float ca = cos(a), sa = sin(a);
    float occ = 0.0;
    float n = 0.0;
    for (int i = 0; i < 16; i++) {
        if (float(i) >= count) { break; }
        vec3 k = kernel[i];
        k = vec3(k.x * ca - k.y * sa, k.x * sa + k.y * ca, k.z);
        k *= sign(dot(k, N) + 1e-4);
        vec3 Q = P + k * radius;
        vec2 q = toUv(Q);
        if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) { continue; }
        float sz = viewPos(depthTex, q).z;
        float rc = smoothstep(0.0, 1.0, radius / max(abs(P.z - sz), 1e-3));
        occ += (sz >= Q.z + 0.02 * radius ? 1.0 : 0.0) * rc;
        n += 1.0;
    }
    float ao = 1.0 - intensity * occ / max(n, 1.0);
    return vec4(vec3(clamp(ao, 0.0, 1.0)), 1.0);
}
]]

-- separable depth-aware blur of the AO (dir = (1,0)/(0,1) texels)
M.AO_BLUR = M.COMMON .. [[
uniform Image depthTex;
uniform vec2 dir;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float z0 = viewPos(depthTex, uv).z;
    float s = 0.0;
    float w = 0.0;
    for (int i = -3; i <= 3; i++) {
        vec2 o = uv + dir * float(i);
        float z = viewPos(depthTex, o).z;
        float k = exp(-float(i * i) / 8.0) * (1.0 / (1.0 + abs(z - z0) * 0.6));
        s += Texel(tex, o).r * k;
        w += k;
    }
    return vec4(vec3(s / w), 1.0);
}
]]

M.SSR = M.COMMON .. [[
uniform Image depthTex;
uniform Image normalTex;
uniform Image sceneTex;
uniform float steps;
uniform float maxDist;
uniform float thickness;
uniform vec2 fullSize;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 g = Texel(normalTex, uv);
    float refl = g.z;
    if (refl < 0.01) { return vec4(0.0); }
    vec3 P = viewPos(depthTex, uv);
    vec3 N = gNormal(normalTex, uv);
    vec3 V = normalize(P);
    vec3 R = normalize(reflect(V, N));
    if (R.z > 0.6) { return vec4(0.0); }
    float jitter = hash12(uv * fullSize);
    float stepLen = maxDist / steps;
    vec3 Q = P + R * stepLen * (0.5 + jitter);
    vec2 hit = vec2(-1.0);
    float travelled = 0.0;
    for (int i = 0; i < 48; i++) {
        if (float(i) >= steps) { break; }
        vec2 q = toUv(Q);
        if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) { break; }
        float sz = viewPos(depthTex, q).z;
        float dz = sz - Q.z;
        if (dz > 0.0 && dz < thickness * (1.0 + travelled * 0.02)) {
            // refine between the last two points
            vec3 a = Q - R * stepLen;
            vec3 b = Q;
            for (int k = 0; k < 4; k++) {
                vec3 m = (a + b) * 0.5;
                float mz = viewPos(depthTex, toUv(m)).z;
                if (mz - m.z > 0.0) { b = m; } else { a = m; }
            }
            hit = toUv(b);
            break;
        }
        Q += R * stepLen;
        travelled += stepLen;
        stepLen *= 1.06;
    }
    if (hit.x < 0.0) { return vec4(0.0); }
    vec2 edge = smoothstep(vec2(0.0), vec2(0.12), hit) * (1.0 - smoothstep(vec2(0.88), vec2(1.0), hit));
    float fade = edge.x * edge.y * (1.0 - clamp(travelled / maxDist, 0.0, 1.0));
    float fres = 0.35 + 0.65 * pow(1.0 - clamp(dot(-V, N), 0.0, 1.0), 4.0);
    vec3 c = Texel(sceneTex, hit).rgb;
    return vec4(c, clamp(refl * fade * fres * 2.6, 0.0, 1.0));
}
]]

-- scene x AO + reflections (+ depth of field), into the HDR composite
M.COMPOSITE = M.COMMON .. [[
uniform Image aoTex;
uniform Image ssrTex;
uniform Image blurTex;
uniform Image depthTex;
uniform float aoOn;
uniform float ssrOn;
uniform float dofOn;
uniform float focusZ;
uniform float focusRange;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = Texel(tex, uv).rgb;
    if (aoOn > 0.5) { c *= Texel(aoTex, uv).r; }
    if (ssrOn > 0.5) {
        vec4 r = Texel(ssrTex, uv);
        c = mix(c, c * 0.6 + r.rgb, r.a * 0.85);
    }
    if (dofOn > 0.5) {
        // auto focus: the nearest of five depths around the screen centre
        float f = -viewPos(depthTex, vec2(0.5, 0.5)).z;
        f = min(f, -viewPos(depthTex, vec2(0.45, 0.5)).z);
        f = min(f, -viewPos(depthTex, vec2(0.55, 0.5)).z);
        f = min(f, -viewPos(depthTex, vec2(0.5, 0.42)).z);
        f = min(f, -viewPos(depthTex, vec2(0.5, 0.58)).z);
        f = focusZ > 0.0 ? focusZ : f;
        float z = -viewPos(depthTex, uv).z;
        float coc = clamp(abs(z - f) / (f * focusRange) - 0.2, 0.0, 0.75);
        c = mix(c, Texel(blurTex, uv).rgb, coc);
    }
    return vec4(c, 1.0);
}
]]

M.BRIGHT = [[
uniform float threshold;
uniform float knee;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = Texel(tex, uv).rgb;
    float l = max(c.r, max(c.g, c.b));
    float soft = clamp(l - threshold + knee, 0.0, 2.0 * knee);
    soft = soft * soft / (4.0 * knee + 1e-4);
    float w = max(soft, l - threshold) / max(l, 1e-4);
    return vec4(c * w, 1.0);
}
]]

-- dual filter (half-pixel taps of the SOURCE texture)
M.DOWN = [[
uniform vec2 hp;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 s = Texel(tex, uv).rgb * 4.0;
    s += Texel(tex, uv - hp).rgb;
    s += Texel(tex, uv + hp).rgb;
    s += Texel(tex, uv + vec2(hp.x, -hp.y)).rgb;
    s += Texel(tex, uv - vec2(hp.x, -hp.y)).rgb;
    return vec4(s / 8.0, 1.0);
}
]]
-- graphics round 4: HIGHLIGHT GUARD. One texel: the exposure factor that
-- keeps the share of the picture past white small. tex = the scene at 32 x
-- 18; the share of texels whose brightest channel (x exposure) is past 0.95
-- sets a target factor (1 below 4 %, down to 0.7), blended with last
-- frame's (prevTex) at `rate` - it only ever lowers the exposure.
M.ADAPT = [[
uniform Image prevTex;
uniform float valid;
uniform float exposure;
uniform float rate;
uniform vec2 grid;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float over = 0.0;
    float n = 0.0;
    for (int y = 0; y < 18; y++) {
        for (int x = 0; x < 32; x++) {
            vec2 q = (vec2(float(x), float(y)) + 0.5) / grid;
            vec3 c = Texel(tex, q).rgb * exposure;
            float m = max(c.r, max(c.g, c.b));
            // the centre of the picture counts double (that is where people look)
            float w = 1.0 + step(abs(q.x - 0.5), 0.25) * step(abs(q.y - 0.5), 0.25);
            over += smoothstep(0.95, 1.25, m) * w;
            n += w;
        }
    }
    float share = over / max(n, 1.0);
    float tgt = clamp(1.0 - 1.1 * max(share - 0.04, 0.0), 0.7, 1.0);
    float prev = Texel(prevTex, vec2(0.5)).r;
    float f = valid > 0.5 ? mix(prev, tgt, rate) : tgt;
    return vec4(f, share, tgt, 1.0);
}
]]

M.UP = [[
uniform vec2 hp;
uniform float gain;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 s = Texel(tex, uv + vec2(-hp.x * 2.0, 0.0)).rgb;
    s += Texel(tex, uv + vec2(-hp.x, hp.y)).rgb * 2.0;
    s += Texel(tex, uv + vec2(0.0, hp.y * 2.0)).rgb;
    s += Texel(tex, uv + vec2(hp.x, hp.y)).rgb * 2.0;
    s += Texel(tex, uv + vec2(hp.x * 2.0, 0.0)).rgb;
    s += Texel(tex, uv + vec2(hp.x, -hp.y)).rgb * 2.0;
    s += Texel(tex, uv + vec2(0.0, -hp.y * 2.0)).rgb;
    s += Texel(tex, uv + vec2(-hp.x, -hp.y)).rgb * 2.0;
    return vec4(s / 12.0 * gain, 1.0);
}
]]

-- 9-tap gaussian (dir in texels) for the depth-of-field blur
M.BLUR9 = [[
uniform vec2 dir;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 s = Texel(tex, uv).rgb * 0.227027;
    s += Texel(tex, uv + dir * 1.384615).rgb * 0.316216;
    s += Texel(tex, uv - dir * 1.384615).rgb * 0.316216;
    s += Texel(tex, uv + dir * 3.230769).rgb * 0.070270;
    s += Texel(tex, uv - dir * 3.230769).rgb * 0.070270;
    return vec4(s, 1.0);
}
]]

-- exposure, bloom, tone map (0 off, 1 neutral shoulder, 2 ACES fit), grade
M.TONEMAP = [[
uniform Image bloomTex;
uniform float bloomOn;
uniform float bloomGain;
uniform float exposure;
uniform float mode;
uniform float grade;
uniform vec2 fullSize;
// round 4: HIGHLIGHT GUARD's factor (ADAPT's texel), 1 when off
uniform Image guardTex;
uniform float guardOn;
vec3 neutral(vec3 x)
{
    vec3 k = vec3(0.8);
    vec3 over = max(x - k, 0.0);
    return min(x, k) + (1.0 - k) * (1.0 - exp(-over / (1.0 - k)));
}
vec3 aces(vec3 x)
{
    x *= 0.8;
    return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = Texel(tex, uv).rgb;
    if (bloomOn > 0.5) { c += Texel(bloomTex, uv).rgb * bloomGain; }
    c *= exposure;
    if (guardOn > 0.5) { c *= Texel(guardTex, vec2(0.5)).r; }
    if (mode > 1.5) { c = aces(c); }
    else if (mode > 0.5) { c = neutral(c); }
    if (grade > 0.5) {
        float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
        // round 11: hue-neutral - no saturation boost, no warm-highlight / cool-shadow split: with them
        // HIGH's Outskirt Stand sand came out yellow (blue 141 vs the game's 153) and the pavement warm;
        // without them both match Dolphin (gfx11 kit, logs/sand.log). The contrast curve + vignette stay.
        c = mix(c, c * c * (3.0 - 2.0 * c), 0.25);
        vec2 d = uv - 0.5;
        c *= 1.0 - 0.22 * dot(d, d);
    }
    // a little noise against banding in the 8-bit target
    float n = fract(sin(dot(uv * fullSize, vec2(12.9898, 78.233))) * 43758.5453);
    c += (n - 0.5) / 255.0;
    return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]

M.FXAA = [[
uniform vec2 px;
float lumaOf(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 cM = Texel(tex, uv).rgb;
    float lNW = lumaOf(Texel(tex, uv + vec2(-1.0, -1.0) * px).rgb);
    float lNE = lumaOf(Texel(tex, uv + vec2(1.0, -1.0) * px).rgb);
    float lSW = lumaOf(Texel(tex, uv + vec2(-1.0, 1.0) * px).rgb);
    float lSE = lumaOf(Texel(tex, uv + vec2(1.0, 1.0) * px).rgb);
    float lM = lumaOf(cM);
    float lMin = min(lM, min(min(lNW, lNE), min(lSW, lSE)));
    float lMax = max(lM, max(max(lNW, lNE), max(lSW, lSE)));
    if (lMax - lMin < max(0.0312, lMax * 0.125)) { return vec4(cM, 1.0); }
    vec2 d = vec2(-((lNW + lNE) - (lSW + lSE)), ((lNW + lSW) - (lNE + lSE)));
    float red = max((lNW + lNE + lSW + lSE) * 0.03125, 1.0 / 128.0);
    float rcp = 1.0 / (min(abs(d.x), abs(d.y)) + red);
    d = clamp(d * rcp, vec2(-8.0), vec2(8.0)) * px;
    vec3 a = 0.5 * (Texel(tex, uv + d * (1.0 / 3.0 - 0.5)).rgb + Texel(tex, uv + d * (2.0 / 3.0 - 0.5)).rgb);
    vec3 b = a * 0.5 + 0.25 * (Texel(tex, uv - d * 0.5).rgb + Texel(tex, uv + d * 0.5).rgb);
    float lB = lumaOf(b);
    return vec4((lB < lMin || lB > lMax) ? a : b, 1.0);
}
]]

-- contrast-adaptive sharpen (5 taps); amount 0 = a plain copy
M.SHARPEN = [[
uniform vec2 px;
uniform float amount;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = Texel(tex, uv).rgb;
    if (amount <= 0.0) { return vec4(c, 1.0); }
    vec3 a = Texel(tex, uv + vec2(0.0, -px.y)).rgb;
    vec3 b = Texel(tex, uv + vec2(-px.x, 0.0)).rgb;
    vec3 d = Texel(tex, uv + vec2(px.x, 0.0)).rgb;
    vec3 e = Texel(tex, uv + vec2(0.0, px.y)).rgb;
    vec3 mn = min(c, min(min(a, b), min(d, e)));
    vec3 mx = max(c, max(max(a, b), max(d, e)));
    vec3 amp = sqrt(clamp(min(mn, 1.0 - mx) / max(mx, vec3(1e-4)), 0.0, 1.0));
    vec3 w = -amp * mix(0.125, 0.2, amount);
    return vec4(clamp((c + (a + b + d + e) * w) / (1.0 + 4.0 * w), 0.0, 1.0), 1.0);
}
]]

-- a disc on the ground under a character (blob shadow): world-space quad
M.BLOB = [[
varying vec2 vLocal;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vLocal = vertex_position.xz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec4 blob;
uniform float strength;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float r = length(vLocal - blob.xy) / blob.z;
    float a = (1.0 - smoothstep(0.35, 1.0, r)) * strength;
    if (a <= 0.003) { discard; }
    return vec4(0.0, 0.0, 0.0, a);
}
#endif
]]

-- ---- graphics round 2 ----------------------------------------------------------------

-- the depth pyramid for SSR: level 0 = the eye distance at half resolution
-- (the closest of 2x2), each next level the closest of its 2x2
M.HIZ0 = M.COMMON .. [[
uniform Image depthTex;
uniform vec2 srcPx;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float a = -viewPos(depthTex, uv + vec2(-0.5, -0.5) * srcPx).z;
    float b = -viewPos(depthTex, uv + vec2(0.5, -0.5) * srcPx).z;
    float c = -viewPos(depthTex, uv + vec2(-0.5, 0.5) * srcPx).z;
    float d = -viewPos(depthTex, uv + vec2(0.5, 0.5) * srcPx).z;
    return vec4(min(min(a, b), min(c, d)), 0.0, 0.0, 1.0);
}
]]
M.HIZ_DOWN = [[
uniform vec2 srcPx;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float a = Texel(tex, uv + vec2(-0.5, -0.5) * srcPx).r;
    float b = Texel(tex, uv + vec2(0.5, -0.5) * srcPx).r;
    float c = Texel(tex, uv + vec2(-0.5, 0.5) * srcPx).r;
    float d = Texel(tex, uv + vec2(0.5, 0.5) * srcPx).r;
    return vec4(min(min(a, b), min(c, d)), 0.0, 0.0, 1.0);
}
]]

-- SSR, graphics round 2: a view-space march that skips ahead while the ray
-- is in front of the closest surface of a whole pyramid cell (Hi-Z: levels 0-4
-- of the depth pyramid above), refined by bisection; reflectivity from the
-- normal target (material: metal / water / gloss); rays that leave the
-- screen or hit nothing take the environment probe (a blurred low-resolution
-- copy of the scene, looked up where the ray leaves the screen) - still
-- screen space, NOT ray tracing.
M.SSR2 = M.COMMON .. [[
uniform Image depthTex;
uniform Image normalTex;
uniform Image sceneTex;
uniform Image envTex;
uniform Image hiz0;
uniform Image hiz1;
uniform Image hiz2;
uniform Image hiz3;
uniform Image hiz4;
uniform float steps;
uniform float maxDist;
uniform float thickness;
uniform float useHiz;
uniform float envAmount;
uniform vec2 fullSize;
float cellMin(int lv, vec2 q)
{
    if (lv <= 0) { return Texel(hiz0, q).r; }
    if (lv == 1) { return Texel(hiz1, q).r; }
    if (lv == 2) { return Texel(hiz2, q).r; }
    if (lv == 3) { return Texel(hiz3, q).r; }
    return Texel(hiz4, q).r;
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 g = Texel(normalTex, uv);
    float refl = g.z;
    if (refl < 0.01) { return vec4(0.0); }
    vec3 P = viewPos(depthTex, uv);
    vec3 N = gNormal(normalTex, uv);
    vec3 V = normalize(P);
    vec3 R = normalize(reflect(V, N));
    float fres = 0.35 + 0.65 * pow(1.0 - clamp(dot(-V, N), 0.0, 1.0), 4.0);
    float jitter = hash12(uv * fullSize);
    // a step about two pixels long at the start, growing with distance
    float pxAngle = 2.0 / max(fullSize.y, 1.0);
    float base = max(0.6, -P.z * pxAngle * 2.0);
    float t = base * (0.5 + jitter);
    int lv = 0;
    vec2 hit = vec2(-1.0);
    vec2 lastUv = uv;
    float lastT = 0.0;
    for (int i = 0; i < 64; i++) {
        if (float(i) >= steps || t > maxDist) { break; }
        vec3 Q = P + R * t;
        if (Q.z > -2.0) { break; }
        vec2 q = toUv(Q);
        if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) { break; }
        lastUv = q;
        float qd = -Q.z;
        float step = max(base, qd * pxAngle * 2.0);
        if (useHiz > 0.5 && lv > 0 && qd < cellMin(lv, q) - 0.5) {
            // in front of everything in this cell: a long step, one level up
            lastT = t;
            t += step * exp2(float(lv));
            lv = min(lv + 1, 4);
            continue;
        }
        float sz = -viewPos(depthTex, q).z;
        float dz = qd - sz;
        if (dz > 0.0 && dz < thickness * (1.0 + t * 0.02)) {
            float a = lastT;
            float b = t;
            for (int k = 0; k < 5; k++) {
                float m = (a + b) * 0.5;
                vec3 M3 = P + R * m;
                float md = -viewPos(depthTex, toUv(M3)).z;
                if (-M3.z > md) { b = m; } else { a = m; }
            }
            hit = toUv(P + R * b);
            t = b;
            break;
        }
        if (dz > 0.0 && lv > 0) { lv = 0; t = lastT; continue; }
        lastT = t;
        t += step;
        if (useHiz > 0.5 && dz < -thickness) { lv = min(lv + 1, 4); }
    }
    if (hit.x < 0.0) {
        // missed: the environment probe where the ray left the screen
        if (envAmount <= 0.0 || R.z > 0.2) { return vec4(0.0); }
        vec3 Qf = P + R * maxDist;
        vec2 e = clamp(toUv(Qf), vec2(0.0), vec2(1.0));
        if (Qf.z > -2.0) { e = clamp(lastUv + R.xy * vec2(0.5, -0.5), vec2(0.0), vec2(1.0)); }
        vec3 ec = Texel(envTex, e).rgb;
        return vec4(ec, clamp(refl * fres * envAmount, 0.0, 1.0));
    }
    vec2 edge = smoothstep(vec2(0.0), vec2(0.1), hit) * (1.0 - smoothstep(vec2(0.9), vec2(1.0), hit));
    float fade = edge.x * edge.y * (1.0 - clamp(t / maxDist, 0.0, 1.0));
    vec3 c = Texel(sceneTex, hit).rgb;
    // past the screen edge the probe takes over
    vec3 ec = Texel(envTex, hit).rgb;
    c = mix(ec, c, fade);
    return vec4(c, clamp(refl * fres * mix(envAmount, 2.6, fade), 0.0, 1.0));
}
]]

-- scene x AO (+ the scene's own average colour in the occluded part) +
-- reflections (+ depth of field), into the HDR composite
M.COMPOSITE2 = M.COMMON .. [[
uniform Image aoTex;
uniform Image ssrTex;
uniform Image blurTex;
uniform Image depthTex;
uniform Image envTex;
uniform float aoOn;
uniform float ssrOn;
uniform float dofOn;
uniform float ambOn;
uniform float focusZ;
uniform float focusRange;
// graphics round 5: the material AO (aux target): min with SSAO, multi-bounce
uniform Image auxTex;
uniform float auxOn;
vec3 mbAo(float v, vec3 a)
{
    vec3 A = 2.0404 * a - 0.3324;
    vec3 B = -4.7951 * a + 0.6417;
    vec3 C = 2.7552 * a + 0.6903;
    return max(vec3(v), ((v * A + B) * v + C) * v);
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = Texel(tex, uv).rgb;
    if (auxOn > 0.5) {
        float ao = aoOn > 0.5 ? min(Texel(aoTex, uv).r, Texel(auxTex, uv).r) : Texel(auxTex, uv).r;
        vec3 occl = c * mbAo(ao, clamp(c, 0.0, 1.0));
        if (ambOn > 0.5) {
            vec3 avg = Texel(envTex, vec2(0.5, 0.5)).rgb;
            float l = max(dot(avg, vec3(0.333)), 1e-3);
            occl += c * (1.0 - ao) * 0.35 * (avg / l) * min(l * 2.0, 1.0);
        }
        c = occl;
    } else if (aoOn > 0.5) {
        float ao = Texel(aoTex, uv).r;
        vec3 occl = c * ao;
        if (ambOn > 0.5) {
            // the light the occluded part loses comes back tinted by the scene's average
            vec3 avg = Texel(envTex, vec2(0.5, 0.5)).rgb;
            float l = max(dot(avg, vec3(0.333)), 1e-3);
            occl += c * (1.0 - ao) * 0.35 * (avg / l) * min(l * 2.0, 1.0);
        }
        c = occl;
    }
    if (ssrOn > 0.5) {
        vec4 r = Texel(ssrTex, uv);
        c = mix(c, c * 0.6 + r.rgb, r.a * 0.85);
    }
    if (dofOn > 0.5) {
        float f = -viewPos(depthTex, vec2(0.5, 0.5)).z;
        f = min(f, -viewPos(depthTex, vec2(0.45, 0.5)).z);
        f = min(f, -viewPos(depthTex, vec2(0.55, 0.5)).z);
        f = min(f, -viewPos(depthTex, vec2(0.5, 0.42)).z);
        f = min(f, -viewPos(depthTex, vec2(0.5, 0.58)).z);
        f = focusZ > 0.0 ? focusZ : f;
        float z = -viewPos(depthTex, uv).z;
        float coc = clamp(abs(z - f) / (f * focusRange) - 0.2, 0.0, 0.75);
        c = mix(c, Texel(blurTex, uv).rgb, coc);
    }
    return vec4(c, 1.0);
}
]]

-- TAA resolve (HDR, before bloom): this frame's (jittered) colour blended
-- with the history, reprojected through the depth buffer with the last
-- frame's view-projection, clamped to this frame's 3x3 neighbourhood
-- (YCoCg box), luminance-weighted. People who move have no motion vectors:
-- the clamp keeps their ghosting short.
M.TAA = [[
uniform Image histTex;
uniform Image depthTex;
uniform mat4 reproj;
uniform vec2 px;
uniform float blend;
uniform float valid;
uniform Image velTex;
uniform float useVel;
vec3 toY(vec3 c) { return vec3(0.25 * c.r + 0.5 * c.g + 0.25 * c.b, 0.5 * c.r - 0.5 * c.b, -0.25 * c.r + 0.5 * c.g - 0.25 * c.b); }
vec3 fromY(vec3 y) { return vec3(y.x + y.y - y.z, y.x + y.z, y.x - y.y - y.z); }
vec3 tm(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 itm(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 1e-3); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 cur = tm(Texel(tex, uv).rgb);
    if (valid < 0.5) { return vec4(itm(cur), 1.0); }
    vec3 mn = vec3(1e9);
    vec3 mx = vec3(-1e9);
    vec3 m1 = vec3(0.0);
    vec3 m2 = vec3(0.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec3 s = toY(tm(Texel(tex, uv + vec2(float(x), float(y)) * px).rgb));
            m1 += s;
            m2 += s * s;
        }
    }
    m1 /= 9.0;
    vec3 sd = sqrt(max(m2 / 9.0 - m1 * m1, 0.0));
    mn = m1 - sd * 1.25;
    mx = m1 + sd * 1.25;
    float d = Texel(depthTex, uv).r;
    vec4 pc = reproj * vec4(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, d * 2.0 - 1.0, 1.0);
    vec2 pn = pc.xy / pc.w;
    vec2 puv = vec2(pn.x * 0.5 + 0.5, 0.5 - pn.y * 0.5);
    // round 3: a character's own motion vector where one was written
    if (useVel > 0.5) {
        vec4 mv = Texel(velTex, uv);
        if (mv.a > 0.5) { puv = uv - mv.xy; }
    }
    if (puv.x < 0.0 || puv.y < 0.0 || puv.x > 1.0 || puv.y > 1.0) { return vec4(itm(cur), 1.0); }
    vec3 h = toY(tm(Texel(histTex, puv).rgb));
    h = fromY(clamp(h, mn, mx));
    float vel = length((puv - uv) / px);
    float w = blend * clamp(1.0 - vel * 0.02, 0.6, 1.0);
    return vec4(itm(mix(cur, h, w)), 1.0);
}
]]

-- EDGE-ADAPTIVE upscale (FSR1-style, hand-written; not AI, not AMD's
-- code): 12 taps around the output point, a Lanczos-2-like kernel
-- stretched along the local edge direction (from the luma gradient), the
-- result clamped to the nearest 2x2 (no ringing)
M.EASU = [[
uniform vec2 srcSize;
float lumaE(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float lanczos2(float x2) { float w = 2.0 / 5.0 * x2 - 1.0; float b = 1.0 / 4.0 * x2 - 1.0; return (25.0 / 16.0 * w * w - (25.0 / 16.0 - 1.0)) * (b * b); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 sp = uv * srcSize - 0.5;
    vec2 fp = floor(sp);
    vec2 f = sp - fp;
    vec2 ip = 1.0 / srcSize;
    vec2 c0 = (fp + 0.5) * ip;
    // the 2x2 around the point + the 8 neighbours of it (a 12-tap cross)
    vec3 b = Texel(tex, c0 + vec2(0.0, -1.0) * ip).rgb;
    vec3 c = Texel(tex, c0 + vec2(1.0, -1.0) * ip).rgb;
    vec3 e = Texel(tex, c0 + vec2(-1.0, 0.0) * ip).rgb;
    vec3 F = Texel(tex, c0).rgb;
    vec3 G = Texel(tex, c0 + vec2(1.0, 0.0) * ip).rgb;
    vec3 h = Texel(tex, c0 + vec2(2.0, 0.0) * ip).rgb;
    vec3 i = Texel(tex, c0 + vec2(-1.0, 1.0) * ip).rgb;
    vec3 J = Texel(tex, c0 + vec2(0.0, 1.0) * ip).rgb;
    vec3 K = Texel(tex, c0 + vec2(1.0, 1.0) * ip).rgb;
    vec3 l = Texel(tex, c0 + vec2(2.0, 1.0) * ip).rgb;
    vec3 n = Texel(tex, c0 + vec2(0.0, 2.0) * ip).rgb;
    vec3 o = Texel(tex, c0 + vec2(1.0, 2.0) * ip).rgb;
    // edge direction from the luma gradient of the inner 2x2
    float lF = lumaE(F), lG = lumaE(G), lJ = lumaE(J), lK = lumaE(K);
    vec2 dir = vec2((lG - lF) + (lK - lJ), (lJ - lF) + (lK - lG));
    float len = length(dir);
    dir = len > 1e-5 ? dir / len : vec2(1.0, 0.0);
    float stretch = clamp(len * 4.0, 0.0, 1.0);
    vec2 ax = vec2(1.0 + stretch, 1.0 - 0.5 * stretch);
    vec3 acc = vec3(0.0);
    float wsum = 0.0;
    vec2 offs[12];
    offs[0] = vec2(0.0, -1.0); offs[1] = vec2(1.0, -1.0); offs[2] = vec2(-1.0, 0.0); offs[3] = vec2(0.0, 0.0);
    offs[4] = vec2(1.0, 0.0); offs[5] = vec2(2.0, 0.0); offs[6] = vec2(-1.0, 1.0); offs[7] = vec2(0.0, 1.0);
    offs[8] = vec2(1.0, 1.0); offs[9] = vec2(2.0, 1.0); offs[10] = vec2(0.0, 2.0); offs[11] = vec2(1.0, 2.0);
    vec3 cols[12];
    cols[0] = b; cols[1] = c; cols[2] = e; cols[3] = F; cols[4] = G; cols[5] = h;
    cols[6] = i; cols[7] = J; cols[8] = K; cols[9] = l; cols[10] = n; cols[11] = o;
    for (int k = 0; k < 12; k++) {
        vec2 d = offs[k] - f;
        // rotate into the edge frame: long along the edge, short across it
        vec2 r = vec2(dot(d, vec2(-dir.y, dir.x)), dot(d, dir)) / ax;
        float x2 = min(dot(r, r), 4.0);
        float w = lanczos2(x2);
        acc += cols[k] * w;
        wsum += w;
    }
    vec3 res = acc / max(wsum, 1e-4);
    vec3 mn = min(min(F, G), min(J, K));
    vec3 mx = max(max(F, G), max(J, K));
    return vec4(clamp(res, mn, mx), 1.0);
}
]]

-- RCAS-like sharpen after EASU (robust contrast-adaptive, 5 taps)
M.RCAS = [[
uniform vec2 px;
uniform float sharp;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 e = Texel(tex, uv).rgb;
    vec3 b = Texel(tex, uv + vec2(0.0, -px.y)).rgb;
    vec3 d = Texel(tex, uv + vec2(-px.x, 0.0)).rgb;
    vec3 f = Texel(tex, uv + vec2(px.x, 0.0)).rgb;
    vec3 h = Texel(tex, uv + vec2(0.0, px.y)).rgb;
    vec3 mn = min(min(b, d), min(f, h));
    vec3 mx = max(max(b, d), max(f, h));
    vec3 hitMin = mn / (4.0 * max(mx, vec3(1e-4)));
    vec3 hitMax = (1.0 - mx) / (4.0 * mn - 4.0 - 1e-4);
    vec3 lobeRGB = max(-hitMin, hitMax);
    float lobe = max(-0.1875, min(max(lobeRGB.r, max(lobeRGB.g, lobeRGB.b)), 0.0)) * sharp;
    vec3 c = (lobe * (b + d + f + h) + e) / (4.0 * lobe + 1.0);
    return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]

-- a particle inside the scene pass: its texture x colour, faded where it
-- meets the scene's depth (soft), brighter than 1 when it is a glow (HDR, so
-- the bloom picks it up)
M.PARTICLE = M.COMMON .. [[
uniform Image depthTex;
uniform vec2 sceneSize;
uniform float pDist;
uniform float soft;
uniform float gain;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = Texel(tex, uv) * colour;
    vec2 suv = screen / sceneSize;
    float sd = -viewPos(depthTex, suv).z;
    float k = clamp((sd - pDist) / soft, 0.0, 1.0);
    t.a *= k;
    t.rgb *= gain;
    return t;
}
]]

-- a 16-sample hemisphere kernel (deterministic; more samples near the centre)
function M.kernel(n)
  n = n or 16
  local out = {}
  local seed = 12345
  local function rnd()
    seed = (seed * 1103515245 + 12345) % 2147483648
    return seed / 2147483648
  end
  for i = 1, n do
    local x, y, z
    repeat
      x, y, z = rnd() * 2 - 1, rnd() * 2 - 1, rnd()
    until x * x + y * y + z * z <= 1 and x * x + y * y + z * z > 0.01
    local l = math.sqrt(x * x + y * y + z * z)
    local s = (i - 1) / n
    s = 0.15 + 0.85 * s * s
    out[i] = { x / l * s, y / l * s, z / l * s }
  end
  return out
end

return M
