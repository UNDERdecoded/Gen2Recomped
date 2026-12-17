-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 4: shader sources for the texture-type-aware upscale
-- (TexEdge). Shader code and constants only: no game data, no weights.
--
-- The edge scaler (EDGE_UP) is written here from first principles (no code
-- from xBRZ / ScaleFX / MMPX was used; it is not a pixel-art rule table): per
-- output pixel, the 4x4 source neighbourhood that a Catmull-Rom filter reads
-- is fitted with a TWO-COLOUR model (the principal colour axis, as an S3TC /
-- BTC encoder does). Where the neighbourhood really is two colours (bimodal
-- along the axis, small off-axis residual, enough contrast) the output takes
-- one of the two cluster colours, switching where the Catmull-Rom
-- interpolation of the membership crosses one half, anti-aliased over one
-- output pixel (the signed distance from the analytic gradient). Elsewhere it
-- is Catmull-Rom clamped to the inner 2x2's range (no ringing). Every output
-- colour is a mix of colours present in the 4x4 source window, so nothing
-- is invented; a straight edge between two texels lands where the source edge
-- is, so the box-downscaled result returns the source.
--
-- REGION and PRIOR run at the original size; BLEND mixes the network with the
-- edge scaler per output pixel; DOWN / CMP / MASK / SAFEMIX are the safety
-- check (downscale back, compare with the source, fall back per region).

local S = {}

-- shared: Catmull-Rom weights and their derivatives
S.CR = [[
void crW(float t, out float w[4], out float d[4]) {
    float t2 = t * t, t3 = t2 * t;
    w[0] = -0.5 * t3 + t2 - 0.5 * t;
    w[1] = 1.5 * t3 - 2.5 * t2 + 1.0;
    w[2] = -1.5 * t3 + 2.0 * t2 + 0.5 * t;
    w[3] = 0.5 * t3 - 0.5 * t2;
    d[0] = -1.5 * t2 + 2.0 * t - 0.5;
    d[1] = 4.5 * t2 - 5.0 * t;
    d[2] = -4.5 * t2 + 4.0 * t + 0.5;
    d[3] = 1.5 * t2 - t;
}
]]

-- the two-colour fit: the two colours come from the INNER 2x2 (the farthest pair: a third
-- colour further out does not spoil an edge between the two nearest); every texel of the 4x4 is
-- projected onto that pair's axis (u clamped to 0..1). Texels off the axis (a third colour) are
-- left out of the bimodality and the cluster means; one in the inner 2x2 makes the residual big.
S.FIT = [[
struct Fit { vec3 c0; vec3 c1; float range; float bimodal; float resid; float nmin; float u[16]; };
Fit fit16(vec3 c[16]) {
    Fit F;
    int ia = 5, ib = 6;
    float best = -1.0;
    int inner[4] = int[4](5, 6, 9, 10);
    for (int a = 0; a < 4; a++) {
        for (int b = a + 1; b < 4; b++) {
            vec3 d = c[inner[a] ] - c[inner[b] ];
            float dd = dot(d, d);
            if (dd > best) { best = dd; ia = inner[a]; ib = inner[b]; }
        }
    }
    vec3 ca = c[ia], cb = c[ib];
    // a fixed order (darker first) so the result does not depend on which pair was found first
    if (dot(ca, vec3(0.299, 0.587, 0.114)) > dot(cb, vec3(0.299, 0.587, 0.114))) { vec3 t = ca; ca = cb; cb = t; }
    vec3 ax = cb - ca;
    float L = length(ax);
    F.range = L;
    vec3 n = L > 1e-5 ? ax / L : vec3(0.57735);
    vec3 s0 = vec3(0.0), s1 = vec3(0.0); float n0 = 0.0, n1 = 0.0;
    float bm = 0.0, bw = 0.0, res = 0.0;
    for (int k = 0; k < 16; k++) {
        vec3 d = c[k] - ca;
        float tp = dot(d, n);
        float u = clamp(tp / max(L, 1e-5), 0.0, 1.0);
        F.u[k] = u;
        float off = length(d - clamp(tp, 0.0, L) * n);
        bool isIn = (k == 5 || k == 6 || k == 9 || k == 10);
        if (isIn) { res = max(res, off); }
        if (off < 0.06 + 0.25 * L) {
            float om = isIn ? 2.0 : 1.0;
            bm += om * 4.0 * u * (1.0 - u); bw += om;
            if (u < 0.5) { s0 += c[k]; n0 += 1.0; } else { s1 += c[k]; n1 += 1.0; }
        }
    }
    F.nmin = min(n0, n1);
    F.c0 = n0 > 0.0 ? s0 / n0 : ca;
    F.c1 = n1 > 0.0 ? s1 / n1 : cb;
    F.bimodal = bw > 0.0 ? 1.0 - bm / bw : 0.0;
    F.resid = res;
    return F;
}
// how much the two-colour model is trusted (0..1)
float hardOf(Fit F) {
    return smoothstep(0.5, 0.8, F.bimodal) * smoothstep(0.05, 0.12, F.range) * (1.0 - smoothstep(0.05, 0.14, F.resid));
}
]]

