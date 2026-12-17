-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SHADER SOURCES FOR THE TEXTURE ENHANCER (texture round 1). Shader code and
-- constants only: no game data.
--
-- Pre-process (original size, rgba16f): BLEED (colour of see-through texels
-- from their opaque neighbours, so nothing dark bleeds into cut-out edges),
-- DEBLOCK (GameCube CMPR = S3TC 4x4 blocks: a weak filter across block
-- borders where the step is small, as video codecs do it), DEBAND (an
-- edge-preserving range filter tuned to the format's quantisation step:
-- I4 / C4 palettes / RGB565 / CMPR endpoints), DE-LIGHT (frequency
-- separation: the log-luminance blurred wide and edge-aware is the baked
-- shading; the colour is divided by it, part way).
-- Upscale: TexEnhanceNet (RGB); ALPHA_UP for the alpha (bicubic, cut-outs
-- re-sharpened to a narrow edge).
-- PBR (upscaled size): HEIGHT (multi-scale band-pass of the luminance from
-- a mip pyramid, edge-aware), NORMAL (Sobel of the height at two scales),
-- ORM (ambient occlusion from the height's neighbourhood, roughness from the
-- material kind refined by brightness / saturation, metal from the kind).
-- DETAIL: a procedural tileable micro-normal map (not from the disc).
-- The scene variant patch (VARIANT_*) reads the baked maps (TexEnhance.patchVariant).

local S = {}

S.BLEED = [[
uniform vec2 size;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    if (c.a > 0.5) { return c; }
    vec3 sum = vec3(0.0);
    float n = 0.0;
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            vec4 q = Texel(tex, uv + vec2(float(i), float(j)) / size);
            if (q.a > 0.5) { sum += q.rgb; n += 1.0; }
        }
    }
    if (n > 0.0) { return vec4(sum / n, 1.0); }
    return vec4(c.rgb, 0.0);
}
]]

-- dir (1, 0) / (0, 1); strength 0..1; the block is 4 texels
S.DEBLOCK = [[
uniform vec2 size;
uniform vec2 dir;
uniform float strength;
uniform float thresh;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 px = floor(screen);
    float pos = dot(px, dir);
    float m = mod(pos, 4.0);
    vec4 c = Texel(tex, uv);
    // only the two texels on each side of a block border move
    if (m > 0.5 && m < 2.5) { return c; }
    vec2 d = dir / size;
    vec4 p1, p0, q0, q1;
    if (m < 0.5) { p1 = Texel(tex, uv - 2.0 * d); p0 = Texel(tex, uv - d); q0 = c; q1 = Texel(tex, uv + d); }
    else { p1 = Texel(tex, uv - d); p0 = c; q0 = Texel(tex, uv + d); q1 = Texel(tex, uv + 2.0 * d); }
    vec3 step0 = q0.rgb - p0.rgb;
    float edge = max(abs(step0.r), max(abs(step0.g), abs(step0.b)));
    float inner = max(length(p1.rgb - p0.rgb), length(q1.rgb - q0.rgb));
    // a real edge (large step, or texture detail on either side) is kept
    float k = strength * (1.0 - smoothstep(thresh * 0.5, thresh, edge)) * (1.0 - smoothstep(thresh * 0.5, thresh, inner));
    vec3 delta = clamp((step0 * 4.0 + (p1.rgb - q1.rgb)) / 8.0, -thresh, thresh) * k;
    if (m < 0.5) { c.rgb -= delta; } else { c.rgb += delta; }
    return c;
}
]]