-- the edge scaler: output size = source * scale; tex = the pre-processed source (nearest, its own wrap)
S.EDGE_UP = S.CR .. S.FIT .. [[
uniform vec2 srcSize;
uniform float scale;
uniform float sharpK;
uniform float smoothSigma;
uniform float smoothMix;
uniform float flatOn;
uniform float flatLo;
uniform float flatHi;
uniform float flatSig;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 b = (floor(screen) + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec2 t = b - f;
    vec3 c[16];
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            c[j * 4 + i] = Texel(tex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb;
        }
    }
    float wx[4], wy[4], dx[4], dy[4];
    crW(t.x, wx, dx);
    crW(t.y, wy, dy);
    vec3 sm = vec3(0.0);
    for (int j = 0; j < 4; j++) { for (int i = 0; i < 4; i++) { sm += c[j * 4 + i] * wx[i] * wy[j]; } }
    // anti-ringing: within the inner 2x2's range
    vec3 mn = min(min(c[5], c[6]), min(c[9], c[10]));
    vec3 mx = max(max(c[5], c[6]), max(c[9], c[10]));
    sm = clamp(sm, mn, mx);
    // a FLAT or MOTTLED window (range under flatHi) is smoothed by a bilateral filter (sigma 1
    // texel, range sigma flatSig around the Catmull-Rom value): what is left of the CMPR blocks,
    // palette steps and painted mottle there is noise, not detail (flat-shaded panels stay flat;
    // a step above flatSig keeps its edge)
    vec3 lo16 = c[0], hi16 = c[0];
    vec3 gsum = vec3(0.0); float gw = 0.0;
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            vec3 q = c[j * 4 + i];
            lo16 = min(lo16, q); hi16 = max(hi16, q);
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            vec3 dq = q - sm;
            float g = exp(-0.5 * dot(dd, dd)) * exp(-0.5 * dot(dq, dq) / (flatSig * flatSig));
            gsum += q * g; gw += g;
        }
    }
    vec3 rg = hi16 - lo16;
    float flatK = (1.0 - smoothstep(flatLo, flatHi, max(rg.r, max(rg.g, rg.b)))) * flatOn;
    sm = mix(sm, gsum / gw, flatK);
    Fit F = fit16(c);
    float hard = hardOf(F) * sharpK;
    if (hard <= 0.0) { return vec4(sm, 1.0); }
    // the membership: half Catmull-Rom (keeps one-texel dots and lines), half a Gaussian
    // (sigma = smoothSigma texels; its contour runs through a staircase's midpoints, so a
    // diagonal or curved edge comes out straight / round instead of stepped)
    float m = 0.0, gx = 0.0, gy = 0.0;
    float gm = 0.0, ggx = 0.0, ggy = 0.0, gs = 0.0;
    float is2 = 1.0 / (smoothSigma * smoothSigma);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            float u = F.u[j * 4 + i];
            m += u * wx[i] * wy[j];
            gx += u * dx[i] * wy[j];
            gy += u * wx[i] * dy[j];
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            float g = exp(-0.5 * dot(dd, dd) * is2);
            gm += u * g; gs += g;
            // d/dt of g = g * dd / sigma^2
            ggx += u * g * dd.x * is2; ggy += u * g * dd.y * is2;
        }
    }
    float gmean = gm / gs;
    // the derivative of the normalised sum (quotient rule; sum of g's derivative = sg)
    float sgx = 0.0, sgy = 0.0;
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            float g = exp(-0.5 * dot(dd, dd) * is2);
            sgx += g * dd.x * is2; sgy += g * dd.y * is2;
        }
    }
    float ngx = (ggx - gmean * sgx) / gs, ngy = (ggy - gmean * sgy) / gs;
    // a dot or a short stroke (few texels of one colour) keeps Catmull-Rom alone: the Gaussian would shrink it
    float km = smoothMix * smoothstep(1.5, 5.5, F.nmin);
    m = mix(m, gmean, km); gx = mix(gx, ngx, km); gy = mix(gy, ngy, km);
    // signed distance to the m = 0.5 contour in output pixels -> coverage
    float g = length(vec2(gx, gy)) / scale;
    float cov = clamp(0.5 + (m - 0.5) / max(g, 1e-4), 0.0, 1.0);
    vec3 hc = mix(F.c0, F.c1, cov);
    return vec4(mix(sm, hc, hard), 1.0);
}
]]

-- per source texel: r = hard (two-colour trust of its 4x4), g = flat, b = range, a = 1
S.REGION = S.FIT .. [[
uniform vec2 srcSize;
uniform float flatLo;
uniform float flatHi;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 f = floor(screen);
    vec3 c[16];
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            c[j * 4 + i] = Texel(tex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb;
        }
    }
    Fit F = fit16(c);
    vec3 lo = c[0], hi = c[0];
    for (int k = 1; k < 16; k++) { lo = min(lo, c[k]); hi = max(hi, c[k]); }
    vec3 rg = hi - lo;
    float fl = 1.0 - smoothstep(flatLo, flatHi, max(rg.r, max(rg.g, rg.b)));
    return vec4(hardOf(F), fl, F.range, 1.0);
}
]]

-- back-projection, step 1 (original size): what the upscale lost or added, source - box-down(result)
S.RESID = [[
uniform Image refTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return vec4(Texel(refTex, uv).rgb - Texel(tex, uv).rgb, 1.0);
}
]]

-- back-projection, step 2 (output size): the network + the Catmull-Rom of the residual, then
-- clamped to the local source range (4x4 without corners) widened by `margin` (the network may sharpen inside the
-- source's colours; it may not leave them: no new colours, no overshoot halos)
S.BACKPROJ = S.CR .. [[
uniform Image residTex;
uniform Image srcTex;
uniform vec2 srcSize;
uniform float scale;
uniform float margin;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 b = (floor(screen) + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec2 t = b - f;
    float wx[4], wy[4], dx[4], dy[4];
    crW(t.x, wx, dx);
    crW(t.y, wy, dy);
    vec3 r = vec3(0.0);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            r += Texel(residTex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb * wx[i] * wy[j];
        }
    }
    // the range of the 4x4 without its corners (the inner 2x2 alone would put a staircase back
    // where the network smoothed a diagonal edge)
    vec3 mn = vec3(9.0), mx = vec3(-9.0);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            if ((i == 0 || i == 3) && (j == 0 || j == 3)) { continue; }
            vec3 q = Texel(srcTex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb;
            mn = min(mn, q); mx = max(mx, q);
        }
    }
    mn -= margin; mx += margin;
    vec3 o = clamp(Texel(tex, uv).rgb + r, mn, mx);
    return vec4(clamp(o, 0.0, 1.0), 1.0);
}
]]