-- q: the quantisation step of the format; 5x5 range-weighted mean
S.DEBAND = [[
uniform vec2 size;
uniform float q;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    vec3 sum = vec3(0.0);
    float wsum = 0.0;
    float sig = 1.25 * q;
    for (int j = -2; j <= 2; j++) {
        for (int i = -2; i <= 2; i++) {
            vec4 s = Texel(tex, uv + vec2(float(i), float(j)) / size);
            vec3 d = s.rgb - c.rgb;
            float r = dot(d, d) / (sig * sig);
            float w = exp(-r) * exp(-float(i * i + j * j) / 4.5) * step(0.5, s.a + step(c.a, 0.5));
            sum += s.rgb * w;
            wsum += w;
        }
    }
    return vec4(sum / max(wsum, 1e-5), c.a);
}
]]

-- log2 luminance into r (and g = 1 for the mean), alpha kept
S.LOGLUM = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    return vec4(log2(max(l, 0.02)), 1.0, 0.0, 1.0);
}
]]

-- separable cross-bilateral blur of the log-luminance (wide; edge-aware)
S.DELIGHT_BLUR = [[
uniform vec2 size;
uniform vec2 dir;
uniform float stride;
uniform float sigmaR;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float c = Texel(tex, uv).r;
    float sum = 0.0;
    float wsum = 0.0;
    for (int i = -8; i <= 8; i++) {
        float s = Texel(tex, uv + dir * float(i) * stride / size).r;
        float d = (s - c) / sigmaR;
        float w = exp(-float(i * i) / 24.0) * exp(-d * d);
        sum += s * w;
        wsum += w;
    }
    return vec4(sum / wsum, 1.0, 0.0, 1.0);
}
]]

-- albedo = colour * (wide / shading) ^ strength: the shading (mid blur) is
-- taken relative to a 4x wider edge-aware blur, not the texture's global mean,
-- so an atlas's separate parts (and its empty space) keep their own brightness;
-- the gain is clamped to +-0.4 stops
S.DELIGHT_APPLY = [[
uniform Image shade;
uniform Image wide;
uniform float strength;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float s = Texel(shade, uv).r;
    float w = Texel(wide, uv).r;
    float gain = exp2(clamp((w - s) * strength, -0.4, 0.4));
    return vec4(clamp(c.rgb * gain, 0.0, 1.0), c.a);
}
]]

-- alpha: Catmull-Rom from the original (nearest-filtered `tex`), cut-outs
-- re-sharpened (edge width ~ one source texel / scale)
S.ALPHA_UP = [[
uniform vec2 srcSize;
uniform float cutout;
uniform float edge;
float cr(float x) {
    x = abs(x);
    if (x < 1.0) { return 1.5 * x * x * x - 2.5 * x * x + 1.0; }
    if (x < 2.0) { return -0.5 * x * x * x + 2.5 * x * x - 4.0 * x + 2.0; }
    return 0.0;
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 p = uv * srcSize - 0.5;
    vec2 f = floor(p);
    vec2 t = p - f;
    float a = 0.0;
    for (int j = -1; j <= 2; j++) {
        for (int i = -1; i <= 2; i++) {
            vec2 q = (f + vec2(float(i), float(j)) + 0.5) / srcSize;
            a += Texel(tex, q).a * cr(float(i) - t.x) * cr(float(j) - t.y);
        }
    }
    a = clamp(a, 0.0, 1.0);
    if (cutout > 0.5) { a = smoothstep(0.5 - edge, 0.5 + edge, a); }
    return vec4(a, a, a, 1.0);
}
]]

-- the upscaled RGB + the alpha
S.COMBINE = [[
uniform Image alphaTex;
uniform float hasAlpha;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 c = clamp(Texel(tex, uv).rgb, 0.0, 1.0);
    float a = hasAlpha > 0.5 ? Texel(alphaTex, uv).r : 1.0;
    return vec4(c, a);
}
]]

-- luminance of the albedo (for the PBR pyramid)
S.LUM = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    float mx = max(c.r, max(c.g, c.b));
    float mn = min(c.r, min(c.g, c.b));
    return vec4(l, mx > 0.001 ? (mx - mn) / mx : 0.0, c.a, 1.0);
}
]]