-- per source texel: the edge prior from the material-id map (r = id byte) or the class prior
S.PRIOR = [[
uniform Image idTex;
uniform float hasIds;
uniform float classPrior;
uniform float nonePrior;
uniform float floorPrior;
float idPrior(float id) {
    if (id < 0.5) { return nonePrior; }
    if (id < 1.5) { return 0.25; }  // brick
    if (id < 2.5) { return 0.35; }  // mortar
    if (id < 3.5) { return 0.0; }   // sand
    if (id < 4.5) { return 0.2; }   // stone
    if (id < 5.5) { return 1.0; }   // metal
    if (id < 6.5) { return 1.0; }   // paint
    if (id < 7.5) { return 0.2; }   // wood
    if (id < 8.5) { return 0.3; }   // fabric
    if (id < 9.5) { return 0.25; }  // skin
    if (id < 10.5) { return 0.4; }  // water (the bake also calls blue see-through screens water)
    return 0.5;                     // glass
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float p = classPrior;
    if (hasIds > 0.5) { p = idPrior(floor(Texel(idTex, uv).r * 255.0 + 0.5)); }
    return vec4(max(p, floorPrior), 0.0, 0.0, 1.0);
}
]]

-- per output pixel: the network (tex) and the edge scaler mixed by the prior and the local region
S.BLEND = [[
uniform Image edgeTex;
uniform Image regionTex;
uniform Image priorTex;
uniform float localK;
uniform float mechBase;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 n = Texel(tex, uv).rgb;
    vec3 e = Texel(edgeTex, uv).rgb;
    vec4 r = Texel(regionTex, uv);
    float p = Texel(priorTex, uv).r;
    float loc = max(r.r, r.g);
    float w = p * (mechBase + (1.0 - mechBase) * loc) + (1.0 - p) * r.r * localK;
    return vec4(mix(n, e, clamp(w, 0.0, 1.0)), clamp(w, 0.0, 1.0));
}
]]

-- box downscale by an integer factor (dst = src / scale); a = the luminance variance INSIDE the
-- block (structure finer than one source texel: what an upscaler drew between the source's texels)
S.DOWN = [[
uniform vec2 bigSize;
uniform float scale;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 o = floor(screen) * scale;
    vec3 s = vec3(0.0);
    float l1 = 0.0, l2 = 0.0;
    int n = int(scale + 0.5);
    for (int j = 0; j < 4; j++) {
        if (j >= n) { break; }
        for (int i = 0; i < 4; i++) {
            if (i >= n) { break; }
            vec3 c = Texel(tex, (o + vec2(float(i), float(j)) + 0.5) / bigSize).rgb;
            float l = dot(c, vec3(0.299, 0.587, 0.114));
            s += c; l1 += l; l2 += l * l;
        }
    }
    float k = float(n * n);
    return vec4(s / k, max(l2 / k - (l1 / k) * (l1 / k), 0.0));
}
]]

-- per source texel: r = 1 - SSIM (luminance, 3x3), g = colour MSE, b = edge displacement (0 / 1 / 2 at
-- edge texels; 2 = missing or invented), a = edge texel (1 at the source's edges and at invented ones)
S.CMP = [[
uniform Image refTex;
uniform vec2 srcSize;
uniform float edgeT;
float L(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float sob(Image t, vec2 q) {
    vec2 d = 1.0 / srcSize;
    float a = L(Texel(t, q + vec2(-d.x, -d.y)).rgb), b = L(Texel(t, q + vec2(0.0, -d.y)).rgb), c = L(Texel(t, q + vec2(d.x, -d.y)).rgb);
    float e = L(Texel(t, q + vec2(-d.x, 0.0)).rgb), f = L(Texel(t, q + vec2(d.x, 0.0)).rgb);
    float g = L(Texel(t, q + vec2(-d.x, d.y)).rgb), h = L(Texel(t, q + vec2(0.0, d.y)).rgb), i = L(Texel(t, q + vec2(d.x, d.y)).rgb);
    float gx = (c + 2.0 * f + i - a - 2.0 * e - g) / 8.0;
    float gy = (g + 2.0 * h + i - a - 2.0 * b - c) / 8.0;
    return length(vec2(gx, gy));
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 d = 1.0 / srcSize;
    float mx = 0.0, my = 0.0, sxx = 0.0, syy = 0.0, sxy = 0.0;
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            vec2 q = uv + vec2(float(i), float(j)) * d;
            float x = L(Texel(tex, q).rgb), y = L(Texel(refTex, q).rgb);
            mx += x; my += y; sxx += x * x; syy += y * y; sxy += x * y;
        }
    }
    mx /= 9.0; my /= 9.0;
    float vx = max(sxx / 9.0 - mx * mx, 0.0), vy = max(syy / 9.0 - my * my, 0.0), cxy = sxy / 9.0 - mx * my;
    const float C1 = 0.0001, C2 = 0.0009;
    float ssim = ((2.0 * mx * my + C1) * (2.0 * cxy + C2)) / ((mx * mx + my * my + C1) * (vx + vy + C2));
    vec3 dc = Texel(tex, uv).rgb - Texel(refTex, uv).rgb;
    float mse = dot(dc, dc) / 3.0;
    // edges
    float gP = sob(refTex, uv), gR = sob(tex, uv);
    float mR = gR, mP = gP;
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            if (i == 0 && j == 0) { continue; }
            vec2 q = uv + vec2(float(i), float(j)) * d;
            mR = max(mR, sob(tex, q));
            mP = max(mP, sob(refTex, q));
        }
    }
    float edge = 0.0, disp = 0.0;
    if (gP > edgeT) {
        edge = 1.0;
        disp = gR >= 0.5 * gP ? 0.0 : (mR >= 0.5 * gP ? 1.0 : 2.0);
    } else if (gR > edgeT && mP < 0.5 * gR) {
        edge = 1.0; disp = 2.0; // an edge the source does not have
    }
    return vec4(1.0 - clamp(ssim, -1.0, 1.0), mse, disp * edge, edge);
}
]]

-- per source texel: 1 where the candidate (tex = its CMP) is worse than the neutral reference
-- (refCmp: Catmull-Rom, the conventional upscale) by a margin, or draws structure inside the
-- texel that neither the reference nor the edge scaler has (invented detail); 3x3 dilated.
-- r = mask, g = invented (undilated), b = worse (undilated)
S.MASK = [[
uniform Image refCmp;
uniform Image candDown;
uniform Image refDown;
uniform Image edgeDown;
uniform vec2 srcSize;
uniform float dSsim;
uniform float kMse;
uniform float aMse;
uniform float dDisp;
uniform float kVar;
uniform float aVar;
vec2 bad(Image cand, vec2 q) {
    vec4 c = Texel(cand, q);
    vec4 e = Texel(refCmp, q);
    float b = 0.0;
    if (c.r > e.r + dSsim) { b = 1.0; }
    if (c.g > e.g * kMse + aMse) { b = 1.0; }
    if (c.a > 0.5 && c.b > e.b + dDisp) { b = 1.0; }
    float vc = Texel(candDown, q).a;
    float vr = max(Texel(refDown, q).a, Texel(edgeDown, q).a);
    float inv = vc > vr * kVar + aVar ? 1.0 : 0.0;
    return vec2(max(b, inv), inv);
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 d = 1.0 / srcSize;
    float m = 0.0;
    vec2 c0 = bad(tex, uv);
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            float w = (i == 0 && j == 0) ? 1.0 : 0.6;
            m = max(m, bad(tex, uv + vec2(float(i), float(j)) * d).x * w);
        }
    }
    return vec4(m, c0.y, max(c0.x - c0.y, 0.0), 1.0);
}
]]

-- per output pixel: the candidate, or the safe path where the mask says so (mask sampled linear)
S.SAFEMIX = [[
uniform Image safeTex;
uniform Image maskTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float m = clamp(Texel(maskTex, uv).r, 0.0, 1.0);
    return vec4(mix(Texel(tex, uv).rgb, Texel(safeTex, uv).rgb, m), 1.0);
}
]]

-- the mask's mean (a share) for the report goes through the same mip mean as CMP
return S