-- height: a band-pass stack of the luminance (mip levels 0..5 of `tex`),
-- each band clamped (a paint line is not a cliff) and weighted towards the
-- coarse bands; dark = low. Saturated colour edges count less (a hue change is
-- usually paint, not relief).
S.HEIGHT = [[
uniform float levels;
uniform float invert;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l0 = textureLod(tex, uv, 0.0);
    float h = 0.0;
    float wsum = 0.0;
    float prev = l0.r;
    for (int i = 1; i <= 6; i++) {
        if (float(i) > levels) { break; }
        float li = textureLod(tex, uv, float(i)).r;
        float band = clamp((prev - li) * 3.0, -1.0, 1.0);
        float w = 0.5 + 0.25 * float(i);
        h += band * w;
        wsum += w;
        prev = li;
    }
    h = h / max(wsum, 1e-3);
    h *= 1.0 - 0.5 * l0.g;
    if (invert > 0.5) { h = -h; }
    return vec4(clamp(0.5 + h, 0.0, 1.0), 0.0, 0.0, 1.0);
}
]]

-- normal (tangent space, +x right, +y = +v / down the image) from the height
-- at full and half scale; packed 0.5 + 0.5 n, alpha = height
S.NORMAL = [[
uniform vec2 size;
uniform float strength;
float hAt(Image t, vec2 uv, float lod) { return textureLod(t, uv, lod).r; }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 e = 1.0 / size;
    float gx = 0.0;
    float gy = 0.0;
    for (int s = 0; s < 2; s++) {
        float lod = float(s);
        vec2 d = e * exp2(lod);
        float tl = hAt(tex, uv + vec2(-d.x, -d.y), lod), t = hAt(tex, uv + vec2(0.0, -d.y), lod), tr = hAt(tex, uv + vec2(d.x, -d.y), lod);
        float l = hAt(tex, uv + vec2(-d.x, 0.0), lod), r = hAt(tex, uv + vec2(d.x, 0.0), lod);
        float bl = hAt(tex, uv + vec2(-d.x, d.y), lod), b = hAt(tex, uv + vec2(0.0, d.y), lod), br = hAt(tex, uv + vec2(d.x, d.y), lod);
        float w = s == 0 ? 1.0 : 0.6;
        gx += w * ((tr + 2.0 * r + br) - (tl + 2.0 * l + bl));
        gy += w * ((bl + 2.0 * b + br) - (tl + 2.0 * t + tr));
    }
    vec3 n = normalize(vec3(-gx * strength, -gy * strength, 1.0));
    return vec4(n * 0.5 + 0.5, textureLod(tex, uv, 0.0).r);
}
]]

-- AO (R), roughness (G), metal (B). `tex` = the height with mips, lumTex = LUM.
S.ORM = [[
uniform Image lumTex;
uniform float baseRough;
uniform float metal;
uniform float aoStrength;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float h = textureLod(tex, uv, 0.0).r;
    float occ = 0.0;
    for (int i = 1; i <= 4; i++) {
        float hi = textureLod(tex, uv, float(i)).r;
        occ += max(hi - h, 0.0) * (1.0 / float(i));
    }
    float ao = clamp(1.0 - occ * aoStrength, 0.35, 1.0);
    vec4 L = Texel(lumTex, uv);
    float lum = L.r;
    float sat = L.g;
    float rough = baseRough - 0.22 * smoothstep(0.45, 0.9, lum) * (1.0 - sat) + 0.12 * (1.0 - smoothstep(0.1, 0.35, lum));
    // fine detail (height far from its blur) reads as rougher
    float detail = abs(h - textureLod(tex, uv, 1.0).r);
    rough += detail * 0.8;
    return vec4(ao, clamp(rough, 0.04, 1.0), metal, 1.0);
}
]]

-- procedural tileable detail normal (value noise on a torus, 4 octaves)
S.DETAIL = [[
uniform float period;
float hash(vec2 p) { p = mod(p, period); return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p, float per) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash(mod(i, per));
    float b = hash(mod(i + vec2(1.0, 0.0), per));
    float c = hash(mod(i + vec2(0.0, 1.0), per));
    float d = hash(mod(i + vec2(1.0, 1.0), per));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float fbm(vec2 uv) {
    float s = 0.0;
    float amp = 0.5;
    float per = 8.0;
    for (int o = 0; o < 4; o++) {
        s += amp * noise(uv * per, per);
        per *= 2.0;
        amp *= 0.5;
    }
    return s;
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float e = 1.0 / 256.0;
    float hx = fbm(uv + vec2(e, 0.0)) - fbm(uv - vec2(e, 0.0));
    float hy = fbm(uv + vec2(0.0, e)) - fbm(uv - vec2(0.0, e));
    vec3 n = normalize(vec3(-hx * 6.0, -hy * 6.0, 1.0));
    return vec4(n * 0.5 + 0.5, 1.0);
}
]]

-- the colour with alpha 1 (what the external tool is given)
S.OPAQUE = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return vec4(clamp(Texel(tex, uv).rgb, 0.0, 1.0), 1.0);
}
]]

-- ---- the scene-variant patch (applied to GfxShaders.variant's output) ------------------------
S.VARIANT_DECL = [[
uniform Image texNrm;
uniform Image texOrm;
uniform Image texDetail;
uniform float texMapOn;
uniform float texNrmStrength;
uniform float texAoStrength;
uniform float texDetailOn;
uniform float texFrameFix;
#ifdef GL_ES
#define TEXHP highp
#else
#define TEXHP
#endif
vec2 texUV = vec2(0.0);
vec4 texORM = vec4(1.0, 0.6, 0.0, 1.0);
]]

-- before the shadow lookup in ngShade: the baked normal map through a
-- cotangent frame from screen derivatives (no tangents in the vertex data)
S.VARIANT_NORMAL = [[
    if (texMapOn > 0.5 && ngOn > 0.5 && nearK > 0.0) {
        vec3 tn = Texel(texNrm, texUV).xyz * 2.0 - 1.0;
        if (texDetailOn > 0.5) {
            vec3 dn = Texel(texDetail, texUV * 6.0).xyz * 2.0 - 1.0;
            tn = vec3(tn.xy + dn.xy * 0.25, tn.z);
        }
        // texture round 6: highp on GLES (TEXHP; empty on desktop) - in mediump (fp16) the frame's
        // squared length (~1e-6) flushed to 0 and phones never showed the baked normal map
        TEXHP vec3 tdp1 = dFdx(P);
        TEXHP vec3 tdp2 = dFdy(P);
        TEXHP vec2 tduv1 = dFdx(texUV);
        TEXHP vec2 tduv2 = dFdy(texUV);
        TEXHP vec3 tp2 = cross(tdp2, N);
        TEXHP vec3 tp1 = cross(N, tdp1);
        TEXHP vec3 TT = tp2 * tduv1.x + tp1 * tduv2.x;
        TEXHP vec3 TB = tp2 * tduv1.y + tp1 * tduv2.y;
        TEXHP float tim = max(dot(TT, TT), dot(TB, TB));
        if (tim > 1e-20) {
            tim = inversesqrt(tim);
            tim *= mix(1.0, sign(dot(tdp1, tp2)), texFrameFix);
            vec3 Nm = normalize(TT * tim * tn.x * texNrmStrength + TB * tim * tn.y * texNrmStrength + N * max(tn.z, 0.05));
            N = normalize(mix(N, Nm, nearK));
        }
        texORM = Texel(texOrm, texUV);
    }
]]

-- after the gloss guess: the baked roughness / metal / AO win
S.VARIANT_GLOSS = [[
    if (texMapOn > 0.5) {
        gloss = mix(gloss, max(1.0 - texORM.g, 0.85 * max(metal, texORM.b)), 0.85);
        col *= mix(1.0, texORM.r, texAoStrength);
    }
]]

return S
